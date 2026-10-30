import 'package:flutter/material.dart';
import 'package:flutter_login/flutter_login.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/services/auth/auth_service.dart';
import 'package:mizanaa/utils/constants.dart';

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

  static BuildContext? _lastContext;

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
      final context = _lastContext;
      return context == null
          ? failure.message
          : getTranslated(context, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Email sign-in failed: $error');
      onAttemptFinished?.call();
      const message = 'Sign-in failed. Please try again.';
      final context = _lastContext;
      return context == null
          ? message
          : getTranslated(context, message) ?? message;
    }
  }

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
      final context = _lastContext;
      return context == null
          ? failure.message
          : getTranslated(context, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Email sign-up failed: $error');
      onAttemptFinished?.call();
      const message = 'Registration failed. Please try again.';
      final context = _lastContext;
      return context == null
          ? message
          : getTranslated(context, message) ?? message;
    }
  }

  Future<String?> _recoverPassword(String email) async {
    try {
      await AuthService.instance.sendPasswordResetEmail(email);
      return null;
    } on AuthFailure catch (failure) {
      final context = _lastContext;
      return context == null
          ? failure.message
          : getTranslated(context, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Password reset failed: $error');
      const message = 'Could not send the reset email. Please try again.';
      final context = _lastContext;
      return context == null
          ? message
          : getTranslated(context, message) ?? message;
    }
  }

  Future<String?> _signInWithGoogle() async {
    onAttempt?.call();
    try {
      await AuthService.instance.signInWithGoogle();
      return null;
    } on AuthFailure catch (failure) {
      onAttemptFinished?.call();
      final context = _lastContext;
      return context == null
          ? failure.message
          : getTranslated(context, failure.message) ?? failure.message;
    } catch (error) {
      debugPrint('Google sign-in failed: $error');
      onAttemptFinished?.call();
      const message = 'Google sign-in failed. Please try again.';
      final context = _lastContext;
      return context == null
          ? message
          : getTranslated(context, message) ?? message;
    }
  }

  @override
  Widget build(BuildContext context) {
    _lastContext = context;
    final colors = Theme.of(context).colorScheme;
    final inputRadius = BorderRadius.circular(12);
    final accent = const Color(0xFF28736B);
    String tr(String key) => getTranslated(context, key) ?? key;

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
            userHint: tr('Email'),
            passwordHint: tr('Password'),
            confirmPasswordHint: tr('Confirm password'),
            loginButton: tr('Sign in'),
            signupButton: tr('Create account'),
            forgotPasswordButton: tr('Forgot password?'),
            recoverPasswordButton: tr('Send reset link'),
            recoverPasswordIntro: tr('Reset your password here'),
            recoverPasswordDescription: tr(
              'Enter your account email and we will send you a reset link.',
            ),
            goBackButton: tr('Back'),
            confirmPasswordError: tr('Passwords do not match.'),
            recoverPasswordSuccess: tr('Password reset email sent.'),
            flushbarTitleError: tr('Error'),
            flushbarTitleSuccess: tr('Success'),
            signUpSuccess: tr('An activation link has been sent'),
            providersTitleFirst: tr('or login with'),
            providersTitleSecond: tr('or'),
            additionalSignUpSubmitButton: tr('Submit'),
            additionalSignUpFormDescription: tr(
              'Please fill in this form to complete the signup',
            ),
            confirmSignupIntro: tr(
              'A confirmation code was sent to your email. Please enter the code to confirm your account.',
            ),
            confirmationCodeHint: tr('Confirmation Code'),
            confirmationCodeValidationError: tr('Confirmation code is empty'),
            resendCodeButton: tr('Resend Code'),
            resendCodeSuccess: tr('A new email has been sent.'),
            confirmSignupButton: tr('Confirm'),
            confirmSignupSuccess: tr('Account confirmed.'),
            confirmRecoverIntro: tr(
              'The recovery code to set a new password was sent to your email.',
            ),
            recoveryCodeHint: tr('Recovery Code'),
            recoveryCodeValidationError: tr('Recovery code is empty'),
            setPasswordButton: tr('Set password'),
            confirmRecoverSuccess: tr('Password recovered.'),
            recoverCodePasswordDescription: tr(
              'We will send a password recovery code to your email.',
            ),
          ),
          loginProviders: <LoginProvider>[
            LoginProvider(
              icon: FontAwesomeIcons.google,
              label: tr('Continue with Google'),
              callback: _signInWithGoogle,
            ),
          ],
          theme: LoginTheme(
            logoWidth: 0.46,
            primaryColor: accent,
            accentColor: const Color(0xFFD5A64A),
            errorColor: const Color(0xFFB54747),
            titleStyle: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: AppTextSize.titleLarge,
            ),
            bodyStyle: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: AppTextSize.small,
            ),
            textFieldStyle: TextStyle(
              color: colors.onSurface,
              fontSize: AppTextSize.body,
            ),
            buttonStyle: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: AppTextSize.body,
            ),
            cardTheme: CardTheme(
              color: colors.surface,
              elevation: 1,
              margin: const EdgeInsets.only(top: 8),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            inputTheme: InputDecorationTheme(
              filled: true,
              fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.45),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              errorStyle: TextStyle(
                color: colors.error,
                fontSize: AppTextSize.caption,
              ),
              labelStyle: TextStyle(color: colors.onSurfaceVariant),
              enabledBorder: OutlineInputBorder(
                borderRadius: inputRadius,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: inputRadius,
                borderSide: BorderSide(color: accent, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: inputRadius,
                borderSide: BorderSide(color: colors.error),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: inputRadius,
                borderSide: BorderSide(color: colors.error, width: 1.5),
              ),
              disabledBorder: OutlineInputBorder(
                borderRadius: inputRadius,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
            ),
            buttonTheme: LoginButtonTheme(
              backgroundColor: accent,
              splashColor: Colors.white.withValues(alpha: 0.14),
              highlightColor: const Color(0xFF1E5D57),
              elevation: 1,
              highlightElevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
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
                color: colors.error,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  child: Text(
                    getTranslated(context, error!) ?? error!,
                    style: TextStyle(
                      color: colors.onError,
                      fontSize: AppTextSize.small,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
