import '../l10n/l10n.dart';

/// Backend xatosi (`{error: {code, message, reason?, fields?}}`) yoki tarmoq xatosi (`status == 0`).
class ApiException implements Exception {
  const ApiException(this.status, this.code, this.message, {this.reason, this.fields = const {}});

  factory ApiException.network() =>
      ApiException(0, 'network', L.tr("Internet bilan aloqa yo'q. Qayta urinib ko'ring", 'Нет подключения к интернету. Попробуйте ещё раз'));

  factory ApiException.server(int status) => ApiException(
        status,
        'server_error',
        L.tr("Serverda nosozlik. Birozdan keyin qayta urinib ko'ring", 'Ошибка сервера. Попробуйте чуть позже'),
      );

  final int status;
  final String code;
  final String message;

  /// 403 da — qaysi tekshiruv rad etdi (`account_blocked`, `role_not_active`, `branch_scope`…).
  final String? reason;

  /// Maydon xatolari: `{"phone": ["Noto'g'ri raqam"]}`.
  final Map<String, List<String>> fields;

  bool get isNetwork => status == 0;
  bool get isUnauthorized => status == 401;
  bool get isForbidden => status == 403;
  bool get isNotFound => status == 404;

  /// Maydon xatosi bo'lsa — birinchisi, aks holda umumiy xabar.
  String get firstMessage {
    for (final v in fields.values) {
      if (v.isNotEmpty) return v.first;
    }
    return message;
  }

  @override
  String toString() => 'ApiException($status, $code): $message';
}

/// Istalgan xatodan foydalanuvchiga ko'rsatiladigan matn.
String errorText(Object error) {
  if (error is ApiException) return error.firstMessage;
  return L.tr("Xatolik yuz berdi. Qayta urinib ko'ring", 'Произошла ошибка. Попробуйте ещё раз');
}
