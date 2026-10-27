import 'dart:convert';

import 'package:expense_tracker/database_management/sqflite_services.dart';
import 'package:expense_tracker/services/osm_client.dart';
import 'package:sqflite/sqflite.dart';

class PlaceService {
  PlaceService._();
  static final PlaceService instance = PlaceService._();

  String _cacheKey(double lat, double lng) {
    final kLat = (lat * 10000).round() / 10000.0;
    final kLng = (lng * 10000).round() / 10000.0;
    return '${kLat.toStringAsFixed(4)},${kLng.toStringAsFixed(4)}';
  }

  Future<String?> getCached(String key, {int ttlDays = 30, int cap = 200}) async {
    final db = DB.database;
    if (db == null) return null;
    final now = DateTime.now().millisecondsSinceEpoch;
    final ttlMs = ttlDays * 24 * 60 * 60 * 1000;
    final rows = await db.query(
      'place_cache',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final createdAt = rows.first['created_at'] as int?;
    if (createdAt == null || now - createdAt > ttlMs) {
      await db.delete('place_cache', where: 'key = ?', whereArgs: [key]);
      return null;
    }
    return rows.first['label'] as String?;
  }

  Future<void> setCache(String key, String label, {int cap = 200}) async {
    final db = DB.database;
    if (db == null) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    await db.insert(
      'place_cache',
      {'key': key, 'label': label, 'created_at': now},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    final countRows = await db.rawQuery('SELECT COUNT(*) as c FROM place_cache');
    final count = Sqflite.firstIntValue(countRows) ?? 0;
    if (count > cap) {
      final old = await db.query(
        'place_cache',
        orderBy: 'created_at ASC',
        limit: count - cap,
      );
      for (final r in old) {
        final k = r['key'] as String?;
        if (k != null) {
          await db.delete('place_cache', where: 'key = ?', whereArgs: [k]);
        }
      }
    }
  }

  String _buildLabel(Map<String, dynamic> json) {
    final name = json['name'] as String?;
    if (name != null && name.isNotEmpty) {
      return name;
    }
    final address = json['address'] as Map<String, dynamic>?;
    if (address != null) {
      final road = address['road'] ?? address['pedestrian'] ?? address['footway'];
      final suburb = address['suburb'] ?? address['neighbourhood'] ?? address['quarter'];
      final city = address['city'] ?? address['town'] ?? address['village'] ?? address['municipality'];
      final parts = <String>[];
      if (road != null && road.toString().isNotEmpty) parts.add(road.toString());
      if (suburb != null && suburb.toString().isNotEmpty && parts.isEmpty) {
        parts.add(suburb.toString());
      } else if (suburb != null && suburb.toString().isNotEmpty && parts.isNotEmpty) {
        // keep simple
      }
      if (city != null && city.toString().isNotEmpty && parts.isEmpty) {
        parts.add(city.toString());
      }
      if (parts.isNotEmpty) {
        return parts.take(2).join(', ');
      }
    }
    final displayName = json['display_name'] as String?;
    if (displayName != null && displayName.isNotEmpty) {
      // take first part
      final parts = displayName.split(',');
      if (parts.isNotEmpty) return parts.first.trim();
    }
    return '';
  }

  Future<String?> reverseGeocode({
    required double lat,
    required double lng,
    required String acceptLanguage,
  }) async {
    final key = _cacheKey(lat, lng);
    final cached = await getCached(key);
    if (cached != null && cached.isNotEmpty) {
      return cached;
    }

    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': lat.toString(),
      'lon': lng.toString(),
      'zoom': '18',
      'addressdetails': '1',
      'accept-language': acceptLanguage,
    });

    final resp = await OsmClient.instance.get(uri, timeout: const Duration(seconds: 8));
    if (resp == null) return null;
    final body = await OsmClient.instance.readResponse(resp);
    if (body == null || body.isEmpty) return null;
    try {
      final json = jsonDecode(body) as Map<String, dynamic>;
      final label = _buildLabel(json);
      if (label.isNotEmpty) {
        await setCache(key, label);
        return label;
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
