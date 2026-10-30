import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/localization/language.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'package:mizanaa/state/provider.dart';

class Currency extends StatelessWidget {
  const Currency({super.key});

  @override
  Widget build(BuildContext context) {
    List<Language> languageList = Language.languageList;
    return Scaffold(
      appBar: AppBar(
          backgroundColor: blue3,
          title: Text(
              getTranslated(context, 'Select a currency') ??
                  'Select a currency',
              style: TextStyle(fontSize: 21.sp)),
          actions: [
            Padding(
              padding: EdgeInsetsDirectional.only(end: 5.w),
              child: TextButton(
                  child: Text(
                    getTranslated(context, 'Save') ?? 'Save',
                    style: TextStyle(fontSize: 18.5.sp, color: white),
                  ),
                  onPressed: () => Navigator.pop(context)),
            )
          ]),
      body: ListView.builder(
              itemCount: languageList.length + 1,
              itemBuilder: (context, index) {
                if (index == languageList.length) {
                  return Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: 16.w, vertical: 20.h),
                    child: Text(
                      '${getTranslated(context, 'Exchange rates by ExchangeRate-API') ?? 'Exchange rates by ExchangeRate-API'}\nhttps://www.exchangerate-api.com',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 11.sp, color: grey),
                    ),
                  );
                }
                return GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () async {
                    final inputModelList = context.read<InputModelList>();
                    await context
                        .read<OnCurrencySelected>()
                        .onCurrencySelected(
                            '${languageList[index].languageCode}_${languageList[index].countryCode}');
                    inputModelList.changeInputModelList();
                  },
                  child: Column(
                    children: [
                      Padding(
                        padding: EdgeInsets.symmetric(
                            horizontal: 15.w, vertical: 10.h),
                        child: Row(
        backgroundColor: blue3,
        title: Text(
          getTranslated(context, 'Select a currency') ?? 'Select a currency',
          style: TextStyle(fontSize: AppTextSize.title),
        ),
        actions: [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 5.w),
            child: TextButton(
              child: Text(
                getTranslated(context, 'Save') ?? 'Save',
                style: TextStyle(fontSize: AppTextSize.bodyLarge, color: white),
              ),
              onPressed: () => Navigator.pop(context),
            ),
          ),
        ],
      ),
      body: ChangeNotifierProvider<OnCurrencySelected>(
        create: (context) => OnCurrencySelected(),
        builder: (context, widget) => ListView.builder(
          itemCount: languageList.length,
          itemBuilder: (context, index) {
            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: () {
                context.read<OnCurrencySelected>().onCurrencySelected(
                  '${languageList[index].languageCode}_${languageList[index].countryCode}',
                );
              },
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.symmetric(
                      horizontal: 15.w,
                      vertical: 10.h,
                    ),
                    child: Row(
                      children: [
                        Text(
                          Language.languageList[index].flag,
                          style: TextStyle(fontSize: AppTextSize.hero),
                        ),
                        SizedBox(width: 30.w),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Language.languageList[index].currencyName,
                              style: TextStyle(fontSize: AppTextSize.subtitle),
                            ),
                            SizedBox(height: 2.5.h),
                            Text(
                              Language.languageList[index].currencyCode,
                              style: TextStyle(fontSize: AppTextSize.body),
                            ),
                          ],
                        ),
                        Spacer(),
                        context.watch<OnCurrencySelected>().appCurrency ==
                                '${languageList[index].languageCode}_${languageList[index].countryCode}'
                            ? Icon(
                                Icons.check_circle,
                                size: 25.sp,
                                color: blue3,
                              )
                            : SizedBox(),
                        SizedBox(width: 25.w),
                        Text(
                          Language.languageList[index].currencySymbol,
                          style: TextStyle(fontSize: AppTextSize.titleLarge),
                        ),
                        SizedBox(width: 15.w),
                      ],
                    ),
                  ),
                  Divider(
                    indent: 75.w,
                    height: 0,
                    thickness: 0.25.h,
                    color: grey,
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
