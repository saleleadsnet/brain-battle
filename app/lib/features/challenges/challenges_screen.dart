import 'dart:math';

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
import '../../data/challenge_repository.dart';
import '../../data/play_repository.dart';
import '../../domain/challenge_code.dart';
import '../../domain/challenge_selection.dart';
import '../../domain/scoring.dart';
import '../../services/backend/online_models.dart';
import '../account/account_controller.dart';
import '../achievements/achievement_notifier.dart';
import '../practice/practice_screen.dart' show formatLocalDate;
import '../share/result_card.dart';
import '../share/share_sheet.dart';
import 'verified_challenge_screen.dart';

/// Random source for new challenge seeds; tests override it.
final challengeRandomProvider = Provider<Random>((ref) => Random.secure());

/// Local challenge history, newest first.
final challengeHistoryProvider = FutureProvider.autoDispose<List<StoredChallenge>>(
  (ref) => ref.watch(challengeRepositoryProvider).history(),
);

/// One challenge by its canonical code.
final challengeProvider = FutureProvider.autoDispose.family<StoredChallenge?, String>((
  ref,
  canonical,
) {
  final code = ChallengeCode.tryParse(canonical);
  if (code == null) return null;
  return ref.watch(challengeRepositoryProvider).challenge(code);
});

/// Starts (or restarts) the player's own play of [code] and returns its id.
/// Throws [StateError] if the installed practice bank is too old.
Future<int> startChallengePlay(WidgetRef ref, ChallengeCode code) async {
  final bank = await ref.read(practiceBankProvider.future);
  final puzzles = selectChallengePuzzles(bank, code);
  final play = await ref
      .read(playRepositoryProvider)
      .start(
        kind: PlayKind.challenge,
        challengeCode: code.canonical,
        bankVersion: bank.bankVersion,
        puzzleIds: [for (final p in puzzles) p.id],
        nowUtc: clock.now().toUtc(),
      );
  await ref.read(challengeRepositoryProvider).attachPlay(code, play.id);
  return play.id;
}

/// Offline friend challenges (GDD §8.1): create a code, enter a friend's
/// code, see past challenges.
class ChallengesScreen extends ConsumerStatefulWidget {
  const ChallengesScreen({super.key});

  @override
  ConsumerState<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends ConsumerState<ChallengesScreen> {
  bool _creating = false;

  // After a challenge this screen is alone on the stack, so the system Back
  // button must go Home itself instead of closing the app.
  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) context.go(Routes.home);
    },
    child: _screen(context),
  );

  Widget _screen(BuildContext context) {
    final history = ref.watch(challengeHistoryProvider);
    final online = ref.watch(backendProvider).isConfigured;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Challenge a friend'),
        leading: BackButton(onPressed: () => context.go(Routes.home)),
      ),
      body: ContentFrame(
        child: ListView(
          padding: const EdgeInsets.only(bottom: Insets.xl),
          children: [
            Text(
              'Both of you play the same five Practice puzzles, offline. '
              'Scores are compared on each phone and are not verified.',
              style: text.bodyMedium,
            ),
            const SizedBox(height: Insets.lg),
            PrimaryButton(
              key: const ValueKey('create-challenge'),
              label: 'Create a challenge',
              icon: Icons.add_rounded,
              onPressed: _creating ? null : _create,
            ),
            const SizedBox(height: Insets.xl),
            const _EnterCodeCard(),
            const SizedBox(height: Insets.xl),
            if (online)
              Text(
                'Verified challenges come from a finished online Daily 5: open its results and tap '
                '"Challenge a friend".',
                style: text.bodySmall,
              ),
            const VerifiedHistorySection(),
            if (online) const SizedBox(height: Insets.xl),
            Text(
              online ? 'Offline challenges (unverified)' : 'Your challenges',
              style: text.titleMedium,
            ),
            const SizedBox(height: Insets.sm),
            switch (history) {
              AsyncData(:final value) when value.isEmpty => Text(
                'No challenges yet.',
                style: text.bodyMedium,
              ),
              AsyncData(:final value) => Card(
                child: Column(children: [for (final c in value) _HistoryTile(challenge: c)]),
              ),
              AsyncError() => Text(
                'Your challenge history could not be loaded.',
                style: text.bodyMedium?.copyWith(color: context.colors.error),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(Insets.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ],
        ),
      ),
    );
  }

  Future<void> _create() async {
    if (_creating) return;
    setState(() => _creating = true);
    try {
      final bank = await ref.read(practiceBankProvider.future);
      if (!mounted) return;
      final code = ChallengeCode.random(bank.majorVersion, ref.read(challengeRandomProvider));
      await ref
          .read(challengeRepositoryProvider)
          .save(code: code, role: ChallengeRole.created, nowUtc: clock.now().toUtc());
      if (!mounted) return;
      final id = await startChallengePlay(ref, code);
      if (mounted) context.go(Routes.play(id));
    } on Object {
      if (mounted) {
        ref.invalidate(challengeHistoryProvider);
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Couldn\'t create the challenge. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }
}

class _EnterCodeCard extends ConsumerStatefulWidget {
  const _EnterCodeCard();

  @override
  ConsumerState<_EnterCodeCard> createState() => _EnterCodeCardState();
}

class _EnterCodeCardState extends ConsumerState<_EnterCodeCard> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final value = data?.text;
    if (value == null || value.trim().isEmpty) {
      setState(() => _error = 'The clipboard is empty.');
      return;
    }
    _controller.text = value.trim();
    await _submit();
  }

  Future<void> _submit() async {
    final verified = ref.read(backendProvider).isConfigured
        ? parseVerifiedCode(_controller.text)
        : null;
    if (verified != null) {
      context.go(Routes.verifiedChallenge(verified));
      return;
    }
    final SharedChallenge shared;
    try {
      shared = parseChallengeInput(_controller.text);
    } on ChallengeCodeException catch (e) {
      setState(() => _error = e.error.message);
      return;
    }
    final code = shared.code;
    final bank = await ref.read(practiceBankProvider.future);
    if (challengeAvailability(code, bank) == ChallengeAvailability.needsUpdate) {
      setState(() => _error = 'This challenge uses newer puzzles. Update Brain Battle to play it.');
      return;
    }
    final repo = ref.read(challengeRepositoryProvider);
    final existing = await repo.challenge(code);
    // The player's own message is not a friend's score.
    final own = existing != null && existing.isOwnMessage(shared);
    final score = own ? null : shared.claimedScore;
    await repo.save(
      code: code,
      role: ChallengeRole.received,
      claimedScore: score,
      nowUtc: clock.now().toUtc(),
    );
    if (!mounted) return;
    final saved = existing?.claimedScore;
    String? note;
    if (own) {
      note = 'That is your own message, so no score was added.';
    } else if (existing != null && score != null && saved != null && saved != score) {
      // One friend score is kept per challenge; a different one needs a choice.
      if (await _askReplaceScore(saved, score)) {
        await repo.replaceClaimedScore(code, score);
        note = 'Your friend\'s score was changed to $score.';
      } else {
        note = 'Your friend\'s score is still $saved.';
      }
    } else if (existing != null && score != null && saved == null) {
      note = 'Your friend\'s score was added.';
    } else if (existing?.role == ChallengeRole.created && score == null) {
      note = 'That is your own challenge.';
    }
    if (!mounted) return;
    ref.invalidate(challengeHistoryProvider);
    ref.invalidate(challengeProvider(code.canonical));
    setState(() => _error = null);
    _controller.clear();
    if (note != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(note)));
    }
    context.go(Routes.challenge(code.canonical));
  }

  Future<bool> _askReplaceScore(int saved, int score) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Use the new score?'),
          content: Text(
            'You already have a friend\'s unverified score of $saved for this challenge. '
            'This message says $score. Only one can be shown.',
          ),
          actions: [
            TextButton(
              key: const ValueKey('keep-score'),
              onPressed: () => Navigator.pop(context, false),
              child: Text('Keep $saved'),
            ),
            TextButton(
              key: const ValueKey('replace-score'),
              onPressed: () => Navigator.pop(context, true),
              child: Text('Use $score'),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Got a code from a friend?', style: text.titleMedium),
            const SizedBox(height: Insets.md),
            TextField(
              key: const ValueKey('code-field'),
              controller: _controller,
              textCapitalization: TextCapitalization.characters,
              autocorrect: false,
              enableSuggestions: false,
              decoration: InputDecoration(
                labelText: 'Challenge code',
                hintText: 'BB-7K4Q-X9MD',
                errorText: _error,
                errorMaxLines: 3,
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: 'Paste',
                  icon: const Icon(Icons.content_paste_rounded),
                  onPressed: _paste,
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: Insets.md),
            SecondaryButton(
              key: const ValueKey('enter-code'),
              label: 'Open challenge',
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  const _HistoryTile({required this.challenge});

  final StoredChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final c = challenge;
    final mine = c.myScore;
    final other = c.claimedScore;
    final status = switch ((mine, other)) {
      (final m?, final o?) when m > o => 'You won · $m vs $o (unverified)',
      (final m?, final o?) when m < o => 'They won · $m vs $o (unverified)',
      (final m?, final o?) => 'Tie · $m vs $o (unverified)',
      (final m?, null) => 'Your score: $m',
      (null, _) when c.play?.status == PlayStatus.inProgress => 'In progress',
      _ => 'Not played yet',
    };
    return ListTile(
      leading: Icon(
        c.role == ChallengeRole.created ? Icons.outbox_rounded : Icons.move_to_inbox_rounded,
      ),
      title: Text(c.code.display),
      subtitle: Text(
        '${c.role == ChallengeRole.created ? 'Created' : 'Received'} '
        '${formatLocalDate(c.createdAt)} · $status',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => context.go(Routes.challenge(c.code.canonical)),
    );
  }
}

/// One challenge: both scores (the friend's labelled unverified), play,
/// copy and share.
class ChallengeDetailScreen extends ConsumerWidget {
  const ChallengeDetailScreen({super.key, required this.code});

  /// The code from the route, in any accepted spelling.
  final String code;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final parsed = ChallengeCode.tryParse(code);
    final async = parsed == null ? null : ref.watch(challengeProvider(parsed.canonical));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.challenges);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Friend challenge'),
          leading: BackButton(onPressed: () => context.go(Routes.challenges)),
        ),
        body: ContentFrame(
          child: switch (async) {
            AsyncData(value: final c?) => _DetailBody(challenge: c),
            null || AsyncData() || AsyncError() => StateView.error(
              title: 'Challenge not found',
              message: 'Enter the code again on the Challenge a friend screen.',
              onRetry: () => context.go(Routes.challenges),
            ),
            _ => const StateView.loading(),
          },
        ),
      ),
    );
  }
}

class _DetailBody extends ConsumerWidget {
  const _DetailBody({required this.challenge});

  final StoredChallenge challenge;

  Future<void> _afterShare(WidgetRef ref) async {
    if (challenge.role != ChallengeRole.created) return;
    await ref.read(challengeRepositoryProvider).markShared(challenge.code, clock.now().toUtc());
    await ref.read(achievementNotifierProvider.notifier).check();
    ref.invalidate(challengeProvider(challenge.code.canonical));
    ref.invalidate(challengeHistoryProvider);
  }

  Future<void> _play(BuildContext context, WidgetRef ref) async {
    final play = challenge.play;
    if (play != null && play.status == PlayStatus.inProgress) {
      context.go(Routes.play(play.id));
      return;
    }
    try {
      final id = await startChallengePlay(ref, challenge.code);
      if (context.mounted) context.go(Routes.play(id));
    } on StateError {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('This challenge uses newer puzzles. Update Brain Battle to play it.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = challenge;
    final colors = context.colors;
    final text = Theme.of(context).textTheme;
    final mine = c.myScore;
    final other = c.claimedScore;
    final play = c.play;
    final inProgress = play != null && play.status == PlayStatus.inProgress;
    final verdict = switch ((mine, other)) {
      (final m?, final o?) when m > o => 'You scored higher',
      (final m?, final o?) when m < o => 'Your friend scored higher',
      (_?, _?) => 'It\'s a tie',
      _ => null,
    };
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Column(
              children: [
                Text(
                  c.role == ChallengeRole.created ? 'Your challenge code' : 'Challenge code',
                  style: text.labelLarge,
                ),
                const SizedBox(height: Insets.sm),
                SelectableText(
                  c.code.display,
                  key: const ValueKey('challenge-code'),
                  style: text.headlineMedium?.copyWith(letterSpacing: 2),
                ),
                const SizedBox(height: Insets.xs),
                Text(
                  'Same code, same five Practice puzzles on any phone.',
                  style: text.bodySmall,
                  textAlign: TextAlign.center,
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
                  icon: Icons.person_rounded,
                  iconColor: colors.primary,
                  label: 'You',
                  value: mine?.toString() ?? '–',
                  caption: mine == null ? (inProgress ? 'In progress' : 'Not played') : null,
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  key: const ValueKey('friend-score'),
                  icon: Icons.group_rounded,
                  iconColor: colors.accent,
                  label: c.role == ChallengeRole.created ? 'Friend' : 'Challenger',
                  value: other?.toString() ?? '–',
                  caption: other == null ? 'No score shared' : 'Unverified',
                ),
              ),
            ],
          ),
        ),
        if (verdict != null) ...[
          const SizedBox(height: Insets.md),
          Text(verdict, style: text.titleLarge, textAlign: TextAlign.center),
        ],
        if (other != null) ...[
          const SizedBox(height: Insets.sm),
          Text(
            'Your friend\'s score comes from their message. Offline scores can\'t be checked, '
            'so treat it as a friendly claim.',
            style: text.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: Insets.xl),
        if (mine == null)
          PrimaryButton(
            key: const ValueKey('play-challenge'),
            label: inProgress ? 'Continue' : 'Play challenge',
            icon: Icons.play_arrow_rounded,
            onPressed: () => _play(context, ref),
          ),
        if (mine != null) ...[
          PrimaryButton(
            key: const ValueKey('share-challenge'),
            label: c.role == ChallengeRole.created ? 'Send to a friend' : 'Send your score back',
            icon: Icons.send_rounded,
            onPressed: () => showResultShare(
              context,
              data: ResultCardData(
                title: 'Friend challenge',
                score: mine,
                maxScore: maxDailyScore,
                correct: play!.firstTryCorrect,
                total: play.results.length,
                dateLabel: formatLocalDate(play.completedAt ?? play.startedAt),
                message: 'Beat me:',
                code: c.code.display,
              ),
              shareText: c.shareText(mine),
              fileName: 'brain-battle-challenge-${c.code.canonical}.png',
              onShared: () => _afterShare(ref),
            ),
          ),
          const SizedBox(height: Insets.md),
          SecondaryButton(
            key: const ValueKey('copy-challenge'),
            label: 'Copy message',
            icon: Icons.copy_rounded,
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await Clipboard.setData(ClipboardData(text: c.shareText(mine)));
              } on Object {
                messenger.showSnackBar(
                  const SnackBar(content: Text('Couldn\'t copy. Use "Send to a friend" instead.')),
                );
                return;
              }
              messenger.showSnackBar(const SnackBar(content: Text('Challenge message copied')));
              await _afterShare(ref);
            },
          ),
        ],
        const SizedBox(height: Insets.md),
        SecondaryButton(label: 'All challenges', onPressed: () => context.go(Routes.challenges)),
      ],
    );
  }
}
