import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../json.dart';
import '../l10n/l10n.dart';
import '../storage/prefs.dart';
import '../storage/token_store.dart';
import 'api_error.dart';

/// API mijozi (APP-0.4).
///
/// - Har so'rovga `Authorization`, faol kontekst (`X-Active-Mode/Role`, `X-Branch`) va `Accept-Language`.
/// - 401 → bitta umumiy refresh (parallel so'rovlar kutadi), so'ng so'rov qaytariladi; bo'lmasa [onExpired].
/// - `cache: true` bo'lgan GET'lar keshlanadi: tarmoq bo'lmasa keshdagi javob qaytadi va [offlineSince]
///   o'rnatiladi (APP-0.5, "Internet yo'q · vaqt" satri).
class ApiClient {
  ApiClient({required String baseUrl, required this.tokens, required this.prefs, Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: baseUrl.endsWith('/') ? baseUrl : '$baseUrl/',
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
                headers: {'Accept': 'application/json'},
              ),
            );

  final Dio _dio;
  final TokenStore tokens;
  final AppPrefs prefs;

  /// Sessiya tugaganda (refresh ham rad etilsa) chaqiriladi.
  VoidCallback? onExpired;

  /// Keshdan ko'rsatilayotgan ma'lumot vaqti; `null` — onlayn.
  final offlineSince = ValueNotifier<DateTime?>(null);

  Future<bool>? _refreshing;

  String get origin => _dio.options.baseUrl.replaceFirst(RegExp(r'/api/v1/?$'), '');

  Future<dynamic> get(String path, {Map<String, Object?>? query, bool cache = false}) async {
    final key = cache ? _cacheKey(path, query) : null;
    try {
      final data = await _send('GET', path, query: query);
      if (key != null) {
        unawaited(prefs.putCache(key, data));
      }
      offlineSince.value = null;
      return data;
    } on ApiException catch (e) {
      if (e.isNetwork && key != null) {
        final hit = prefs.getCache(key);
        if (hit != null) {
          offlineSince.value = hit.at;
          return hit.data;
        }
      }
      rethrow;
    }
  }

  Future<Json> getJson(String path, {Map<String, Object?>? query, bool cache = false}) async =>
      asJson(await get(path, query: query, cache: cache));

  Future<List<Json>> getList(String path, {Map<String, Object?>? query, bool cache = false}) async =>
      asJsonList(await get(path, query: query, cache: cache));

  Future<dynamic> post(String path, [Object? body]) => _send('POST', path, body: body ?? const <String, dynamic>{});
  Future<dynamic> put(String path, Object? body) => _send('PUT', path, body: body);
  Future<dynamic> patch(String path, Object? body) => _send('PATCH', path, body: body);
  Future<dynamic> delete(String path, {Map<String, Object?>? query}) => _send('DELETE', path, query: query);

  /// PDF va boshqa fayllar.
  Future<Uint8List> bytes(String path) async {
    final res = await _raw(() => _dio.get<List<int>>(_rel(path), options: _opts(ResponseType.bytes)));
    return Uint8List.fromList(res.data ?? const []);
  }

  /// Autentifikatsiyasiz so'rov (kirish oqimi): 401 da refresh qilinmaydi.
  Future<dynamic> public(String method, String path, {Object? body, Map<String, Object?>? query}) async {
    try {
      final res = await _dio.request<dynamic>(
        _rel(path),
        data: body,
        queryParameters: _clean(query),
        options: Options(method: method, headers: {'Accept-Language': L.lang}),
      );
      return res.data;
    } on DioException catch (e) {
      throw _toApi(e);
    }
  }

  Future<dynamic> _send(String method, String path, {Object? body, Map<String, Object?>? query}) async {
    final res = await _raw(
      () => _dio.request<dynamic>(
        _rel(path),
        data: body,
        queryParameters: _clean(query),
        options: _opts(ResponseType.json, method: method),
      ),
    );
    return res.data;
  }

  Future<Response<T>> _raw<T>(Future<Response<T>> Function() run, {bool retried = false}) async {
    try {
      return await run();
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 && !retried && tokens.refresh != null) {
        if (await _refresh()) return _raw(run, retried: true);
        onExpired?.call();
      } else if (status == 401) {
        onExpired?.call();
      }
      throw _toApi(e);
    }
  }

  /// Bir vaqtda faqat bitta refresh; qolgan so'rovlar shu natijani kutadi.
  Future<bool> _refresh() {
    return _refreshing ??= () async {
      try {
        final res = await _dio.post<dynamic>('auth/refresh/', data: {'refresh': tokens.refresh});
        final data = asJson(res.data);
        final access = data.strN('access');
        if (access == null) return false;
        await tokens.saveTokens(access: access, refresh: data.strN('refresh'));
        return true;
      } on DioException {
        return false;
      } finally {
        _refreshing = null;
      }
    }();
  }

  Options _opts(ResponseType type, {String method = 'GET'}) {
    final h = <String, Object>{'Accept-Language': L.lang};
    final t = tokens.access;
    if (t != null) h['Authorization'] = 'Bearer $t';
    if (tokens.mode != null) h['X-Active-Mode'] = tokens.mode!;
    if (tokens.role != null) h['X-Active-Role'] = tokens.role!;
    if (tokens.branch != null) h['X-Branch'] = tokens.branch!;
    return Options(method: method, headers: h, responseType: type);
  }

  /// `/api/v1/finance/...` kabi to'liq yo'l ham, `finance/...` ham qabul qilinadi.
  String _rel(String path) {
    var p = path.startsWith('/api/v1/') ? path.substring(8) : path;
    if (p.startsWith('/')) p = p.substring(1);
    return p;
  }

  static Map<String, Object?>? _clean(Map<String, Object?>? q) {
    if (q == null) return null;
    final out = <String, Object?>{};
    q.forEach((k, v) {
      if (v != null && v != '') out[k] = v;
    });
    return out;
  }

  String _cacheKey(String path, Map<String, Object?>? q) {
    final query = (_clean(q) ?? const {}).entries.map((e) => '${e.key}=${e.value}').join('&');
    return '${tokens.mode}|${tokens.role}|${tokens.branch}|${_rel(path)}?$query';
  }

  static ApiException _toApi(DioException e) {
    final res = e.response;
    if (res == null) return ApiException.network();
    final status = res.statusCode ?? 0;
    final body = res.data;
    if (body is Map && body['error'] is Map) {
      final err = (body['error'] as Map).cast<String, dynamic>();
      final fields = <String, List<String>>{};
      final f = err['fields'];
      if (f is Map) {
        f.forEach((k, v) => fields['$k'] = v is List ? v.map((x) => '$x').toList() : ['$v']);
      }
      return ApiException(
        status,
        err.str('code', 'error'),
        err.str('message', L.tr('Xatolik yuz berdi', 'Произошла ошибка')),
        reason: err.strN('reason'),
        fields: fields,
      );
    }
    if (status >= 500) return ApiException.server(status);
    return ApiException(status, 'error', L.tr("Xatolik yuz berdi. Qayta urinib ko'ring", 'Произошла ошибка. Попробуйте ещё раз'));
  }
}
