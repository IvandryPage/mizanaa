import 'package:expense_tracker/classes/recurring_transaction.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('recurring template maps between local and remote representations', () {
    const schedule = RecurringTransaction(
      id: 'schedule-1',
      type: 'Expense',
      amount: 125.5,
      categoryId: 'default:utilities',
      category: 'Utilities',
      description: 'Electricity',
      dayOfMonth: 31,
      reminderHour: 9,
      reminderMinute: 30,
      firstDueDate: '2026-10-31T09:30:00.000',
      createdAt: '2026-10-01T00:00:00.000Z',
      updatedAt: '2026-10-02T00:00:00.000Z',
    );

    final remote = schedule.toRemoteMap();
    final local = RecurringTransaction.fromRemoteMap(
      'schedule-1',
      remote,
    ).toLocalMap();

    expect(local['id'], 'schedule-1');
    expect(local['amount'], 125.5);
    expect(local['day_of_month'], 31);
    expect(local['active'], 1);
    expect(local['dirty'], 0);
  });

  test('occurrence id is stable for the same schedule and month', () {
    expect(
      recurringOccurrenceId('schedule-1', DateTime(2026, 10, 31)),
      recurringOccurrenceId('schedule-1', DateTime(2026, 10, 1)),
    );
    expect(
      recurringOccurrenceId('schedule-1', DateTime(2026, 11, 1)),
      isNot(recurringOccurrenceId('schedule-1', DateTime(2026, 10, 1))),
    );
  });
}
