import 'package:flutter/widgets.dart';

/// Ikki tilli matnlar (UZ/RU). Matnlar chaqiruv joyida juft yoziladi: `context.t('Saqlash', 'Сохранить')`.
///
/// Server xabarlari `Accept-Language` orqali tanlangan tilda keladi.
abstract final class L {
  static const supported = [Locale('uz'), Locale('ru')];

  /// Joriy til kodi. [LocaleController] o'zgartiradi; formatlash funksiyalari shu qiymatdan foydalanadi.
  static String lang = 'uz';

  static bool get ru => lang == 'ru';

  /// Kontekstsiz joylar (servislar, xato matnlari) uchun.
  static String tr(String uz, String ruText) => ru ? ruText : uz;
}

extension L10nContext on BuildContext {
  /// Joriy tilga mos matn. `Localizations` ga bog'lanadi, til almashsa vidjet qayta chiziladi.
  String t(String uz, String ru) {
    final code = Localizations.maybeLocaleOf(this)?.languageCode ?? L.lang;
    return code == 'ru' ? ru : uz;
  }
}
