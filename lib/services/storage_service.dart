import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/incident.dart';
import 'sqlite_helper.dart';

class StorageService {
  static const String _authKey = 'isLoggedIn';
  static const String _incidentsKey = 'incidents_history';
  static const String _themeLegacyBoolKey = 'isDarkMode';
  static const String _themeModeKey = 'themeMode';
  static const String _langKey = 'isBangla';

  // Auth State
  static Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_authKey) ?? false;
  }

  static Future<void> setLoginState(bool state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_authKey, state);
  }

  // Incident History
  static Future<void> saveIncident(Map<String, dynamic> incident) async {
    // Migrate to SQLite: accept incoming map and insert
    try {
      final userId = incident['userId'] ?? 'unknown_user';
      final tsRaw = incident['timestamp'];
      int tsMillis;
      if (tsRaw is int) {
        tsMillis = tsRaw;
      } else if (tsRaw is String) {
        tsMillis = DateTime.tryParse(tsRaw)?.millisecondsSinceEpoch ??
            DateTime.now().millisecondsSinceEpoch;
      } else {
        tsMillis = DateTime.now().millisecondsSinceEpoch;
      }

      final inc = Incident(
        type: incident['type'] ?? '',
        description: incident['description'] ?? '',
        imageUrl: incident['imageUrl'] as String?,
        lat: incident['lat'] != null
            ? (incident['lat'] as num).toDouble()
            : null,
        lng: incident['lng'] != null
            ? (incident['lng'] as num).toDouble()
            : null,
        timestampMillis: tsMillis,
        userId: userId,
      );

      await SqliteHelper().insertIncident(inc);
    } catch (e) {
      debugPrint(
          'SQLite saveIncident failed, falling back to SharedPreferences: $e');
      final prefs = await SharedPreferences.getInstance();
      List<String> incidents = prefs.getStringList(_incidentsKey) ?? [];
      incidents.add(jsonEncode(incident));
      await prefs.setStringList(_incidentsKey, incidents);
    }
  }

  static Future<List<Map<String, dynamic>>> getIncidents() async {
    try {
      // For now return all incidents for a mock user or caller should filter.
      // We will return every incident as Map to keep compatibility.
      // If you need user-scoped results, use getIncidentsForUser(userId) on SqliteHelper.
      final db = SqliteHelper();
      // If no userId known here, return all rows by querying with empty userId filter
      // We'll query all rows and convert.
      final database = await db.database;
      final rows = await database.query('incidents', orderBy: 'timestamp DESC');
      return rows.map((r) {
        // Convert timestamp to ISO string for backwards compatibility
        final ts = r['timestamp'] as int?;
        final tsStr = ts != null
            ? DateTime.fromMillisecondsSinceEpoch(ts).toIso8601String()
            : null;
        return {
          'id': r['id'].toString(),
          'type': r['type'],
          'description': r['description'],
          'imageUrl': r['imageUrl'],
          'lat': r['lat'],
          'lng': r['lng'],
          'timestamp': tsStr,
          'userId': r['userId'],
        };
      }).toList();
    } catch (e) {
      debugPrint(
          'SQLite getIncidents failed, falling back to SharedPreferences: $e');
      final prefs = await SharedPreferences.getInstance();
      List<String> incidents = prefs.getStringList(_incidentsKey) ?? [];
      return incidents
          .map((e) => jsonDecode(e) as Map<String, dynamic>)
          .toList();
    }
  }

  static Future<List<Map<String, dynamic>>> getIncidentsForUser(
      String userId) async {
    try {
      final rows = await SqliteHelper().getIncidentsForUser(userId);
      return rows.map((r) {
        final tsStr = DateTime.fromMillisecondsSinceEpoch(r.timestampMillis)
            .toIso8601String();
        return {
          'id': r.id?.toString(),
          'type': r.type,
          'description': r.description,
          'imageUrl': r.imageUrl,
          'lat': r.lat,
          'lng': r.lng,
          'timestamp': tsStr,
          'userId': r.userId,
        };
      }).toList();
    } catch (e) {
      debugPrint('getIncidentsForUser failed: $e');
      return [];
    }
  }

  static Future<void> deleteIncident(int id) async {
    try {
      await SqliteHelper().deleteIncident(id);
      debugPrint('Incident deleted: $id');
    } catch (e) {
      debugPrint('deleteIncident failed: $e');
    }
  }

  // Settings
  static Future<bool> isDarkMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_themeLegacyBoolKey) ?? false;
  }

  static Future<void> setDarkMode(bool state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_themeLegacyBoolKey, state);
  }

  static Future<ThemeMode> getThemeMode() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_themeModeKey);

    switch (raw) {
      case 'dark':
        return ThemeMode.dark;
      case 'light':
        return ThemeMode.light;
      case 'system':
        return ThemeMode.system;
      default:
        // Backward compatibility with old bool-only setting.
        final legacyDark = prefs.getBool(_themeLegacyBoolKey) ?? false;
        return legacyDark ? ThemeMode.dark : ThemeMode.light;
    }
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    final value = switch (mode) {
      ThemeMode.dark => 'dark',
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
    };
    await prefs.setString(_themeModeKey, value);
    // Keep legacy bool in sync for old code paths.
    await prefs.setBool(_themeLegacyBoolKey, mode == ThemeMode.dark);
  }

  static Future<bool> isBangla() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_langKey) ?? false;
  }

  static Future<void> setBangla(bool state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_langKey, state);
  }
}
