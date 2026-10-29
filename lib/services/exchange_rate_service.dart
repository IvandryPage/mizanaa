import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RateTable {
  final String base;
  final Map<String, double> rates;
  final DateTime asOf;

  RateTable({required this.base, required this.rates, required this.asOf});

  Map<String, dynamic> toJson() => {
        'base': base,
        'rates': rates,
        'asOf': asOf.toIso8601String(),
      };

  static RateTable? fromJson(Map<String, dynamic> json) {
    try {
      final ratesRaw = json['rates'];
      Map<String, double> rates = {};
      if (ratesRaw is Map) {
        ratesRaw.forEach((k, v) {
          if (v is num) {
            rates[k.toString()] = v.toDouble();
          }
        });
      }
      return RateTable(
        base: json['base'] as String? ?? 'USD',
        rates: rates,
        asOf: DateTime.tryParse(json['asOf'] as String? ?? '') ?? DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}

abstract class ExchangeRateProvider {
  Future<RateTable> latest(String base);
}

class OpenErApiProvider implements ExchangeRateProvider {
  final HttpClient _httpClient = HttpClient();
  static const _baseUrl = 'https://open.er-api.com/v6/latest/';

  @override
  Future<RateTable> latest(String base) async {
    final uri = Uri.parse('$_baseUrl$base');
    final request = await _httpClient.getUrl(uri).timeout(const Duration(seconds: 8));
    request.headers.set(HttpHeaders.acceptHeader, 'application/json');
    final response = await request.close().timeout(const Duration(seconds: 8));
    if (response.statusCode == 429) {
      throw HttpException('rate_limited', uri: uri);
    }
    if (response.statusCode >= 500) {
      throw HttpException('server_error', uri: uri);
    }
    if (response.statusCode != 200) {
      throw HttpException('http_${response.statusCode}', uri: uri);
    }
    final body = await response.transform(utf8.decoder).join();
    final json = jsonDecode(body) as Map<String, dynamic>;
    if (json['result'] != 'success') {
      throw HttpException(json['error-type']?.toString() ?? 'error', uri: uri);
    }
    final baseCode = json['base_code'] as String? ?? base;
    final ratesRaw = json['rates'] as Map<String, dynamic>? ?? {};
    Map<String, double> rates = {};
    ratesRaw.forEach((k, v) {
      if (v is num) {
        rates[k] = v.toDouble();
      }
    });
    final asOf = DateTime.now();
    return RateTable(base: baseCode, rates: rates, asOf: asOf);
  }
}

class ExchangeRateService {
  ExchangeRateService._();
  static final ExchangeRateService instance = ExchangeRateService._();

  final OpenErApiProvider _provider = OpenErApiProvider();
  static const _cacheKey = 'exchange_rates_cache_v1';

  RateTable? _cached;
  DateTime? _lastRefreshAttempt;

  final ValueNotifier<int> ratesVersion = ValueNotifier<int>(0);

  Future<void> init() async {
    await _loadCache();
    ratesVersion.value++;
  }

  Future<void> _loadCache() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_cacheKey);
    if (raw == null || raw.isEmpty) {
      _cached = null;
      return;
    }
    try {
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _cached = RateTable.fromJson(json);
    } catch (_) {
      _cached = null;
    }
  }

  Future<void> _saveCache(RateTable table) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(table.toJson()));
    _cached = table;
    ratesVersion.value++;
  }

  set cachedTable(RateTable? table) => _cached = table;

  bool get hasCache => _cached != null;

  bool get isFresh {
    if (_cached == null) return false;
    return DateTime.now().difference(_cached!.asOf).inHours < 24;
  }

  Future<RateTable?> maybeRefreshOnStart({String base = 'USD'}) async {
    if (_cached != null && isFresh) {
      return _cached;
    }
    if (_lastRefreshAttempt != null &&
        DateTime.now().difference(_lastRefreshAttempt!).inHours < 1) {
      return _cached;
    }
    _lastRefreshAttempt = DateTime.now();
    try {
      final table = await _provider.latest(base);
      await _saveCache(table);
      return table;
    } catch (_) {
      return _cached;
    }
  }

  Future<RateTable?> manualRefresh({String base = 'USD'}) async {
    if (_lastRefreshAttempt != null &&
        DateTime.now().difference(_lastRefreshAttempt!).inHours < 1 &&
        _cached != null &&
        isFresh) {
      return _cached;
    }
    _lastRefreshAttempt = DateTime.now();
    try {
      final table = await _provider.latest(base);
      await _saveCache(table);
      return table;
    } catch (_) {
      return _cached;
    }
  }

  double? rateToBase(String fromCode, String baseCode) {
    if (_cached == null) return null;
    if (fromCode == baseCode) return 1.0;
    final rates = _cached!.rates;
    final rateFrom = rates[fromCode];
    final rateBase = rates[baseCode];
    if (rateFrom == null || rateBase == null || rateBase == 0) return null;
    // rate(from to base) = rates[base] / rates[from]
    return rateBase / rateFrom;
  }

  double? rateBetween(String fromCode, String toCode) {
    if (_cached == null) return null;
    final from = fromCode.toUpperCase();
    final to = toCode.toUpperCase();
    if (from == to) return 1.0;
    final rates = _cached!.rates;
    final rateFrom = rates[from];
    final rateTo = rates[to];
    if (rateFrom == null || rateTo == null || rateFrom == 0) return null;
    return rateTo / rateFrom;
  }

  void notifyCurrencyChanged() {
    ratesVersion.value++;
    unawaited(maybeRefreshOnStart());
  }

  double convertAmount(double originalAmount, String fromCode, String baseCode, {int? decimalDigits}) {
    final rate = rateToBase(fromCode, baseCode);
    if (rate == null) {
      if (fromCode == baseCode) return originalAmount;
      return originalAmount;
    }
    final converted = originalAmount * rate;
    final digits = decimalDigits ?? 2;
    final factor = _pow10(digits);
    return (converted * factor).round() / factor;
  }

  int _pow10(int digits) {
    int result = 1;
    for (int i = 0; i < digits; i++) {
      result *= 10;
    }
    return result;
  }

  String? get rateAsOfLabel {
    if (_cached == null) return null;
    return _cached!.asOf.toIso8601String().substring(0, 10);
  }
}
