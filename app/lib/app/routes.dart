/// Route paths (ARCHITECTURE §4: typed route constants).
abstract final class Routes {
  static const home = '/';
  static const onboarding = '/onboarding';
  static const daily = '/daily';
  static const settings = '/settings';
  static const resultsPattern = '/results/:dateKey';
  static String results(String dateKey) => '/results/$dateKey';
}
