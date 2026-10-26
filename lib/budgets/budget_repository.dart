import 'package:sqflite/sqflite.dart';

import '../database_management/sqflite_services.dart';
import '../utils/uuid.dart';

class BudgetRepository {
  BudgetRepository._();
  static final BudgetRepository instance = BudgetRepository._();

  Future<Database> get _db async {
    if (DB.database == null) {
      await DB.init();
    }
    return DB.database!;
  }

  Future<List<Map<String, dynamic>>> getBudgets({String? period}) async {
    final db = await _db;
    if (period != null) {
      return db.query('budgets', where: 'deleted_at IS NULL AND period = ?', whereArgs: [period]);
    }
    return db.query('budgets', where: 'deleted_at IS NULL');
  }

  Future<String> upsertBudget({
    String? id,
    required String categoryId,
    required String period,
    required double limitAmount,
    String? currencyCode,
  }) async {
    final db = await _db;
    final now = DateTime.now().toUtc().toIso8601String();
    final budgetId = id ?? newUuid();
    await db.insert(
      'budgets',
      {
        'id': budgetId,
        'category_id': categoryId,
        'period': period,
        'limit_amount': limitAmount,
        'currency_code': currencyCode,
        'created_at': now,
        'updated_at': now,
        'deleted_at': null,
        'dirty': 1,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    return budgetId;
  }

  Future<void> deleteBudget(String id) async {
    final db = await _db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.update(
      'budgets',
      {'deleted_at': now, 'updated_at': now, 'dirty': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<bool> hasAlert(String budgetId, String periodKey, int threshold) async {
    final db = await _db;
    final res = await db.query(
      'budget_alert_state',
      where: 'budget_id = ? AND period_key = ? AND threshold = ?',
      whereArgs: [budgetId, periodKey, threshold],
    );
    return res.isNotEmpty;
  }

  Future<void> markAlert(String budgetId, String periodKey, int threshold) async {
    final db = await _db;
    final now = DateTime.now().toUtc().toIso8601String();
    await db.insert(
      'budget_alert_state',
      {
        'budget_id': budgetId,
        'period_key': periodKey,
        'threshold': threshold,
        'notified_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }
}
