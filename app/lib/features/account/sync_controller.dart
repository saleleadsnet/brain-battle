import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/progress_repository.dart';
import '../../services/backend/backend.dart';
import '../../services/backend/online_models.dart';
import '../achievements/achievement_notifier.dart';
import '../home/home_status.dart';
import '../profile/profile_screen.dart';
import '../results/results_screen.dart';
import 'account_controller.dart';

class SyncState {
  const SyncState({this.running = false, this.lastSyncedAt, this.error});
  final bool running;
  final DateTime? lastSyncedAt;
  final BackendException? error;
}

/// Sends what this phone still owes the server, in two steps that can both
/// be interrupted and repeated without harm:
///
/// 1. confirm verified Dailies whose final answer was lost on the way
///    (same idempotency key, so nothing counts twice);
/// 2. for a Google account, merge finished days and achievements. A finished
///    day never changes, so there is no newer copy to overwrite.
class SyncController extends Notifier<SyncState> {
  static const _kUid = AccountController.syncedUidKey;
  static const _kAt = 'sync.at';
  static const _batch = 400;

  Future<bool>? _current;

  @override
  SyncState build() {
    final at = ref.read(sharedPreferencesProvider).getInt(_kAt);
    return SyncState(
      lastSyncedAt: at == null ? null : DateTime.fromMillisecondsSinceEpoch(at, isUtc: true),
    );
  }

  /// Runs one sync at a time. Returns false (with [SyncState.error] set) if
  /// it could not finish; the rest is sent next time. Never throws.
  Future<bool> sync() => _current ??= _run().whenComplete(() => _current = null);

  Future<bool> _run() async {
    if (!ref.read(backendProvider).isConfigured) return true;
    final last = state.lastSyncedAt;
    try {
      final account = await ref.read(accountProvider.future);
      if (!ref.mounted || account.user == null) return true;
      state = SyncState(running: true, lastSyncedAt: last);
      await _confirmVerified();
      if (account.isGoogle) await _mergeProgress(account.user!.uid);
      if (!ref.mounted) return true;
      ref
        ..invalidate(homeStatusProvider)
        ..invalidate(profileProvider)
        ..invalidate(resultsProvider)
        ..invalidate(achievementsProvider);
      state = SyncState(lastSyncedAt: account.isGoogle ? clock.now().toUtc() : last);
      return true;
    } on Object catch (e) {
      debugPrint('Sync stopped: $e');
      if (ref.mounted) {
        state = SyncState(
          lastSyncedAt: last,
          error: e is BackendException ? e : const BackendException('server-error'),
        );
      }
      return false;
    }
  }

  Future<void> _confirmVerified() async {
    final repo = ref.read(progressRepositoryProvider);
    final account = ref.read(accountProvider.notifier);
    for (final s in await repo.awaitingVerification()) {
      try {
        Map<String, Object?> reply;
        try {
          reply = await account.call('submitAttempt', {
            'attemptId': s.attemptId,
            'idempotencyKey': s.idempotencyKey,
          });
        } on BackendException catch (e) {
          // Finished from another phone of the same account: read it back.
          if (e.reason != 'already-submitted') rethrow;
          reply = await account.call('startAttempt', {'dateKey': s.dateKey});
        }
        final score = OnlineAttempt.fromJson(reply).score!;
        await repo.markVerified(s.dateKey, score: score, nowUtc: clock.now().toUtc());
      } on BackendException catch (e) {
        if (e.isTemporary) rethrow;
        // The server no longer knows this attempt; keep it as offline play.
        await repo.markUnverified(s.dateKey);
      }
    }
  }

  Future<void> _mergeProgress(String uid) async {
    final prefs = ref.read(sharedPreferencesProvider);
    final repo = ref.read(progressRepositoryProvider);
    final achievements = ref.read(achievementRepositoryProvider);
    final account = ref.read(accountProvider.notifier);

    final previous = prefs.getString(_kUid);
    final isNew = previous != uid;
    if (isNew) {
      // Restored days belong to the account they came from. After a deletion
      // (no previous account) they are this player's only copy: keep them.
      await repo.resetSync(forgetCloud: previous != null);
      await achievements.resetSync();
      await prefs.remove(_kUid);
    }

    final now = clock.now().toUtc();
    final nowMs = now.millisecondsSinceEpoch;
    final today = todayKey();
    // A day from a phone whose clock was ahead waits until it has arrived.
    final days = [
      for (final d in [
        ...await repo.unsyncedDays(limit: 100000),
        if (isNew) ...await repo.cloudDays(),
      ])
        if (d.dateKey.compareTo(today) <= 0)
          ProgressDay(
            dateKey: d.dateKey,
            score: d.score,
            correct: d.correct,
            verified: d.verified,
            completedAt: d.completedAt.isAfter(now) ? now : d.completedAt,
          ),
    ];
    final unlocked = {
      for (final e in (await achievements.unsynced()).entries) e.key: min(e.value, nowMs),
    };
    var from = 0;
    do {
      final part = days.skip(from).take(_batch).toList();
      from += _batch;
      final reply = await account.call('syncProgress', {
        'days': [for (final d in part) d.toJson()],
        'achievements': unlocked,
      });
      final savedAt = clock.now().toUtc();
      await repo.saveSynced(
        sent: [for (final d in part) d.dateKey],
        merged: [
          for (final d in reply['days']! as List)
            ProgressDay.fromJson(Map<String, Object?>.from(d as Map)),
        ],
        nowUtc: savedAt,
      );
      await achievements.saveSynced({
        for (final e in (reply['achievements']! as Map).entries)
          e.key as String: (e.value as num).toInt(),
      }, nowUtc: savedAt);
    } while (from < days.length);
    await prefs.setString(_kUid, uid);
    await prefs.setInt(_kAt, clock.now().millisecondsSinceEpoch);
    // Restored days can complete a streak; no burst of banners for old play.
    if (ref.mounted) await ref.read(achievementNotifierProvider.notifier).check(announce: false);
  }

  /// The account was deleted: its days on this phone are a player's only
  /// copy now and go to whatever account comes next.
  Future<void> forgetAccount() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.remove(_kUid);
    await prefs.remove(_kAt);
    state = const SyncState();
  }
}

final syncProvider = NotifierProvider<SyncController, SyncState>(SyncController.new);
