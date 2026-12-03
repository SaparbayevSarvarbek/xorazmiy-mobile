import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Oddiy sozlamalar va oflayn kesh (maxfiy bo'lmagan ma'lumot). Tokenlar bu yerda saqlanmaydi.
class AppPrefs {
  AppPrefs(this._p);

  final SharedPreferences _p;

  static Future<AppPrefs> load() async => AppPrefs(await SharedPreferences.getInstance());

  String? get language => _p.getString('lang');
  Future<void> setLanguage(String v) => _p.setString('lang', v);

  /// `system` | `light` | `dark`
  String get themeMode => _p.getString('theme') ?? 'system';
  Future<void> setThemeMode(String v) => _p.setString('theme', v);

  int? get selectedChild => _p.getInt('child');
  Future<void> setSelectedChild(int id) => _p.setInt('child', id);

  /// Yopilgan maslahat/bannerlar (qayta ko'rsatilmaydi).
  bool isDismissed(String key) => _p.getBool('dismissed:$key') ?? false;
  Future<void> dismiss(String key) => _p.setBool('dismissed:$key', true);

  // ---- Oflayn kesh ----

  Future<void> putCache(String key, Object? data) =>
      _p.setString('cache:$key', jsonEncode({'at': DateTime.now().toIso8601String(), 'data': data}));

  CacheEntry? getCache(String key) {
    final raw = _p.getString('cache:$key');
    if (raw == null) return null;
    try {
      final m = jsonDecode(raw) as Map<String, dynamic>;
      return CacheEntry(DateTime.parse(m['at'] as String), m['data']);
    } on FormatException {
      return null;
    }
  }

  /// Chiqishda: kesh va farzand tanlovi tozalanadi (til va mavzu qoladi).
  Future<void> clearUserData() async {
    for (final k in _p.getKeys().where((k) => k.startsWith('cache:') || k == 'child').toList()) {
      await _p.remove(k);
    }
  }
}

class CacheEntry {
  const CacheEntry(this.at, this.data);
  final DateTime at;
  final Object? data;
}
