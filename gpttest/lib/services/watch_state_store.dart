import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class WatchStateStore {
  static const _favoriteKey = 'favorites_v1';
  static const _historyKey = 'watch_history_v1';

  Future<Set<String>> favorites() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_favoriteKey) ?? <String>[]).toSet();
  }

  Future<void> toggleFavorite(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final value = await favorites();
    if (!value.add(id)) value.remove(id);
    await prefs.setStringList(_favoriteKey, value.toList());
  }

  Future<List<String>> historyIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (jsonDecode(prefs.getString(_historyKey) ?? '[]') as List<dynamic>).cast<String>();
  }

  Future<void> recordOpened(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final previous = await historyIds();
    final next = <String>[id, ...previous.where((item) => item != id)].take(50).toList();
    await prefs.setString(_historyKey, jsonEncode(next));
  }
}
