import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/widgets.dart';

import 'package:mizanaa/models/input_model.dart';
import 'package:mizanaa/models/recurring_transaction.dart';
import 'package:mizanaa/data/local/shared_preferences_services.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';
import 'package:mizanaa/services/recurring_transaction_service.dart';
import 'package:mizanaa/data/sync/sync_mappers.dart';
import 'package:mizanaa/data/sync/sync_trigger.dart';

class SyncSnapshot {
  const SyncSnapshot({
    this.isSyncing = false,
    this.isOnline = true,
    this.lastSyncedAt,
    this.error,
    this.pendingChanges = 0,
  });

  final bool isSyncing;
  final bool isOnline;
  final DateTime? lastSyncedAt;
  final String? error;
  final int pendingChanges;
}

class SyncService {
  SyncService._();

  static final SyncService instance = SyncService._();

  final StreamController<SyncSnapshot> _snapshotController =
      StreamController<SyncSnapshot>.broadcast();

  SyncSnapshot _snapshot = const SyncSnapshot();
  String? _uid;
  bool _active = false;
  bool _online = true;
  int _generation = 0;
  bool _queued = false;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _debounceTimer;
  Timer? _periodicTimer;
  AppLifecycleListener? _lifecycleListener;
  Future<void>? _running;
  int _retryAttempt = 0;

  Stream<SyncSnapshot> get snapshots => _snapshotController.stream;
  SyncSnapshot get snapshot => _snapshot;

  FirebaseFirestore get _cloud => FirebaseFirestore.instance;

  Future<void> start(String uid) async {
    if (_active && _uid == uid) {
      _scheduleSync(Duration.zero);
      return;
    }
    if (_active) {
      await stop();
    }

    _uid = uid;
    _active = true;
    _generation++;
    _retryAttempt = 0;
    _snapshot = const SyncSnapshot();
    _emit();

    SyncTrigger.onLocalChange = _scheduleLocalChange;
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen(
      _onConnectivityChanged,
    );
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        _scheduleSync(Duration.zero);
        unawaited(_refreshRecurringSchedules());
      },
    );
    _periodicTimer = Timer.periodic(
      const Duration(minutes: 5),
      (_) => _scheduleSync(Duration.zero),
    );

    try {
      _online = _hasConnection(await Connectivity().checkConnectivity());
    } catch (error) {
      debugPrint('Connectivity check failed: $error');
      _online = true;
    }

    if (!_isCurrent(_generation, uid)) {
      return;
    }

    if (!_online) {
      _update(
        (current) => SyncSnapshot(
          isOnline: false,
          lastSyncedAt: current.lastSyncedAt,
          pendingChanges: current.pendingChanges,
          error: 'Waiting for a connection.',
        ),
      );
      try {
        await _refreshPending();
      } catch (error) {
        debugPrint('[_sync] refreshPending offline start failed: $error');
      }
      return;
    }

    await _runSerialized(initial: true);
  }

  Future<void> stop() async {
    _active = false;
    _generation++;
    _retryAttempt = 0;
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _periodicTimer?.cancel();
    _periodicTimer = null;
    SyncTrigger.onLocalChange = null;

    await _connectivitySubscription?.cancel();
    _connectivitySubscription = null;
    _lifecycleListener?.dispose();
    _lifecycleListener = null;

    final running = _running;
    if (running != null) {
      try {
        await running.timeout(const Duration(seconds: 5));
      } catch (error) {
        debugPrint('Timed out waiting for sync to stop: $error');
      }
    }

    _uid = null;
    _queued = false;
    _snapshot = const SyncSnapshot();
    _emit();
  }

  Future<void> syncNow() => _runSerialized();

  void _scheduleLocalChange() {
    if (_active) {
      unawaited(_refreshPending());
    }
    _scheduleSync(const Duration(seconds: 3));
  }

  void _scheduleSync(Duration delay) {
    if (!_active || _uid == null) {
      return;
    }
    _debounceTimer?.cancel();
    _debounceTimer = Timer(delay, () {
      unawaited(_runSerialized());
    });
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    final wasOnline = _online;
    _online = _hasConnection(results);
    debugPrint('[sync] connectivity changed: online=$_online (was $wasOnline)');
    if (_online && !wasOnline) {
      _update(
        (current) => SyncSnapshot(
          isOnline: true,
          isSyncing: current.isSyncing,
          lastSyncedAt: current.lastSyncedAt,
          pendingChanges: current.pendingChanges,
        ),
      );
      _scheduleSync(const Duration(seconds: 2));
    } else if (!_online) {
      _update(
        (current) => SyncSnapshot(
          isOnline: false,
          isSyncing: false,
          lastSyncedAt: current.lastSyncedAt,
          pendingChanges: current.pendingChanges,
          error: 'Waiting for a connection.',
        ),
      );
    }
  }

  bool _hasConnection(List<ConnectivityResult> results) {
    return results.isNotEmpty && !results.contains(ConnectivityResult.none);
  }

  Future<void> _runSerialized({bool initial = false}) async {
    if (_running != null) {
      _queued = true;
      return _running;
    }

    final run = _performSync(initial: initial);
    _running = run;
    try {
      await run;
    } finally {
      _running = null;
      if (_queued && _active) {
        _queued = false;
        unawaited(_runSerialized());
      }
    }
  }

  Future<void> _performSync({required bool initial}) async {
    final uid = _uid;
    if (!_active || uid == null) {
      return;
    }
    final generation = _generation;

    debugPrint('[sync] start _performSync initial=$initial');

    if (!_online) {
      _update(
        (current) => SyncSnapshot(
          isOnline: false,
          lastSyncedAt: current.lastSyncedAt,
          pendingChanges: current.pendingChanges,
          error: 'Waiting for a connection.',
        ),
      );
      try {
        await _refreshPending();
      } catch (error) {
        debugPrint('[_sync] refreshPending offline failed: $error');
      }
      return;
    }

    _update(
      (current) => SyncSnapshot(
        isOnline: true,
        isSyncing: true,
        lastSyncedAt: current.lastSyncedAt,
        pendingChanges: current.pendingChanges,
      ),
    );

    try {
      await _refreshPending();
      if (!_isCurrent(generation, uid)) {
        return;
      }

      if (!sharedPrefs.hasCompletedInitialSync(uid)) {
        await _initializeUser(uid, generation);
        if (!_isCurrent(generation, uid)) {
          return;
        }
      }

      await _pullCategories(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }
      await _pullTransactions(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }
      final changedSchedules = await _pullRecurringTransactions(
        uid,
        generation,
      );
      if (!_isCurrent(generation, uid)) {
        return;
      }
      await _pullRecurringOccurrences(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }
      await RecurringTransactionService.instance.refreshDueOccurrences();
      if (changedSchedules > 0) {
        await RecurringTransactionService.instance.refreshNotifications();
      }

      await DB.backfillCategoryIds();
      await categoryRepository.reloadFromDatabase();
      if (!_isCurrent(generation, uid)) {
        return;
      }

      await _pushCategories(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }
      await _pushTransactions(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }
      await _pushRecurringTransactions(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }
      await _pushRecurringOccurrences(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }
      await _syncSettings(uid, generation);
      if (!_isCurrent(generation, uid)) {
        return;
      }

      _retryAttempt = 0;
      debugPrint('[sync] end _performSync success');
      _update(
        (current) => SyncSnapshot(
          isOnline: true,
          lastSyncedAt: DateTime.now(),
          pendingChanges: current.pendingChanges,
        ),
      );
    } catch (error, stackTrace) {
      debugPrint('[sync] end _performSync failed initial=$initial: $error');
      debugPrint(stackTrace.toString());
      if (_isCurrent(generation, uid)) {
        _update(
          (current) => SyncSnapshot(
            isOnline: _online,
            lastSyncedAt: current.lastSyncedAt,
            pendingChanges: current.pendingChanges,
            error: _describeError(error),
          ),
        );
        bool isNetworkError = false;
        if (error is FirebaseException) {
          if (error.code == 'unavailable' ||
              error.code == 'network-request-failed') {
            isNetworkError = true;
          }
        } else if (error is TimeoutException) {
          isNetworkError = true;
        }
        if (isNetworkError && _retryAttempt < 5) {
          final delaySeconds = min(5 * (1 << _retryAttempt), 60);
          _retryAttempt++;
          debugPrint(
            '[sync] retrying in ${delaySeconds}s (attempt $_retryAttempt)',
          );
          _scheduleSync(Duration(seconds: delaySeconds));
        }
      }
    } finally {
      if (_isCurrent(generation, uid)) {
        await _refreshPending();
        _update(
          (current) => SyncSnapshot(
            isOnline: current.isOnline,
            isSyncing: false,
            lastSyncedAt: current.lastSyncedAt,
            pendingChanges: current.pendingChanges,
            error: current.error,
          ),
        );
      }
    }
  }

  Future<void> _initializeUser(String uid, int generation) async {
    final hasCloudCategories = await _hasCloudCategories(uid);
    if (!_isCurrent(generation, uid)) {
      return;
    }

    await DB.markAllTransactionsDirty();
    await DB.markAllCategoriesDirty();
    if (hasCloudCategories) {
      await DB.markDefaultCategoriesClean();
    }
    await sharedPrefs.setInitialSyncCompleted(uid);
  }

  Future<bool> _hasCloudCategories(String uid) async {
    final snapshot = await _cloud
        .collection('users')
        .doc(uid)
        .collection('categories')
        .limit(1)
        .get()
        .timeout(const Duration(seconds: 20));
    return snapshot.docs.isNotEmpty;
  }

  Future<void> _pullCategories(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('categories');
    DocumentSnapshot<Map<String, dynamic>>? lastDocument;

    while (true) {
      Query<Map<String, dynamic>> query = collection
          .orderBy('updatedAt')
          .limit(500);
      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }
      final snapshot = await query
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
      if (!_isCurrent(generation, uid)) {
        return;
      }
      if (snapshot.docs.isEmpty) {
        return;
      }

      await DB.applyRemoteCategories([
        for (final document in snapshot.docs)
          {'id': document.id, 'data': document.data()},
      ]);

      lastDocument = snapshot.docs.last;
      if (snapshot.docs.length < 500) {
        return;
      }
    }
  }

  Future<void> _pullTransactions(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('transactions');
    var cursor = sharedPrefs.getLastPullUpdatedAt(uid);

    while (true) {
      Query<Map<String, dynamic>> query = collection
          .orderBy('updatedAt')
          .limit(500);
      if (cursor != null && cursor.isNotEmpty) {
        query = query.startAfter([cursor]);
      }
      final snapshot = await query
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
      if (!_isCurrent(generation, uid)) {
        return;
      }
      if (snapshot.docs.isEmpty) {
        return;
      }

      await DB.applyRemoteTransactions([
        for (final document in snapshot.docs)
          {'id': document.id, 'data': document.data()},
      ]);

      final nextCursor = snapshot.docs.last.data()['updatedAt'] as String?;
      if (nextCursor != null && nextCursor.isNotEmpty) {
        cursor = nextCursor;
        await sharedPrefs.setLastPullUpdatedAt(uid, nextCursor);
      }
      if (snapshot.docs.length < 500) {
        return;
      }
    }
  }

  Future<int> _pullRecurringTransactions(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('recurring_transactions');
    DocumentSnapshot<Map<String, dynamic>>? lastDocument;
    var applied = 0;

    while (true) {
      Query<Map<String, dynamic>> query = collection
          .orderBy('updatedAt')
          .limit(500);
      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }
      final snapshot = await query
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
      if (!_isCurrent(generation, uid) || snapshot.docs.isEmpty) return applied;

      applied += await DB.applyRemoteRecurringTransactions([
        for (final document in snapshot.docs)
          {'id': document.id, 'data': document.data()},
      ]);
      lastDocument = snapshot.docs.last;
      if (snapshot.docs.length < 500) return applied;
    }
  }

  Future<void> _pullRecurringOccurrences(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('recurring_occurrences');
    DocumentSnapshot<Map<String, dynamic>>? lastDocument;

    while (true) {
      Query<Map<String, dynamic>> query = collection
          .orderBy('updatedAt')
          .limit(500);
      if (lastDocument != null) {
        query = query.startAfterDocument(lastDocument);
      }
      final snapshot = await query
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 20));
      if (!_isCurrent(generation, uid) || snapshot.docs.isEmpty) return;

      await DB.applyRemoteRecurringOccurrences([
        for (final document in snapshot.docs)
          {'id': document.id, 'data': document.data()},
      ]);
      lastDocument = snapshot.docs.last;
      if (snapshot.docs.length < 500) return;
    }
  }

  Future<void> _pushCategories(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('categories');

    for (var page = 0; page < 10; page++) {
      final rows = await DB.dirtyCategories(limit: 100);
      if (rows.isEmpty) {
        return;
      }

      final synced = <Map<String, Object?>>[];
      for (final row in rows) {
        if (!_isCurrent(generation, uid)) {
          return;
        }
        final id = row['id'] as String?;
        final localUpdatedAt = row['updated_at'] as String?;
        if (id == null || localUpdatedAt == null) {
          continue;
        }

        final reference = collection.doc(id);
        final pushed = await _cloud.runTransaction<bool>(
          (transaction) async {
            final snapshot = await transaction.get(reference);
            if (snapshot.exists) {
              final remoteData = snapshot.data() ?? <String, dynamic>{};
              if (!shouldPushLocal(
                localUpdatedAt,
                remoteUpdatedAt(remoteData),
              )) {
                return false;
              }
            }
            transaction.set(reference, categoryRowToRemote(row));
            return true;
          },
          timeout: const Duration(seconds: 20),
          maxAttempts: 3,
        );
        if (pushed) {
          synced.add(row);
        }
      }

      await DB.markCategoriesSynced(synced);
      if (!_isCurrent(generation, uid) || synced.isEmpty) {
        return;
      }
    }
  }

  Future<void> _pushTransactions(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('transactions');

    for (var page = 0; page < 10; page++) {
      final models = await DB.dirtyTransactions(limit: 100);
      if (models.isEmpty) {
        return;
      }

      final synced = <InputModel>[];
      for (final model in models) {
        if (!_isCurrent(generation, uid)) {
          return;
        }
        final id = model.uuid;
        final localUpdatedAt = model.updatedAt;
        if (id == null || localUpdatedAt == null) {
          continue;
        }

        final reference = collection.doc(id);
        final pushed = await _cloud.runTransaction<bool>(
          (transaction) async {
            final snapshot = await transaction.get(reference);
            if (snapshot.exists) {
              final remoteData = snapshot.data() ?? <String, dynamic>{};
              if (!shouldPushLocal(
                localUpdatedAt,
                remoteUpdatedAt(remoteData),
              )) {
                return false;
              }
            }
            transaction.set(reference, transactionToRemote(model));
            return true;
          },
          timeout: const Duration(seconds: 20),
          maxAttempts: 3,
        );
        if (pushed) {
          synced.add(model);
        }
      }

      await DB.markTransactionsSynced(synced);
      if (!_isCurrent(generation, uid) || synced.isEmpty) {
        return;
      }
    }
  }

  Future<void> _pushRecurringTransactions(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('recurring_transactions');

    for (var page = 0; page < 10; page++) {
      final rows = await DB.dirtyRecurringTransactions(limit: 100);
      if (rows.isEmpty) return;
      final resolved = <Map<String, Object?>>[];
      for (final row in rows) {
        if (!_isCurrent(generation, uid)) return;
        final id = row['id'] as String?;
        final localUpdatedAt = row['updated_at'] as String?;
        if (id == null || localUpdatedAt == null) continue;
        final reference = collection.doc(id);
        final pushed = await _cloud.runTransaction<bool>(
          (transaction) async {
            final snapshot = await transaction.get(reference);
            if (snapshot.exists) {
              final remoteData = snapshot.data() ?? <String, dynamic>{};
              if (!shouldPushLocal(
                localUpdatedAt,
                remoteUpdatedAt(remoteData),
              )) {
                return false;
              }
            }
            transaction.set(
              reference,
              RecurringTransaction.fromLocalMap(row).toRemoteMap(),
            );
            return true;
          },
          timeout: const Duration(seconds: 20),
          maxAttempts: 3,
        );
        if (pushed) resolved.add(row);
      }
      await DB.markRecurringTransactionsSynced(resolved);
      if (!_isCurrent(generation, uid) || resolved.isEmpty) return;
    }
  }

  Future<void> _pushRecurringOccurrences(String uid, int generation) async {
    final collection = _cloud
        .collection('users')
        .doc(uid)
        .collection('recurring_occurrences');

    for (var page = 0; page < 10; page++) {
      final rows = await DB.dirtyRecurringOccurrences(limit: 100);
      if (rows.isEmpty) return;
      final resolved = <Map<String, Object?>>[];
      for (final row in rows) {
        if (!_isCurrent(generation, uid)) return;
        final id = row['id'] as String?;
        final localUpdatedAt = row['updated_at'] as String?;
        if (id == null || localUpdatedAt == null) continue;
        final reference = collection.doc(id);
        final pushed = await _cloud.runTransaction<bool>(
          (transaction) async {
            final snapshot = await transaction.get(reference);
            if (snapshot.exists) {
              final remoteData = snapshot.data() ?? <String, dynamic>{};
              if (!shouldPushLocal(
                localUpdatedAt,
                remoteUpdatedAt(remoteData),
              )) {
                return false;
              }
            }
            transaction.set(
              reference,
              RecurringOccurrence.fromLocalMap(row).toRemoteMap(),
            );
            return true;
          },
          timeout: const Duration(seconds: 20),
          maxAttempts: 3,
        );
        if (pushed) resolved.add(row);
      }
      await DB.markRecurringOccurrencesSynced(resolved);
      if (!_isCurrent(generation, uid) || resolved.isEmpty) return;
    }
  }

  Future<void> _syncSettings(String uid, int generation) async {
    final reference = _cloud
        .collection('users')
        .doc(uid)
        .collection('settings')
        .doc('app');

    final snapshot = await reference.get().timeout(const Duration(seconds: 20));
    if (!_isCurrent(generation, uid)) {
      return;
    }
    final remoteData = snapshot.data();
    if (remoteData != null) {
      final shouldPull =
          !sharedPrefs.settingsDirty ||
          isRemoteNewer(
            sharedPrefs.settingsUpdatedAt,
            remoteUpdatedAt(remoteData),
          );
      if (shouldPull) {
        await sharedPrefs.applySyncedSettings(remoteData);
        return;
      }
    }

    if (!_isCurrent(generation, uid)) {
      return;
    }
    final localUpdatedAt = sharedPrefs.settingsUpdatedAt;
    final settings = sharedPrefs.syncableSettings;
    final pushed = await _cloud.runTransaction<bool>(
      (transaction) async {
        final current = await transaction.get(reference);
        if (current.exists) {
          final currentData = current.data() ?? <String, dynamic>{};
          final remoteUpdated = remoteUpdatedAt(currentData);
          if (!shouldPushLocal(localUpdatedAt, remoteUpdated)) {
            return false;
          }
        }
        transaction.set(reference, {
          'currency': settings['currency'],
          'dateFormat': settings['dateFormat'],
          'languageCode': settings['languageCode'],
          'updatedAt': localUpdatedAt,
        });
        return true;
      },
      timeout: const Duration(seconds: 20),
      maxAttempts: 3,
    );
    if (pushed) {
      await sharedPrefs.markSettingsSynced(localUpdatedAt);
    }
  }

  Future<int> refreshPending() async {
    await _refreshPending();
    return _snapshot.pendingChanges;
  }

  Future<void> _refreshPending() async {
    final counts = await Future.wait([
      DB.dirtyTransactionCount(),
      DB.dirtyCategoryCount(),
      DB.dirtyRecurringCount(),
    ]);
    final pendingSettings = sharedPrefs.settingsDirty ? 1 : 0;
    _update(
      (current) => SyncSnapshot(
        isOnline: current.isOnline,
        isSyncing: current.isSyncing,
        lastSyncedAt: current.lastSyncedAt,
        pendingChanges: counts[0] + counts[1] + counts[2] + pendingSettings,
        error: current.error,
      ),
    );
  }

  bool _isCurrent(int generation, String uid) {
    return _active && _generation == generation && _uid == uid;
  }

  void _update(SyncSnapshot Function(SyncSnapshot current) update) {
    _snapshot = update(_snapshot);
    _emit();
  }

  void _emit() {
    if (!_snapshotController.isClosed) {
      _snapshotController.add(_snapshot);
    }
  }

  String _describeError(Object error) {
    if (error is FirebaseException) {
      if (error.code == 'unavailable' ||
          error.code == 'network-request-failed') {
        return 'Sync is unavailable. Check your connection.';
      }
      if (error.code == 'permission-denied') {
        return 'You do not have permission to sync this account.';
      }
      return error.message ?? 'Sync failed. Please try again.';
    }
    if (error is TimeoutException) {
      return 'Sync timed out. Please try again.';
    }
    return 'Sync failed. Please try again.';
  }

  Future<void> _refreshRecurringSchedules() async {
    try {
      await RecurringTransactionService.instance.refreshDueOccurrences();
      await RecurringTransactionService.instance.refreshNotifications();
    } catch (error) {
      debugPrint('Recurring schedule refresh failed: $error');
    }
  }
}
