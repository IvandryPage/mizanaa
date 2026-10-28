import 'package:flutter/material.dart';

import '../budgets/budget_repository.dart';
import '../classes/constants.dart';
import '../database_management/shared_preferences_services.dart';
import '../localization/methods.dart';

class BudgetSettingsPage extends StatefulWidget {
  const BudgetSettingsPage({super.key});

  @override
  State<BudgetSettingsPage> createState() => _BudgetSettingsPageState();
}

class _BudgetSettingsPageState extends State<BudgetSettingsPage> {
  List<Map<String, dynamic>> _budgets = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final budgets = await BudgetRepository.instance.getBudgets();
    if (!mounted) return;
    setState(() {
      _budgets = budgets;
      _loading = false;
    });
  }

  Future<void> _addBudget() async {
    final cats = <dynamic>[];
    for (final list in categoryRepository.getAllExpenseItemsLists()) {
      if (list.isNotEmpty) {
        cats.add(list.first);
      }
    }
    String? selected;
    final controller = TextEditingController();
    final formKey = GlobalKey<FormState>();
    String period = 'monthly';
    try {
      await showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(getTranslated(context, 'Budget') ?? 'Budget'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  items: [
                    for (final c in cats)
                      DropdownMenuItem(value: c.id, child: Text(c.text)),
                  ],
                  validator: (value) => value == null
                      ? getTranslated(context, 'Please select a category') ??
                            'Please select a category'
                      : null,
                  onChanged: (value) => selected = value,
                  decoration: InputDecoration(
                    labelText: getTranslated(context, 'Category') ?? 'Category',
                  ),
                ),
                DropdownButtonFormField<String>(
                  initialValue: period,
                  items: [
                    DropdownMenuItem(
                      value: 'monthly',
                      child: Text(
                        getTranslated(context, 'Monthly') ?? 'Monthly',
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'weekly',
                      child: Text(getTranslated(context, 'Weekly') ?? 'Weekly'),
                    ),
                  ],
                  onChanged: (value) => period = value ?? 'monthly',
                  decoration: InputDecoration(
                    labelText: getTranslated(context, 'Period') ?? 'Period',
                  ),
                ),
                TextFormField(
                  controller: controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    if (amount == null || !amount.isFinite || amount <= 0) {
                      return getTranslated(context, 'Enter a valid amount') ??
                          'Enter a valid amount';
                    }
                    return null;
                  },
                  decoration: InputDecoration(
                    labelText:
                        getTranslated(context, 'Budget limit') ??
                        'Budget limit',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(getTranslated(context, 'Cancel') ?? 'Cancel'),
            ),
            TextButton(
              onPressed: () async {
                if (formKey.currentState?.validate() != true) return;
                await BudgetRepository.instance.upsertBudget(
                  categoryId: selected!,
                  period: period,
                  limitAmount: double.parse(controller.text.trim()),
                );
                if (!ctx.mounted) return;
                Navigator.pop(ctx);
                await _load();
              },
              child: Text(getTranslated(context, 'Save') ?? 'Save'),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: blue3,
        title: Text(getTranslated(context, 'Budget') ?? 'Budget'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addBudget,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _budgets.isEmpty
          ? Center(
              child: Text(
                getTranslated(context, 'No budget yet') ?? 'No budget yet',
              ),
            )
          : ListView.builder(
              itemCount: _budgets.length,
              itemBuilder: (ctx, i) {
                final budget = _budgets[i];
                final categoryId = budget['category_id'] as String?;
                final categoryName = categoryRepository
                    .getAllExpenseItemsLists()
                    .expand((group) => group)
                    .where((category) => category.id == categoryId)
                    .map((category) => category.text)
                    .firstOrNull;
                final period = budget['period'] as String? ?? 'monthly';
                return ListTile(
                  title: Text(categoryName ?? categoryId ?? ''),
                  subtitle: Text(
                    '${getTranslated(context, period) ?? period} - ${budget['limit_amount']}',
                  ),
                );
              },
            ),
    );
  }
}
