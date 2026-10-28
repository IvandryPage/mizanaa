import 'package:mizanaa/widgets/app_bar.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'package:mizanaa/state/provider.dart';
import 'package:mizanaa/screens/transactions/add_category.dart';
import 'package:mizanaa/screens/transactions/expense_category.dart';

class EditExpenseCategory extends StatefulWidget {
  final BuildContext buildContext;
  const EditExpenseCategory(this.buildContext, {super.key});
  @override
  State<EditExpenseCategory> createState() => _EditExpenseCategoryState();
}

class _EditExpenseCategoryState extends State<EditExpenseCategory> {
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ChangeExpenseItemEdit>(
      create: (context) => ChangeExpenseItemEdit(),
      child: Builder(
        builder: (contextEdit) => Scaffold(
          backgroundColor: blue1,
          appBar: EditCategoryAppBar(
            AddCategory(
              contextEx: widget.buildContext,
              contextExEdit: contextEdit,
              type: 'Expense',
              appBarTitle: getTranslated(context, 'Add Expense Category')!,
              description: '',
            ),
          ),
          body: ExpenseCategoryBody(
            contextExEdit: contextEdit,
            contextEx: widget.buildContext,
          ),
        ),
      ),
    );
  }
}
