import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Sessiya: tokenlar xavfsiz omborda (Keychain / Keystore), faol kontekst (rejim, rol, filial) ham shu yerda.
///
/// Qiymatlar xotirada ham turadi — har so'rovda omborga murojaat qilinmaydi.
class TokenStore {
  TokenStore([FlutterSecureStorage? storage]) : _s = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _s;

  String? access;
  String? refresh;
  String? mode;
  String? role;
  String? branch;

  bool get hasSession => refresh != null;

  Future<void> load() async {
    final all = await _s.readAll();
    access = all['access'];
    refresh = all['refresh'];
    mode = all['mode'];
    role = all['role'];
    branch = all['branch'];
  }

  Future<void> saveTokens({required String access, String? refresh}) async {
    this.access = access;
    await _s.write(key: 'access', value: access);
    if (refresh != null) {
      this.refresh = refresh;
      await _s.write(key: 'refresh', value: refresh);
    }
  }

  Future<void> saveContext({String? mode, String? role, String? branch}) async {
    this.mode = mode;
    this.role = role;
    this.branch = branch;
    await _write('mode', mode);
    await _write('role', role);
    await _write('branch', branch);
  }

  Future<void> clear() async {
    access = refresh = mode = role = branch = null;
    await _s.deleteAll();
  }

  Future<void> _write(String key, String? value) =>
      value == null ? _s.delete(key: key) : _s.write(key: key, value: value);
}
