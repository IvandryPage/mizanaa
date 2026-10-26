import 'dart:async';

import 'package:flutter/material.dart';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../classes/input_model.dart';
import '../utils/date_time_utils.dart';
import '../utils/uuid.dart';

abstract class DB {
  static Database? _db;
  static int get _version => 2;

  static Database? get database => _db;
  static bool get isOpen => _db != null;

  static Future<void> init() async {
    if (_db != null) {
      return;
    }
    try {
      var databasesPath = await getDatabasesPath();
      String path = p.join(databasesPath, 'money_crud.db');
      _db = await openDatabase(path,
          version: _version,
          onCreate: _onCreate,
          onUpgrade: _onUpgrade,
          onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      });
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
        base_amount REAL,
        lat REAL,
        lng REAL,
        place_name TEXT,
        place_id TEXT
      )
    ''');
    await db.execute(
        'CREATE UNIQUE INDEX IF NOT EXISTS idx_input_uuid ON input(uuid)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_input_occurred_at ON input(occurred_at)');
    await _createSecondaryTables(db);
  }

  static Future<void> _onUpgrade(
      Database db, int oldVersion, int newVersion) async {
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
        await db.execute('ALTER TABLE input ADD COLUMN ${entry.key} ${entry.value}');
      }

      final rows = await db.query('input');
      for (final row in rows) {
        final now = isoNowUtc();
        final occurredAt = legacyDateTimeIso(
                row['date'] as String?, row['time'] as String?) ??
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
          'CREATE UNIQUE INDEX IF NOT EXISTS idx_input_uuid ON input(uuid)');
      await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_input_occurred_at ON input(occurred_at)');
      await _createSecondaryTables(db);
    }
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
        'CREATE INDEX IF NOT EXISTS idx_categories_group ON categories(group_name, sort_order)');
    await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_categories_dirty ON categories(dirty)');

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
        'CREATE INDEX IF NOT EXISTS idx_budgets_category ON budgets(category_id)');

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
  }

  static Future<List<InputModel>> inputModelList() async {
    List<Map<String, dynamic>> inputList = await _db!
        .query('input', where: 'deleted_at IS NULL', orderBy: 'id ASC');
    return inputList.map((item) => InputModel.fromMap(item)).toList();
  }

  static Future<int> insert(InputModel model) async {
    final now = isoNowUtc();
    final data = model.toMap();
    data['uuid'] = model.uuid ?? newUuid();
    data['occurred_at'] = model.occurredAt ??
        legacyDateTimeIso(model.date, model.time) ??
        now;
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

    return await _db!.update(
      'input',
      data,
      where: 'id = ?',
      whereArgs: [model.id],
    );
  }

  static Future<int> delete(int id) async {
    final now = isoNowUtc();
    return await _db!.update(
      'input',
      {'deleted_at': now, 'updated_at': now, 'dirty': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> deleteAll() async => await _db!.delete('input');

  static Future<int> backfillCategoryIds() async {
    if (_db == null) {
      return 0;
    }
    return _db!.rawUpdate('''
      UPDATE input
      SET category_id = (
        SELECT categories.id
        FROM categories
        WHERE categories.name = input.category
          AND categories.type = LOWER(input.type)
          AND categories.deleted_at IS NULL
        LIMIT 1
      ), dirty = 1
      WHERE category_id IS NULL
        AND deleted_at IS NULL
        AND category IS NOT NULL
    ''');
  }
}
