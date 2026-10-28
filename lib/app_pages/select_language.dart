import 'package:expense_tracker/classes/constants.dart';
import 'package:expense_tracker/database_management/shared_preferences_services.dart';
import 'package:expense_tracker/localization/language.dart';
import 'package:expense_tracker/localization/methods.dart';
import 'package:expense_tracker/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import '../notifications/notification_service.dart';
import '../provider.dart';

class SelectLanguage extends StatefulWidget {
  const SelectLanguage({super.key});

  @override
  State<SelectLanguage> createState() => _SelectLanguageState();
}

class _SelectLanguageState extends State<SelectLanguage> {

  @override
  Widget build(BuildContext context) {
    List<Language> languageList = Language.languageList;
    return Scaffold(
        appBar: AppBar(
            backgroundColor: blue3,
            title: Text(getTranslated(context, 'Select a language')!,
                style: TextStyle(fontSize: 21.sp)),
            actions: [
              Padding(
                padding: EdgeInsets.only(right: 5.w),
                child: TextButton(
                  child: Text(
                    getTranslated(context, 'Save') ?? 'Save',
                    style: TextStyle(fontSize: 18.5.sp, color: white),
                  ),
                  onPressed: () => Navigator.pop(context),
                ),
              )
            ]
        ),
        body: ChangeNotifierProvider<OnLanguageSelected>(
          create: (context) => OnLanguageSelected(),
          builder: (context, widget) => ListView.builder(
              itemCount: languageList.length,
              itemBuilder: (context, index) {
                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    Locale locale = sharedPrefs.setLocale(languageList[index].languageCode);
                    MyApp.setLocale(context, locale);
                    context
                        .read<OnLanguageSelected>()
                        .onSelect(languageList[index].languageCode);
                    NotificationService.instance.scheduleDailyReminder();
                  },
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                            vertical: 5.h, horizontal: 23.w),
                        child: Row(
                          children: [
                            Text(
                              languageList[index].flag,
                              style: TextStyle(fontSize: 45.sp),
                            ),
                            SizedBox(
                              width: 35.w,
                            ),
                            Text(languageList[index].name,
                                style: TextStyle(
                                  fontSize: 20.sp,
                                )),
                            Spacer(),
                            context.watch<OnLanguageSelected>().languageCode ==
                                    languageList[index].languageCode
                                ? Icon(Icons.check_circle,
                                    size: 25.sp, color: blue3)
                                : SizedBox(),
                            SizedBox(width: 15.w)
                          ],
                        ),
                      ),
                      Divider(
                        indent: 90.w,
                        height: 0,
                        thickness: 0.25.h,
                        color: grey,
                      ),
                    ],
                  ),
                );
              }),
        ));
  }
}
