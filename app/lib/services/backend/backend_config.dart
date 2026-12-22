/// Which Firebase project this build talks to. The values come from
/// `--dart-define-from-file=config/<env>.json` (never committed; see
/// config/example.json). They identify the project and are not secrets:
/// access is controlled by the security rules, App Check and the functions.
///
/// The Android build refuses settings of the wrong environment
/// (android/app/build.gradle.kts).
///
/// A build without them has no backend at all and works fully offline.
class BackendConfig {
  const BackendConfig({
    required this.projectId,
    required this.apiKey,
    required this.appId,
    required this.senderId,
    required this.googleServerClientId,
    this.emulatorHost = '',
  });

  static const fromEnvironment = BackendConfig(
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    senderId: String.fromEnvironment('FIREBASE_SENDER_ID'),
    googleServerClientId: String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID'),
    emulatorHost: String.fromEnvironment('FIREBASE_EMULATOR_HOST'),
  );

  final String projectId;
  final String apiKey;
  final String appId;
  final String senderId;
  final String googleServerClientId;

  /// Development only: the computer running the Firebase emulators.
  final String emulatorHost;

  bool get isComplete =>
      projectId.isNotEmpty &&
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      senderId.isNotEmpty &&
      googleServerClientId.isNotEmpty;
}
