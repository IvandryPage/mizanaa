import 'package:expense_tracker/utils/date_time_utils.dart';
import 'package:expense_tracker/utils/monthly_recurrence.dart';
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

  test('monthly due dates clamp to the final day of shorter months', () {
    expect(monthlyDueDate(DateTime(2026, 2), 31), DateTime(2026, 2, 28, 9));
    expect(monthlyDueDate(DateTime(2028, 2), 31), DateTime(2028, 2, 29, 9));
    expect(monthlyDueDate(DateTime(2026, 4), 30), DateTime(2026, 4, 30, 9));
  });

  test('monthly recurrence starts at the next due date after edits', () {
    expect(
      nextMonthlyDueDate(DateTime(2026, 10, 15), 10),
      DateTime(2026, 11, 10, 9),
    );
    expect(
      nextMonthlyDueDate(DateTime(2026, 10, 5), 10),
      DateTime(2026, 10, 10, 9),
    );
  });
}
