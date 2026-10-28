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
    final budgets = await BudgetRepository.instance.getBudgets(period: 'monthly');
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
    String period = 'monthly';
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(getTranslated(context, 'Budget') ?? 'Budget'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              items: [
                for (final c in cats)
                  DropdownMenuItem(
                    value: c.id,
                    child: Text(c.text ?? ''),
                  )
              ],
              onChanged: (v) => selected = v,
              decoration:
                  InputDecoration(labelText: getTranslated(context, 'Category') ?? 'Category'),
            ),
            DropdownButtonFormField<String>(
              initialValue: period,
              items: [
                DropdownMenuItem(
                    value: 'monthly',
                    child: Text(getTranslated(context, 'Monthly') ?? 'Monthly')),
                DropdownMenuItem(
                    value: 'weekly',
                    child: Text(getTranslated(context, 'Weekly') ?? 'Weekly')),
              ],
              onChanged: (v) => period = v ?? 'monthly',
              decoration:
                  InputDecoration(labelText: getTranslated(context, 'Period') ?? 'Period'),
            ),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: getTranslated(context, 'Budget limit') ?? 'Budget limit'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(getTranslated(context, 'Cancel') ?? 'Cancel')),
          TextButton(
            onPressed: () async {
              if (selected != null && controller.text.isNotEmpty) {
                await BudgetRepository.instance.upsertBudget(
                  categoryId: selected!,
                  period: period,
                  limitAmount: double.tryParse(controller.text) ?? 0,
                );
                if (ctx.mounted) Navigator.pop(ctx);
                _load();
              }
            },
            child: Text(getTranslated(context, 'Save') ?? 'Save'),
          ),
        ],
      ),
    );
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
                  child: Text(getTranslated(context, 'No budget yet') ?? 'No budget yet'))
              : ListView.builder(
                  itemCount: _budgets.length,
                  itemBuilder: (ctx, i) {
                    final b = _budgets[i];
                    return ListTile(
                      title: Text(b['category_id'].toString()),
                      subtitle: Text('${b['period']} - ${b['limit_amount']}'),
                    );
                  },
                ),
    );
  }
}
