import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/services/exchange_rate_service.dart';
import 'package:mizanaa/utils/constants.dart';

class MoneyDisplay {
  final double amount;
  final String text;
  final String numericText;
  final bool converted;
  final bool rateAvailable;
  final String code;

  const MoneyDisplay({
    required this.amount,
    required this.text,
    required this.numericText,
    required this.converted,
    required this.rateAvailable,
    required this.code,
  });
}

class Money {
  static int minorUnits(String code) {
    switch (code.toUpperCase()) {
      case 'IDR':
      case 'JPY':
      case 'KRW':
      case 'VND':
        return 0;
      default:
        return 2;
    }
  }

  static double _round(double value, int digits) {
    var factor = 1;
    for (var i = 0; i < digits; i++) {
      factor *= 10;
    }
    return (value * factor).round() / factor;
  }

  static String _numberText(double value, int digits) {
    return NumberFormat.decimalPatternDigits(
      locale: 'en_US',
      decimalDigits: digits,
    ).format(value);
  }

  static String _currencyText(double value, String locale, String code) {
    return NumberFormat.simpleCurrency(
      locale: locale,
      name: code,
      decimalDigits: minorUnits(code),
    ).format(value);
  }

  static MoneyDisplay display(double amount, String? fromCode) {
    final locale = sharedPrefs.appCurrency;
    final targetCode = currencyCodeFromLocale(locale);
    final source = (fromCode == null || fromCode.trim().isEmpty)
        ? targetCode
        : fromCode.trim().toUpperCase();

    if (source == targetCode) {
      final digits = minorUnits(targetCode);
      return MoneyDisplay(
        amount: amount,
        text: _currencyText(amount, locale, targetCode),
        numericText: _numberText(amount, digits),
        converted: false,
        rateAvailable: true,
        code: targetCode,
      );
    }

    final rate = ExchangeRateService.instance.rateBetween(source, targetCode);
    if (rate == null) {
      final digits = minorUnits(source);
      final rounded = _round(amount, digits);
      return MoneyDisplay(
        amount: amount,
        text: '${_numberText(rounded, digits)} $source',
        numericText: _numberText(rounded, digits),
        converted: false,
        rateAvailable: false,
        code: source,
      );
    }

    final convertedAmount = amount * rate;
    final digits = minorUnits(targetCode);
    return MoneyDisplay(
      amount: convertedAmount,
      text: _currencyText(convertedAmount, locale, targetCode),
      numericText: _numberText(convertedAmount, digits),
      converted: true,
      rateAvailable: true,
      code: targetCode,
    );
  }

  static MoneyDisplay combine(Iterable<MoneyDisplay> items) {
    var total = 0.0;
    var allConverted = true;
    var anyConverted = false;
    final missingCodes = <String>{};

    for (final item in items) {
      total += item.amount;
      if (!item.rateAvailable) {
        allConverted = false;
        missingCodes.add(item.code);
      }
      if (item.converted) {
        anyConverted = true;
      }
    }

    if (allConverted) {
      return display(total, null);
    }

    if (missingCodes.length == 1 && !anyConverted) {
      final code = missingCodes.first;
      final digits = minorUnits(code);
      final rounded = _round(total, digits);
      return MoneyDisplay(
        amount: total,
        text: '${_numberText(rounded, digits)} $code',
        numericText: _numberText(rounded, digits),
        converted: false,
        rateAvailable: false,
        code: code,
      );
    }

    return const MoneyDisplay(
      amount: 0,
      text: '—',
      numericText: '—',
      converted: false,
      rateAvailable: false,
      code: '—',
    );
  }
}

class RateNotice extends StatelessWidget {
  const RateNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final service = ExchangeRateService.instance;
    String? message;

    if (!service.hasCache) {
      message =
          getTranslated(
            context,
            'Rate unavailable, showing original amount',
          ) ??
          'Rate unavailable, showing original amount';
    } else if (!service.isFresh) {
      final asOf = service.rateAsOfLabel;
      if (asOf != null) {
        final prefix =
            getTranslated(context, 'Rates as of') ?? 'Rates as of';
        message = '$prefix $asOf';
      }
    }

    if (message == null) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 11,
          color: Colors.grey,
          fontStyle: FontStyle.italic,
        ),
      ),
    );
  }
}
