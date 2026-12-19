import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/achievements.dart';

/// Unlocks earned achievements and queues the new ones for an in-app
/// notification (shown by `BrainBattleApp`). Push notifications are not used.
class AchievementNotifier extends Notifier<List<Achievement>> {
  @override
  List<Achievement> build() => const [];

  /// Unlocks anything earned. With [announce] the new ones are queued for a
  /// notification; the start-up check is silent so upgrading from Phase 1
  /// does not show a burst of banners for past play.
  Future<List<Achievement>> check({bool announce = true}) async {
    final fresh = await ref
        .read(achievementRepositoryProvider)
        .unlockEarned(nowUtc: clock.now().toUtc());
    if (!ref.mounted) return fresh;
    if (announce && fresh.isNotEmpty) state = [...state, ...fresh];
    if (fresh.isNotEmpty) ref.invalidate(achievementsProvider);
    return fresh;
  }

  /// Called once the queued notifications were shown.
  void clear() => state = const [];
}

final achievementNotifierProvider = NotifierProvider<AchievementNotifier, List<Achievement>>(
  AchievementNotifier.new,
);

/// One achievement with its progress and unlock time.
class AchievementView {
  const AchievementView(this.progress, this.unlockedAt);
  final AchievementProgress progress;
  final DateTime? unlockedAt;

  Achievement get achievement => progress.achievement;
  bool get unlocked => unlockedAt != null;
}

/// Every achievement, locked or unlocked, with progress.
final achievementsProvider = FutureProvider.autoDispose<List<AchievementView>>((ref) async {
  final repo = ref.watch(achievementRepositoryProvider);
  final progress = await repo.progress(todayKey());
  final unlocked = await repo.unlocked();
  return [for (final p in progress) AchievementView(p, unlocked[p.achievement])];
});
