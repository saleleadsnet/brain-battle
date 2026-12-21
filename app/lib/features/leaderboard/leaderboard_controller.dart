import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/backend/backend.dart';
import '../../services/backend/online_models.dart';
import '../account/account_controller.dart';

enum LeaderboardPeriod { daily, weekly }

class LeaderboardState {
  const LeaderboardState({
    required this.uid,
    required this.entries,
    required this.me,
    required this.fetchedAt,
    this.next,
    this.loadingMore = false,
    this.moreFailed = false,
  });

  /// The player's own id, to highlight their row.
  final String uid;
  final List<LeaderboardEntry> entries;
  final MyRank me;
  final DateTime fetchedAt;
  final Object? next;
  final bool loadingMore;
  final bool moreFailed;

  bool get canLoadMore => next != null && entries.length < LeaderboardController.maxEntries;

  LeaderboardState copyWith({
    List<LeaderboardEntry>? entries,
    Object? next,
    bool clearNext = false,
    bool loadingMore = false,
    bool moreFailed = false,
  }) => LeaderboardState(
    uid: uid,
    entries: entries ?? this.entries,
    me: me,
    fetchedAt: fetchedAt,
    next: clearNext ? null : (next ?? this.next),
    loadingMore: loadingMore,
    moreFailed: moreFailed,
  );
}

/// Today's or this week's ranking (PRD F13). Everything on it was scored by
/// the server; offline results never appear. Null state = not signed in.
class LeaderboardController extends AsyncNotifier<LeaderboardState?> {
  LeaderboardController(this.period);

  final LeaderboardPeriod period;

  static const pageSize = 50;
  static const maxEntries = 100;

  /// A board opened again within this time is not downloaded again.
  static const freshFor = Duration(seconds: 60);

  @override
  Future<LeaderboardState?> build() async {
    // Another account, or a new name, is a different view of the board.
    final account = await ref.watch(accountProvider.future);
    final user = account.user;
    if (user == null) return null;
    // The server names the board, so a wrong phone date can't pick another.
    final me = MyRank.fromJson(
      await ref.read(accountProvider.notifier).call('getMyRank', {'period': period.name}),
    );
    final page = await ref.read(backendProvider).leaderboard(me.board, limit: pageSize);
    return LeaderboardState(
      uid: user.uid,
      entries: page.entries,
      me: me,
      next: page.next,
      fetchedAt: clock.now(),
    );
  }

  /// Reloads unless the shown ranking is fresh.
  void refreshIfStale() {
    final s = state;
    if (s.isLoading) return;
    final value = s.value;
    if (!s.hasError && value != null && clock.now().difference(value.fetchedAt) < freshFor) return;
    ref.invalidateSelf();
  }

  Future<void> loadMore() async {
    final s = state.value;
    if (s == null || !s.canLoadMore || s.loadingMore) return;
    state = AsyncData(s.copyWith(loadingMore: true));
    try {
      final page = await ref
          .read(backendProvider)
          .leaderboard(s.me.board, limit: pageSize, after: s.next);
      if (!ref.mounted) return;
      final seen = {for (final e in s.entries) e.uid};
      state = AsyncData(
        s.copyWith(
          // Someone may have moved down between the two requests.
          entries: [
            ...s.entries,
            for (final e in page.entries)
              if (!seen.contains(e.uid)) e,
          ],
          next: page.next,
          clearNext: page.next == null,
        ),
      );
    } on BackendException {
      if (ref.mounted) state = AsyncData(s.copyWith(moreFailed: true));
    }
  }
}

final leaderboardProvider =
    AsyncNotifierProvider.family<LeaderboardController, LeaderboardState?, LeaderboardPeriod>(
      LeaderboardController.new,
      retry: (_, _) => null,
    );
