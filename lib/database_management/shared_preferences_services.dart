import 'dart:io';

import 'package:expense_tracker/classes/category_item.dart';
import 'package:expense_tracker/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'category_repository.dart';

final sharedPrefs = SharedPrefs();
final categoryRepository = CategoryRepository();
late String currency;

class SharedPrefs {
  static SharedPreferences? _sharedPrefs;

  Future<void> sharePrefsInit() async {
    _sharedPrefs ??= await SharedPreferences.getInstance();
  }

  void initSettings() {
    final prefs = _sharedPrefs;
    if (prefs == null) {
      throw StateError('SharedPreferences is not initialized');
    }
    if (!prefs.containsKey('selectedDate')) {
      prefs.setString('selectedDate', 'Today');
    }
    if (!prefs.containsKey('isPasscodeOn')) {
      prefs.setBool('isPasscodeOn', false);
    }
    if (!prefs.containsKey('passcodeScreenLock')) {
      prefs.setString('passcodeScreenLock', '');
    }
    if (!prefs.containsKey('dateFormat')) {
      prefs.setString('dateFormat', 'dd/MM/yyyy');
    }
  }

  String get selectedDate => _sharedPrefs!.getString('selectedDate') ?? 'Today';

  set selectedDate(String value) {
    _sharedPrefs!.setString('selectedDate', value);
  }

  String get appCurrency =>
      _sharedPrefs!.getString('appCurrency') ?? Platform.localeName;

  set appCurrency(String appCurrency) =>
      _sharedPrefs!.setString('appCurrency', appCurrency);

  String get dateFormat =>
      _sharedPrefs!.getString('dateFormat') ?? 'dd/MM/yyyy';

  set dateFormat(String dateFormat) =>
      _sharedPrefs!.setString('dateFormat', dateFormat);

  bool get isPasscodeOn => _sharedPrefs!.getBool('isPasscodeOn') ?? false;

  set isPasscodeOn(bool value) => _sharedPrefs!.setBool('isPasscodeOn', value);

  String get passcodeScreenLock =>
      _sharedPrefs!.getString('passcodeScreenLock') ?? '';

  set passcodeScreenLock(String value) =>
      _sharedPrefs!.setString('passcodeScreenLock', value);

  List<String> get parentExpenseItemNames =>
      categoryRepository.parentExpenseItemNames;

  set parentExpenseItemNames(List<String> parentExpenseItemNames) {
    categoryRepository.parentExpenseItemNames = parentExpenseItemNames;
  }

  Locale setLocale(String languageCode) {
    _sharedPrefs!.setString('languageCode', languageCode);
    return locale(languageCode);
  }

  Locale getLocale() {
    if (_sharedPrefs == null) {
      return locale('en');
    }
    String languageCode = _sharedPrefs!.getString('languageCode') ?? "en";
    return locale(languageCode);
  }

  void getCurrency() {
    if (_sharedPrefs!.containsKey('appCurrency')) {
      var format = NumberFormat.simpleCurrency(locale: sharedPrefs.appCurrency);
      currency = format.currencySymbol;
    } else {
      var format = NumberFormat.simpleCurrency(locale: Platform.localeName);
      currency = format.currencySymbol;
    }
  }

  List<CategoryItem> getItems(String parentItemName) =>
      categoryRepository.getItems(parentItemName);

  void saveItems(String parentItemName, List<CategoryItem> items) {
    categoryRepository.saveItems(parentItemName, items);
  }

  List<List<CategoryItem>> getAllExpenseItemsLists() =>
      categoryRepository.getAllExpenseItemsLists();

  List<CategoryItem> getParentCategories() =>
      categoryRepository.getParentCategories();

  void removeItem(String itemName) {
    categoryRepository.removeItem(itemName);
  }

  void setItems({required bool setCategoriesToDefault}) {
    initSettings();
    if (setCategoriesToDefault) {
      categoryRepository.resetToDefaults();
    } else if (!categoryRepository.isInitialized) {
      categoryRepository.seedDefaultsInMemory();
    }
  }
}
