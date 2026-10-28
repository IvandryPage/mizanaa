class RecurringTransaction {
  const RecurringTransaction({
    required this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.category,
    required this.dayOfMonth,
    required this.reminderHour,
    required this.reminderMinute,
    required this.firstDueDate,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.deletedAt,
    this.active = true,
    this.dirty = 1,
  });

  final String id;
  final String type;
  final double amount;
  final String categoryId;
  final String category;
  final String? description;
  final int dayOfMonth;
  final int reminderHour;
  final int reminderMinute;
  final String firstDueDate;
  final bool active;
  final String createdAt;
  final String updatedAt;
  final String? deletedAt;
  final int dirty;

  Map<String, Object?> toLocalMap() => {
    'id': id,
    'type': type,
    'amount': amount,
    'category_id': categoryId,
    'category': category,
    'description': description,
    'day_of_month': dayOfMonth,
    'reminder_hour': reminderHour,
    'reminder_minute': reminderMinute,
    'first_due_date': firstDueDate,
    'active': active ? 1 : 0,
    'created_at': createdAt,
    'updated_at': updatedAt,
    'deleted_at': deletedAt,
    'dirty': dirty,
  };

  factory RecurringTransaction.fromLocalMap(Map<String, Object?> row) =>
      RecurringTransaction(
        id: row['id'] as String,
        type: row['type'] as String,
        amount: (row['amount'] as num).toDouble(),
        categoryId: row['category_id'] as String,
        category: row['category'] as String,
        description: row['description'] as String?,
        dayOfMonth: (row['day_of_month'] as num).toInt(),
        reminderHour: (row['reminder_hour'] as num).toInt(),
        reminderMinute: (row['reminder_minute'] as num).toInt(),
        firstDueDate: row['first_due_date'] as String,
        active: (row['active'] as num).toInt() == 1,
        createdAt: row['created_at'] as String,
        updatedAt: row['updated_at'] as String,
        deletedAt: row['deleted_at'] as String?,
        dirty: (row['dirty'] as num?)?.toInt() ?? 0,
      );

  Map<String, Object?> toRemoteMap() => {
    'type': type,
    'amount': amount,
    'categoryId': categoryId,
    'category': category,
    'description': description,
    'dayOfMonth': dayOfMonth,
    'reminderHour': reminderHour,
    'reminderMinute': reminderMinute,
    'firstDueDate': firstDueDate,
    'active': active,
    'createdAt': createdAt,
    'updatedAt': updatedAt,
    'deletedAt': deletedAt,
  };

  factory RecurringTransaction.fromRemoteMap(
    String id,
    Map<String, dynamic> data,
  ) => RecurringTransaction(
    id: id,
    type: data['type'] as String? ?? 'Expense',
    amount: (data['amount'] as num?)?.toDouble() ?? 0,
    categoryId: data['categoryId'] as String? ?? '',
    category: data['category'] as String? ?? '',
    description: data['description'] as String?,
    dayOfMonth: (data['dayOfMonth'] as num?)?.toInt() ?? 1,
    reminderHour: (data['reminderHour'] as num?)?.toInt() ?? 9,
    reminderMinute: (data['reminderMinute'] as num?)?.toInt() ?? 0,
    firstDueDate: data['firstDueDate'] as String? ?? '',
    active: data['active'] as bool? ?? false,
    createdAt: data['createdAt'] as String? ?? '',
    updatedAt: data['updatedAt'] as String? ?? '',
    deletedAt: data['deletedAt'] as String?,
    dirty: 0,
  );
}

class RecurringOccurrence {
  const RecurringOccurrence({
    required this.id,
    required this.scheduleId,
    required this.periodKey,
    required this.dueDate,
    required this.status,
    required this.updatedAt,
    this.transactionUuid,
    this.dirty = 1,
  });

  final String id;
  final String scheduleId;
  final String periodKey;
  final String dueDate;
  final String status;
  final String? transactionUuid;
  final String updatedAt;
  final int dirty;

  Map<String, Object?> toLocalMap() => {
    'id': id,
    'schedule_id': scheduleId,
    'period_key': periodKey,
    'due_date': dueDate,
    'status': status,
    'transaction_uuid': transactionUuid,
    'updated_at': updatedAt,
    'dirty': dirty,
  };

  factory RecurringOccurrence.fromLocalMap(Map<String, Object?> row) =>
      RecurringOccurrence(
        id: row['id'] as String,
        scheduleId: row['schedule_id'] as String,
        periodKey: row['period_key'] as String,
        dueDate: row['due_date'] as String,
        status: row['status'] as String,
        transactionUuid: row['transaction_uuid'] as String?,
        updatedAt: row['updated_at'] as String,
        dirty: (row['dirty'] as num?)?.toInt() ?? 0,
      );

  Map<String, Object?> toRemoteMap() => {
    'scheduleId': scheduleId,
    'periodKey': periodKey,
    'dueDate': dueDate,
    'status': status,
    'transactionUuid': transactionUuid,
    'updatedAt': updatedAt,
  };

  factory RecurringOccurrence.fromRemoteMap(
    String id,
    Map<String, dynamic> data,
  ) => RecurringOccurrence(
    id: id,
    scheduleId: data['scheduleId'] as String? ?? '',
    periodKey: data['periodKey'] as String? ?? '',
    dueDate: data['dueDate'] as String? ?? '',
    status: data['status'] as String? ?? 'pending',
    transactionUuid: data['transactionUuid'] as String?,
    updatedAt: data['updatedAt'] as String? ?? '',
    dirty: 0,
  );
}

String recurringPeriodKey(DateTime dueDate) =>
    '${dueDate.year}-${dueDate.month.toString().padLeft(2, '0')}';

String recurringOccurrenceId(String scheduleId, DateTime dueDate) =>
    '${scheduleId}_${recurringPeriodKey(dueDate)}';
