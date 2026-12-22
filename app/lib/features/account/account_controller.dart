import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../services/backend/backend.dart';
import '../../services/backend/backend_config.dart';
import '../../services/backend/firebase_backend.dart';

/// The server connection of this build; tests override it with a fake.
final backendProvider = Provider<Backend>(
  (ref) => BackendConfig.fromEnvironment.isComplete
      ? FirebaseBackend(BackendConfig.fromEnvironment)
      : const DisabledBackend(),
);

/// Avatars the server accepts (firebase/functions/src/domain/names.ts).
const avatarEmoji = {
  'owl': '🦉',
  'fox': '🦊',
  'panda': '🐼',
  'tiger': '🐯',
  'koala': '🐨',
  'frog': '🐸',
  'lion': '🦁',
  'octopus': '🐙',
};

class AccountState {
  const AccountState({this.user, this.displayName, this.avatarId});

  /// Null: never went online, or signed out.
  final BackendUser? user;

  /// Last known public profile.
  final String? displayName;
  final String? avatarId;

  bool get isGoogle => user != null && !user!.isGuest;
}

/// Sign-in state and public profile (PRD F10). Nothing here is needed to
/// play offline, and no change of account ever deletes progress from the
/// phone.
class AccountController extends AsyncNotifier<AccountState> {
  static const _kUsed = 'account.used';
  static const _kName = 'account.name';
  static const _kAvatar = 'account.avatar';

  /// The account whose days this phone holds; see SyncController.
  static const syncedUidKey = 'sync.uid';

  Backend get _backend => ref.read(backendProvider);

  @override
  Future<AccountState> build() async {
    // Firebase is not even started for players who never went online.
    final prefs = ref.read(sharedPreferencesProvider);
    if (!_backend.isConfigured || !(prefs.getBool(_kUsed) ?? false)) return const AccountState();
    return _stateFor(await _backend.currentUser());
  }

  AccountState _stateFor(BackendUser? user) {
    if (user == null) return const AccountState();
    final prefs = ref.read(sharedPreferencesProvider);
    return AccountState(
      user: user,
      displayName: prefs.getString(_kName),
      avatarId: prefs.getString(_kAvatar),
    );
  }

  Future<void> _signedIn(BackendUser user) async {
    await ref.read(sharedPreferencesProvider).setBool(_kUsed, true);
    if (ref.mounted) state = AsyncData(_stateFor(user));
  }

  Future<void> _signedOut() async {
    final prefs = ref.read(sharedPreferencesProvider);
    await Future.wait([prefs.remove(_kUsed), prefs.remove(_kName), prefs.remove(_kAvatar)]);
    if (ref.mounted) state = const AsyncData(AccountState());
  }

  /// The signed-in player, or a new guest.
  Future<BackendUser> connect() async {
    final current = state.value?.user;
    if (current != null) return current;
    final user = await _backend.ensureSignedIn();
    await _signedIn(user);
    return user;
  }

  /// Calls a function as the signed-in player. If the account was deleted
  /// (on another phone), this phone signs out so the next try starts fresh.
  Future<Map<String, Object?>> call(String name, [Map<String, Object?> data = const {}]) async {
    await connect();
    try {
      return await _backend.call(name, data);
    } on BackendException catch (e) {
      if (e.reason == 'account-deleted' || e.reason == 'signed-out') {
        if (e.reason == 'account-deleted') {
          // Deleted on another phone: the days restored here are the only
          // copy now, so the next account must not discard them.
          await ref.read(sharedPreferencesProvider).remove(syncedUidKey);
        }
        await _backend.signOut();
        await _signedOut();
      }
      rethrow;
    }
  }

  /// Reads the public name and avatar, or changes them first.
  Future<void> updateProfile({String? displayName, String? avatarId}) async {
    final profile = await call('updateProfile', {
      'displayName': ?displayName,
      'avatarId': ?avatarId,
    });
    final prefs = ref.read(sharedPreferencesProvider);
    await prefs.setString(_kName, profile['displayName']! as String);
    await prefs.setString(_kAvatar, profile['avatarId']! as String);
    if (ref.mounted) state = AsyncData(_stateFor(state.value?.user));
  }

  /// Links Google to the guest account (same player, nothing changes) or
  /// signs in with it. See [Backend.signInWithGoogle] for `googleInUse`.
  Future<void> signInWithGoogle() async => _signedIn(await _backend.signInWithGoogle());

  /// The Google account belongs to an existing player: signs in as that
  /// player. The guest account on the server is deleted first, so one person
  /// does not stay on the leaderboard twice. Progress on this phone stays.
  Future<void> switchToGoogle() async {
    if (state.value?.user?.isGuest ?? false) {
      try {
        await _backend.call('deleteAccount', {'confirm': true});
      } on BackendException catch (e) {
        if (e.reason != 'account-deleted') rethrow;
      }
      await _signedOut();
    }
    try {
      await _signedIn(await _backend.switchToGoogle());
    } on BackendException {
      await _backend.signOut(); // The deleted guest must not linger.
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _backend.signOut();
    await _signedOut();
  }

  /// Deletes the account and everything the server stores about it.
  Future<void> deleteAccount() async {
    await call('deleteAccount', {'confirm': true});
    await _backend.signOut();
    await _signedOut();
  }
}

final accountProvider = AsyncNotifierProvider<AccountController, AccountState>(
  AccountController.new,
  retry: (_, _) => null,
);
