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
        title: Text(getTranslated(context, 'Budget') ?? 'Anggaran'),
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
              decoration: const InputDecoration(labelText: 'Kategori'),
            ),
            DropdownButtonFormField<String>(
              initialValue: period,
              items: const [
                DropdownMenuItem(value: 'monthly', child: Text('Bulanan')),
                DropdownMenuItem(value: 'weekly', child: Text('Mingguan')),
              ],
              onChanged: (v) => period = v ?? 'monthly',
              decoration: const InputDecoration(labelText: 'Periode'),
            ),
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Batas anggaran'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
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
            child: const Text('Simpan'),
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
        title: Text(getTranslated(context, 'Budget') ?? 'Anggaran'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addBudget,
        child: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _budgets.isEmpty
              ? const Center(child: Text('Belum ada anggaran'))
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
