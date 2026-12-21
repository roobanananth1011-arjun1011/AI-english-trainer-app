import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/user_settings.dart';

abstract class SettingsRepository {
  Future<UserSettings> loadSettings();
  Future<void> saveSettings(UserSettings settings);
}

class LocalSettingsRepository implements SettingsRepository {
  LocalSettingsRepository({SharedPreferences? prefs}) : _prefs = prefs;

  static const String _settingsKey = 'kavya_user_settings_v1';
  SharedPreferences? _prefs;

  Future<SharedPreferences> _instance() async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  @override
  Future<UserSettings> loadSettings() async {
    final prefs = await _instance();
    final raw = prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) {
      return const UserSettings();
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserSettings.fromJson(map);
    } catch (_) {
      return const UserSettings();
    }
  }

  @override
  Future<void> saveSettings(UserSettings settings) async {
    final prefs = await _instance();
    await prefs.setString(_settingsKey, jsonEncode(settings.toJson()));
  }
}
