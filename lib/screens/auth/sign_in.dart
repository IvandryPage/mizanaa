import 'package:flutter/material.dart';
import 'package:flutter_login/flutter_login.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:mizanaa/services/auth/auth_service.dart';
import 'package:mizanaa/localization/methods.dart';

class SignIn extends StatelessWidget {
  const SignIn({
    super.key,
    this.error,
    this.onAttempt,
    this.onAttemptFinished,
    this.onAnimationCompleted,
  });

  final String? error;
  final VoidCallback? onAttempt;
  final VoidCallback? onAttemptFinished;
  final VoidCallback? onAnimationCompleted;

  Future<String?> _authenticateUser(LoginData data) async {
    onAttempt?.call();
    try {
      await AuthService.instance.signInWithEmail(
        email: data.name,
        password: data.password,
      );
      return null;
    } on AuthFailure catch (failure) {
      onAttemptFinished?.call();
      final ctx = _lastContext;
      if (ctx == null) return failure.message;
      return getTranslated(ctx, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Email sign-in failed: $error');
      onAttemptFinished?.call();
      final ctx = _lastContext;
      if (ctx == null) return 'Sign-in failed. Please try again.';
      return getTranslated(ctx, 'Sign-in failed. Please try again.') ??
          'Sign-in failed. Please try again.';
    }
  }

  static BuildContext? _lastContext;

  Future<String?> _signUpUser(SignupData data) async {
    onAttempt?.call();
    try {
      await AuthService.instance.signUpWithEmail(
        email: data.name ?? '',
        password: data.password ?? '',
      );
      return null;
    } on AuthFailure catch (failure) {
      onAttemptFinished?.call();
      final ctx = _lastContext;
      if (ctx == null) return failure.message;
      return getTranslated(ctx, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Email sign-up failed: $error');
      onAttemptFinished?.call();
      final ctx = _lastContext;
      if (ctx == null) return 'Registration failed. Please try again.';
      return getTranslated(ctx, 'Registration failed. Please try again.') ??
          'Registration failed. Please try again.';
    }
  }

  Future<String?> _recoverPassword(String email) async {
    try {
      await AuthService.instance.sendPasswordResetEmail(email);
      return null;
    } on AuthFailure catch (failure) {
      final ctx = _lastContext;
      if (ctx == null) return failure.message;
      return getTranslated(ctx, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Password reset failed: $error');
      final ctx = _lastContext;
      if (ctx == null) return 'Could not send the reset email. Please try again.';
      return getTranslated(ctx, 'Could not send the reset email. Please try again.') ??
          'Could not send the reset email. Please try again.';
    }
  }

  Future<String?> _signInWithGoogle() async {
    onAttempt?.call();
    try {
      await AuthService.instance.signInWithGoogle();
      return null;
    } on AuthFailure catch (failure) {
      onAttemptFinished?.call();
      final ctx = _lastContext;
      if (ctx == null) return failure.message;
      return getTranslated(ctx, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Google sign-in failed: $error');
      onAttemptFinished?.call();
      final ctx = _lastContext;
      if (ctx == null) return 'Google sign-in failed.';
      return getTranslated(ctx, 'Google sign-in failed.') ?? 'Google sign-in failed.';
    }
  }

  @override
  Widget build(BuildContext context) {
    _lastContext = context;
    final inputBorder = BorderRadius.vertical(
      bottom: const Radius.circular(10),
      top: const Radius.circular(20),
    );

    return Stack(
      children: [
        FlutterLogin(
          logo: const AssetImage('asset/logo.png'),
          onSignup: _signUpUser,
          onLogin: _authenticateUser,
          onRecoverPassword: _recoverPassword,
          onSubmitAnimationCompleted: () => onAnimationCompleted?.call(),
          userType: LoginUserType.email,
          messages: LoginMessages(
            userHint: 'Email',
            passwordHint: 'Password',
            confirmPasswordHint: 'Confirm password',
            loginButton: 'LOG IN',
            signupButton: 'REGISTER',
            forgotPasswordButton: 'Forgot password?',
            recoverPasswordButton: 'SEND RESET EMAIL',
            goBackButton: 'GO BACK',
            confirmPasswordError: 'Passwords do not match.',
            recoverPasswordDescription:
                'Enter your account email and we will send you a reset link.',
            recoverPasswordSuccess: 'Password reset email sent.',
          ),
          loginProviders: <LoginProvider>[
            LoginProvider(
              icon: FontAwesomeIcons.google,
              label: 'Google',
              callback: _signInWithGoogle,
            ),
          ],
          theme: LoginTheme(
            logoWidth: 0.6,
            primaryColor: Colors.teal,
            accentColor: Colors.yellow,
            errorColor: Colors.deepOrange,
            titleStyle: const TextStyle(
              color: Colors.greenAccent,
              fontFamily: 'Quicksand',
              letterSpacing: 4,
            ),
            bodyStyle: const TextStyle(
              fontStyle: FontStyle.italic,
              decoration: TextDecoration.underline,
            ),
            textFieldStyle: const TextStyle(
              color: Colors.orange,
              shadows: [Shadow(color: Colors.yellow, blurRadius: 2)],
            ),
            buttonStyle: const TextStyle(
              fontWeight: FontWeight.w800,
              color: Colors.yellow,
            ),
            cardTheme: CardTheme(
              color: Colors.yellow.shade100,
              elevation: 5,
              margin: const EdgeInsets.only(top: 15),
              shape: ContinuousRectangleBorder(
                borderRadius: BorderRadius.circular(100),
              ),
            ),
            inputTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.purple.withValues(alpha: 0.1),
              contentPadding: EdgeInsets.zero,
              errorStyle: const TextStyle(
                backgroundColor: Colors.orange,
                color: Colors.white,
              ),
              labelStyle: const TextStyle(fontSize: 12),
              enabledBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.blue.shade700, width: 4),
                borderRadius: inputBorder,
              ),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.blue.shade400, width: 5),
                borderRadius: inputBorder,
              ),
              errorBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.red.shade700, width: 7),
                borderRadius: inputBorder,
              ),
              focusedErrorBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: Colors.red.shade400, width: 8),
                borderRadius: inputBorder,
              ),
              disabledBorder: UnderlineInputBorder(
                borderSide: const BorderSide(color: Colors.grey, width: 5),
                borderRadius: inputBorder,
              ),
            ),
            buttonTheme: LoginButtonTheme(
              splashColor: Colors.purple,
              backgroundColor: Colors.pinkAccent,
              highlightColor: Colors.lightGreen,
              elevation: 9,
              highlightElevation: 6,
              shape: BeveledRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        if (error != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: SafeArea(
              child: Material(
                color: Colors.red.shade700,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
