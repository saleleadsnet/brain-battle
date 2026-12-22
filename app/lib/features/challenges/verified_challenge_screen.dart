import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../data/db/app_database.dart';
import '../../domain/scoring.dart';
import '../../services/backend/backend.dart';
import '../../services/backend/online_models.dart';
import '../account/account_controller.dart';
import '../achievements/achievement_notifier.dart';
import '../practice/practice_screen.dart' show formatLocalDate;
import '../share/share_sheet.dart' show shareServiceProvider;

/// Verified challenges this phone has seen, newest first.
final verifiedHistoryProvider = FutureProvider.autoDispose<List<VerifiedChallengeRow>>(
  (ref) => ref.watch(verifiedChallengeRepositoryProvider).history(),
);

/// The live state of one verified challenge, also saved to the history.
final friendChallengeProvider = FutureProvider.autoDispose.family<FriendChallenge, String>((
  ref,
  code,
) async {
  await ref.read(accountProvider.future);
  final c = FriendChallenge.fromJson(
    await ref.read(accountProvider.notifier).call('getFriendChallenge', {'code': code}),
  );
  await ref.read(verifiedChallengeRepositoryProvider).save(c, nowUtc: clock.now().toUtc());
  if (!ref.mounted) return c;
  ref.invalidate(verifiedHistoryProvider);
  if (c.next == FriendNext.done) await ref.read(achievementNotifierProvider.notifier).check();
  return c;
}, retry: (_, _) => null);

/// The message that goes with a verified challenge code.
String verifiedShareText(String code, int score) =>
    'I scored $score in the Brain Battle Daily 5, checked by the server. '
    'Beat me on the same five puzzles: ${displayVerifiedCode(code)}\n'
    'Open Brain Battle → Challenge a friend → Enter code. Valid for 7 days.';

/// Turns the finished verified Daily of [dateKey] into a challenge and opens
/// it. Shows a message if that is not possible.
Future<void> createVerifiedChallenge(BuildContext context, WidgetRef ref, String dateKey) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    final reply = await ref.read(accountProvider.notifier).call('createFriendChallenge', {
      'dateKey': dateKey,
    });
    if (context.mounted) context.go(Routes.verifiedChallenge(reply['code']! as String));
  } on BackendException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
  }
}

/// One verified challenge (GDD §8.2): both scores come from the server.
class VerifiedChallengeScreen extends ConsumerWidget {
  const VerifiedChallengeScreen({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(friendChallengeProvider(code));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.challenges);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Verified challenge'),
          leading: BackButton(onPressed: () => context.go(Routes.challenges)),
        ),
        body: ContentFrame(
          child: switch (async) {
            AsyncValue(isLoading: true) => const StateView.loading(),
            AsyncValue(:final value?) => _Body(challenge: value),
            AsyncValue(:final error) => StateView.error(
              title: error is BackendException && error.isOffline
                  ? 'You are offline'
                  : 'Challenge not available',
              message: error is BackendException ? error.message : 'Please try again.',
              onRetry: () => ref.invalidate(friendChallengeProvider(code)),
            ),
          },
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.challenge});

  final FriendChallenge challenge;

  Future<void> _shared(WidgetRef ref) async {
    await ref
        .read(verifiedChallengeRepositoryProvider)
        .markShared(challenge.code, clock.now().toUtc());
    await ref.read(achievementNotifierProvider.notifier).check();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = challenge;
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final own = c.next == FriendNext.own;
    final mine = c.myScore;
    final verdict = own || mine == null
        ? null
        : mine > c.creatorScore
        ? 'You scored higher'
        : mine < c.creatorScore
        ? '${c.creatorName} scored higher'
        : 'It\'s a tie';
    final shareText = verifiedShareText(c.code, c.creatorScore);
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Column(
              children: [
                Text(own ? 'Your challenge code' : 'Challenge code', style: text.labelLarge),
                const SizedBox(height: Insets.sm),
                SelectableText(
                  displayVerifiedCode(c.code),
                  key: const ValueKey('verified-code'),
                  style: text.headlineMedium?.copyWith(letterSpacing: 2),
                ),
                const SizedBox(height: Insets.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.verified_rounded, size: 18, color: colors.success),
                    const SizedBox(width: Insets.xs),
                    Flexible(
                      child: Text(
                        'Daily 5 of ${c.dateKey} · checked by the server',
                        style: text.bodySmall,
                      ),
                    ),
                  ],
                ),
                Text(
                  c.next == FriendNext.expired || c.expiresAt.isBefore(clock.now())
                      ? 'Expired'
                      : 'Open until ${formatLocalDate(c.expiresAt)}',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.lg),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  key: const ValueKey('creator-score'),
                  icon: Icons.verified_rounded,
                  iconColor: colors.accent,
                  label: own
                      ? 'You'
                      : '${avatarEmoji[c.creatorAvatarId] ?? ''} ${c.creatorName}'.trim(),
                  value: '${c.creatorScore}',
                  caption: 'Verified',
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: own
                    ? StatCard(
                        icon: Icons.group_rounded,
                        iconColor: colors.primary,
                        label: 'Friends finished',
                        value: '${c.completions ?? 0}',
                      )
                    : StatCard(
                        key: const ValueKey('my-verified-score'),
                        icon: Icons.person_rounded,
                        iconColor: colors.primary,
                        label: 'You',
                        value: mine?.toString() ?? '–',
                        caption: mine == null ? 'Not played' : 'Verified',
                      ),
              ),
            ],
          ),
        ),
        if (verdict != null) ...[
          const SizedBox(height: Insets.md),
          Text(verdict, style: text.titleLarge, textAlign: TextAlign.center),
        ],
        const SizedBox(height: Insets.xl),
        ...switch (c.next) {
          FriendNext.own => [
            PrimaryButton(
              key: const ValueKey('share-verified'),
              label: 'Send to a friend',
              icon: Icons.send_rounded,
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                try {
                  await ref.read(shareServiceProvider).shareText(shareText);
                  await _shared(ref);
                } on Object {
                  messenger.showSnackBar(
                    const SnackBar(content: Text('Couldn\'t open sharing. Copy the message.')),
                  );
                }
              },
            ),
            const SizedBox(height: Insets.md),
            SecondaryButton(
              key: const ValueKey('copy-verified'),
              label: 'Copy message',
              icon: Icons.copy_rounded,
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                await Clipboard.setData(ClipboardData(text: shareText));
                messenger.showSnackBar(const SnackBar(content: Text('Challenge message copied')));
                await _shared(ref);
              },
            ),
          ],
          FriendNext.friend => [
            PrimaryButton(
              key: const ValueKey('play-verified'),
              label: 'Play challenge',
              icon: Icons.play_arrow_rounded,
              onPressed: () => context.go(Routes.verifiedPlay(c.code)),
            ),
            const SizedBox(height: Insets.sm),
            Text(
              'The same five puzzles ${c.creatorName} played, up to $maxDailyScore points. It does '
              'not change your streak or the leaderboard.',
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          FriendNext.daily => [
            PrimaryButton(
              key: const ValueKey('play-daily-for-challenge'),
              label: 'Play today\'s Daily 5',
              icon: Icons.play_arrow_rounded,
              onPressed: () => context.go(Routes.dailyOnline),
            ),
            const SizedBox(height: Insets.sm),
            Text(
              'This challenge is about today\'s Daily 5. Your online result counts for both.',
              style: text.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
          FriendNext.unfinishedDaily => [
            Text(
              'You opened that day\'s puzzles without finishing them, so you can\'t play this one.',
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          FriendNext.expired => [
            Text(
              'This challenge has expired. Ask your friend for a new one.',
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          FriendNext.done => const <Widget>[],
        },
        const SizedBox(height: Insets.md),
        SecondaryButton(label: 'All challenges', onPressed: () => context.go(Routes.challenges)),
      ],
    );
  }
}

/// The verified part of the challenge list; empty until there is one.
class VerifiedHistorySection extends ConsumerWidget {
  const VerifiedHistorySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = ref.watch(verifiedHistoryProvider).value ?? const [];
    if (rows.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Insets.xl),
        Text('Verified challenges', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Insets.sm),
        Card(
          child: Column(
            children: [
              for (final r in rows)
                ListTile(
                  key: ValueKey('verified-${r.code}'),
                  leading: Icon(Icons.verified_rounded, color: context.colors.success),
                  title: Text(displayVerifiedCode(r.code)),
                  subtitle: Text(
                    r.role == 'created'
                        ? 'Yours · ${r.creatorScore} · Daily 5 of ${r.dateKey}'
                        : '${r.creatorName}: ${r.creatorScore} · '
                              '${r.myScore == null ? 'Not played yet' : 'You: ${r.myScore}'}',
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.go(Routes.verifiedChallenge(r.code)),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
