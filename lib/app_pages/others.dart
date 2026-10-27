import 'dart:core';

import 'package:expense_tracker/app_pages/select_date_format.dart';
import 'package:expense_tracker/app_pages/select_language.dart';
import 'package:expense_tracker/app_pages/reminder_settings.dart';
import 'package:expense_tracker/app_pages/budget_settings.dart';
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
  @override
  Widget build(BuildContext context) {
    List<Widget> pageRoute = [
      UserAccount(),
      SelectLanguage(),
      Currency(),
      const BudgetSettingsPage(),
      const ReminderSettingsPage(),
    ];
    List<Widget> settingsIcons = [
      Icon(Icons.account_circle, size: 35, color: Colors.lightBlue),
      Icon(Icons.language, size: 32.sp, color: Colors.lightBlue),
      Icon(Icons.monetization_on, size: 32.sp, color: Colors.orangeAccent),
      Icon(Icons.account_balance_wallet, size: 32.sp, color: Colors.green),
      Icon(Icons.notifications_active, size: 32.sp, color: Colors.deepOrange),
      Icon(Icons.format_align_center, size: 32.sp, color: Colors.lightBlue),
      Icon(Icons.location_on, size: 32.sp, color: Colors.blue),
      Icon(Icons.refresh, size: 32.sp, color: Colors.lightBlue),
      Icon(Icons.delete_forever, size: 32.sp, color: red),
      Icon(Icons.lock, size: 32.sp, color: Colors.blueGrey),
    ];
    List<String> settingsList = [
      getTranslated(context, 'My Account')!,
      getTranslated(context, 'Language') ?? 'Language',
      getTranslated(context, 'Currency') ?? 'Currency',
      getTranslated(context, 'Budget') ?? 'Anggaran',
      getTranslated(context, 'Reminder') ?? 'Pengingat',
      '${getTranslated(context, 'Date format') ?? 'Date format'} (${DateFormat(sharedPrefs.dateFormat).format(now)})',
      getTranslated(context, 'Location suggestions') ?? 'Location suggestions',
      getTranslated(context, 'Reset All Categories') ?? 'Reset All Categories',
      getTranslated(context, 'Delete All Data') ?? 'Delete All Data',
      getTranslated(context, 'Enable Passcode') ?? 'Enable Passcode',
    ];

    return ListView.builder(
      itemCount: settingsList.length,
      itemBuilder: (context, int) {
        Future<void> onPasscodeSwitched() async {
          final switchState = context.read<OnSwitch>();
          if (switchState.isPasscodeOn) {
            switchState.setPasscodeOn(false);
            sharedPrefs.passcodeScreenLock = '';
            AppLock.of(context)?.disable();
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
            customToast(
              context,
              getTranslated(context, 'Passcode has been enabled') ??
                  'Passcode has been enabled',
            );
          }
        }

        return GestureDetector(
          onTap: () async {
            if ((int == 0) || (int == 1) || (int == 2) || (int == 3) || (int == 4)) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => pageRoute[int]),
              );
            } else if (int == 5) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => FormatDate()),
              ).then((value) => setState(() {}));
            } else if (int == 6) {
              // Navigator.push(
              //     context,
              //     MaterialPageRoute(
              //         builder: (context) => EditIncomeCategory(null)));
              void onReset() {
                sharedPrefs.setItems(setCategoriesToDefault: true);
                customToast(context, 'Categories have been reset');
              }

              Platform.isIOS
                  ? await iosDialog(
                      context,
                      'This action cannot be undone. Are you sure you want to reset all categories?',
                      'Reset',
                      onReset,
                    )
                  : await androidDialog(
                      context,
                      'This action cannot be undone. Are you sure you want to reset all categories?',
                      'reset',
                      onReset,
                    );
            } else if (int == 5) {
              // Location suggestions toggle - no navigation
            } else if (int == 6) {
              Future onReset() {
                sharedPrefs.setItems(setCategoriesToDefault: true);
                customToast(context, 'Categories have been reset');
                return Future.value();
              }

              Platform.isIOS
                  ? await iosDialog(
                      context,
                      'This action cannot be undone. Are you sure you want to reset all categories?',
                      'Reset',
                      onReset,
                    )
                  : await androidDialog(
                      context,
                      'This action cannot be undone. Are you sure you want to reset all categories?',
                      'reset',
                      onReset,
                    );
            } else if (int == 7) {
              Future<void> onDeletion() async {
                await DB.deleteAll();
                customToast(context, 'All data has been deleted');
              }

              Platform.isIOS
                  ? await iosDialog(
                      context,
                      'Deleted data can not be recovered. Are you sure you want to delete all data?',
                      'Delete',
                      onDeletion,
                    )
                  : await androidDialog(
                      context,
                      'Deleted data can not be recovered. Are you sure you want to delete all data?',
                      'Delete',
                      onDeletion,
                    );
            } else if (int == 8) {
              Future<void> onClear() async {
                await DB.clearAllLocations();
                Navigator.pop(context);
                customToast(context, getTranslated(context, 'Saved locations cleared') ?? 'Saved locations cleared');
              }

              Platform.isIOS
                  ? await iosDialog(
                      context,
                      getTranslated(context, 'Are you sure you want to clear saved locations for all transactions?') ??
                          'Are you sure you want to clear saved locations for all transactions?',
                      'Clear',
                      onClear,
                    )
                  : await androidDialog(
                      context,
                      getTranslated(context, 'Are you sure you want to clear saved locations for all transactions?') ??
                          'Are you sure you want to clear saved locations for all transactions?',
                      'Clear',
                      onClear,
                    );
            } else if (int == 9) {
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
                          settingsList[int],
                          style: TextStyle(fontSize: 18.5.sp),
                        ),
                      ),
                      leading: CircleAvatar(
                        radius: 24.r,
                        backgroundColor: Color.fromRGBO(229, 231, 234, 1),
                        child: settingsIcons[int],
                      ),
                      trailing: int == 9
                          ? Switch(
                              value: context.watch<OnSwitch>().isPasscodeOn,
                              onChanged: (value) {
                                onPasscodeSwitched();
                              },
                            )
                          : int == 6
                              ? Switch(
                                  value: sharedPrefs.isLocationSuggestionsEnabled,
                                  onChanged: (value) {
                                    setState(() {
                                      sharedPrefs.isLocationSuggestionsEnabled = value;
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
