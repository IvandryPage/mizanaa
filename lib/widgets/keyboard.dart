import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:sliding_up_panel/sliding_up_panel.dart';

class CustomKeyboard extends StatelessWidget {
  const CustomKeyboard({
    super.key,
    required this.panelController,
    this.mainFocus,
    this.nextFocus,
    required this.onTextInput,
    required this.onBackspace,
    required this.page,
  });
  final PanelController panelController;
  final FocusNode? mainFocus;
  final FocusNode? nextFocus;
  final VoidCallback onBackspace;
  final ValueSetter<String> onTextInput;
  final Widget page;
  List<TextKey> generatedKeys() {
    List<TextKey> keys = [];
    for (String i in [
      '1',
      '2',
      '3',
      '4',
      '5',
      '6',
      '7',
      '8',
      '9',
      '.',
      '0',
      '',
    ]) {
      keys.add(
        TextKey(text: i, onTextInput: onTextInput, onBackspace: onBackspace),
      );
    }
    return keys;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: white,
      child: Padding(
        padding: EdgeInsets.only(bottom: 25.h),
        child: Column(
          children: [
            SizedBox(
              height: 52.h,
              child: Padding(
                padding: EdgeInsets.only(left: 5.w, right: 20.w),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    GestureDetector(
                      onTap: () {
                        panelController.close();
                        FocusScope.of(context).requestFocus(nextFocus);
                      },
                      child: SizedBox(
                        height: 35.h,
                        width: 60.w,
                        child: Icon(
                          Icons.keyboard_arrow_down,
                          size: 25.sp,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ),
                    // GestureDetector(
                    //   onTap: () {
                    //     panelController.close();
                    //     Navigator.push(
                    //         context,
                    //         MaterialPageRoute(
                    //           builder: (context) => this.page,
                    //         ));
                    //   },
                    //   child: Text(
                    //     'Choose Category',
                    //     style: TextStyle(
                    //         fontSize: AppTextSize.body,
                    //         fontWeight: FontWeight.bold,
                    //         color: Colors.blueGrey),
                    //   ),
                    // ),
                    GestureDetector(
                      onTap: () {
                        panelController.close();
                        mainFocus!.unfocus();
                      },
                      child: Text(
                        getTranslated(context, "Done")!,
                        style: TextStyle(
                          fontSize: AppTextSize.body,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Wrap(children: generatedKeys()),
          ],
        ),
      ),
    );
  }
}

class TextKey extends StatelessWidget {
  const TextKey({
    super.key,
    required this.text,
    this.onBackspace,
    this.onTextInput,
  });
  final VoidCallback? onBackspace;
  final String text;
  final ValueSetter<String>? onTextInput;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: white,
      width: 1.sw / 3,
      height: 55.h,
      child: Material(
        child: InkWell(
          onTap: () {
            text.isEmpty ? onBackspace?.call() : onTextInput?.call(text);
          },
          child: Center(
            child: text.isEmpty
                ? Icon(Icons.backspace_outlined, color: red)
                : Text(
                    text,
                    style: TextStyle(
                      fontSize: AppTextSize.subtitle,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
