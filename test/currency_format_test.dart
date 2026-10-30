import 'package:flutter_test/flutter_test.dart';
import 'package:mizanaa/utils/constants.dart';

void main() {
  test('currency symbol placement follows the selected locale', () {
    final usAmount = formatCurrency(1234.5, locale: 'en_US');
    final germanAmount = formatCurrency(1234.5, locale: 'de_DE');

    expect(usAmount, startsWith(r'$'));
    expect(germanAmount, endsWith('€'));
  });
}
