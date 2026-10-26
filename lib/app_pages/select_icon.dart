import 'package:expense_tracker/classes/app_bar.dart';
import 'package:expense_tracker/classes/constants.dart';
import 'package:expense_tracker/classes/icon_options.dart';
import 'package:expense_tracker/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';


class SelectIcon extends StatelessWidget {
  final String type;
  const SelectIcon(this.type, {super.key});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: BasicAppBar(getTranslated(context, 'Icons')!),
      body: GridView.count(
        crossAxisCount: 4,
        childAspectRatio: 0.82,
        shrinkWrap: true,
        children: List.generate(iconOptions.length, (index) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                IconButton(
                  onPressed: () {
                    Navigator.pop(context, iconOptions[index]
                        );
                  },
                  iconSize: 60.sp,
                  icon: CircleAvatar(
                      backgroundColor: Color.fromRGBO(215, 223, 231, 1),
                      radius: 24.r,
                      child: Icon(
                        iconOptions[index],
                        size: 30.sp,
                        color: type == 'Income' ? green : red,
                      )),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}
