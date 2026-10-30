import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app_lock/flutter_app_lock.dart';
import 'package:flutter_screen_lock/flutter_screen_lock.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

class MainLockScreen extends StatelessWidget {
  const MainLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenLock(
      correctString: sharedPrefs.passcodeScreenLock,
      onUnlocked: () {
        AppLock.of(context)!.didUnlock();
      },
      deleteButton: const Icon(
        Icons.close,
        color: Color.fromRGBO(89, 129, 163, 1),
      ),
      title: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          getTranslated(context, 'Please Enter Passcode') ??
              'Please Enter Passcode',
          style: TextStyle(
            color: Color.fromRGBO(71, 131, 192, 1),
            fontWeight: FontWeight.w500,
            fontSize: AppTextSize.subtitle,
          ),
        ),
      ),
      config: const ScreenLockConfig(
        backgroundColor: Color.fromRGBO(210, 234, 251, 1),
      ),
      secretsConfig: SecretsConfig(
        spacing: 15,
        padding: const EdgeInsets.all(40),
        secretConfig: SecretConfig(
          borderColor: const Color.fromRGBO(79, 94, 120, 1),
          enabledColor: const Color.fromRGBO(89, 129, 163, 1),
          disabledColor: Colors.grey.shade300,
          borderSize: 2,
          size: 20,
        ),
      ),
    );
  }
}

class OtherLockScreen extends StatelessWidget {
  const OtherLockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    debugPrint(getTranslated(context, 'Please Enter Passcode'));
    return ScreenLock.create(
      title: Padding(
        padding: EdgeInsets.only(bottom: 10.h),
        child: Text(
          getTranslated(context, 'Please Enter Passcode') ??
              'Please Enter Passcode',
          style: TextStyle(
            color: const Color.fromRGBO(71, 131, 192, 1),
            fontWeight: FontWeight.w500,
            fontSize: AppTextSize.subtitle,
          ),
        ),
      ),
      confirmTitle: Text(
        getTranslated(context, 'Please Re-enter Passcode') ??
            'Please Re-enter Passcode',
        style: TextStyle(
          color: const Color.fromRGBO(71, 131, 192, 1),
          fontWeight: FontWeight.w500,
          fontSize: AppTextSize.subtitle,
        ),
      ),
      deleteButton: const Icon(
        Icons.close,
        color: Color.fromRGBO(71, 131, 192, 1),
      ),
      config: const ScreenLockConfig(
        backgroundColor: Color.fromRGBO(210, 234, 251, 1),
      ),
      secretsConfig: SecretsConfig(
        secretConfig: SecretConfig(
          borderColor: const Color.fromRGBO(79, 94, 120, 1),
          enabledColor: const Color.fromRGBO(89, 129, 163, 1),
        ),
      ),
      onConfirmed: (passCode) {
        sharedPrefs.passcodeScreenLock = passCode;
        Navigator.pop(context, true);
      },
      cancelButton: TextButton(
        onPressed: () {
          Navigator.pop(context, false);
        },
        child: Text(
          getTranslated(context, 'Cancel') ?? 'Cancel',
          style: TextStyle(
            fontSize: AppTextSize.body,
            fontWeight: FontWeight.w500,
            color: const Color.fromRGBO(71, 131, 192, 1),
          ),
        ),
      ),
    );
  }
}
