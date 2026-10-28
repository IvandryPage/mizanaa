import 'dart:core';

import 'package:expense_tracker/app_pages/select_date_format.dart';
import 'package:expense_tracker/app_pages/select_language.dart';
import 'package:expense_tracker/app_pages/reminder_settings.dart';
import 'package:expense_tracker/auth_pages/user_account.dart';
import 'package:expense_tracker/classes/alert_dialog.dart';
import 'package:expense_tracker/classes/constants.dart';
import 'package:expense_tracker/classes/custom_toast.dart';
import 'package:expense_tracker/classes/lockscreen.dart';
import 'package:expense_tracker/database_management/shared_preferences_services.dart';
import 'package:expense_tracker/database_management/sqflite_services.dart';
import 'package:expense_tracker/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:flutter_app_lock/flutter_app_lock.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import 'dart:io' show Platform;

import '../provider.dart';
import '../services/recurring_transaction_service.dart';
import 'currency.dart';

class Other extends StatelessWidget {
  const Other({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      primary: true,
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(150.h),
        child: Container(
          color: blue3,
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 0),
          height: 200.h,
          child: Padding(
            padding: EdgeInsets.only(top: 30.w),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 40.r,
                  backgroundColor: Colors.orangeAccent,
                  child: CircleAvatar(
                    radius: 35.r,
                    backgroundColor: blue1,
                    child: FaIcon(
                      FontAwesomeIcons.faceSmileBeam,
                      color: Colors.black,
                      size: 71.sp,
                    ),
                  ),
                ),
                SizedBox(width: 20.w),
                Text(
                  '${getTranslated(context, 'Hi you')!}!',
                  style: TextStyle(fontSize: 30.sp),
                ),
                // Spacer(),
                // Icon(
                //   Icons.notifications_rounded,
                //   size: 25.sp,
                // )
              ],
            ),
          ),
        ),
      ),
      body: ChangeNotifierProvider<OnSwitch>(
        create: (context) => OnSwitch(),
        builder: (context, widget) => Settings(providerContext: context),
      ),
    );
  }
}

class Settings extends StatefulWidget {
  final BuildContext providerContext;
  const Settings({super.key, required this.providerContext});

  @override
  State<Settings> createState() => _SettingsState();
}

class _SettingsState extends State<Settings> {
  static const int kIdxAccount = 0;
  static const int kIdxLanguage = 1;
  static const int kIdxCurrency = 2;
  static const int kIdxReminder = 3;
  static const int kIdxDateFormat = 4;
  static const int kIdxLocationSuggestions = 5;
  static const int kIdxClearSavedLocations = 6;
  static const int kIdxResetAllCategories = 7;
  static const int kIdxDeleteAllData = 8;
  static const int kIdxEnablePasscode = 9;

  @override
  Widget build(BuildContext context) {
    List<Widget> pageRoute = [
      UserAccount(),
      SelectLanguage(),
      Currency(),
      const ReminderSettingsPage(),
    ];
    List<Widget> settingsIcons = [
      Icon(Icons.account_circle, size: 35, color: Colors.lightBlue),
      Icon(Icons.language, size: 32.sp, color: Colors.lightBlue),
      Icon(Icons.monetization_on, size: 32.sp, color: Colors.orangeAccent),
      Icon(Icons.notifications_active, size: 32.sp, color: Colors.deepOrange),
      Icon(Icons.format_align_center, size: 32.sp, color: Colors.lightBlue),
      Icon(Icons.location_on, size: 32.sp, color: Colors.blue),
      Icon(Icons.location_off_outlined, size: 32.sp, color: Colors.redAccent),
      Icon(Icons.refresh, size: 32.sp, color: Colors.lightBlue),
      Icon(Icons.delete_forever, size: 32.sp, color: red),
      Icon(Icons.lock, size: 32.sp, color: Colors.blueGrey),
    ];
    List<String> settingsList = [
      getTranslated(context, 'My Account')!,
      getTranslated(context, 'Language') ?? 'Language',
      getTranslated(context, 'Currency') ?? 'Currency',
      getTranslated(context, 'Reminder') ?? 'Reminder',
      '${getTranslated(context, 'Date format') ?? 'Date format'} (${DateFormat(sharedPrefs.dateFormat).format(now)})',
      getTranslated(context, 'Location suggestions') ?? 'Location suggestions',
      getTranslated(context, 'Clear saved locations') ??
          'Clear saved locations',
      getTranslated(context, 'Reset All Categories') ?? 'Reset All Categories',
      getTranslated(context, 'Delete All Data') ?? 'Delete All Data',
      getTranslated(context, 'Enable Passcode') ?? 'Enable Passcode',
    ];

    return ListView.builder(
      itemCount: settingsList.length,
      itemBuilder: (context, int idx) {
        Future<void> onPasscodeSwitched() async {
          final switchState = context.read<OnSwitch>();
          if (switchState.isPasscodeOn) {
            switchState.setPasscodeOn(false);
            sharedPrefs.passcodeScreenLock = '';
            AppLock.of(context)?.disable();
            if (!context.mounted) return;
            customToast(
              context,
              getTranslated(context, 'Passcode has been disabled') ??
                  'Passcode has been disabled',
            );
            return;
          }

          final enabled = await showDialog<bool>(
            context: context,
            builder: (_) => const OtherLockScreen(),
          );
          if (enabled == true && context.mounted) {
            switchState.setPasscodeOn(true);
            AppLock.of(context)?.enable();
            if (!context.mounted) return;
            customToast(
              context,
              getTranslated(context, 'Passcode has been enabled') ??
                  'Passcode has been enabled',
            );
          }
        }

        return GestureDetector(
          onTap: () async {
            if ((idx == kIdxAccount) ||
                (idx == kIdxLanguage) ||
                (idx == kIdxCurrency) ||
                (idx == kIdxReminder)) {
              if (!context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => pageRoute[idx]),
              );
            } else if (idx == kIdxDateFormat) {
              if (!context.mounted) return;
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => FormatDate()),
              ).then((value) => setState(() {}));
            } else if (idx == kIdxLocationSuggestions) {
              // Location suggestions uses Switch only - do nothing on tap
              return;
            } else if (idx == kIdxClearSavedLocations) {
              await _clearSavedLocations();
            } else if (idx == kIdxResetAllCategories) {
              void onReset() {
                sharedPrefs.setItems(setCategoriesToDefault: true);
                if (!context.mounted) return;
                customToast(context, 'Categories have been reset');
              }

              if (Platform.isIOS) {
                await iosDialog(
                  context,
                  'This action cannot be undone. Are you sure you want to reset all categories?',
                  'Reset',
                  onReset,
                );
              } else {
                await androidDialog(
                  context,
                  'This action cannot be undone. Are you sure you want to reset all categories?',
                  'reset',
                  onReset,
                );
              }
            } else if (idx == kIdxDeleteAllData) {
              Future<void> onDeletion() async {
                await RecurringTransactionService.instance.deleteAllSchedules();
                await DB.deleteAll();
                if (!context.mounted) return;
                customToast(context, 'All data has been deleted');
              }

              if (Platform.isIOS) {
                await iosDialog(
                  context,
                  'Deleted data can not be recovered. Are you sure you want to delete all data?',
                  'Delete',
                  onDeletion,
                );
              } else {
                await androidDialog(
                  context,
                  'Deleted data can not be recovered. Are you sure you want to delete all data?',
                  'Delete',
                  onDeletion,
                );
              }
            } else if (idx == kIdxEnablePasscode) {
              await onPasscodeSwitched();
            }
          },
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.symmetric(vertical: 7.h),
                child: SizedBox(
                  child: Center(
                    child: ListTile(
                      title: Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8.w),
                        child: Text(
                          settingsList[idx],
                          style: TextStyle(fontSize: 18.5.sp),
                        ),
                      ),
                      leading: CircleAvatar(
                        radius: 24.r,
                        backgroundColor: Color.fromRGBO(229, 231, 234, 1),
                        child: settingsIcons[idx],
                      ),
                      trailing: idx == kIdxEnablePasscode
                          ? Switch(
                              value: context.watch<OnSwitch>().isPasscodeOn,
                              onChanged: (value) {
                                onPasscodeSwitched();
                              },
                            )
                          : idx == kIdxLocationSuggestions
                          ? Switch(
                              value: sharedPrefs.isLocationSuggestionsEnabled,
                              onChanged: (value) {
                                setState(() {
                                  sharedPrefs.isLocationSuggestionsEnabled =
                                      value;
                                });
                              },
                            )
                          : Icon(
                              Icons.arrow_forward_ios,
                              size: 20.sp,
                              color: Colors.blueGrey,
                            ),
                    ),
                  ),
                ),
              ),
              Divider(
                indent: 78.w,
                height: 0.1.h,
                thickness: 0.4.h,
                color: grey,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _clearSavedLocations() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          getTranslated(context, 'Clear saved locations') ??
              'Clear saved locations',
        ),
        content: Text(
          getTranslated(
                context,
                'Are you sure you want to clear saved locations for all transactions?',
              ) ??
              'Are you sure you want to clear saved locations for all transactions?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(getTranslated(context, 'Cancel') ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(getTranslated(context, 'Clear') ?? 'Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final clearedCount = await DB.clearAllLocations();
      if (!mounted) return;
      final message = clearedCount == 0
          ? getTranslated(context, 'Saved locations cleared') ??
                'Saved locations cleared'
          : (getTranslated(
                      context,
                      'Location data removed from {count} transactions.',
                    ) ??
                    'Location data removed from {count} transactions.')
                .replaceAll('{count}', clearedCount.toString());
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    } catch (error) {
      debugPrint('Failed to clear saved location data: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              getTranslated(context, 'Could not clear saved location data.') ??
                  'Could not clear saved location data.',
            ),
          ),
        );
    }
  }
}

// class Upgrade extends StatelessWidget {
//   @override
//   Widget build(BuildContext context) {
//     return Stack(
//       alignment: Alignment.center,
//       children: [
//         Container(
//           height: 165.h,
//           color: Color.fromRGBO(234, 234, 234, 1),
//         ),
//         Container(
//           alignment: Alignment.center,
//           height: 115.h,
//           decoration: BoxDecoration(
//               image: DecorationImage(
//                   fit: BoxFit.fill, image: AssetImage('images/image13.jpg'))),
//         ),
//         Container(
//           alignment: Alignment.center,
//           decoration: BoxDecoration(
//               color: Color.fromRGBO(255, 255, 255, 1),
//               borderRadius: BorderRadius.circular(40),
//               border: Border.all(
//                 color: Colors.grey,
//                 width: 0.5.w,
//               )),
//           height: 55.h,
//           width: 260.w,
//           child: Text(
//             getTranslated(context, 'VIEW UPGRADE OPTIONS')!,
//             style: TextStyle(fontSize: 4.206, fontWeight: FontWeight.bold),
//           ),
//         ),
//       ],
//     );
//   }
// }
