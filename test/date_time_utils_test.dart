import 'package:expense_tracker/utils/date_time_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('parses legacy date and 12-hour time', () {
    final parsed = parseLegacyDateTime('05/03/2024', '01:30 PM');
    expect(parsed, DateTime(2024, 3, 5, 13, 30));
  });

  test('parses 24-hour time and defaults to midnight', () {
    expect(
      parseLegacyDateTime('31/12/2024', '23:59'),
      DateTime(2024, 12, 31, 23, 59),
    );
    expect(parseLegacyDateTime('01/01/2024', null), DateTime(2024));
  });

  test('returns null for invalid dates and times', () {
    expect(parseLegacyDateTime('2024-01-01', '10:00'), isNull);
    expect(parseLegacyDateTime('01/01/2024', '25:00'), isNull);
    expect(legacyDateTimeIso('invalid', '10:00'), isNull);
  });
}
