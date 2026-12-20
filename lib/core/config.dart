/// Ilova sozlamalari: `flutter run --dart-define-from-file=.env` orqali beriladi.
abstract final class AppConfig {
  /// API manzili. Android emulyatorda lokal backend: `http://10.0.2.2:8000/api/v1`.
  static const apiUrl = String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8000/api/v1');

  /// Birinchi ishga tushirishdagi til (`uz` yoki `ru`).
  static const defaultLocale = String.fromEnvironment('DEFAULT_LOCALE', defaultValue: 'uz');

  /// Majburiy yangilashni tekshirish uchun ilova versiyasi (pubspec `version` bilan bir xil saqlang).
  static const appVersion = String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0');

  /// Maktab Telegram boti (havola backenddan kelmasa ishlatiladi), masalan `@namuna_maktab_bot`.
  static const telegramBot = String.fromEnvironment('TELEGRAM_BOT');

  /// Onlayn to'lov (Payme/Click). Merchant kalitlari ulangach `ONLINE_PAY=true` beriladi;
  /// hozircha o'chiq — tugma "Tez orada qo'shiladi" xabarini ko'rsatadi.
  static const onlinePay = bool.fromEnvironment('ONLINE_PAY');
}
