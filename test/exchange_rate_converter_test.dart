import 'package:expense_tracker/services/exchange_rate_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExchangeRateService converter', () {
    test('cross rate and rounding for 0,2,3 decimals', () {
      final service = ExchangeRateService.instance;
      service.cachedTable = RateTable(
        base: 'USD',
        rates: {'USD': 1.0, 'IDR': 15000.0, 'JPY': 150.0, 'EUR': 0.9},
        asOf: DateTime.now(),
      );
      // 0 decimals? JPY has 0
      final jpy = service.convertAmount(10, 'USD', 'JPY', decimalDigits: 0);
      expect(jpy, 1500.0);
      // 2 decimals
      final eur = service.convertAmount(10, 'USD', 'EUR', decimalDigits: 2);
      expect(eur, 9.0);
      // 3 decimals
      final idr = service.convertAmount(1, 'USD', 'IDR', decimalDigits: 3);
      expect(idr, 15000.0);
    });
  });
}
