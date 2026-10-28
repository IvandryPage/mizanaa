import 'package:sqflite/sqflite.dart';

import '../database_management/shared_preferences_services.dart';
import '../database_management/sqflite_services.dart';
import '../localization/app_localization.dart';
import '../notifications/notification_service.dart';
import 'budget_repository.dart';

class BudgetService {
  BudgetService._();
  static final BudgetService instance = BudgetService._();

  Future<Database> get _db async {
    if (DB.database == null) {
      await DB.init();
    }
    return DB.database!;
  }

  String _periodKey(DateTime date, String period) {
    if (period == 'monthly') {
      return '${date.year}-${date.month.toString().padLeft(2, '0')}';
    }
    // default weekly simple
    final first = date.subtract(Duration(days: date.weekday - 1));
    return '${first.year}-${first.month.toString().padLeft(2, '0')}-${first.day.toString().padLeft(2, '0')}';
  }

  Map<String, String> _periodBounds(DateTime date, String period) {
    // occurred_at is stored as ISO string (UTC) in DB; use same format for comparison
    if (period == 'monthly') {
      final start = DateTime(date.year, date.month, 1).toUtc();
      final end = DateTime(date.year, date.month + 1, 1).toUtc();
      return {
        'start': start.toIso8601String(),
        'end': end.toIso8601String(),
      };
    }
    // default to weekly (current week starting Monday) if not monthly
    final first = date.subtract(Duration(days: date.weekday - 1));
    final start = DateTime(first.year, first.month, first.day).toUtc();
    final end = start.add(const Duration(days: 7));
    return {
      'start': start.toIso8601String(),
      'end': end.toIso8601String(),
    };
  }

  Future<void> evaluateBudgets({DateTime? onDate}) async {
    final db = await _db;
    final budgets = await BudgetRepository.instance.getBudgets();
    final now = onDate ?? DateTime.now();
    for (final budget in budgets) {
      final budgetId = budget['id'] as String;
      final categoryId = budget['category_id'] as String;
      final period = budget['period'] as String? ?? 'monthly';
      final limit = (budget['limit_amount'] as num).toDouble();
      final periodKey = _periodKey(now, period);
      final bounds = _periodBounds(now, period);

      // compute total spent in period for category
      final rows = await db.rawQuery('''
        SELECT COALESCE(SUM(COALESCE(base_amount, amount)), 0) as total
        FROM input
        WHERE deleted_at IS NULL
        AND type = 'expense'
        AND category_id = ?
        AND occurred_at IS NOT NULL
        AND occurred_at >= ?
        AND occurred_at < ?
      ''', [categoryId, bounds['start'], bounds['end']]);

      final total = (rows.first['total'] as num?)?.toDouble() ?? 0.0;
      if (limit <= 0) continue;
      final pct = (total / limit) * 100.0;
      final lang = sharedPrefs.getString('languageCode') ?? 'en';
      if (pct >= 100.0) {
        if (!await BudgetRepository.instance.hasAlert(budgetId, periodKey, 100)) {
          await NotificationService.instance.showBudgetAlert(
            await AppLocalization.trFor(lang, 'Budget reached'),
            (await AppLocalization.trFor(lang,
                    'Spending in this category reached {percent}% of the budget'))
                .replaceAll('{percent}', pct.toStringAsFixed(0)),
          );
          await BudgetRepository.instance.markAlert(budgetId, periodKey, 100);
        }
      } else if (pct >= 80.0) {
        if (!await BudgetRepository.instance.hasAlert(budgetId, periodKey, 80)) {
          await NotificationService.instance.showBudgetAlert(
            await AppLocalization.trFor(lang, 'Almost reached budget'),
            (await AppLocalization.trFor(lang,
                    'Spending in this category already reached {percent}% of the budget'))
                .replaceAll('{percent}', pct.toStringAsFixed(0)),
          );
          await BudgetRepository.instance.markAlert(budgetId, periodKey, 80);
        }
      }
    }
  }

  Future<double> getWeeklyTotal() async {
    final db = await _db;
    final now = DateTime.now();
    final from = now.subtract(const Duration(days: 7));
    final to = now;
    final rows = await db.rawQuery('''
      SELECT COALESCE(SUM(COALESCE(base_amount, amount)), 0) as total
      FROM input
      WHERE deleted_at IS NULL
      AND type = 'expense'
      AND occurred_at IS NOT NULL
      AND occurred_at >= ?
      AND occurred_at < ?
    ''', [from.toUtc().toIso8601String(), to.toUtc().toIso8601String()]);
    return (rows.first['total'] as num?)?.toDouble() ?? 0.0;
  }
}
