import 'package:intl/intl.dart';

import 'package:mizanaa/models/input_model.dart';
import 'package:mizanaa/models/recurring_transaction.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';
import 'package:mizanaa/services/notifications/notification_service.dart';
import 'package:mizanaa/utils/date_time_utils.dart';
import 'package:mizanaa/utils/monthly_recurrence.dart';
import 'package:mizanaa/utils/uuid.dart';

class RecurringTransactionService {
  RecurringTransactionService._();
  static final RecurringTransactionService instance =
      RecurringTransactionService._();

  Future<RecurringTransaction> saveSchedule({
    String? id,
    String? createdAt,
    required String type,
    required double amount,
    required String categoryId,
    required String category,
    String? description,
    required int dayOfMonth,
    required int reminderHour,
    required int reminderMinute,
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    final previous = id == null ? null : await DB.recurringTransaction(id);
    final firstDueDate = nextMonthlyDueDate(
      current,
      dayOfMonth,
      hour: reminderHour,
      minute: reminderMinute,
    );
    final timestamp = isoNowUtc();
    final schedule = RecurringTransaction(
      id: id ?? newUuid(),
      type: type,
      amount: amount,
      categoryId: categoryId,
      category: category,
      description: description?.trim().isEmpty == true
          ? null
          : description?.trim(),
      dayOfMonth: dayOfMonth,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
      firstDueDate: firstDueDate.toIso8601String(),
      active: previous?.active ?? true,
      createdAt: previous?.createdAt ?? createdAt ?? timestamp,
      updatedAt: timestamp,
    );
    await DB.saveRecurringTransaction(schedule);
    await refreshNotifications(now: current);
    return schedule;
  }

  Future<void> setActive(
    RecurringTransaction schedule, {
    required bool active,
  }) async {
    final timestamp = isoNowUtc();
    final updated = RecurringTransaction(
      id: schedule.id,
      type: schedule.type,
      amount: schedule.amount,
      categoryId: schedule.categoryId,
      category: schedule.category,
      description: schedule.description,
      dayOfMonth: schedule.dayOfMonth,
      reminderHour: schedule.reminderHour,
      reminderMinute: schedule.reminderMinute,
      firstDueDate: schedule.firstDueDate,
      active: active,
      createdAt: schedule.createdAt,
      updatedAt: timestamp,
    );
    await DB.saveRecurringTransaction(updated);
    await refreshNotifications();
  }

  Future<void> deleteSchedule(String id) async {
    final occurrences = await DB.recurringOccurrences(status: 'pending');
    for (final occurrence in occurrences.where(
      (item) => item.scheduleId == id,
    )) {
      await DB.saveRecurringOccurrence(
        RecurringOccurrence(
          id: occurrence.id,
          scheduleId: occurrence.scheduleId,
          periodKey: occurrence.periodKey,
          dueDate: occurrence.dueDate,
          status: 'skipped',
          updatedAt: isoNowUtc(),
        ),
      );
    }
    await _cancelScheduleNotifications(id);
    await DB.deleteRecurringTransaction(id);
  }

  Future<void> cancelAllNotifications() async {
    final schedules = await DB.recurringTransactions();
    for (final schedule in schedules) {
      await _cancelScheduleNotifications(schedule.id);
    }
  }

  Future<void> deleteAllSchedules() async {
    await cancelAllNotifications();
    await DB.deleteAllRecurringTransactions();
  }

  Future<List<RecurringOccurrence>> refreshDueOccurrences({
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    final currentMonth = DateTime(current.year, current.month);
    final schedules = await DB.recurringTransactions(includeInactive: false);

    for (final schedule in schedules) {
      final firstDue = DateTime.parse(schedule.firstDueDate);
      var month = DateTime(firstDue.year, firstDue.month);
      while (!month.isAfter(currentMonth)) {
        final due = monthlyDueDate(
          month,
          schedule.dayOfMonth,
          hour: schedule.reminderHour,
          minute: schedule.reminderMinute,
        );
        if (!due.isBefore(firstDue) && !due.isAfter(current)) {
          final id = recurringOccurrenceId(schedule.id, due);
          if (await DB.recurringOccurrence(id) == null) {
            await DB.saveRecurringOccurrence(
              RecurringOccurrence(
                id: id,
                scheduleId: schedule.id,
                periodKey: recurringPeriodKey(due),
                dueDate: due.toIso8601String(),
                status: 'pending',
                updatedAt: isoNowUtc(),
              ),
            );
          }
        }
        month = DateTime(month.year, month.month + 1);
      }
    }

    final pending = await DB.recurringOccurrences(status: 'pending');
    return pending
        .where(
          (occurrence) => !DateTime.parse(occurrence.dueDate).isAfter(current),
        )
        .toList();
  }

  Future<bool> confirmOccurrence(String occurrenceId) async {
    final occurrence = await DB.recurringOccurrence(occurrenceId);
    if (occurrence == null || occurrence.status != 'pending') return false;
    final schedule = await DB.recurringTransaction(occurrence.scheduleId);
    if (schedule == null) return false;

    final due = DateTime.parse(occurrence.dueDate);
    final transactionUuid = 'recurring_${occurrence.id}';
    await DB.insert(
      InputModel(
        uuid: transactionUuid,
        type: schedule.type,
        amount: schedule.amount,
        category: schedule.category,
        categoryId: schedule.categoryId,
        description: schedule.description,
        date: DateFormat('dd/MM/yyyy').format(due),
        time: DateFormat('HH:mm').format(due),
        occurredAt: due.toIso8601String(),
        dirty: 1,
      ),
    );
    await DB.saveRecurringOccurrence(
      RecurringOccurrence(
        id: occurrence.id,
        scheduleId: occurrence.scheduleId,
        periodKey: occurrence.periodKey,
        dueDate: occurrence.dueDate,
        status: 'confirmed',
        transactionUuid: transactionUuid,
        updatedAt: isoNowUtc(),
      ),
    );
    return true;
  }

  Future<bool> skipOccurrence(String occurrenceId) async {
    final occurrence = await DB.recurringOccurrence(occurrenceId);
    if (occurrence == null || occurrence.status != 'pending') return false;
    await DB.saveRecurringOccurrence(
      RecurringOccurrence(
        id: occurrence.id,
        scheduleId: occurrence.scheduleId,
        periodKey: occurrence.periodKey,
        dueDate: occurrence.dueDate,
        status: 'skipped',
        updatedAt: isoNowUtc(),
      ),
    );
    return true;
  }

  Future<void> refreshNotifications({DateTime? now}) async {
    final current = now ?? DateTime.now();
    final schedules = await DB.recurringTransactions(includeDeleted: true);
    for (final schedule in schedules) {
      await _cancelScheduleNotifications(schedule.id, now: current);
      if (!schedule.active || schedule.deletedAt != null) continue;

      final firstDue = DateTime.parse(schedule.firstDueDate);
      var month = DateTime(current.year, current.month);
      var scheduledCount = 0;
      while (scheduledCount < 12) {
        final due = monthlyDueDate(
          month,
          schedule.dayOfMonth,
          hour: schedule.reminderHour,
          minute: schedule.reminderMinute,
        );
        if (!due.isBefore(firstDue) && due.isAfter(current)) {
          try {
            await NotificationService.instance.scheduleRecurringReminder(
              id: _notificationId(schedule.id, recurringPeriodKey(due)),
              scheduledAt: due,
            );
          } catch (error) {
            // Keep the schedule even when the OS cannot register a reminder.
          }
          scheduledCount++;
        }
        month = DateTime(month.year, month.month + 1);
      }
    }
  }

  Future<void> _cancelScheduleNotifications(
    String scheduleId, {
    DateTime? now,
  }) async {
    final current = now ?? DateTime.now();
    var month = DateTime(current.year, current.month - 1);
    for (var index = 0; index < 14; index++) {
      final periodKey = recurringPeriodKey(month);
      await NotificationService.instance.cancelRecurringReminder(
        _notificationId(scheduleId, periodKey),
      );
      month = DateTime(month.year, month.month + 1);
    }
  }

  int _notificationId(String scheduleId, String periodKey) {
    var hash = 0x811c9dc5;
    for (final codeUnit in '$scheduleId|$periodKey'.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }
    return hash == 0 ? 1 : hash;
  }
}
