/// The app's view of the server. Screens and controllers only know this
/// interface; `firebase_backend.dart` implements it and tests use a fake.
library;

/// Who is signed in. No email or real name ever reaches the app's code.
class BackendUser {
  const BackendUser({required this.uid, required this.isGuest});

  final String uid;

  /// Signed in anonymously; false once a Google account is linked.
  final bool isGuest;
}

/// A failed request. [reason] is one of the constants here or the
/// `details.reason` a Cloud Function sent (firebase/functions/src).
class BackendException implements Exception {
  const BackendException(this.reason);

  /// No connection, or the server did not answer in time.
  static const offline = 'offline';

  /// The player closed the Google sheet.
  static const cancelled = 'cancelled';

  /// That Google account already has a Brain Battle account.
  static const googleInUse = 'google-in-use';

  /// Today's Daily 5 was already started without a connection.
  static const startedOffline = 'started-offline';

  /// This build has no Firebase project.
  static const notConfigured = 'not-configured';

  final String reason;

  bool get isOffline => reason == offline;

  /// Trying the same request again later can succeed.
  bool get isTemporary =>
      const {offline, 'rate-limited', 'server-error', 'try-again', 'app-check'}.contains(reason);

  /// What the player reads.
  String get message => switch (reason) {
    offline => 'No connection to the server. Check your internet and try again.',
    'rate-limited' => 'Too many tries. Wait a little and try again.',
    'app-check' =>
      'The server could not confirm this copy of the app. Install Brain Battle from Google Play '
          'and try again.',
    'wrong-day' =>
      'Your phone\'s date is different from the server\'s. Check the date and time settings.',
    'no-challenge' => 'Today\'s online puzzles are not ready. You can play offline.',
    'attempt-closed' => 'This set closed before it was finished.',
    'banned' => 'This account can\'t play online.',
    'account-deleting' || 'account-deleted' => 'This account was deleted.',
    'challenge-not-found' => 'No verified challenge has that code. Check for a typo.',
    'challenge-expired' => 'This challenge has expired.',
    'own-challenge' => 'That is your own challenge.',
    'play-daily' => 'Play today\'s Daily 5 online to answer this challenge.',
    'already-played' => 'You have already seen the puzzles of that day.',
    'no-verified-result' => 'Only a verified result can be shared as a verified challenge.',
    'result-too-old' => 'This result is too old to share as a challenge.',
    'name-length' => 'Use 3 to 20 characters.',
    'name-characters' => 'Use only letters, numbers, spaces, - and _.',
    'name-blocked' => 'Please choose another name.',
    startedOffline => 'You already started today\'s Daily 5 offline. There is one Daily 5 per day.',
    googleInUse => 'That Google account already has a Brain Battle account.',
    notConfigured => 'Online play is not available in this version.',
    _ => 'Something went wrong on the server. Please try again.',
  };

  @override
  String toString() => 'BackendException($reason)';
}

/// One row of a leaderboard: public fields only.
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.uid,
    required this.displayName,
    required this.avatarId,
    required this.score,
    required this.totalTimeMs,
  });

  final String uid;
  final String displayName;
  final String avatarId;
  final int score;
  final int totalTimeMs;
}

class LeaderboardPage {
  const LeaderboardPage({required this.entries, this.next});

  final List<LeaderboardEntry> entries;

  /// Opaque position of the next page; null on the last one.
  final Object? next;
}

abstract interface class Backend {
  /// False in builds without a Firebase project: hide everything online.
  bool get isConfigured;

  /// The signed-in user restored from this phone (no network needed), or null.
  Future<BackendUser?> currentUser();

  /// The current user, or a new guest account.
  Future<BackendUser> ensureSignedIn();

  /// Asks for a Google account and links it to the guest (same uid, so
  /// nothing is lost) or signs in with it. Throws [BackendException.googleInUse]
  /// if that Google account already belongs to another player; then
  /// [switchToGoogle] can sign in to it without asking again.
  Future<BackendUser> signInWithGoogle();

  /// Signs in with the Google account that [signInWithGoogle] just refused.
  Future<BackendUser> switchToGoogle();

  Future<void> signOut();

  /// Calls a Cloud Function.
  Future<Map<String, Object?>> call(String name, [Map<String, Object?> data = const {}]);

  /// One page of [board], best first.
  Future<LeaderboardPage> leaderboard(String board, {required int limit, Object? after});
}

/// Used when the build has no Firebase project.
class DisabledBackend implements Backend {
  const DisabledBackend();

  static const _error = BackendException(BackendException.notConfigured);

  @override
  bool get isConfigured => false;
  @override
  Future<BackendUser?> currentUser() async => null;
  @override
  Future<BackendUser> ensureSignedIn() async => throw _error;
  @override
  Future<BackendUser> signInWithGoogle() async => throw _error;
  @override
  Future<BackendUser> switchToGoogle() async => throw _error;
  @override
  Future<void> signOut() async {}
  @override
  Future<Map<String, Object?>> call(String name, [Map<String, Object?> data = const {}]) async =>
      throw _error;
  @override
  Future<LeaderboardPage> leaderboard(String board, {required int limit, Object? after}) async =>
      throw _error;
}
