import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:mizanaa/config/firebase_bootstrap.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/screens/home.dart';
import 'package:mizanaa/main.dart';
import 'package:mizanaa/services/auth/auth_service.dart';
import 'package:mizanaa/services/auth/local_data_reset.dart';
import 'package:mizanaa/data/sync/sync_service.dart';
import 'package:mizanaa/screens/auth/firebase_setup_required.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/screens/auth/sign_in.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<User?>? _authSubscription;
  User? _user;
  String? _activeUid;
  String? _authError;
  bool _loading = true;
  int _generation = 0;
  bool _holdSignIn = false;
  Timer? _holdTimer;

  @override
  void initState() {
    super.initState();
    if (!FirebaseBootstrap.isAvailable) {
      _loading = false;
      return;
    }

    _authSubscription = AuthService.instance.authStateChanges.listen(
      (user) => unawaited(_handleUser(user)),
      onError: (Object error) {
        debugPrint('Auth state error: $error');
        if (!mounted) {
          return;
        }
        setState(() {
          _authError = 'Authentication is unavailable. Please try again.';
          _loading = false;
        });
      },
    );
  }

  void _beginHold() {
    if (!mounted) {
      return;
    }
    setState(() {
      _holdSignIn = true;
    });
    _holdTimer?.cancel();
    _holdTimer = Timer(const Duration(seconds: 120), _endHold);
  }

  void _restartHoldTimer(Duration duration) {
    if (!mounted || !_holdSignIn) {
      return;
    }
    _holdTimer?.cancel();
    _holdTimer = Timer(duration, _endHold);
  }

  void _endHold() {
    _holdTimer?.cancel();
    _holdTimer = null;
    if (!mounted) {
      return;
    }
    if (_holdSignIn) {
      setState(() {
        _holdSignIn = false;
      });
    }
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }

  void _popToRoot() {
    rootNavigatorKey.currentState?.popUntil((route) => route.isFirst);
  }

  Future<void> _handleUser(User? user) async {
    final generation = ++_generation;
    if (user != null && _holdSignIn) {
      _restartHoldTimer(const Duration(seconds: 4));
    }

    if (user == null) {
      final previousUid = _activeUid;
      _activeUid = null;
      _popToRoot();
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted || generation != _generation) {
        return;
      }
      if (previousUid != null && mounted) {
        setState(() => _loading = true);
      }
      try {
        await SyncService.instance.stop();
        if (previousUid != null) {
          await LocalDataReset.clearForSignOut(previousUid);
          await sharedPrefs.clearLastAuthUid();
        }
      } catch (error) {
        debugPrint('Sign-out cleanup failed: $error');
      }
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _user = null;
        _loading = false;
      });
      return;
    }

    if (_activeUid == user.uid) {
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _user = user;
        _loading = false;
      });
      return;
    }

    final previousUid = _activeUid ?? sharedPrefs.lastAuthUid;
    var cleanupFailed = false;
    if (previousUid != null && previousUid != user.uid) {
      _popToRoot();
      await WidgetsBinding.instance.endOfFrame;
      await Future<void>.delayed(const Duration(milliseconds: 400));
      if (!mounted || generation != _generation) {
        return;
      }
      try {
        await SyncService.instance.stop();
        await LocalDataReset.clearForSignOut(previousUid);
      } catch (error) {
        cleanupFailed = true;
        debugPrint('Account switch cleanup failed: $error');
      }
    }
    if (!mounted || generation != _generation) {
      return;
    }
    if (cleanupFailed) {
      _activeUid = null;
      try {
        await AuthService.instance.signOut();
      } catch (error) {
        debugPrint('Sign-out after cleanup failure failed: $error');
      }
      if (!mounted || generation != _generation) {
        return;
      }
      setState(() {
        _user = null;
        _authError =
            'Could not safely switch accounts. Please restart the app.';
        _loading = false;
      });
      return;
    }

    await sharedPrefs.setLastAuthUid(user.uid);
    _activeUid = user.uid;
    setState(() {
      _user = user;
      _authError = null;
      _loading = true;
    });

    try {
      await SyncService.instance
          .start(user.uid)
          .timeout(const Duration(seconds: 12));
    } on TimeoutException {
      debugPrint('Initial sync timed out; continuing in background.');
    } catch (error) {
      debugPrint('Initial sync failed: $error');
    }

    if (!mounted || generation != _generation) {
      return;
    }
    setState(() {
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!FirebaseBootstrap.isAvailable) {
      return const FirebaseSetupRequired();
    }
    if (_holdSignIn) {
      return SignIn(
        key: const ValueKey('signin'),
        error: _authError,
        onAttempt: _beginHold,
        onAttemptFinished: _endHold,
        onAnimationCompleted: _endHold,
      );
    }
    if (_loading) {
      return const _AuthLoadingScreen();
    }
    if (_user == null) {
      return SignIn(
        key: const ValueKey('signin'),
        error: _authError,
        onAttempt: _beginHold,
        onAttemptFinished: _endHold,
        onAnimationCompleted: _endHold,
      );
    }
    return Home(key: ValueKey(_user!.uid));
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(getTranslated(context, 'Connecting to Mizanaa...') ?? 'Connecting to Mizanaa...'),
          ],
        ),
      ),
    );
  }
}
