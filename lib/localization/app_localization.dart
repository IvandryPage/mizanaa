import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalization {
  final Locale locale;
  AppLocalization(this.locale);
  late Map<String, String> _localizedMap;

  static final Map<String, Map<String, String>> _cache =
      <String, Map<String, String>>{};

  static AppLocalization? of(BuildContext context) {
    return Localizations.of<AppLocalization>(context, AppLocalization);
  }

  Future<void> load() async {
    String enJsonStringValues =
        await rootBundle.loadString('lib/localization/lang/en.json');
    Map<String, dynamic> enMappedJson = json.decode(enJsonStringValues);
    Map<String, String> baseMap =
        enMappedJson.map((key, value) => MapEntry(key, value.toString()));

    if (locale.languageCode == 'en') {
      _localizedMap = baseMap;
      return;
    }

    String jsonStringValues;
    try {
      jsonStringValues = await rootBundle
          .loadString('lib/localization/lang/${locale.languageCode}.json');
      Map<String, dynamic> mappedJson = json.decode(jsonStringValues);
      Map<String, String> localized =
          mappedJson.map((key, value) => MapEntry(key, value.toString()));
      baseMap.addAll(localized);
      _localizedMap = baseMap;
    } catch (e) {
      // Fallback ke English agar app tidak stuck di white screen.
      _localizedMap = baseMap;
    }
  }

  static Future<String> trFor(String languageCode, String key) async {
    if (languageCode == 'en') {
      if (_cache.containsKey('en')) {
        return _cache['en']![key] ?? key;
      }
      String enJsonStringValues =
          await rootBundle.loadString('lib/localization/lang/en.json');
      Map<String, dynamic> enMappedJson = json.decode(enJsonStringValues);
      Map<String, String> baseMap =
          enMappedJson.map((key, value) => MapEntry(key, value.toString()));
      _cache['en'] = baseMap;
      return baseMap[key] ?? key;
    }

    if (_cache.containsKey(languageCode) && _cache.containsKey('en')) {
      return _cache[languageCode]![key] ?? (_cache['en']![key] ?? key);
    }

    String enJsonStringValues =
        await rootBundle.loadString('lib/localization/lang/en.json');
    Map<String, dynamic> enMappedJson = json.decode(enJsonStringValues);
    Map<String, String> baseMap =
        enMappedJson.map((key, value) => MapEntry(key, value.toString()));
    _cache['en'] = baseMap;

    try {
      String jsonStringValues = await rootBundle
          .loadString('lib/localization/lang/$languageCode.json');
      Map<String, dynamic> mappedJson = json.decode(jsonStringValues);
      Map<String, String> localized =
          mappedJson.map((key, value) => MapEntry(key, value.toString()));
      baseMap = Map<String, String>.from(baseMap);
      baseMap.addAll(localized);
      _cache[languageCode] = baseMap;
      return baseMap[key] ?? key;
    } catch (e) {
      _cache[languageCode] = baseMap;
      return baseMap[key] ?? key;
    }
  }

  String? translate(String key) {
    return _localizedMap[key];
  }

  Map<String, String> localizedMap() => _localizedMap;

// static member to have simple access to the delegate from Material App
  static const LocalizationsDelegate<AppLocalization> delegate =
      _DemoLocalizationsDelegate();
}

class _DemoLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalization> {
  const _DemoLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return [
      'en',
      'id',
      'ar',
      'de',
      'es',
      'fr',
      'hi',
      'ja',
      'ko',
      'pt',
      'ru',
      'tr',
      'vi',
      'zh',
      'ne'
    ].contains(locale.languageCode);
  }

  @override
  Future<AppLocalization> load(Locale locale) async {
    AppLocalization localization = AppLocalization(locale);
    await localization.load();
    return localization;
  }

  @override
  bool shouldReload(LocalizationsDelegate<AppLocalization> old) => false;
}
