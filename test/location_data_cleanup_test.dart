import 'package:expense_tracker/database_management/sqflite_services.dart';
import 'package:expense_tracker/sync/sync_trigger.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(sqfliteFfiInit);

  test('clears transaction locations and cache and marks rows dirty', () async {
    final database = await databaseFactoryFfi.openDatabase(
      inMemoryDatabasePath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
            CREATE TABLE input (
              id INTEGER PRIMARY KEY,
              place_name TEXT,
              place_id TEXT,
              lat REAL,
              lng REAL,
              updated_at TEXT,
              dirty INTEGER NOT NULL DEFAULT 0
            )
          ''');
          await db.execute('''
            CREATE TABLE place_cache (
              key TEXT PRIMARY KEY,
              label TEXT,
              created_at INTEGER NOT NULL
            )
          ''');
        },
      ),
    );
    addTearDown(database.close);

    await database.insert('input', {
      'id': 1,
      'place_name': 'Cafe',
      'place_id': 'place-1',
      'lat': 1.25,
      'lng': 2.5,
    });
    await database.insert('input', {'id': 2});
    await database.insert('place_cache', {
      'key': '1.2500,2.5000',
      'label': 'Cafe',
      'created_at': 1,
    });

    var syncNotified = false;
    SyncTrigger.onLocalChange = () => syncNotified = true;
    addTearDown(() => SyncTrigger.onLocalChange = null);

    final count = await clearStoredLocationData(database);

    expect(count, 1);
    expect(syncNotified, isTrue);
    final transactions = await database.query('input', orderBy: 'id');
    expect(transactions[0]['place_name'], isNull);
    expect(transactions[0]['place_id'], isNull);
    expect(transactions[0]['lat'], isNull);
    expect(transactions[0]['lng'], isNull);
    expect(transactions[0]['dirty'], 1);
    expect(transactions[0]['updated_at'], isNotNull);
    expect(transactions[1]['dirty'], 0);
    expect(await database.query('place_cache'), isEmpty);
  });
}
