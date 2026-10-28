import 'package:mizanaa/widgets/app_bar.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mizanaa/state/provider.dart';
import 'package:mizanaa/screens/transactions/add_category.dart';
import 'package:mizanaa/screens/transactions/income_category.dart';

class EditIncomeCategory extends StatelessWidget {
  final BuildContext? buildContext;
  const EditIncomeCategory(this.buildContext, {super.key});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<ChangeIncomeItemEdit>(
        create: (context) => ChangeIncomeItemEdit(),
    child: Builder(
        builder: (contextEdit) => Scaffold(
        backgroundColor: blue1,
        appBar: EditCategoryAppBar(
          AddCategory(
            contextIn: buildContext,
            contextInEdit: contextEdit  ,
              type: 'Income',
              appBarTitle: getTranslated(context, 'Add Income Category')!,
              description: ''),
        ),
        body: IncomeCategoryBody( context: buildContext, contextEdit: contextEdit,editIncomeCategory: true))));
  }
}
