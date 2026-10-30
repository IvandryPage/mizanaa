import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import 'package:mizanaa/services/auth/account_deletion_service.dart';
import 'package:mizanaa/services/auth/auth_service.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/main.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/data/sync/sync_service.dart';

class UserAccount extends StatefulWidget {
  const UserAccount({super.key});

  @override
  State<UserAccount> createState() => _UserAccountState();
}

class _UserAccountState extends State<UserAccount> {
  bool _busy = false;

  User? get _user => AuthService.instance.currentUser;

  Future<void> _syncNow() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      await SyncService.instance.syncNow();
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _resetPassword() async {
    final email = _user?.email;
    if (email == null) {
      _showMessage(
        getTranslated(
              context,
              'This account does not have an email address.',
            ) ??
            'This account does not have an email address.',
      );
      return;
    }

    setState(() => _busy = true);
    try {
      await AuthService.instance.sendPasswordResetEmail(email);
      _showMessage(
        (getTranslated(context, 'Password reset email sent to {email}.') ??
                'Password reset email sent to {email}.')
            .replaceAll('{email}', email),
      );
    } on AuthFailure catch (failure) {
      _showMessage(getTranslated(context, failure.message) ?? failure.message);
    } catch (e) {
      _showMessage(
        getTranslated(context, 'Could not send the password reset email.') ??
            'Could not send the password reset email.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _editDisplayName() async {
    final user = _user;
    if (user == null || _busy) {
      return;
    }
    try {
      final newName = await showDialog<String>(
        context: context,
        builder: (_) => _EditNameDialog(initialName: user.displayName ?? ''),
      );
      final trimmed = newName?.trim();
      if (trimmed == null || trimmed.isEmpty || trimmed == user.displayName) {
        return;
      }
      setState(() => _busy = true);
      await AuthService.instance.updateDisplayName(trimmed);
    } on AuthFailure catch (failure) {
      _showMessage(getTranslated(context, failure.message) ?? failure.message);
    } catch (error) {
      debugPrint('Update display name failed: $error');
      _showMessage(
        getTranslated(
              context,
              'Could not update your name. Please try again.',
            ) ??
            'Could not update your name. Please try again.',
      );
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _signOut() async {
    if (_busy) {
      return;
    }
    setState(() => _busy = true);
    try {
      try {
        await SyncService.instance.syncNow().timeout(
          const Duration(seconds: 5),
        );
      } catch (error) {
        debugPrint('Sync before sign-out failed: $error');
      }
      if (!mounted) {
        return;
      }
      int pending = 0;
      try {
        pending = await SyncService.instance.refreshPending();
      } catch (error) {
        debugPrint('refreshPending before sign-out failed: $error');
        pending = SyncService.instance.snapshot.pendingChanges;
      }
      if (pending <= 0) {
        pending = SyncService.instance.snapshot.pendingChanges;
      }
      final hasPending = pending > 0;
      if (hasPending) {
        final shouldSignOut = await _confirm(
          title: 'Ada data belum tersinkron',
          message: pending > 0
              ? '$pending perubahan belum terkirim ke cloud dan bisa hilang jika kamu keluar sekarang. Tetap keluar?'
              : 'Beberapa perubahan belum terkirim ke cloud dan bisa hilang jika kamu keluar sekarang. Tetap keluar?',
          confirmLabel: 'Tetap keluar',
          destructive: true,
        );
        if (shouldSignOut != true) {
          return;
        }
        if (!mounted) {
          return;
        }
      }
      await AuthService.instance.signOut();
      rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
    } catch (error) {
      debugPrint('Sign-out failed: $error');
      if (mounted) {
        _showMessage(
          getTranslated(context, 'Sign-out failed. Please try again.') ??
              'Sign-out failed. Please try again.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _deleteAccount() async {
    final user = _user;
    if (user == null || _busy) {
      return;
    }

    final confirmed = await _confirm(
      title: 'Delete account?',
      message:
          'This permanently deletes your account and all cloud data. '
          'This action cannot be undone.',
      confirmLabel: 'Delete',
      destructive: true,
    );
    if (confirmed != true || !mounted) {
      return;
    }

    try {
      if (AuthService.instance.currentUserUsesPassword) {
        final password = await _askForPassword();
        if (password == null || !mounted) {
          return;
        }
        await AuthService.instance.reauthenticateWithPassword(password);
      } else if (AuthService.instance.currentUserUsesGoogle) {
        await AuthService.instance.reauthenticateWithGoogle();
      } else {
        throw const AuthFailure(
          'Sign in again with a supported provider before deleting.',
        );
      }
    } on AuthFailure catch (failure) {
      _showMessage(getTranslated(context, failure.message) ?? failure.message);
      return;
    } catch (error) {
      debugPrint('Re-authentication failed: $error');
      _showMessage(
        getTranslated(context, 'Re-authentication failed. Please try again.') ??
            'Re-authentication failed. Please try again.',
      );
      return;
    }

    if (!mounted) {
      return;
    }
    setState(() => _busy = true);
    final uid = user.uid;
    bool remoteDeleted = false;
    try {
      await SyncService.instance.stop();
      try {
        await AccountDeletionService.deleteRemoteData(uid);
        remoteDeleted = true;
      } catch (error) {
        debugPrint('Remote data deletion failed: $error');
        // If remote deletion fails before/at start, legacy behavior
        remoteDeleted = false;
        rethrow;
      }
      try {
        await sharedPrefs.clearSyncMetadata();
      } catch (error) {
        debugPrint('clearSyncMetadata failed: $error');
      }
      try {
        await AuthService.instance.deleteCurrentUser();
        rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
        return;
      } catch (error) {
        if (remoteDeleted) {
          debugPrint(
            'Account deletion failed after cloud data removed: $error',
          );
          if (mounted) {
            _showMessage(
              'Data cloud sudah dihapus, tetapi akun belum terhapus. Coba lagi untuk menyelesaikan.',
            );
          }
          return;
        }
      }
    } catch (error) {
      debugPrint('Account deletion failed: $error');
      if (error is FirebaseException) {
        debugPrint(
          'FirebaseException code: ${error.code}, message: ${error.message}',
        );
      }
      if (mounted) {
        if (error is FirebaseException) {
          final message = error.message?.isNotEmpty == true
              ? error.message!
              : 'Unknown error';
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Penghapusan akun gagal (${error.code}): $message',
                ),
              ),
            );
        } else {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(
                  'Penghapusan akun gagal (${error.runtimeType}): $error',
                ),
              ),
            );
        }
      }
      if (!remoteDeleted) {
        unawaited(SyncService.instance.start(uid));
      }
      // If remoteDeleted is true, do NOT restart sync
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<bool?> _confirm({
    required String title,
    required String message,
    required String confirmLabel,
    bool destructive = false,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(backgroundColor: Colors.red)
                : null,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }

  Future<String?> _askForPassword() async {
    final controller = TextEditingController();
    try {
      return await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Confirm your password'),
          content: TextField(
            controller: controller,
            obscureText: true,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Password'),
            onSubmitted: (value) => Navigator.pop(dialogContext, value),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, controller.text),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  void _showMessage(String message) {
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = _user;
    final email = user?.email;
    final emailLabel = email ?? 'No email address';
    final displayName = user?.displayName?.trim();
    final emailName = email != null && email.contains('@')
        ? email.split('@').first
        : null;
    final profileName = displayName?.isNotEmpty == true
        ? displayName!
        : emailName?.isNotEmpty == true
        ? emailName!
        : 'Mizanaa User';
    final photoUrl = user?.photoURL;
    final providerLabel = AuthService.instance.currentUserUsesPassword
        ? 'Email and password'
        : AuthService.instance.currentUserUsesGoogle
        ? 'Google'
        : 'Signed in';
    final initialSource = displayName?.isNotEmpty == true
        ? displayName!
        : emailLabel;
    final initial = initialSource.isEmpty
        ? '?'
        : initialSource.substring(0, 1).toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: Text(getTranslated(context, "My Account") ?? "My Account"),
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer
                      .withValues(alpha: 0.35),
                  borderRadius: const BorderRadius.vertical(
                    bottom: Radius.circular(28),
                  ),
                ),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 40.r,
                      backgroundColor: Colors.indigo.shade100,
                      backgroundImage: photoUrl == null
                          ? null
                          : NetworkImage(photoUrl),
                      child: photoUrl == null
                          ? Text(
                              initial,
                              style: TextStyle(
                                fontSize: AppTextSize.amount,
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo.shade800,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            profileName,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: AppTextSize.title,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: _busy ? null : _editDisplayName,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          tooltip: 'Edit name',
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      emailLabel,
                      style: TextStyle(
                        fontSize: AppTextSize.small,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Chip(
                      avatar: const Icon(
                        Icons.verified_user_outlined,
                        size: 18,
                      ),
                      label: Text(providerLabel),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 16.w),
                child: StreamBuilder<SyncSnapshot>(
                  stream: SyncService.instance.snapshots,
                  initialData: SyncService.instance.snapshot,
                  builder: (context, snapshot) {
                    final sync = snapshot.data ?? SyncService.instance.snapshot;

                    return _SyncCard(
                      snapshot: sync,
                      onSyncNow: _busy ? null : _syncNow,
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (AuthService.instance.currentUserUsesPassword)
                _AccountTile(
                  icon: Icons.lock_reset,
                  title:
                      getTranslated(context, "Change password") ??
                      "Change password",
                  subtitle: getTranslated(
                    context,
                    "Send a password reset email",
                  ),
                  onTap: _busy ? null : _resetPassword,
                ),
              _AccountTile(
                icon: Icons.logout,
                title: getTranslated(context, "Sign out") ?? "Sign out",
                onTap: _busy ? null : _signOut,
              ),
              _AccountTile(
                icon: Icons.delete_forever,
                title:
                    getTranslated(context, "Delete account") ??
                    "Delete account",
                subtitle: getTranslated(
                  context,
                  "Remove your account and cloud data",
                ),
                color: Colors.red,
                onTap: _busy ? null : _deleteAccount,
              ),
            ],
          ),
          if (_busy)
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: LinearProgressIndicator(),
            ),
        ],
      ),
    );
  }
}

class _SyncCard extends StatelessWidget {
  const _SyncCard({required this.snapshot, required this.onSyncNow});

  final SyncSnapshot snapshot;
  final VoidCallback? onSyncNow;

  @override
  Widget build(BuildContext context) {
    final statusText = snapshot.isSyncing
        ? 'Syncing...'
        : snapshot.error != null
        ? snapshot.error!
        : snapshot.lastSyncedAt == null
        ? 'Not synced yet'
        : 'Last synced ${DateFormat.yMMMd().add_jm().format(snapshot.lastSyncedAt!.toLocal())}';
    final statusColor = snapshot.error != null
        ? Colors.red
        : snapshot.isSyncing
        ? Colors.orange
        : Colors.green;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.cloud_sync, color: Colors.indigo.shade400),
              const SizedBox(width: 8),
              Text(
                'Cloud sync',
                style: TextStyle(
                  fontSize: AppTextSize.bodyLarge,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const Spacer(),
              if (snapshot.isSyncing)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              else
                Icon(Icons.circle, size: 10, color: statusColor),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            statusText,
            style: TextStyle(
              fontSize: AppTextSize.caption,
              color: snapshot.error != null ? Colors.red : Colors.black54,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            snapshot.pendingChanges == 0
                ? 'Everything is up to date.'
                : '${snapshot.pendingChanges} change(s) waiting to sync.',
            style: TextStyle(
              fontSize: AppTextSize.caption,
              color: Colors.black54,
            ),
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: onSyncNow,
              icon: const Icon(Icons.sync),
              label: const Text('Sync now'),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    Navigator.pop(context, _controller.text);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit name'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(labelText: 'Your name'),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final effectiveColor = color ?? Theme.of(context).colorScheme.primary;
    return ListTile(
      leading: Icon(icon, color: effectiveColor),
      title: Text(title, style: TextStyle(color: color)),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }
}
