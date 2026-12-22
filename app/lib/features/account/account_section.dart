import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../services/backend/backend.dart';
import 'account_controller.dart';
import 'sync_controller.dart';

/// Settings → Account: guest or Google, public profile, sync and deletion.
class AccountSection extends ConsumerStatefulWidget {
  const AccountSection({super.key});

  @override
  ConsumerState<AccountSection> createState() => _AccountSectionState();
}

class _AccountSectionState extends ConsumerState<AccountSection> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadProfile());
  }

  /// A guest created on this phone has a random name only the server knows.
  Future<void> _loadProfile() async {
    try {
      final a = await ref.read(accountProvider.future);
      if (mounted && a.user != null && a.displayName == null) await _account.updateProfile();
    } on BackendException {
      // Offline: a placeholder is shown.
    }
  }

  AccountController get _account => ref.read(accountProvider.notifier);

  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Runs one action at a time and shows its error, if any.
  Future<void> _do(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on BackendException catch (e) {
      if (mounted && e.reason != BackendException.cancelled) {
        _toast(
          e.reason == 'google-failed'
              ? 'Google sign-in did not work. Check that Google Play services is up to date.'
              : e.message,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<bool> _confirm(String title, String message, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
            TextButton(
              key: const ValueKey('confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _google() => _do(() async {
    try {
      await _account.signInWithGoogle();
    } on BackendException catch (e) {
      if (e.reason != BackendException.googleInUse) rethrow;
      if (!mounted) return;
      final guest = ref.read(accountProvider).value?.user != null;
      final yes = await _confirm(
        'Use your existing account?',
        'This Google account already has a Brain Battle account. Your progress on this phone is '
            'kept and added to it.'
            '${guest ? ' Your guest name and its leaderboard places are deleted.' : ''}',
        'Use it',
      );
      if (!yes) return;
      await _account.switchToGoogle();
    }
    final synced = await ref.read(syncProvider.notifier).sync();
    try {
      await _account.updateProfile();
    } on BackendException {
      // The name is shown once the server answers.
    }
    if (mounted) {
      _toast(
        synced ? 'Signed in. Your progress is saved.' : 'Signed in. Your progress will sync later.',
      );
    }
  });

  Future<void> _signOut() => _do(() async {
    if (!await _confirm(
      'Sign out?',
      'Your progress stays on this phone and in your account.',
      'Sign out',
    )) {
      return;
    }
    // Send what is still missing first, if possible.
    await ref.read(syncProvider.notifier).sync();
    await _account.signOut();
  });

  Future<void> _delete() => _do(() async {
    if (!await _confirm(
      'Delete your account?',
      'Your name, online results, leaderboard places, verified challenges and synced progress are '
          'deleted from the server for good. Progress on this phone stays.',
      'Delete account',
    )) {
      return;
    }
    await _account.deleteAccount();
    await ref.read(syncProvider.notifier).forgetAccount();
    if (mounted) _toast('Your account was deleted.');
  });

  Future<void> _edit(AccountState a) async {
    final result = await showDialog<({String name, String avatar})>(
      context: context,
      builder: (_) => _ProfileDialog(name: a.displayName ?? '', avatar: a.avatarId ?? 'owl'),
    );
    if (result == null || !mounted) return;
    await _do(() async {
      await _account.updateProfile(
        displayName: result.name == a.displayName ? null : result.name,
        avatarId: result.avatar == a.avatarId ? null : result.avatar,
      );
      if (mounted) _toast('Profile saved.');
    });
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(accountProvider);
    final sync = ref.watch(syncProvider);
    final text = Theme.of(context).textTheme;
    final a = async.value ?? const AccountState();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Account', style: text.titleMedium),
        const SizedBox(height: Insets.sm),
        Card(
          child: async.isLoading && !async.hasValue
              ? const Padding(
                  padding: EdgeInsets.all(Insets.lg),
                  child: Center(child: CircularProgressIndicator(semanticsLabel: 'Loading')),
                )
              : Column(
                  children: [
                    if (_busy) const LinearProgressIndicator(semanticsLabel: 'Working'),
                    if (a.user != null)
                      ListTile(
                        key: const ValueKey('edit-profile'),
                        leading: Text(
                          avatarEmoji[a.avatarId] ?? '🙂',
                          style: const TextStyle(fontSize: 28),
                        ),
                        title: Text(a.displayName ?? 'Your player name'),
                        subtitle: Text(
                          a.isGoogle ? 'Signed in with Google' : 'Guest · only on this phone',
                        ),
                        trailing: const Icon(Icons.edit_rounded),
                        onTap: _busy ? null : () => _edit(a),
                      ),
                    if (!a.isGoogle)
                      ListTile(
                        key: const ValueKey('google-sign-in'),
                        leading: const Icon(Icons.cloud_upload_rounded),
                        title: const Text('Save your progress'),
                        subtitle: const Text(
                          'Sign in with Google to keep your streak and results on a new phone. '
                          'Optional: you can always play without it.',
                        ),
                        onTap: _busy ? null : _google,
                      )
                    else ...[
                      ListTile(
                        key: const ValueKey('sync-now'),
                        leading: const Icon(Icons.sync_rounded),
                        title: const Text('Sync now'),
                        subtitle: Text(_syncText(context, sync)),
                        onTap: _busy || sync.running
                            ? null
                            : () => _do(() async {
                                await ref.read(syncProvider.notifier).sync();
                              }),
                      ),
                      ListTile(
                        key: const ValueKey('sign-out'),
                        leading: const Icon(Icons.logout_rounded),
                        title: const Text('Sign out'),
                        onTap: _busy ? null : _signOut,
                      ),
                    ],
                    if (a.user != null)
                      ListTile(
                        key: const ValueKey('delete-account'),
                        leading: const Icon(Icons.delete_outline_rounded),
                        title: const Text('Delete account'),
                        onTap: _busy ? null : _delete,
                      ),
                  ],
                ),
        ),
      ],
    );
  }

  static String _syncText(BuildContext context, SyncState s) {
    if (s.running) return 'Syncing…';
    if (s.error != null) return 'Not synced: ${s.error!.message}';
    final at = s.lastSyncedAt?.toLocal();
    if (at == null) return 'Not synced yet';
    final l = MaterialLocalizations.of(context);
    return 'Last synced ${l.formatShortDate(at)}, '
        '${l.formatTimeOfDay(TimeOfDay.fromDateTime(at))}';
  }
}

class _ProfileDialog extends StatefulWidget {
  const _ProfileDialog({required this.name, required this.avatar});

  final String name;
  final String avatar;

  @override
  State<_ProfileDialog> createState() => _ProfileDialogState();
}

class _ProfileDialogState extends State<_ProfileDialog> {
  late final _name = TextEditingController(text: widget.name);
  late String _avatar = widget.avatar;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Your public profile'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TextField(
          key: const ValueKey('name-field'),
          controller: _name,
          maxLength: 20,
          inputFormatters: [FilteringTextInputFormatter.singleLineFormatter],
          decoration: const InputDecoration(
            labelText: 'Player name',
            helperText: 'Everyone can see it. Don\'t use your real name.',
            helperMaxLines: 2,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: Insets.md),
        Wrap(
          spacing: Insets.sm,
          runSpacing: Insets.sm,
          children: [
            for (final e in avatarEmoji.entries)
              ChoiceChip(
                key: ValueKey('avatar-${e.key}'),
                label: Text(e.value, semanticsLabel: e.key, style: const TextStyle(fontSize: 24)),
                showCheckmark: false,
                selected: _avatar == e.key,
                onSelected: (_) => setState(() => _avatar = e.key),
              ),
          ],
        ),
      ],
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
      TextButton(
        key: const ValueKey('save-profile'),
        onPressed: () => Navigator.pop(context, (name: _name.text.trim(), avatar: _avatar)),
        child: const Text('Save'),
      ),
    ],
  );
}
