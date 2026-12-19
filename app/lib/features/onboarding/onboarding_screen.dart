import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';

class _Page {
  const _Page(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

// The third card in UI_UX_SPEC is "Challenge friends"; friend challenges
// arrive in Phase 2, so Phase 1 introduces offline play instead and does not
// promise a feature that is not there yet.
const _pages = [
  _Page(
    Icons.today_rounded,
    'One Daily 5',
    'Five quick puzzles a day: memory, numbers, spot the odd one, logic and reaction. '
        'Everyone gets the same five.',
  ),
  _Page(
    Icons.emoji_events_rounded,
    'Score & streaks',
    'Up to 200 points per puzzle for being right and fast. Play every day to grow your streak.',
  ),
  _Page(
    Icons.wifi_off_rounded,
    'Play anywhere',
    'Brain Battle works fully offline. Leave mid-game and pick up where you stopped.',
  ),
];

/// Three swipe cards with Skip on every card (UI_UX_SPEC §4).
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    await ref.read(settingsProvider.notifier).update((s) => s.copyWith(onboardingSeen: true));
    if (mounted) context.go(Routes.home);
  }

  void _next() {
    if (_page == _pages.length - 1) {
      _finish();
    } else {
      _controller.nextPage(
        duration: MediaQuery.of(context).disableAnimations
            ? const Duration(milliseconds: 1)
            : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: ContentFrame(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                key: const ValueKey('skip'),
                onPressed: _finish,
                child: const Text('Skip'),
              ),
            ),
            Expanded(
              child: PageView(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  for (final p in _pages)
                    SingleChildScrollView(
                      child: Column(
                        children: [
                          const SizedBox(height: Insets.xxl),
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              color: c.primary.withValues(alpha: 0.16),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(p.icon, size: 72, color: c.primary),
                          ),
                          const SizedBox(height: Insets.xxl),
                          Text(p.title, style: text.headlineMedium, textAlign: TextAlign.center),
                          const SizedBox(height: Insets.lg),
                          Text(p.body, style: text.bodyLarge, textAlign: TextAlign.center),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            Semantics(
              label: 'Page ${_page + 1} of ${_pages.length}',
              excludeSemantics: true,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _pages.length; i++)
                    Container(
                      margin: const EdgeInsets.all(4),
                      width: i == _page ? 22 : 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: i == _page ? c.primary : c.surfaceHigh,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Insets.xl),
            PrimaryButton(
              key: const ValueKey('onboarding-next'),
              label: _page == _pages.length - 1 ? 'Get started' : 'Next',
              onPressed: _next,
            ),
            const SizedBox(height: Insets.lg),
          ],
        ),
      ),
    );
  }
}
