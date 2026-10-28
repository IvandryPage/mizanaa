import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'package:mizanaa/models/category_item.dart';
import 'package:mizanaa/utils/icon_options.dart';
import 'package:mizanaa/data/sync/sync_trigger.dart';
import 'package:mizanaa/utils/date_time_utils.dart';
import 'package:mizanaa/utils/uuid.dart';
import 'package:mizanaa/data/local/sqflite_services.dart';

class CategoryRepository {
  static const String incomeGroup = 'income items';
  static const String _prefsInitializedKey = 'categoriesDbInitialized';

  static const List<String> _defaultParentNames = [
    'Food & Beverages',
    'Transport',
    'Personal Development',
    'Shopping',
    'Entertainment',
    'Home',
    'Utility Bills',
    'Health',
    'Gifts & Donations',
    'Kids',
    'OtherExpense',
  ];

  bool _initialized = false;
  final List<String> _parentNames = [];
  final Map<String, List<CategoryItem>> _groups = {};
  Future<void> _writeQueue = Future<void>.value();

  bool get isInitialized => _initialized;

  List<String> get parentExpenseItemNames =>
      List<String>.unmodifiable(_parentNames);

  set parentExpenseItemNames(List<String> names) {
    final filtered = names
        .where((name) => name.isNotEmpty && name != incomeGroup)
        .toSet()
        .toList();
    _parentNames
      ..clear()
      ..addAll(filtered);

    final keep = {...filtered, incomeGroup};
    _groups.removeWhere((group, _) => !keep.contains(group));

    _enqueue(() async {
      final db = DB.database;
      if (db == null) {
        return;
      }
      final now = isoNowUtc();
      final placeholders = List.filled(keep.length, '?').join(',');
      await db.update(
        'categories',
        {'deleted_at': now, 'updated_at': now, 'dirty': 1},
        where:
            'type = ? AND group_name NOT IN ($placeholders) AND deleted_at IS NULL',
        whereArgs: ['expense', ...keep],
      );
      for (var index = 0; index < filtered.length; index++) {
        await db.update(
          'categories',
          {'parent_order': index, 'updated_at': now, 'dirty': 1},
          where: 'group_name = ? AND is_parent = 1 AND deleted_at IS NULL',
          whereArgs: [filtered[index]],
        );
      }
    });
  }

  Future<void> init() async {
    if (_initialized) {
      return;
    }

    await DB.init();
    final prefs = await SharedPreferences.getInstance();

    if (!DB.isOpen) {
      _loadDefaultsIntoCache();
      _initialized = true;
      return;
    }

    await _loadFromCache();
    final alreadyInitialized = prefs.getBool(_prefsInitializedKey) ?? false;

    if (_groups.isEmpty && !alreadyInitialized) {
      final imported = await _importLegacyPreferences(prefs);
      if (!imported) {
        await _seedDefaults(persist: true);
      }
    }

    if (!alreadyInitialized) {
      await prefs.setBool(_prefsInitializedKey, true);
    }

    await DB.backfillCategoryIds();
    _initialized = true;
  }

  List<CategoryItem> getItems(String parentItemName) =>
      List<CategoryItem>.of(_groups[parentItemName] ?? const []);

  List<List<CategoryItem>> getAllExpenseItemsLists() => [
    for (final parentName in _parentNames)
      if (_groups[parentName]?.isNotEmpty ?? false)
        List<CategoryItem>.of(_groups[parentName]!),
  ];

  List<CategoryItem> getParentCategories() => [
    for (final parentName in _parentNames)
      if (_groups[parentName]?.isNotEmpty ?? false) _groups[parentName]!.first,
  ];

  void saveItems(String parentItemName, List<CategoryItem> items) {
    final existing = _groups[parentItemName] ?? const <CategoryItem>[];
    final existingByName = <String, CategoryItem>{};
    for (final item in existing) {
      existingByName.putIfAbsent(item.text, () => item);
    }

    final usedIds = <String>{};
    final normalized = <CategoryItem>[];
    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      final isParent = parentItemName != incomeGroup && index == 0;
      var id = item.id;
      if (id == null || id.isEmpty) {
        id = existingByName[item.text]?.id;
      }
      if (id == null || id.isEmpty || !usedIds.add(id)) {
        id = newUuid();
        usedIds.add(id);
      }

      final iconKey =
          item.iconKey ??
          iconKeyByCodePoint[item.iconCodePoint] ??
          'material_${item.iconCodePoint}';
      normalized.add(
        CategoryItem(
          item.iconCodePoint,
          item.iconFontPackage,
          item.iconFontFamily,
          item.text,
          item.description,
          id: id,
          iconKey: iconKey,
          isParent: isParent,
        ),
      );
    }

    _groups[parentItemName] = normalized;
    if (parentItemName != incomeGroup &&
        !_parentNames.contains(parentItemName)) {
      _parentNames.add(parentItemName);
    }

    _enqueue(() => _replaceGroup(parentItemName, normalized));
  }

  void removeItem(String itemName) {
    _groups.remove(itemName);
    _parentNames.remove(itemName);
    _enqueue(() => _deleteGroup(itemName));
  }

  void seedDefaultsInMemory() {
    _loadDefaultsIntoCache();
    _initialized = true;
  }

  void resetToDefaults({bool dirty = true}) {
    _loadDefaultsIntoCache();
    _enqueue(() => _replaceAllWithCache(dirty: dirty));
  }

  Future<void> reloadFromDatabase() async {
    await flush();
    await _loadFromCache();
    _initialized = true;
  }

  Future<void> flush() => _writeQueue;

  void _loadDefaultsIntoCache() {
    _groups
      ..clear()
      ..addAll(_buildDefaultCategories());
    _parentNames
      ..clear()
      ..addAll(_defaultParentNames);
  }

  Future<void> _seedDefaults({required bool persist}) async {
    _loadDefaultsIntoCache();
    if (persist) {
      await _replaceAllWithCache();
    }
  }

  Future<void> _loadFromCache() async {
    final db = DB.database;
    if (db == null) {
      return;
    }

    final rows = await db.query(
      'categories',
      where: 'deleted_at IS NULL',
      orderBy: 'group_name ASC, sort_order ASC',
    );

    _groups.clear();
    _parentNames.clear();

    for (final row in rows) {
      final item = CategoryItem.fromDbMap(row);
      final group = row['group_name'] as String? ?? incomeGroup;
      _groups.putIfAbsent(group, () => <CategoryItem>[]).add(item);
    }

    final parentRows = await db.query(
      'categories',
      columns: ['group_name'],
      where: 'is_parent = 1 AND type = ? AND deleted_at IS NULL',
      whereArgs: ['expense'],
      orderBy: 'parent_order ASC',
    );
    for (final row in parentRows) {
      final group = row['group_name'] as String?;
      if (group != null && !_parentNames.contains(group)) {
        _parentNames.add(group);
      }
    }

    for (final group in _groups.keys) {
      if (group != incomeGroup && !_parentNames.contains(group)) {
        _parentNames.add(group);
      }
    }
  }

  Future<bool> _importLegacyPreferences(SharedPreferences prefs) async {
    final parentNames = prefs.getStringList('parent expense item names');
    final incomeEncoded = prefs.getStringList(incomeGroup);
    if (parentNames == null && incomeEncoded == null) {
      return false;
    }

    final importedGroups = <String, List<CategoryItem>>{};
    if (incomeEncoded != null) {
      final items = _decodeLegacyItems(
        incomeEncoded,
        incomeGroup,
        isIncome: true,
      );
      if (items.isNotEmpty) {
        importedGroups[incomeGroup] = items;
      }
    }

    final importedParentNames = <String>[];
    for (final parentName in parentNames ?? const <String>[]) {
      final encoded = prefs.getStringList(parentName);
      if (encoded == null) {
        continue;
      }
      final items = _decodeLegacyItems(encoded, parentName);
      if (items.isNotEmpty) {
        importedGroups[parentName] = items;
        importedParentNames.add(parentName);
      }
    }

    final defaults = _buildDefaultCategories();
    if (importedGroups.isEmpty) {
      return false;
    }

    if (!importedGroups.containsKey(incomeGroup)) {
      importedGroups[incomeGroup] = defaults[incomeGroup]!;
    }
    for (final parentName in _defaultParentNames) {
      importedGroups.putIfAbsent(parentName, () => defaults[parentName]!);
      if (!importedParentNames.contains(parentName)) {
        importedParentNames.add(parentName);
      }
    }

    _groups
      ..clear()
      ..addAll(importedGroups);
    _parentNames
      ..clear()
      ..addAll(importedParentNames);

    await _replaceAllWithCache();

    for (final group in importedGroups.keys) {
      await prefs.remove(group);
    }
    await prefs.remove('parent expense item names');
    await prefs.remove(incomeGroup);
    return true;
  }

  List<CategoryItem> _decodeLegacyItems(
    List<String> encodedItems,
    String groupName, {
    bool isIncome = false,
  }) {
    final result = <CategoryItem>[];
    final usedIds = <String>{};

    for (var index = 0; index < encodedItems.length; index++) {
      try {
        final decoded = jsonDecode(encodedItems[index]);
        if (decoded is! Map<String, dynamic>) {
          continue;
        }
        final item = CategoryItem.fromJson(decoded);
        final icon =
            (item.iconFontPackage == null || item.iconFontPackage!.isEmpty)
            ? (iconForKey(item.iconKey) ??
                  iconForKey(iconKeyByCodePoint[item.iconCodePoint]) ??
                  Icons.category_outlined)
            : Icons.category_outlined;
        final id = _uniqueId(
          'legacy:${_slug(groupName)}:${_slug(item.text)}',
          usedIds,
        );

        result.add(
          CategoryItem(
            icon.codePoint,
            icon.fontPackage,
            icon.fontFamily,
            item.text,
            item.description,
            id: id,
            iconKey: iconKeyFor(icon),
            isParent: false,
          ),
        );
      } catch (_) {
        continue;
      }
    }

    if (!isIncome && result.isNotEmpty) {
      var parentIndex = result.indexWhere((item) => item.text == groupName);
      if (parentIndex == -1) {
        parentIndex = 0;
      }
      final parent = result.removeAt(parentIndex);
      result.insert(
        0,
        CategoryItem(
          parent.iconCodePoint,
          parent.iconFontPackage,
          parent.iconFontFamily,
          groupName,
          parent.description,
          id: _uniqueId('legacy:${_slug(groupName)}:parent', usedIds),
          iconKey: parent.iconKey,
          isParent: true,
        ),
      );
    }

    for (var index = 0; index < result.length; index++) {
      result[index] = result[index].copyWith(isParent: !isIncome && index == 0);
    }
    return result;
  }

  String _uniqueId(String base, Set<String> usedIds) {
    if (usedIds.add(base)) {
      return base;
    }
    var suffix = 2;
    while (!usedIds.add('$base:$suffix')) {
      suffix++;
    }
    return '$base:$suffix';
  }

  Future<void> _replaceGroup(
    String groupName,
    List<CategoryItem> items, {
    bool dirty = true,
  }) async {
    final db = DB.database;
    if (db == null) {
      return;
    }

    final now = isoNowUtc();
    final type = groupName == incomeGroup ? 'income' : 'expense';
    final parentOrder = groupName == incomeGroup
        ? 0
        : _parentNames.indexOf(groupName);
    final existingRows = await db.query(
      'categories',
      where: 'group_name = ? AND deleted_at IS NULL',
      whereArgs: [groupName],
    );
    final existingById = {
      for (final row in existingRows) row['id'] as String: row,
    };

    final ids = <String>[];
    String? parentId;
    for (var index = 0; index < items.length; index++) {
      final item = items[index];
      final id = item.id ?? newUuid();
      final isParent = groupName != incomeGroup && index == 0;
      if (isParent) {
        parentId = id;
      }
      final data = <String, Object?>{
        'id': id,
        'name': item.text,
        'type': type,
        'group_name': groupName,
        'parent_id': groupName == incomeGroup || isParent ? null : parentId,
        'is_parent': isParent ? 1 : 0,
        'icon_key': item.iconKey,
        'icon_code_point': item.iconCodePoint,
        'icon_font_package': item.iconFontPackage,
        'icon_font_family': item.iconFontFamily,
        'description': item.description,
        'sort_order': index,
        'parent_order': parentOrder < 0 ? 0 : parentOrder,
        'created_at': existingById[id]?['created_at'] ?? now,
        'updated_at': now,
        'deleted_at': null,
        'dirty': dirty ? 1 : 0,
      };
      await db.insert(
        'categories',
        data,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      ids.add(id);
    }

    if (items.isEmpty) {
      await db.update(
        'categories',
        {'deleted_at': now, 'updated_at': now, 'dirty': dirty ? 1 : 0},
        where: 'group_name = ? AND deleted_at IS NULL',
        whereArgs: [groupName],
      );
      return;
    }

    final placeholders = List.filled(ids.length, '?').join(',');
    await db.update(
      'categories',
      {'deleted_at': now, 'updated_at': now, 'dirty': dirty ? 1 : 0},
      where:
          'group_name = ? AND deleted_at IS NULL AND id NOT IN ($placeholders)',
      whereArgs: [groupName, ...ids],
    );
  }

  Future<void> _deleteGroup(String groupName) async {
    final db = DB.database;
    if (db == null) {
      return;
    }
    final now = isoNowUtc();
    await db.update(
      'categories',
      {'deleted_at': now, 'updated_at': now, 'dirty': 1},
      where: 'group_name = ? AND deleted_at IS NULL',
      whereArgs: [groupName],
    );
  }

  Future<void> _replaceAllWithCache({bool dirty = true}) async {
    final db = DB.database;
    if (db == null) {
      return;
    }
    final now = isoNowUtc();
    await db.update('categories', {
      'deleted_at': now,
      'updated_at': now,
      'dirty': dirty ? 1 : 0,
    }, where: 'deleted_at IS NULL');
    final groups = <String>[..._parentNames, incomeGroup];
    for (final group in groups) {
      final items = _groups[group];
      if (items != null && items.isNotEmpty) {
        await _replaceGroup(group, items, dirty: dirty);
      }
    }
  }

  void _enqueue(Future<void> Function() operation) {
    _writeQueue = _writeQueue
        .then((_) async {
          try {
            await operation();
          } finally {
            SyncTrigger.notifyLocalChange();
          }
        })
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint('CategoryRepository write failed: $error\n$stackTrace');
        });
  }

  Map<String, List<CategoryItem>> _buildDefaultCategories() {
    CategoryItem item(
      String group,
      String name,
      IconData icon, {
      bool isParent = false,
    }) {
      final id = isParent
          ? 'default:${_slug(group)}:parent'
          : 'default:${_slug(group)}:item:${_slug(name)}';
      return CategoryItem(
        icon.codePoint,
        icon.fontPackage,
        icon.fontFamily,
        name,
        '',
        id: id,
        iconKey: iconKeyFor(icon),
        isParent: isParent,
      );
    }

    return {
      incomeGroup: [
        item(incomeGroup, 'Salary', Icons.payments),
        item(incomeGroup, 'InvestmentIncome', Icons.business_center_rounded),
        item(incomeGroup, 'Bonus', Icons.savings),
        item(incomeGroup, 'Side job', Icons.work_outline),
        item(incomeGroup, 'GiftsIncome', Icons.card_giftcard),
        item(incomeGroup, 'OtherIncome', Icons.add_circle_outline),
      ],
      'Food & Beverages': [
        item(
          'Food & Beverages',
          'Food & Beverages',
          Icons.restaurant,
          isParent: true,
        ),
        item('Food & Beverages', 'Food', Icons.lunch_dining),
        item('Food & Beverages', 'Beverages', Icons.local_bar),
        item('Food & Beverages', 'Daily Necessities', Icons.add_shopping_cart),
      ],
      'Transport': [
        item('Transport', 'Transport', Icons.commute, isParent: true),
        item('Transport', 'Fuel', Icons.local_gas_station),
        item('Transport', 'Parking', Icons.local_parking),
        item('Transport', 'Services & Maintenance', Icons.build),
        item('Transport', 'Taxi', Icons.local_taxi_outlined),
      ],
      'Personal Development': [
        item(
          'Personal Development',
          'Personal Development',
          Icons.person,
          isParent: true,
        ),
        item('Personal Development', 'Business', Icons.business),
        item('Personal Development', 'Education', Icons.school),
        item('Personal Development', 'InvestmentExpense', Icons.trending_up),
      ],
      'Shopping': [
        item('Shopping', 'Shopping', Icons.shopping_cart, isParent: true),
        item('Shopping', 'Clothes', Icons.checkroom),
        item('Shopping', 'Accessories', Icons.watch),
        item('Shopping', 'Electronic Devices', Icons.devices),
      ],
      'Entertainment': [
        item(
          'Entertainment',
          'Entertainment',
          Icons.add_photo_alternate_outlined,
          isParent: true,
        ),
        item('Entertainment', 'Movies', Icons.movie_filter),
        item('Entertainment', 'Games', Icons.sports_esports),
        item('Entertainment', 'Music', Icons.library_music),
        item('Entertainment', 'Travel', Icons.airplanemode_active),
      ],
      'Home': [
        item('Home', 'Home', Icons.home, isParent: true),
        item('Home', 'Pets', Icons.pets),
        item('Home', 'Furnishings', Icons.chair),
        item('Home', 'Home Services', Icons.home_repair_service),
        item('Home', 'Mortgage & Rent', Icons.real_estate_agent),
      ],
      'Utility Bills': [
        item(
          'Utility Bills',
          'Utility Bills',
          Icons.receipt_long,
          isParent: true,
        ),
        item('Utility Bills', 'Electricity', Icons.lightbulb_outline),
        item('Utility Bills', 'Internet', Icons.language),
        item('Utility Bills', 'Mobile Phone', Icons.smartphone),
        item('Utility Bills', 'Water', Icons.water_drop),
      ],
      'Health': [
        item('Health', 'Health', Icons.medical_services, isParent: true),
        item('Health', 'Sports', Icons.sports_soccer),
        item('Health', 'Health Insurance', Icons.description),
        item('Health', 'Doctor', Icons.local_hospital),
        item('Health', 'Medicine', Icons.medication),
      ],
      'Gifts & Donations': [
        item(
          'Gifts & Donations',
          'Gifts & Donations',
          Icons.volunteer_activism,
          isParent: true,
        ),
        item('Gifts & Donations', 'GiftsExpense', Icons.card_giftcard),
        item('Gifts & Donations', 'Wedding', Icons.favorite),
        item('Gifts & Donations', 'Funeral', Icons.sentiment_dissatisfied),
        item('Gifts & Donations', 'Charity', Icons.groups),
      ],
      'Kids': [
        item('Kids', 'Kids', Icons.child_care, isParent: true),
        item('Kids', 'Pocket Money', Icons.account_balance_wallet),
        item('Kids', 'Baby Products', Icons.child_friendly),
        item('Kids', 'Babysitter & Daycare', Icons.baby_changing_station),
        item('Kids', 'Tuition', Icons.menu_book),
      ],
      'OtherExpense': [
        item('OtherExpense', 'OtherExpense', Icons.more_horiz, isParent: true),
      ],
    };
  }

  String _slug(String value) {
    final slug = value
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    return slug.isEmpty ? 'item' : slug;
  }
}
