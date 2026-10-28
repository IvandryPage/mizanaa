import 'dart:io';

import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mizanaa/data/sync/sync_trigger.dart';
import 'package:mizanaa/utils/date_time_utils.dart';
import 'package:mizanaa/data/local/category_repository.dart';

final sharedPrefs = SharedPrefs();
final categoryRepository = CategoryRepository();
late String currency;

class SharedPrefs {
  static const String _lastAuthUidKey = 'auth:lastUid';

  static SharedPreferences? _sharedPrefs;
  static void Function(Locale)? onLocaleChanged;

  Future<void> sharePrefsInit() async {
    _sharedPrefs ??= await SharedPreferences.getInstance();
  }

  bool getBool(String key) => _sharedPrefs?.getBool(key) ?? false;
  String? getString(String key) => _sharedPrefs?.getString(key);
  Future<void> setBool(String key, bool value) async {
    await _sharedPrefs?.setBool(key, value);
  }

  Future<void> setString(String key, String value) async {
    await _sharedPrefs?.setString(key, value);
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
    if (!prefs.containsKey('settingsUpdatedAt')) {
      prefs.setString('settingsUpdatedAt', isoNowUtc());
    }
    if (!prefs.containsKey('settingsDirty')) {
      prefs.setBool('settingsDirty', false);
    }
  }

  String get selectedDate => _sharedPrefs!.getString('selectedDate') ?? 'Today';

  set selectedDate(String value) {
    _sharedPrefs!.setString('selectedDate', value);
  }

  String get appCurrency =>
      _sharedPrefs!.getString('appCurrency') ?? Platform.localeName;

  set appCurrency(String appCurrency) {
    _sharedPrefs!.setString('appCurrency', appCurrency);
    _touchSettings();
  }

  String get dateFormat =>
      _sharedPrefs!.getString('dateFormat') ?? 'dd/MM/yyyy';

  set dateFormat(String dateFormat) {
    _sharedPrefs!.setString('dateFormat', dateFormat);
    _touchSettings();
  }

  bool get isPasscodeOn => _sharedPrefs!.getBool('isPasscodeOn') ?? false;

  set isPasscodeOn(bool value) => _sharedPrefs!.setBool('isPasscodeOn', value);

  bool get isLocationSuggestionsEnabled => _sharedPrefs!.getBool('isLocationSuggestionsEnabled') ?? true;

  set isLocationSuggestionsEnabled(bool value) => _sharedPrefs!.setBool('isLocationSuggestionsEnabled', value);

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
    _touchSettings();
    return locale(languageCode);
  }

  Locale getLocale() {
    if (_sharedPrefs == null) {
      return locale('en');
    }
    String languageCode = _sharedPrefs!.getString('languageCode') ?? "en";
    return locale(languageCode);
  }

  String get settingsUpdatedAt =>
      _sharedPrefs?.getString('settingsUpdatedAt') ?? isoNowUtc();

  bool get settingsDirty => _sharedPrefs?.getBool('settingsDirty') ?? false;

  Future<void> markSettingsSynced(String updatedAt) async {
    final prefs = _sharedPrefs;
    if (prefs == null || prefs.getString('settingsUpdatedAt') != updatedAt) {
      return;
    }
    await prefs.setBool('settingsDirty', false);
  }

  Future<void> clearSettingsDirty() async {
    await _sharedPrefs?.setBool('settingsDirty', false);
  }

  Map<String, String> get syncableSettings => {
    'currency': appCurrency,
    'dateFormat': dateFormat,
    'languageCode': _sharedPrefs?.getString('languageCode') ?? 'en',
  };

  Future<void> applySyncedSettings(Map<String, dynamic> data) async {
    final prefs = _sharedPrefs;
    if (prefs == null) {
      return;
    }
    final currency = data['currency'] as String?;
    final dateFormatValue = data['dateFormat'] as String?;
    final languageCode = data['languageCode'] as String?;
    if (currency != null) {
      await prefs.setString('appCurrency', currency);
    }
    if (dateFormatValue != null) {
      await prefs.setString('dateFormat', dateFormatValue);
    }
    if (languageCode != null) {
      await prefs.setString('languageCode', languageCode);
    }
    final updatedAt = data['updatedAt'] as String?;
    if (updatedAt != null) {
      await prefs.setString('settingsUpdatedAt', updatedAt);
    }
    await prefs.setBool('settingsDirty', false);
    getCurrency();
    onLocaleChanged?.call(getLocale());
  }

  void _touchSettings() {
    _sharedPrefs?.setString('settingsUpdatedAt', isoNowUtc());
    _sharedPrefs?.setBool('settingsDirty', true);
    SyncTrigger.notifyLocalChange();
  }

  String? get lastAuthUid => _sharedPrefs?.getString(_lastAuthUidKey);

  Future<void> setLastAuthUid(String uid) async {
    await _sharedPrefs?.setString(_lastAuthUidKey, uid);
  }

  Future<void> clearLastAuthUid() async {
    await _sharedPrefs?.remove(_lastAuthUidKey);
  }

  bool hasCompletedInitialSync(String uid) {
    return _sharedPrefs?.getBool('sync:initialDone:$uid') ?? false;
  }

  Future<void> setInitialSyncCompleted(String uid) async {
    await _sharedPrefs?.setBool('sync:initialDone:$uid', true);
  }

  String? getLastPullUpdatedAt(String uid) {
    return _sharedPrefs?.getString('sync:lastPull:$uid');
  }

  Future<void> setLastPullUpdatedAt(String uid, String updatedAt) async {
    await _sharedPrefs?.setString('sync:lastPull:$uid', updatedAt);
  }

  Future<void> clearLastPullUpdatedAt(String uid) async {
    await _sharedPrefs?.remove('sync:lastPull:$uid');
  }

  Future<void> clearSyncMetadata() async {
    final prefs = _sharedPrefs;
    if (prefs == null) {
      return;
    }
    final keys = prefs
        .getKeys()
        .where((key) => key.startsWith('sync:'))
        .toList();
    for (final key in keys) {
      await prefs.remove(key);
    }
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
