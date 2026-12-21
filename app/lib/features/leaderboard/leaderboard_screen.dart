import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../services/backend/backend.dart';
import '../account/account_controller.dart';
import '../results/results_screen.dart' show formatDuration;
import 'leaderboard_controller.dart';

/// Daily and weekly rankings (UI_UX_SPEC §4).
class LeaderboardScreen extends StatelessWidget {
  const LeaderboardScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.home),
        ),
        bottom: const TabBar(
          tabs: [
            Tab(key: ValueKey('tab-daily'), text: 'Today'),
            Tab(key: ValueKey('tab-weekly'), text: 'This week'),
          ],
        ),
      ),
      body: const ContentFrame(
        child: TabBarView(
          children: [
            _Board(period: LeaderboardPeriod.daily),
            _Board(period: LeaderboardPeriod.weekly),
          ],
        ),
      ),
    ),
  );
}

class _Board extends ConsumerStatefulWidget {
  const _Board({required this.period});

  final LeaderboardPeriod period;

  @override
  ConsumerState<_Board> createState() => _BoardState();
}

class _BoardState extends ConsumerState<_Board> {
  bool _joining = false;

  LeaderboardController get _controller => ref.read(leaderboardProvider(widget.period).notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.refreshIfStale();
    });
  }

  Future<void> _join() async {
    setState(() => _joining = true);
    try {
      await ref.read(accountProvider.notifier).connect();
    } on BackendException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _joining = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(leaderboardProvider(widget.period));
    return switch (async) {
      AsyncValue(isLoading: true, hasError: true) => const StateView.loading(),
      AsyncValue(:final error?) => StateView.error(
        title: error is BackendException && error.isOffline
            ? 'Connect to see rankings'
            : 'Rankings could not load',
        message: error is BackendException ? error.message : 'Please try again.',
        onRetry: () => ref.invalidate(leaderboardProvider(widget.period)),
      ),
      AsyncValue(hasValue: true, :final value) =>
        value == null ? _signedOut(context) : _ranking(context, value),
      _ => const StateView.loading(),
    };
  }

  Widget _signedOut(BuildContext context) => _Message(
    icon: Icons.leaderboard_rounded,
    title: 'Join the leaderboard',
    message:
        'Play the Daily 5 online and the server checks your score. No sign-up needed: you play '
        'as a guest with a random name.',
    action: PrimaryButton(
      key: const ValueKey('join-leaderboard'),
      label: _joining ? 'Connecting…' : 'Continue as guest',
      onPressed: _joining ? null : _join,
    ),
  );

  Widget _ranking(BuildContext context, LeaderboardState s) {
    final text = Theme.of(context).textTheme;
    final daily = widget.period == LeaderboardPeriod.daily;
    if (s.entries.isEmpty) {
      return _Message(
        icon: Icons.emoji_events_rounded,
        title: daily ? 'Be the first today' : 'Be the first this week',
        message: 'Finish today\'s Daily 5 online to appear here.',
        action: PrimaryButton(label: 'Go to Home', onPressed: () => context.go(Routes.home)),
      );
    }
    final myIndex = s.entries.indexWhere((e) => e.uid == s.uid);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Insets.md),
        Text(
          daily
              ? 'Verified scores only. Equal scores: the faster player is ahead. '
                    'New ranking at 00:00 UTC.'
              : 'The verified Daily scores of Monday to Sunday (UTC) added up.',
          style: text.bodySmall,
        ),
        const SizedBox(height: Insets.sm),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(leaderboardProvider(widget.period));
              try {
                await ref.read(leaderboardProvider(widget.period).future);
              } on Object {
                // The error view is shown instead.
              }
            },
            child: ListView.builder(
              key: ValueKey('board-${widget.period.name}'),
              itemCount: s.entries.length + 1,
              itemBuilder: (context, i) {
                if (i == s.entries.length) return _more(s);
                final e = s.entries[i];
                return _Row(rank: i + 1, entry: e, isMe: e.uid == s.uid);
              },
            ),
          ),
        ),
        // Pinned, because the player's own row is often far below.
        _MyRow(state: s, listedAt: myIndex < 0 ? null : myIndex + 1),
        const SizedBox(height: Insets.md),
      ],
    );
  }

  Widget _more(LeaderboardState s) {
    if (!s.canLoadMore) return const SizedBox(height: Insets.lg);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.md),
      child: SecondaryButton(
        key: const ValueKey('load-more'),
        label: s.loadingMore
            ? 'Loading…'
            : s.moreFailed
            ? 'Couldn\'t load. Try again'
            : 'Show more',
        onPressed: s.loadingMore ? null : _controller.loadMore,
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.rank, required this.entry, required this.isMe});

  final int rank;
  final LeaderboardEntry entry;
  final bool isMe;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final time = formatDuration(entry.totalTimeMs);
    return Semantics(
      label: 'Rank $rank, ${entry.displayName}${isMe ? ', you' : ''}, ${entry.score} points, $time',
      excludeSemantics: true,
      child: Container(
        decoration: BoxDecoration(
          color: isMe ? c.primary.withValues(alpha: 0.14) : null,
          borderRadius: BorderRadius.circular(Radii.chip),
        ),
        padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: Insets.sm),
        child: Row(
          children: [
            SizedBox(
              width: 44,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text('$rank', style: text.titleMedium),
              ),
            ),
            Text(avatarEmoji[entry.avatarId] ?? '🙂', style: const TextStyle(fontSize: 24)),
            const SizedBox(width: Insets.md),
            Expanded(
              child: Text(
                isMe ? '${entry.displayName} (you)' : entry.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodyLarge,
              ),
            ),
            const SizedBox(width: Insets.sm),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('${entry.score}', style: text.titleMedium),
                Text(time, style: text.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MyRow extends StatelessWidget {
  const _MyRow({required this.state, required this.listedAt});

  final LeaderboardState state;
  final int? listedAt;

  @override
  Widget build(BuildContext context) {
    final me = state.me;
    final text = Theme.of(context).textTheme;
    // The list is the newer of the two answers if the player is on it.
    final rank = listedAt ?? me.rank;
    return Card(
      key: const ValueKey('my-rank'),
      child: ListTile(
        leading: const Icon(Icons.person_rounded),
        title: Text(rank == null ? 'You are not ranked yet' : 'Your rank: #$rank'),
        subtitle: Text(
          rank == null
              ? 'Finish today\'s Daily 5 online. Offline results are not ranked.'
              : '${me.score ?? state.entries[rank - 1].score} points',
          style: text.bodySmall,
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({
    required this.icon,
    required this.title,
    required this.message,
    required this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(vertical: Insets.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(icon, size: 64, color: context.colors.accent),
            const SizedBox(height: Insets.lg),
            Text(title, style: text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: Insets.sm),
            Text(message, style: text.bodyMedium, textAlign: TextAlign.center),
            const SizedBox(height: Insets.xl),
            action,
          ],
        ),
      ),
    );
  }
}
