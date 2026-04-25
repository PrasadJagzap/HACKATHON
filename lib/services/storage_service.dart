import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/scan_result.dart';

class StorageService {
  static const String _key = 'scan_results';

  static Future<void> saveResult(ScanResult result) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    list.insert(0, jsonEncode(result.toJson()));
    if (list.length > 100) list.removeLast(); // keep max 100
    await prefs.setStringList(_key, list);
  }

  static Future<List<ScanResult>> getResults() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_key) ?? [];
    return list
        .map((e) => ScanResult.fromJson(jsonDecode(e)))
        .toList();
  }

  static Future<void> clearResults() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}