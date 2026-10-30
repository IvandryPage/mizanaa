import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/utils/money.dart';

const String riyalSymbolAsset = 'asset/riyal.png';
const String _riyalFallbackSymbol = 'ر.س';

bool _usesRiyalImage(String code) => code.toUpperCase() == 'SAR';

InlineSpan currencyAmountSpan({
  required double amount,
  TextStyle? style,
  double? imageHeight,
  double? fontSize,
}) {
  final locale = sharedPrefs.appCurrency;
  final code = Money.currentCurrencyCode();
  if (!_usesRiyalImage(code)) {
    return TextSpan(
      text: formatCurrency(amount, locale: locale),
      style: style,
    );
  }
  final effectiveFontSize = fontSize ?? style?.fontSize ?? AppTextSize.body;
  return TextSpan(
    style: style,
    children: [
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: Padding(
          padding: EdgeInsetsDirectional.only(end: 4.w),
          child: _RiyalImage(
            height: imageHeight ?? effectiveFontSize * 1.15,
            fallbackStyle: style,
          ),
        ),
      ),
      TextSpan(text: formatAmount(amount, locale: locale)),
    ],
  );
}

class CurrencyAmount extends StatelessWidget {
  const CurrencyAmount({
    super.key,
    required this.amount,
    this.style,
    this.textAlign,
    this.maxLines,
    this.overflow,
    this.imageHeight,
  });

  final double amount;
  final TextStyle? style;
  final TextAlign? textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? imageHeight;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      currencyAmountSpan(
        amount: amount,
        style: style,
        imageHeight: imageHeight,
      ),
      style: style,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}

class CurrencySymbol extends StatelessWidget {
  const CurrencySymbol({
    super.key,
    required this.currencyCode,
    required this.symbol,
    this.size,
  });

  final String currencyCode;
  final String symbol;
  final double? size;

  @override
  Widget build(BuildContext context) {
    if (!_usesRiyalImage(currencyCode)) {
      return Text(symbol, style: TextStyle(fontSize: size));
    }
    return _RiyalImage(
      height: size ?? AppTextSize.titleLarge,
      fallbackStyle: TextStyle(fontSize: size),
    );
  }
}

class _RiyalImage extends StatelessWidget {
  const _RiyalImage({required this.height, this.fallbackStyle});

  final double height;
  final TextStyle? fallbackStyle;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      riyalSymbolAsset,
      height: height,
      fit: BoxFit.contain,
      semanticLabel: 'Saudi Riyal',
      errorBuilder: (context, error, stackTrace) =>
          Text(_riyalFallbackSymbol, style: fallbackStyle),
    );
  }
}
