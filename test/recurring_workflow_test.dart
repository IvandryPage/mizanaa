import 'package:expense_tracker/classes/recurring_transaction.dart';
import 'package:expense_tracker/database_management/sqflite_services.dart';
import 'package:expense_tracker/services/recurring_transaction_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  late Database database;

  setUp(() async {
    database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE input (
              id INTEGER PRIMARY KEY AUTOINCREMENT,
              uuid TEXT UNIQUE,
              type TEXT,
              amount REAL,
              category TEXT,
              category_id TEXT,
              description TEXT,
              date TEXT,
              time TEXT,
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
          await db.execute('''
            CREATE TABLE recurring_transactions (
              id TEXT PRIMARY KEY,
              type TEXT NOT NULL,
              amount REAL NOT NULL,
              category_id TEXT NOT NULL,
              category TEXT NOT NULL,
              description TEXT,
              day_of_month INTEGER NOT NULL,
              reminder_hour INTEGER NOT NULL,
              reminder_minute INTEGER NOT NULL,
              first_due_date TEXT NOT NULL,
              active INTEGER NOT NULL,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL,
              deleted_at TEXT,
              dirty INTEGER NOT NULL
            )
          ''');
          await db.execute('''
            CREATE TABLE recurring_occurrences (
              id TEXT PRIMARY KEY,
              schedule_id TEXT NOT NULL,
              period_key TEXT NOT NULL,
              due_date TEXT NOT NULL,
              status TEXT NOT NULL,
              transaction_uuid TEXT,
              updated_at TEXT NOT NULL,
              dirty INTEGER NOT NULL,
              UNIQUE(schedule_id, period_key)
            )
          ''');
        },
      ),
    );
    DB.useDatabaseForTesting(database);
  });

  tearDown(() async {
    DB.useDatabaseForTesting(null);
    await database.close();
  });

  test(
    'refresh and confirmation create one transaction per occurrence',
    () async {
      const schedule = RecurringTransaction(
        id: 'salary-schedule',
        type: 'Income',
        amount: 2500,
        categoryId: 'income:salary',
        category: 'Salary',
        dayOfMonth: 10,
        reminderHour: 9,
        reminderMinute: 0,
        firstDueDate: '2026-03-10T09:00:00.000',
        createdAt: '2026-03-01T00:00:00.000Z',
        updatedAt: '2026-03-01T00:00:00.000Z',
      );
      await DB.saveRecurringTransaction(schedule);
      final service = RecurringTransactionService.instance;
      final now = DateTime(2026, 3, 11, 12);

      final firstRefresh = await service.refreshDueOccurrences(now: now);
      final secondRefresh = await service.refreshDueOccurrences(now: now);

      expect(firstRefresh, hasLength(1));
      expect(secondRefresh, hasLength(1));
      expect(await database.query('recurring_occurrences'), hasLength(1));
      expect(await service.confirmOccurrence(firstRefresh.single.id), isTrue);
      expect(await service.confirmOccurrence(firstRefresh.single.id), isFalse);

      final transactions = await database.query('input');
      expect(transactions, hasLength(1));
      expect(
        transactions.single['uuid'],
        'recurring_${firstRefresh.single.id}',
      );
      expect(transactions.single['category_id'], 'income:salary');
      expect(transactions.single['dirty'], 1);
      final occurrence = await DB.recurringOccurrence(firstRefresh.single.id);
      expect(occurrence?.status, 'confirmed');
      expect(occurrence?.transactionUuid, transactions.single['uuid']);
    },
  );
}
