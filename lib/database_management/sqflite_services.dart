import 'dart:async';

import 'package:flutter/material.dart';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../classes/input_model.dart';
import '../sync/sync_mappers.dart';
import '../sync/sync_trigger.dart';
import '../utils/date_time_utils.dart';
import '../utils/uuid.dart';

Future<int> clearStoredLocationData(Database database) async {
  final rowsUpdated = await database.transaction((transaction) async {
    final rows = await transaction.update(
      'input',
      {
        'place_name': null,
        'place_id': null,
        'lat': null,
        'lng': null,
        'updated_at': isoNowUtc(),
        'dirty': 1,
      },
      where: 'place_name IS NOT NULL OR place_id IS NOT NULL OR lat IS NOT NULL OR lng IS NOT NULL',
    );
    await transaction.delete('place_cache');
    return rows;
  });

  if (rowsUpdated > 0) {
    SyncTrigger.notifyLocalChange();
  }
  return rowsUpdated;
}

abstract class DB {
  static Database? _db;
  static int get _version => 4;

  static Database? get database => _db;
  static bool get isOpen => _db != null;

  static Future<void> init() async {
    if (_db != null) {
      return;
    }
    try {
      var databasesPath = await getDatabasesPath();
      String path = p.join(databasesPath, 'money_crud.db');
      _db = await openDatabase(
        path,
        version: _version,
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
        },
      );
    } catch (ex) {
      debugPrint(ex.toString());
    }
  }

  static Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE input (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT,
        amount REAL,
        category TEXT,
        description TEXT,
        date TEXT,
        time TEXT,
        uuid TEXT,
        category_id TEXT,
        occurred_at TEXT,
        created_at TEXT,
        updated_at TEXT,
        deleted_at TEXT,
        dirty INTEGER NOT NULL DEFAULT 0,
        currency_code TEXT,
        exchange_rate REAL,
        rate_date TEXT,
        base_amount REAL,
        rate_source TEXT,
        lat REAL,
        lng REAL,
        place_name TEXT,
        place_id TEXT
      )
    ''');
    await db.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_input_uuid ON input(uuid)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_input_occurred_at ON input(occurred_at)',
    );
    await _createSecondaryTables(db);
  }

  static Future<void> _onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    if (oldVersion < 2) {
      const columns = {
        'uuid': 'TEXT',
        'category_id': 'TEXT',
        'occurred_at': 'TEXT',
        'created_at': 'TEXT',
        'updated_at': 'TEXT',
        'deleted_at': 'TEXT',
        'dirty': 'INTEGER NOT NULL DEFAULT 0',
        'currency_code': 'TEXT',
        'exchange_rate': 'REAL',
        'base_amount': 'REAL',
        'lat': 'REAL',
        'lng': 'REAL',
        'place_name': 'TEXT',
        'place_id': 'TEXT',
      };
      for (final entry in columns.entries) {
        try {
          await db.execute(
            'ALTER TABLE input ADD COLUMN ${entry.key} ${entry.value}',
          );
        } catch (_) {}
      }

      final rows = await db.query('input');
      for (final row in rows) {
        final now = isoNowUtc();
        final occurredAt =
            legacyDateTimeIso(row['date'] as String?, row['time'] as String?) ??
            now;
        await db.update(
          'input',
          {
            'uuid': newUuid(),
            'occurred_at': occurredAt,
            'created_at': now,
            'updated_at': now,
            'dirty': 1,
            'base_amount': row['amount'],
          },
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }

      await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_input_uuid ON input(uuid)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_input_occurred_at ON input(occurred_at)',
      );
      await _createSecondaryTables(db);
    }
    if (oldVersion < 3) {
      const columns = {'place_name': 'TEXT', 'lat': 'REAL', 'lng': 'REAL'};
      for (final entry in columns.entries) {
        try {
          await db.execute(
            'ALTER TABLE input ADD COLUMN ${entry.key} ${entry.value}',
          );
        } catch (_) {}
      }
      await db.execute('''
        CREATE TABLE IF NOT EXISTS place_cache (
          key TEXT PRIMARY KEY,
          label TEXT,
          created_at INTEGER NOT NULL
        )
      ''');
    }
    if (oldVersion < 4) {
      const columns = {
        'currency_code': 'TEXT',
        'exchange_rate': 'REAL',
        'rate_date': 'TEXT',
        'base_amount': 'REAL',
        'rate_source': 'TEXT',
      };
      for (final entry in columns.entries) {
        try {
          await db.execute(
            'ALTER TABLE input ADD COLUMN ${entry.key} ${entry.value}',
          );
        } catch (_) {}
      }
      final rows = await db.query('input');
      String baseCurrency = 'USD';
      try {
        final prefs = await SharedPreferences.getInstance();
        final appCur = prefs.getString('appCurrency');
        if (appCur != null && appCur.isNotEmpty) {
          // try to derive code
          try {
            final format = NumberFormat.simpleCurrency(locale: appCur);
            baseCurrency = format.currencyName ?? appCur;
          } catch (_) {
            baseCurrency = appCur.split('_').last;
            if (baseCurrency.length != 3) {
              // fallback
            }
          }
        }
      } catch (_) {}
      for (final row in rows) {
        final amt = row['amount'] as num?;
        final date = row['date'] as String?;
        await db.update(
          'input',
          {
            'currency_code': baseCurrency,
            'exchange_rate': 1.0,
            'rate_date': date,
            'base_amount': amt,
            'rate_source': 'identity',
          },
          where: 'id = ?',
          whereArgs: [row['id']],
        );
      }
    }
    await _createSecondaryTables(db);
  }

  static Future<void> _createSecondaryTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS categories (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL,
        group_name TEXT NOT NULL,
        parent_id TEXT,
        is_parent INTEGER NOT NULL DEFAULT 0,
        icon_key TEXT,
        icon_code_point INTEGER NOT NULL DEFAULT 0,
        icon_font_package TEXT,
        icon_font_family TEXT,
        description TEXT,
        sort_order INTEGER NOT NULL DEFAULT 0,
        parent_order INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        dirty INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_categories_group ON categories(group_name, sort_order)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_categories_dirty ON categories(dirty)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS budgets (
        id TEXT PRIMARY KEY,
        category_id TEXT NOT NULL,
        period TEXT NOT NULL,
        limit_amount REAL NOT NULL,
        currency_code TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL,
        deleted_at TEXT,
        dirty INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_budgets_category ON budgets(category_id)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS budget_alert_state (
        budget_id TEXT NOT NULL,
        period_key TEXT NOT NULL,
        threshold INTEGER NOT NULL,
        notified_at TEXT NOT NULL,
        PRIMARY KEY (budget_id, period_key, threshold)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS reminder_settings (
        id TEXT PRIMARY KEY,
        daily_enabled INTEGER NOT NULL DEFAULT 0,
        daily_time TEXT,
        weekly_enabled INTEGER NOT NULL DEFAULT 0,
        weekly_day INTEGER,
        weekly_time TEXT,
        updated_at TEXT NOT NULL,
        dirty INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS place_cache (
        key TEXT PRIMARY KEY,
        label TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<List<InputModel>> inputModelList() async {
    List<Map<String, dynamic>> inputList = await _db!.query(
      'input',
      where: 'deleted_at IS NULL',
      orderBy: 'id ASC',
    );
    return inputList.map((item) => InputModel.fromMap(item)).toList();
  }

  static Future<int> insert(InputModel model) async {
    final now = isoNowUtc();
    final data = model.toMap();
    data['uuid'] = model.uuid ?? newUuid();
    data['occurred_at'] =
        model.occurredAt ?? legacyDateTimeIso(model.date, model.time) ?? now;
    data['created_at'] = model.createdAt ?? now;
    data['updated_at'] = now;
    data['dirty'] = 1;
    data['base_amount'] = model.baseAmount ?? model.amount;

    final id = await _db!.insert(
      'input',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    model.id ??= id;
    model.uuid = data['uuid'] as String?;
    model.occurredAt = data['occurred_at'] as String?;
    model.createdAt = data['created_at'] as String?;
    model.updatedAt = data['updated_at'] as String?;
    SyncTrigger.notifyLocalChange();
    return id;
  }

  static Future<int> update(InputModel model) async {
    if (model.id == null) {
      return 0;
    }
    final data = model.toMap();
    data.remove('id');
    data.remove('created_at');

    if (data['uuid'] == null) {
      data.remove('uuid');
    }
    if (data['occurred_at'] == null) {
      final occurredAt = legacyDateTimeIso(model.date, model.time);
      if (occurredAt == null) {
        data.remove('occurred_at');
      } else {
        data['occurred_at'] = occurredAt;
      }
    }
    if (data['base_amount'] == null && model.amount != null) {
      data['base_amount'] = model.amount;
    }
    data['updated_at'] = isoNowUtc();
    data['dirty'] = 1;

    final rows = await _db!.update(
      'input',
      data,
      where: 'id = ?',
      whereArgs: [model.id],
    );
    SyncTrigger.notifyLocalChange();
    return rows;
  }

  static Future<int> clearAllLocations() async {
    if (_db == null) {
      await init();
    }
    final database = _db;
    if (database == null) return 0;
    return clearStoredLocationData(database);
  }

  static Future<int> delete(int id) async {
    final now = isoNowUtc();
    final rows = await _db!.update(
      'input',
      {'deleted_at': now, 'updated_at': now, 'dirty': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
    SyncTrigger.notifyLocalChange();
    return rows;
  }

  static Future<int> deleteAll() async {
    final now = isoNowUtc();
    final rows = await _db!.update('input', {
      'deleted_at': now,
      'updated_at': now,
      'dirty': 1,
    });
    SyncTrigger.notifyLocalChange();
    return rows;
  }

  static Future<int> backfillCategoryIds() async {
    if (_db == null) {
      return 0;
    }
    return _db!.rawUpdate(
      '''
      UPDATE input
      SET category_id = (
        SELECT categories.id
        FROM categories
        WHERE categories.name = input.category
          AND categories.type = LOWER(input.type)
          AND categories.deleted_at IS NULL
        LIMIT 1
      ), dirty = 1, updated_at = ?
      WHERE category_id IS NULL
        AND deleted_at IS NULL
        AND category IS NOT NULL
        AND EXISTS (
          SELECT 1
          FROM categories
          WHERE categories.name = input.category
            AND categories.type = LOWER(input.type)
            AND categories.deleted_at IS NULL
        )
    ''',
      [isoNowUtc()],
    );
  }

  static Future<List<InputModel>> dirtyTransactions({int limit = 100}) async {
    if (_db == null) {
      return const [];
    }
    final rows = await _db!.query(
      'input',
      where: 'dirty = 1',
      orderBy: 'updated_at ASC',
      limit: limit,
    );
    return rows.map(InputModel.fromMap).toList();
  }

  static Future<List<Map<String, Object?>>> dirtyCategories({
    int limit = 100,
  }) async {
    if (_db == null) {
      return const [];
    }
    return _db!.query(
      'categories',
      where: 'dirty = 1',
      orderBy: 'updated_at ASC',
      limit: limit,
    );
  }

  static Future<void> markTransactionsSynced(List<InputModel> models) async {
    if (_db == null || models.isEmpty) {
      return;
    }
    final batch = _db!.batch();
    for (final model in models) {
      if (model.id == null || model.updatedAt == null) {
        continue;
      }
      batch.update(
        'input',
        {'dirty': 0},
        where: 'id = ? AND updated_at = ?',
        whereArgs: [model.id, model.updatedAt],
      );
    }
    await batch.commit(noResult: true);
  }

  static Future<void> markCategoriesSynced(
    List<Map<String, Object?>> rows,
  ) async {
    if (_db == null || rows.isEmpty) {
      return;
    }
    final batch = _db!.batch();
    for (final row in rows) {
      final id = row['id'] as String?;
      final updatedAt = row['updated_at'] as String?;
      if (id == null || updatedAt == null) {
        continue;
      }
      batch.update(
        'categories',
        {'dirty': 0},
        where: 'id = ? AND updated_at = ?',
        whereArgs: [id, updatedAt],
      );
    }
    await batch.commit(noResult: true);
  }

  static Future<void> markAllTransactionsDirty() async {
    await _db?.update('input', {'dirty': 1});
  }

  static Future<void> markAllCategoriesDirty() async {
    await _db?.update('categories', {'dirty': 1});
  }

  static Future<void> markDefaultCategoriesClean() async {
    await _db?.update(
      'categories',
      {'dirty': 0, 'updated_at': '1970-01-01T00:00:00.000Z'},
      where:
          "deleted_at IS NULL AND (id LIKE 'default:%' OR id LIKE 'legacy:%')",
    );
  }

  static Future<int> dirtyTransactionCount() async {
    if (_db == null) {
      return 0;
    }
    final result = await _db!.rawQuery(
      'SELECT COUNT(*) AS count FROM input WHERE dirty = 1',
    );
    return (result.first['count'] as num?)?.toInt() ?? 0;
  }

  static Future<int> dirtyCategoryCount() async {
    if (_db == null) {
      return 0;
    }
    final result = await _db!.rawQuery(
      'SELECT COUNT(*) AS count FROM categories WHERE dirty = 1',
    );
    return (result.first['count'] as num?)?.toInt() ?? 0;
  }

  static Future<void> applyRemoteTransactions(
    List<Map<String, dynamic>> documents,
  ) async {
    if (_db == null || documents.isEmpty) {
      return;
    }

    final batch = _db!.batch();
    for (final document in documents) {
      final id = document['id'] as String?;
      final data = document['data'] as Map<String, dynamic>?;
      if (id == null || data == null) {
        continue;
      }

      final remote = transactionFromRemote(id, data);
      final local = await _db!.query(
        'input',
        columns: ['id', 'updated_at'],
        where: 'uuid = ?',
        whereArgs: [id],
        limit: 1,
      );
      final localUpdatedAt = local.isEmpty
          ? null
          : local.first['updated_at'] as String?;
      if (local.isNotEmpty &&
          !isRemoteNewer(localUpdatedAt, remote.updatedAt)) {
        continue;
      }

      final localMap = remote.toMap()
        ..remove('id')
        ..['uuid'] = id
        ..['dirty'] = 0;
      if (local.isEmpty) {
        batch.insert('input', localMap);
      } else {
        batch.update(
          'input',
          localMap,
          where: 'id = ?',
          whereArgs: [local.first['id']],
        );
      }
    }

    await batch.commit(noResult: true);
  }

  static Future<void> applyRemoteCategories(
    List<Map<String, dynamic>> documents,
  ) async {
    if (_db == null || documents.isEmpty) {
      return;
    }

    final batch = _db!.batch();
    for (final document in documents) {
      final id = document['id'] as String?;
      final data = document['data'] as Map<String, dynamic>?;
      if (id == null || data == null) {
        continue;
      }

      final local = await _db!.query(
        'categories',
        columns: ['id', 'updated_at'],
        where: 'id = ?',
        whereArgs: [id],
        limit: 1,
      );
      final localUpdatedAt = local.isEmpty
          ? null
          : local.first['updated_at'] as String?;
      if (local.isNotEmpty &&
          !isRemoteNewer(localUpdatedAt, data['updatedAt'] as String?)) {
        continue;
      }

      batch.insert(
        'categories',
        categoryRemoteToLocal(id, data),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }

    await batch.commit(noResult: true);
  }

  static Future<void> clearLocalUserData() async {
    if (_db == null) {
      return;
    }
    await _db!.delete('input');
    await _db!.delete('categories');
    await _db!.delete('budgets');
    await _db!.delete('budget_alert_state');
    await _db!.delete('reminder_settings');
  }
}
