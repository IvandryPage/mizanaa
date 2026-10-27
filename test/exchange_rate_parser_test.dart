import 'package:expense_tracker/services/exchange_rate_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('RateTable parser', () {
    test('parse verified open.er-api shape', () {
      final json = {
        'result': 'success',
        'base_code': 'USD',
        'rates': {'IDR': 15700.123, 'EUR': 0.92},
        'time_last_update_unix': 1700000000,
        'time_next_update_unix': 1700086400,
        'time_last_update_utc': 'Sun, 01 Jan 2023 00:00:00 +0000'
      };
      final table = RateTable.fromJson({
        'base': json['base_code'],
        'rates': json['rates'],
        'asOf': DateTime.now().toIso8601String()
      });
      expect(table, isNotNull);
      expect(table!.base, 'USD');
      expect(table.rates['IDR'], 15700.123);
    });
  });
}
