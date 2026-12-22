import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:google_sign_in/google_sign_in.dart';

import 'backend.dart';
import 'backend_config.dart';

/// [Backend] on Firebase Auth, Cloud Functions and Firestore.
///
/// Firebase starts on first use, so a player who never goes online never
/// contacts Google. Firestore's disk cache is off: rankings are only shown
/// when they are fresh, and everything else lives in the app's own database.
class FirebaseBackend implements Backend {
  FirebaseBackend(this._config);

  final BackendConfig _config;
  static const _timeout = Duration(seconds: 15);

  Future<void>? _ready;
  Future<void>? _googleReady;
  AuthCredential? _refusedCredential;

  @override
  bool get isConfigured => true;

  Future<void> _init() => _ready ??= _start().catchError((Object e) {
    _ready = null; // A later call may try again.
    throw e;
  });

  Future<void> _start() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: FirebaseOptions(
          apiKey: _config.apiKey,
          appId: _config.appId,
          messagingSenderId: _config.senderId,
          projectId: _config.projectId,
        ),
      );
    }
    final host = _config.emulatorHost;
    // Emulators are a debug tool: a release build can never point at one.
    if (kDebugMode && host.isNotEmpty) {
      await FirebaseAuth.instance.useAuthEmulator(host, 9099);
      FirebaseFunctions.instance.useFunctionsEmulator(host, 5001);
      FirebaseFirestore.instance.useFirestoreEmulator(host, 8080);
    } else {
      // Proves to the server that calls come from the real app. The debug
      // provider's token has to be registered in the Firebase console first.
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
    }
    FirebaseFirestore.instance.settings = FirebaseFirestore.instance.settings.copyWith(
      persistenceEnabled: false,
    );
  }

  static BackendUser? _user(User? u) =>
      u == null ? null : BackendUser(uid: u.uid, isGuest: u.isAnonymous);

  @override
  Future<BackendUser?> currentUser() => _guard(() async {
    await _init();
    // The first event carries the user restored from disk.
    return _user(await FirebaseAuth.instance.authStateChanges().first);
  });

  @override
  Future<BackendUser> ensureSignedIn() => _guard(() async {
    final existing = await currentUser();
    if (existing != null) return existing;
    return _user((await FirebaseAuth.instance.signInAnonymously().timeout(_timeout)).user)!;
  });

  @override
  Future<BackendUser> signInWithGoogle() => _guard(() async {
    final current = await currentUser();
    final credential = await _askGoogle();
    final auth = FirebaseAuth.instance;
    if (current == null) {
      return _user((await auth.signInWithCredential(credential).timeout(_timeout)).user)!;
    }
    try {
      final linked = await auth.currentUser!.linkWithCredential(credential).timeout(_timeout);
      // The functions read the Google identity from the ID token.
      await linked.user!.getIdToken(true).timeout(_timeout);
      return _user(auth.currentUser)!;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'credential-already-in-use' || e.code == 'email-already-in-use') {
        _refusedCredential = e.credential ?? credential;
        throw const BackendException(BackendException.googleInUse);
      }
      rethrow;
    }
  });

  @override
  Future<BackendUser> switchToGoogle() => _guard(() async {
    await _init();
    final credential = _refusedCredential ?? await _askGoogle();
    _refusedCredential = null;
    final result = await FirebaseAuth.instance.signInWithCredential(credential).timeout(_timeout);
    return _user(result.user)!;
  });

  Future<AuthCredential> _askGoogle() async {
    final google = GoogleSignIn.instance;
    // On Android the web client id is the audience of the ID token.
    await (_googleReady ??= google.initialize(serverClientId: _config.googleServerClientId));
    try {
      final account = await google.authenticate();
      return GoogleAuthProvider.credential(idToken: account.authentication.idToken);
    } on GoogleSignInException catch (e) {
      debugPrint('Google sign-in failed: ${e.code.name}');
      throw switch (e.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => const BackendException(BackendException.cancelled),
        _ => const BackendException('google-failed'),
      };
    }
  }

  @override
  Future<void> signOut() => _guard(() async {
    await _init();
    await FirebaseAuth.instance.signOut();
    // Lets the player pick another Google account next time.
    if (_googleReady != null) await GoogleSignIn.instance.signOut();
  });

  @override
  Future<Map<String, Object?>> call(String name, [Map<String, Object?> data = const {}]) =>
      _guard(() async {
        await _init();
        final result = await FirebaseFunctions.instance
            .httpsCallable(name, options: HttpsCallableOptions(timeout: _timeout))
            .call<Object?>(data);
        return _plain(result.data)! as Map<String, Object?>;
      });

  @override
  Future<LeaderboardPage> leaderboard(String board, {required int limit, Object? after}) =>
      _guard(() async {
        await _init();
        var query = FirebaseFirestore.instance
            .collection('leaderboards')
            .doc(board)
            .collection('entries')
            .orderBy('score', descending: true)
            .orderBy('totalTimeMs')
            .orderBy('submittedAt')
            .limit(limit);
        if (after != null) query = query.startAfterDocument(after as DocumentSnapshot);
        final docs = (await query.get(const GetOptions(source: Source.server)).timeout(_timeout))
            .docs;
        return LeaderboardPage(
          entries: [
            for (final d in docs)
              LeaderboardEntry(
                uid: d.id,
                displayName: d['displayName'] as String,
                avatarId: d['avatarId'] as String,
                score: (d['score'] as num).toInt(),
                totalTimeMs: (d['totalTimeMs'] as num).toInt(),
              ),
          ],
          next: docs.length < limit ? null : docs.last,
        );
      });

  /// Turns every SDK error into a [BackendException].
  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on BackendException {
      rethrow;
    } on TimeoutException {
      throw const BackendException(BackendException.offline);
    } on FirebaseFunctionsException catch (e) {
      final details = e.details;
      if (details is Map && details['reason'] is String) {
        throw BackendException(details['reason'] as String);
      }
      debugPrint('Function failed: ${e.code}');
      throw BackendException(reasonForCode(e.code));
    } on FirebaseException catch (e) {
      debugPrint('Firebase failed: ${e.plugin}/${e.code}');
      throw BackendException(reasonForCode(e.code));
    } on PlatformException catch (e) {
      debugPrint('Plugin failed: ${e.code}');
      throw BackendException(reasonForCode(e.code));
    }
  }
}

/// SDK error codes (Auth, Functions, Firestore) without a reason of ours.
@visibleForTesting
String reasonForCode(String code) => switch (code) {
  'unavailable' ||
  'deadline-exceeded' ||
  'network-request-failed' ||
  // The Functions SDK reports a dropped connection as "internal".
  'internal' => BackendException.offline,
  // Functions with App Check enforced answer "unauthenticated" without a reason.
  'unauthenticated' || 'app-check' || 'permission-denied' => 'app-check',
  'user-disabled' => 'banned',
  'user-not-found' || 'user-token-expired' => 'account-deleted',
  'too-many-requests' || 'resource-exhausted' => 'rate-limited',
  _ => 'server-error',
};

/// Platform channels deliver `Map<Object?, Object?>`; the app wants JSON maps.
Object? _plain(Object? v) => switch (v) {
  final Map<Object?, Object?> m => {for (final e in m.entries) e.key! as String: _plain(e.value)},
  final List<Object?> l => [for (final x in l) _plain(x)],
  _ => v,
};
