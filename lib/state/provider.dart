import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:flutter/material.dart';

import 'package:mizanaa/models/input_model.dart';

import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/services/exchange_rate_service.dart';
import 'package:mizanaa/utils/money.dart';

// input
class ChangeCategoryA with ChangeNotifier {
  CategoryItem? categoryItemA;

  void changeCategory(CategoryItem? newItem) {
    categoryItemA = newItem ?? categoryItemA;
    notifyListeners();
  }

  void changeCategoryByName(String categoryName) {
    categoryItemA = categoryItem(Icons.category_outlined, categoryName);
    notifyListeners();
  }
}

class ChangeModelType with ChangeNotifier {
  String? modelType;
  void changeModelType(String newType) {
    modelType = newType;
    notifyListeners();
  }
}

// analysis, report
class ChangeSelectedDate with ChangeNotifier {
  String? selectedAnalysisDate;
  String? selectedReportDate;
  void changeSelectedAnalysisDate({String? newSelectedDate}) {
    selectedAnalysisDate = newSelectedDate;
    notifyListeners();
  }

  void changeSelectedReportDate({String? newSelectedDate}) {
    selectedReportDate = newSelectedDate;
    notifyListeners();
  }
}

//report
class InputModelList with ChangeNotifier {
  Future<List<InputModel>> inputModelList = Money.loadConvertedTransactions();
  void changeInputModelList() {
    inputModelList = Money.loadConvertedTransactions();
    notifyListeners();
  }
}

//expense_category
class ChangeExpenseItem with ChangeNotifier {
  var exItemsLists = sharedPrefs.getAllExpenseItemsLists();
  void getAllExpenseItems() {
    exItemsLists = sharedPrefs.getAllExpenseItemsLists();
    notifyListeners();
  }
}

class ChangeExpenseItemEdit with ChangeNotifier {
  var exItemsLists = sharedPrefs.getAllExpenseItemsLists();
  void getAllExpenseItems() {
    exItemsLists = sharedPrefs.getAllExpenseItemsLists();
    notifyListeners();
  }
}

//income_category
class ChangeIncomeItem with ChangeNotifier {
  var incomeItems = sharedPrefs.getItems('income items');
  void getIncomeItems() {
    incomeItems = sharedPrefs.getItems('income items');
    notifyListeners();
  }
}

class ChangeIncomeItemEdit with ChangeNotifier {
  var incomeItems = sharedPrefs.getItems('income items');
  void getIncomeItems() {
    incomeItems = sharedPrefs.getItems('income items');
    notifyListeners();
  }
}

//add_category
class ChangeCategory with ChangeNotifier {
  IconData? selectedCategoryIcon;
  CategoryItem? parentItem;

  void changeCategoryIcon(IconData? selectedIcon) {
    selectedCategoryIcon = selectedIcon;
    notifyListeners();
  }

  void changeParentItem(CategoryItem? newParentItem) {
    parentItem = newParentItem ?? parentItem;
    notifyListeners();
  }
}

//other
class OnSwitch with ChangeNotifier {
  bool isPasscodeOn = sharedPrefs.isPasscodeOn;

  void onSwitch() {
    setPasscodeOn(!sharedPrefs.isPasscodeOn);
  }

  void setPasscodeOn(bool value) {
    sharedPrefs.isPasscodeOn = value;
    isPasscodeOn = value;
    notifyListeners();
  }
}

//select_language
class OnLanguageSelected with ChangeNotifier {
  String languageCode = sharedPrefs.getLocale().languageCode;
  void onSelect(String newLanguageCode) {
    languageCode = newLanguageCode;
    notifyListeners();
  }
}

//select_currency
class OnCurrencySelected with ChangeNotifier {
  String appCurrency = sharedPrefs.appCurrency;
  Future<void> onCurrencySelected(String newCurrency) async {
    appCurrency = newCurrency;
    sharedPrefs.appCurrency = newCurrency;
    sharedPrefs.getCurrency();
    final service = ExchangeRateService.instance;
    if (!service.isFresh) {
      await service.manualRefresh();
    }
    notifyListeners();
  }
}

//select_date_format
class OnDateFormatSelected with ChangeNotifier {
  String dateFormat = sharedPrefs.dateFormat;
  void onDateFormatSelected(String newDateFormat) {
    dateFormat = newDateFormat;
    sharedPrefs.dateFormat = newDateFormat;
    notifyListeners();
  }
}
