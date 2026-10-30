import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';

import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/utils/constants.dart';
import 'package:mizanaa/widgets/currency_amount.dart';
import 'package:mizanaa/models/recurring_transaction.dart';
import 'package:mizanaa/data/local/category_repository.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';
import 'package:mizanaa/localization/methods.dart';
import 'package:mizanaa/services/recurring_transaction_service.dart';

class RecurringTransactionsPage extends StatefulWidget {
  const RecurringTransactionsPage({super.key});

  @override
  State<RecurringTransactionsPage> createState() =>
      _RecurringTransactionsPageState();
}

class _RecurringTransactionsPageState extends State<RecurringTransactionsPage> {
  List<RecurringTransaction> _schedules = [];
  List<RecurringOccurrence> _pending = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await RecurringTransactionService.instance.refreshDueOccurrences();
    final schedules = await DB.recurringTransactions();
    final pending = await DB.recurringOccurrences(status: 'pending');
    if (!mounted) return;
    setState(() {
      _schedules = schedules;
      _pending = pending;
      _loading = false;
    });
  }

  List<CategoryItem> _categoriesFor(String type) {
    if (type == 'Income') {
      return categoryRepository.getItems(CategoryRepository.incomeGroup);
    }
    return categoryRepository
        .getAllExpenseItemsLists()
        .expand((group) => group)
        .toList();
  }

  Future<void> _editSchedule([RecurringTransaction? existing]) async {
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController(
      text: existing?.amount.toString() ?? '',
    );
    final dayController = TextEditingController(
      text: existing?.dayOfMonth.toString() ?? DateTime.now().day.toString(),
    );
    final descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    var type = existing?.type ?? 'Expense';
    var categoryId = existing?.categoryId;
    var reminderTime = TimeOfDay(
      hour: existing?.reminderHour ?? 9,
      minute: existing?.reminderMinute ?? 0,
    );

    try {
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final categories = _categoriesFor(type)
                .where((category) => category.id != null)
                .toList();
            if (!categories.any((category) => category.id == categoryId)) {
              categoryId = null;
            }
            return AlertDialog(
              title: Text(
                getTranslated(context, 'Recurring transaction') ??
                    'Recurring transaction',
              ),
              content: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: type,
                        decoration: InputDecoration(
                          labelText: getTranslated(context, 'Type') ?? 'Type',
                        ),
                        items: [
                          DropdownMenuItem(
                            value: 'Expense',
                            child: Text(
                              getTranslated(context, 'Expense') ?? 'Expense',
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Income',
                            child: Text(
                              getTranslated(context, 'Income') ?? 'Income',
                            ),
                          ),
                        ],
                        onChanged: (value) => setDialogState(() {
                          type = value ?? 'Expense';
                          categoryId = null;
                        }),
                      ),
                      DropdownButtonFormField<String>(
                        initialValue: categoryId,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated(context, 'Category') ?? 'Category',
                        ),
                        items: [
                          for (final category in categories)
                            DropdownMenuItem(
                              value: category.id,
                              child: Text(category.text),
                            ),
                        ],
                        validator: (value) => value == null
                            ? getTranslated(context, 'Select a category') ??
                                  'Select a category'
                            : null,
                        onChanged: (value) => setDialogState(() {
                          categoryId = value;
                        }),
                      ),
                      TextFormField(
                        controller: amountController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText:
                              getTranslated(context, 'Amount') ?? 'Amount',
                        ),
                        validator: (value) {
                          final amount = double.tryParse(value?.trim() ?? '');
                          if (amount == null ||
                              !amount.isFinite ||
                              amount <= 0) {
                            return getTranslated(
                                  context,
                                  'Enter a valid amount',
                                ) ??
                                'Enter a valid amount';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: dayController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated(context, 'Day of month') ??
                              'Day of month',
                        ),
                        validator: (value) {
                          final day = int.tryParse(value?.trim() ?? '');
                          if (day == null || day < 1 || day > 31) {
                            return getTranslated(
                                  context,
                                  'Enter a day from 1 to 31',
                                ) ??
                                'Enter a day from 1 to 31';
                          }
                          return null;
                        },
                      ),
                      TextFormField(
                        controller: descriptionController,
                        decoration: InputDecoration(
                          labelText:
                              getTranslated(context, 'Description') ??
                              'Description',
                        ),
                      ),
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          getTranslated(context, 'Reminder time') ??
                              'Reminder time',
                        ),
                        trailing: Text(reminderTime.format(context)),
                        onTap: () async {
                          final picked = await showTimePicker(
                            context: context,
                            initialTime: reminderTime,
                          );
                          if (picked != null) {
                            setDialogState(() => reminderTime = picked);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: Text(getTranslated(context, 'Cancel') ?? 'Cancel'),
                ),
                FilledButton(
                  onPressed: () async {
                    if (formKey.currentState?.validate() != true) return;
                    final category = categories.firstWhere(
                      (item) => item.id == categoryId,
                    );
                    await RecurringTransactionService.instance.saveSchedule(
                      id: existing?.id,
                      createdAt: existing?.createdAt,
                      type: type,
                      amount: double.parse(amountController.text.trim()),
                      categoryId: category.id!,
                      category: category.text,
                      description: descriptionController.text,
                      dayOfMonth: int.parse(dayController.text.trim()),
                      reminderHour: reminderTime.hour,
                      reminderMinute: reminderTime.minute,
                    );
                    if (dialogContext.mounted) {
                      Navigator.pop(dialogContext, true);
                    }
                  },
                  child: Text(getTranslated(context, 'Save') ?? 'Save'),
                ),
              ],
            );
          },
        ),
      );
      if (saved == true) await _load();
    } finally {
      amountController.dispose();
      dayController.dispose();
      descriptionController.dispose();
    }
  }

  Future<void> _confirmOccurrence(RecurringOccurrence occurrence) async {
    final confirmed = await RecurringTransactionService.instance
        .confirmOccurrence(occurrence.id);
    if (!mounted) return;
    await _load();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          getTranslated(
                context,
                confirmed
                    ? 'Transaction added'
                    : 'This scheduled transaction was already handled.',
              ) ??
              (confirmed
                  ? 'Transaction added'
                  : 'This scheduled transaction was already handled.'),
        ),
      ),
    );
  }

  Future<void> _skipOccurrence(RecurringOccurrence occurrence) async {
    await RecurringTransactionService.instance.skipOccurrence(occurrence.id);
    await _load();
  }

  Future<void> _deleteSchedule(RecurringTransaction schedule) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          getTranslated(context, 'Delete recurring transaction?') ??
              'Delete recurring transaction?',
        ),
        content: Text(
          getTranslated(
                context,
                'Past transactions will be kept. Future reminders will stop.',
              ) ??
              'Past transactions will be kept. Future reminders will stop.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(getTranslated(context, 'Cancel') ?? 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(getTranslated(context, 'Delete') ?? 'Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await RecurringTransactionService.instance.deleteSchedule(schedule.id);
    await _load();
  }

  String _dueLabel(RecurringOccurrence occurrence) {
    final date = DateTime.parse(occurrence.dueDate);
    return DateFormat(sharedPrefs.dateFormat).format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: blue3,
        title: Text(
          getTranslated(context, 'Recurring transactions') ??
              'Recurring transactions',
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _editSchedule(),
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.only(bottom: 88.h),
              children: [
                if (_pending.isNotEmpty) ...[
                  Padding(
                    padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 8.h),
                    child: Text(
                      getTranslated(context, 'Due for review') ??
                          'Due for review',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  for (final occurrence in _pending)
                    FutureBuilder<RecurringTransaction?>(
                      future: DB.recurringTransaction(occurrence.scheduleId),
                      builder: (context, snapshot) {
                        final schedule = snapshot.data;
                        if (schedule == null) return const SizedBox.shrink();
                        return ListTile(
                          title: Text(schedule.category),
                          subtitle: Text.rich(
                            TextSpan(
                              children: [
                                TextSpan(text: '${_dueLabel(occurrence)} · '),
                                currencyAmountSpan(
                                  amount: schedule.amount,
                                  fontSize: Theme.of(context)
                                      .textTheme
                                      .bodyMedium
                                      ?.fontSize,
                                ),
                              ],
                            ),
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              IconButton(
                                tooltip:
                                    getTranslated(context, 'Skip') ?? 'Skip',
                                onPressed: () => _skipOccurrence(occurrence),
                                icon: const Icon(Icons.skip_next),
                              ),
                              IconButton(
                                tooltip:
                                    getTranslated(context, 'Confirm') ??
                                    'Confirm',
                                onPressed: () => _confirmOccurrence(occurrence),
                                icon: const Icon(Icons.check_circle_outline),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
                Padding(
                  padding: EdgeInsets.fromLTRB(16.w, 20.h, 16.w, 8.h),
                  child: Text(
                    getTranslated(context, 'Schedules') ?? 'Schedules',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                if (_schedules.isEmpty && _pending.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(24.w),
                    child: Text(
                      getTranslated(context, 'No recurring transactions yet') ??
                          'No recurring transactions yet',
                      textAlign: TextAlign.center,
                    ),
                  ),
                for (final schedule in _schedules)
                  ListTile(
                    leading: Icon(
                      schedule.type == 'Income'
                          ? Icons.south_west
                          : Icons.north_east,
                      color: schedule.type == 'Income' ? green : red,
                    ),
                    title: Text(schedule.category),
                    subtitle: Text.rich(
                      TextSpan(
                        children: [
                          currencyAmountSpan(
                            amount: schedule.amount,
                            fontSize: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.fontSize,
                          ),
                          TextSpan(
                            text:
                                ' · ${getTranslated(context, 'Day of month') ?? 'Day of month'} ${schedule.dayOfMonth} · ${TimeOfDay(hour: schedule.reminderHour, minute: schedule.reminderMinute).format(context)}',
                          ),
                        ],
                      ),
                    ),
                    trailing: PopupMenuButton<String>(
                      onSelected: (action) {
                        switch (action) {
                          case 'edit':
                            _editSchedule(schedule);
                          case 'toggle':
                            RecurringTransactionService.instance
                                .setActive(schedule, active: !schedule.active)
                                .then((_) => _load());
                          case 'delete':
                            _deleteSchedule(schedule);
                        }
                      },
                      itemBuilder: (context) => [
                        PopupMenuItem(
                          value: 'edit',
                          child: Text(getTranslated(context, 'Edit') ?? 'Edit'),
                        ),
                        PopupMenuItem(
                          value: 'toggle',
                          child: Text(
                            getTranslated(
                                  context,
                                  schedule.active ? 'Pause' : 'Resume',
                                ) ??
                                (schedule.active ? 'Pause' : 'Resume'),
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Text(
                            getTranslated(context, 'Delete') ?? 'Delete',
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}
