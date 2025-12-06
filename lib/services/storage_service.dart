import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _notesKey = 'notes_v1';
  static const _timetableKey = 'timetable_v1';

  static Future<List<Map<String, dynamic>>> _readList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return [];
    final decoded = jsonDecode(raw);
    return (decoded as List).cast<Map<String, dynamic>>();
  }

  static Future<void> _writeList(String key, List<Map<String, dynamic>> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(data));
  }

  // Notes
  static Future<List<Map<String, dynamic>>> loadNotes() => _readList(_notesKey);
  static Future<void> saveNotes(List<Map<String, dynamic>> notes) => _writeList(_notesKey, notes);

  // Timetable
  static Future<List<Map<String, dynamic>>> loadTimetable() => _readList(_timetableKey);
  static Future<void> saveTimetable(List<Map<String, dynamic>> entries) => _writeList(_timetableKey, entries);

  // Auth state helpers
  static Future<void> clearAuth() async {
    final p = await SharedPreferences.getInstance();
    await p.remove('token');
    await p.remove('guest');
  }
}

