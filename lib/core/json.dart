/// JSON javoblarini xavfsiz o'qish uchun yordamchilar.
///
/// Backend javoblari `Map<String, dynamic>`; bu kengaytmalar maydon yo'q yoki turi boshqacha bo'lsa ham
/// istisno tashlamasdan standart qiymat qaytaradi.
typedef Json = Map<String, dynamic>;

extension JsonRead on Json {
  String str(String k, [String fallback = '']) {
    final v = this[k];
    if (v == null) return fallback;
    return v is String ? v : v.toString();
  }

  String? strN(String k) {
    final v = this[k];
    if (v == null) return null;
    final s = v is String ? v : v.toString();
    return s.isEmpty ? null : s;
  }

  int integer(String k, [int fallback = 0]) => intN(k) ?? fallback;

  int? intN(String k) {
    final v = this[k];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v);
    return null;
  }

  double? dbl(String k) {
    final v = this[k];
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  bool flag(String k, [bool fallback = false]) {
    final v = this[k];
    return v is bool ? v : fallback;
  }

  DateTime? date(String k) {
    final v = this[k];
    return v is String && v.isNotEmpty ? DateTime.tryParse(v)?.toLocal() : null;
  }

  Json obj(String k) {
    final v = this[k];
    return v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
  }

  Json? objN(String k) {
    final v = this[k];
    return v is Map ? v.cast<String, dynamic>() : null;
  }

  List<Json> list(String k) => asJsonList(this[k]);

  List<String> strings(String k) {
    final v = this[k];
    return v is List ? v.map((e) => e.toString()).toList() : const [];
  }

  List<int> ints(String k) {
    final v = this[k];
    return v is List ? v.whereType<num>().map((e) => e.toInt()).toList() : const [];
  }
}

/// Ro'yxat yoki sahifalangan javob (`{count, results}`) → `List<Json>`.
List<Json> asJsonList(Object? v) {
  if (v is Map && v['results'] is List) v = v['results'];
  if (v is! List) return const [];
  return v.whereType<Map<dynamic, dynamic>>().map((e) => e.cast<String, dynamic>()).toList();
}

Json asJson(Object? v) => v is Map ? v.cast<String, dynamic>() : <String, dynamic>{};
