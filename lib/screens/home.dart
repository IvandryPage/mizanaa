import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mizanaa/screens/analysis/analysis.dart';
import 'package:mizanaa/screens/transactions/input.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/screens/calendar/calendar.dart';
import 'package:mizanaa/screens/settings/others.dart';

class Home extends StatefulWidget {
  const Home({super.key});

  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  int _selectedIndex = 0;
  List<Widget> myBody = [AddInput(), Analysis(), Calendar(), Other()];
  BottomNavigationBarItem bottomNavigationBarItem(
    IconData iconData,
    String label,
  ) => BottomNavigationBarItem(
    icon: Padding(
      padding: EdgeInsets.only(bottom: 0.h),
      child: Icon(iconData),
    ),
    label: getTranslated(context, label),
  );

  @override
  void initState() {
    super.initState();
    DB.init();
  }

  @override
  Widget build(BuildContext context) {
    List<BottomNavigationBarItem> bottomItems = <BottomNavigationBarItem>[
      bottomNavigationBarItem(Icons.add, 'Input'),
      bottomNavigationBarItem(Icons.analytics_outlined, 'Analysis'),
      bottomNavigationBarItem(Icons.calendar_today, 'Calendar'),
      bottomNavigationBarItem(Icons.account_circle, 'Other'),
    ];

    return Scaffold(
      bottomNavigationBar: BottomNavigationBar(
        iconSize: 22.sp,
        selectedFontSize: AppTextSize.caption,
        unselectedFontSize: AppTextSize.micro,
        selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
        backgroundColor: white,
        selectedItemColor: Colors.amber[800],
        unselectedItemColor: Colors.black87,
        type: BottomNavigationBarType.fixed,
        items: bottomItems,
        currentIndex: _selectedIndex,
        onTap: (int index) {
          setState(() {
            _selectedIndex = index;
          });
        },
      ),
      body: myBody[_selectedIndex],
    );
  }
}
