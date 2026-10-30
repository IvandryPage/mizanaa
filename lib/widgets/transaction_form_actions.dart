import 'dart:io' show Platform;

import 'package:mizanaa/screens/transactions/input.dart';
import 'package:mizanaa/widgets/alert_dialog.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/state/provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:provider/provider.dart';

import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/widgets/custom_toast.dart';

class SaveButton extends StatefulWidget {
  final bool saveInput;
  final Function? saveCategoryFunc;
  final bool? saveFunction;
  const SaveButton(
    this.saveInput,
    this.saveCategoryFunc,
    this.saveFunction, {
    super.key,
  });

  @override
  State<SaveButton> createState() => _SaveButtonState();
}

class _SaveButtonState extends State<SaveButton> {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: ElevatedButton.icon(
        onPressed: () {
          if (widget.saveInput) {
            saveInputFunc(context, widget.saveFunction!);
          } else {
            widget.saveCategoryFunc!();
          }
        },
        style: ElevatedButton.styleFrom(
          foregroundColor: white,
          padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 20.w),
          disabledForegroundColor: grey.withValues(alpha: 0.38),
          disabledBackgroundColor: grey.withValues(alpha: 0.12),
          backgroundColor: Color.fromRGBO(236, 158, 66, 1),
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18.0.r),
          ),
        ),
        label: Text(
          getTranslated(context, 'Save')!,
          style: TextStyle(fontSize: AppTextSize.display),
        ),
        icon: Icon(Icons.save, size: 25.sp),
      ),
    );
  }
}

class SaveAndDeleteButton extends StatelessWidget {
  final bool saveAndDeleteInput;
  final Function? saveCategory;
  final String? parentExpenseItem, categoryName, categoryId;
  final BuildContext? contextEx, contextExEdit, contextIn, contextInEdit;
  final GlobalKey<FormState>? formKey;
  const SaveAndDeleteButton({
    super.key,
    required this.saveAndDeleteInput,
    this.saveCategory,
    this.categoryName,
    this.categoryId,
    this.parentExpenseItem,
    this.contextEx,
    this.contextExEdit,
    this.contextIn,
    this.contextInEdit,
    this.formKey,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ElevatedButton.icon(
          onPressed: () {
            if (saveAndDeleteInput) {
              deleteInputFunction(context);
            } else {
              deleteCategoryFunction(
                context: context,
                categoryName: categoryName!,
                categoryId: categoryId,
                parentExpenseItem: parentExpenseItem,
                contextEx: contextEx,
                contextExEdit: contextExEdit,
                contextIn: contextIn,
                contextInEdit: contextInEdit,
              );
            }
          },
          style: ElevatedButton.styleFrom(
            foregroundColor: red,
            padding: EdgeInsets.symmetric(vertical: 10.h, horizontal: 20.w),
            disabledForegroundColor: grey.withValues(alpha: 0.38),
            disabledBackgroundColor: grey.withValues(alpha: 0.12),
            backgroundColor: white,
            side: BorderSide(color: red, width: 2.h),
            elevation: 10,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18.0.r),
            ),
          ),
          icon: Icon(Icons.delete, size: 25.sp),
          label: Text(
            getTranslated(context, 'Delete')!,
            style: TextStyle(fontSize: AppTextSize.display),
          ),
        ),
        SaveButton(saveAndDeleteInput, saveCategory, false),
      ],
    );
  }
}

Future<void> deleteCategoryFunction({
  required BuildContext context,
  required String categoryName,
  String? categoryId,
  String? parentExpenseItem,
  BuildContext? contextEx,
  contextExEdit,
  contextIn,
  contextInEdit,
}) async {
  bool matches(CategoryItem item) =>
      categoryId != null ? item.id == categoryId : item.text == categoryName;

  void onDeletion() {
    if (contextInEdit != null) {
      List<CategoryItem> incomeItems = sharedPrefs.getItems('income items');
      incomeItems.removeWhere(matches);
      sharedPrefs.saveItems('income items', incomeItems);
      Provider.of<ChangeIncomeItemEdit>(
        contextInEdit,
        listen: false,
      ).getIncomeItems();
      if (contextIn != null) {
        Provider.of<ChangeIncomeItem>(
          contextIn,
          listen: false,
        ).getIncomeItems();
      }
    } else {
      if (parentExpenseItem == null) {
        sharedPrefs.removeItem(categoryName);
        var parentExpenseItemNames = sharedPrefs.parentExpenseItemNames;
        parentExpenseItemNames.removeWhere(
          (parentExpenseItemName) => categoryName == parentExpenseItemName,
        );
        sharedPrefs.parentExpenseItemNames = parentExpenseItemNames;
      } else {
        List<CategoryItem> expenseItems = sharedPrefs.getItems(
          parentExpenseItem,
        );
        expenseItems.removeWhere(matches);
        sharedPrefs.saveItems(parentExpenseItem, expenseItems);
      }
      Provider.of<ChangeExpenseItem>(
        contextEx!,
        listen: false,
      ).getAllExpenseItems();
      Provider.of<ChangeExpenseItemEdit>(
        contextExEdit!,
        listen: false,
      ).getAllExpenseItems();
    }
    Navigator.pop(context);
    customToast(context, 'Category has been deleted');
  }

  Platform.isIOS
      ? await iosDialog(
          context,
          'Are you sure you want to delete this category?',
          'Delete',
          onDeletion,
        )
      : await androidDialog(
          context,
          'Are you sure you want to delete this category?',
          'Delete',
          onDeletion,
        );
}
