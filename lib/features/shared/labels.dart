import '../../core/l10n/l10n.dart';
import '../../core/ui/ext.dart';

/// Backend kodlari → foydalanuvchi so'zlari (tizim ichki nomlari ko'rsatilmaydi).
abstract final class Labels {
  static String method(String m) => switch (m) {
        'cash' => L.tr('Naqd', 'Наличные'),
        'card' => L.tr('Karta', 'Карта'),
        'transfer' => L.tr("O'tkazma", 'Перевод'),
        'payme' => 'Payme',
        'click' => 'Click',
        _ => m,
      };

  static (String, Tone) chargeStatus(String s) => switch (s) {
        'paid' => (L.tr("To'langan", 'Оплачено'), Tone.ok),
        'partial' => (L.tr('Qisman', 'Частично'), Tone.warn),
        'overdue' => (L.tr("Muddati o'tgan", 'Просрочено'), Tone.bad),
        _ => (L.tr("To'lanmagan", 'Не оплачено'), Tone.neutral),
      };

  static (String, Tone) attendance(String? s) => switch (s) {
        'present' => (L.tr('Keldi', 'Присутствовал'), Tone.ok),
        'late' => (L.tr('Kechikdi', 'Опоздал'), Tone.warn),
        'absent' => (L.tr('Kelmadi', 'Отсутствовал'), Tone.bad),
        'excused' => (L.tr('Sababli', 'Уважительная'), Tone.info),
        _ => (L.tr('Belgilanmagan', 'Не отмечено'), Tone.neutral),
      };

  static (String, Tone) excuse(String s) => switch (s) {
        'approved' => (L.tr('Tasdiqlangan', 'Одобрено'), Tone.ok),
        'rejected' => (L.tr('Rad etilgan', 'Отклонено'), Tone.bad),
        _ => (L.tr("Ko'rib chiqilmoqda", 'На рассмотрении'), Tone.warn),
      };

  static String stage(String s) => switch (s) {
        'new' => L.tr('Yangi', 'Новый'),
        'contacted' => L.tr("Bog'lanildi", 'Связались'),
        'meeting' => L.tr('Uchrashuv', 'Встреча'),
        'visited' => L.tr('Keldi', 'Пришёл'),
        'contract' => L.tr('Shartnoma', 'Договор'),
        'admitted' => L.tr('Qabul qilindi', 'Принят'),
        'rejected' => L.tr('Rad etildi', 'Отказ'),
        _ => s,
      };

  static Tone stageTone(String s) => switch (s) {
        'new' => Tone.accent,
        'contacted' || 'meeting' || 'visited' => Tone.info,
        'contract' => Tone.warn,
        'admitted' => Tone.ok,
        'rejected' => Tone.bad,
        _ => Tone.neutral,
      };

  static String source(String s) => switch (s) {
        'instagram' => 'Instagram',
        'telegram' => 'Telegram',
        'website' => L.tr('Veb-sayt', 'Сайт'),
        'call' => L.tr("Qo'ng'iroq", 'Звонок'),
        'walk_in' => L.tr('Tashrif', 'Визит'),
        _ => L.tr("Qo'lda", 'Вручную'),
      };

  static String relation(String r) => switch (r) {
        'father' => L.tr('Otasi', 'Отец'),
        'mother' => L.tr('Onasi', 'Мать'),
        _ => L.tr('Vasiy', 'Опекун'),
      };

  static String period(int n) => L.tr('$n-chorak', '$n четверть');
}
