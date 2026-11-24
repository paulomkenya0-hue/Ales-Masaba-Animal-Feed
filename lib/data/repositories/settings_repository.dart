import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/database_helper.dart';

/// SettingsRepository - Husoma na kuhifadhi mipangilio ya biashara (jedwali la settings)
class SettingsRepository {
  static const _webSettingsKey = 'business_settings';
  final dbHelper = DatabaseHelper.instance;

  Future<Map<String, dynamic>> getSettings() async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getString(_webSettingsKey);
      return stored == null
          ? {'business_name': 'Ales Masaba Animal Feed', 'currency': 'TZS'}
          : Map<String, dynamic>.from(jsonDecode(stored) as Map);
    }
    final db = await dbHelper.database;
    final rows = await db.query('settings', limit: 1);
    if (rows.isEmpty) {
      final id = await db.insert('settings', {'business_name': 'Ales Masaba Animal Feed', 'currency': 'TZS'});
      return {'id': id, 'business_name': 'Ales Masaba Animal Feed', 'currency': 'TZS'};
    }
    return rows.first;
  }

  Future<void> updateSettings(Map<String, dynamic> values) async {
    if (kIsWeb) {
      final prefs = await SharedPreferences.getInstance();
      final settings = await getSettings();
      await prefs.setString(_webSettingsKey, jsonEncode({...settings, ...values}));
      return;
    }
    final db = await dbHelper.database;
    final current = await getSettings();
    await db.update('settings', values, where: 'id = ?', whereArgs: [current['id']]);
  }
}
