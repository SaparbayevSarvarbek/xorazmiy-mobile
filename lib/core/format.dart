import 'l10n/l10n.dart';

/// Raqam, pul, sana va vaqtni o'zbek/rus tilida formatlash (intl'siz, barqaror natija).
abstract final class Fmt {
  static const _monthsUz = [
    'yanvar', 'fevral', 'mart', 'aprel', 'may', 'iyun', 'iyul', 'avgust', 'sentyabr', 'oktyabr', 'noyabr', 'dekabr',
  ];
  static const _monthsRu = [
    'января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря',
  ];
  static const _monthNamesUz = [
    'Yanvar', 'Fevral', 'Mart', 'Aprel', 'May', 'Iyun', 'Iyul', 'Avgust', 'Sentyabr', 'Oktyabr', 'Noyabr', 'Dekabr',
  ];
  static const _monthNamesRu = [
    'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь', 'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
  ];
  static const _wdUz = ['Dushanba', 'Seshanba', 'Chorshanba', 'Payshanba', 'Juma', 'Shanba', 'Yakshanba'];
  static const _wdRu = ['Понедельник', 'Вторник', 'Среда', 'Четверг', 'Пятница', 'Суббота', 'Воскресенье'];
  static const _wdShortUz = ['Du', 'Se', 'Ch', 'Pa', 'Ju', 'Sh', 'Ya'];
  static const _wdShortRu = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

  /// 1250000 → "1 250 000".
  static String number(num v) {
    final neg = v < 0;
    final s = v.abs().round().toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(' ');
      b.write(s[i]);
    }
    return '${neg ? '−' : ''}$b';
  }

  /// 1250000 → "1 250 000 so'm".
  static String money(num v) => '${number(v)} ${L.tr("so'm", 'сум')}';

  /// 4.4 → "4,4".
  static String decimal(num? v, [int digits = 1]) => v == null ? '—' : v.toStringAsFixed(digits).replaceAll('.', ',');

  static String two(int v) => v.toString().padLeft(2, '0');

  /// 03.12.2026
  static String date(DateTime? d) => d == null ? '—' : '${two(d.day)}.${two(d.month)}.${d.year}';

  /// 03.12
  static String dayMonth(DateTime d) => '${two(d.day)}.${two(d.month)}';

  /// 09:05
  static String time(DateTime? d) => d == null ? '—' : '${two(d.hour)}:${two(d.minute)}';

  /// 03.12.2026, 09:05
  static String dateTime(DateTime? d) => d == null ? '—' : '${date(d)}, ${time(d)}';

  /// "3 dekabr" / "3 декабря"
  static String longDate(DateTime d) => '${d.day} ${(L.ru ? _monthsRu : _monthsUz)[d.month - 1]}';

  /// "Dekabr 2026"
  static String monthYear(DateTime d) => '${(L.ru ? _monthNamesRu : _monthNamesUz)[d.month - 1]} ${d.year}';

  /// "Dekabr"
  static String monthName(int month) => (L.ru ? _monthNamesRu : _monthNamesUz)[month - 1];

  /// "Payshanba"
  static String weekday(DateTime d) => (L.ru ? _wdRu : _wdUz)[d.weekday - 1];

  /// "Pa"
  static String weekdayShort(int weekday) => (L.ru ? _wdShortRu : _wdShortUz)[weekday - 1];

  /// "Bugun" / "Kecha" / "03.12".
  static String relativeDay(DateTime d) {
    final today = dateOnly(DateTime.now());
    final diff = today.difference(dateOnly(d)).inDays;
    if (diff == 0) return L.tr('Bugun', 'Сегодня');
    if (diff == 1) return L.tr('Kecha', 'Вчера');
    if (diff == -1) return L.tr('Ertaga', 'Завтра');
    return d.year == today.year ? dayMonth(d) : date(d);
  }

  /// Bildirishnoma/yozuv vaqti: bugun bo'lsa soat, aks holda sana.
  static String ago(DateTime? d) {
    if (d == null) return '';
    final now = DateTime.now();
    final mins = now.difference(d).inMinutes;
    if (mins < 1) return L.tr('hozir', 'сейчас');
    if (mins < 60) return L.tr('$mins daq. oldin', '$mins мин назад');
    if (isSameDay(d, now)) return time(d);
    return '${relativeDay(d)}, ${time(d)}';
  }

  /// API uchun: 2026-12-03
  static String iso(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

  /// API uchun: 2026-12
  static String isoMonth(DateTime d) => '${d.year}-${two(d.month)}';

  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static bool isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  /// "2026-12-03" yoki ISO vaqt → mahalliy sana.
  static DateTime? parse(String? s) => s == null || s.isEmpty ? null : DateTime.tryParse(s)?.toLocal();

  /// "08:00" → shu kunning vaqti.
  static DateTime atTime(DateTime day, String hhmm) {
    final p = hhmm.split(':');
    return DateTime(day.year, day.month, day.day, int.tryParse(p.first) ?? 0, p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
  }

  /// +998901234567 → "+998 90 123 45 67".
  static String phone(String? p) {
    if (p == null || p.isEmpty) return '—';
    final d = p.replaceAll(RegExp(r'\D'), '');
    if (d.length != 12) return p;
    return '+${d.substring(0, 3)} ${d.substring(3, 5)} ${d.substring(5, 8)} ${d.substring(8, 10)} ${d.substring(10)}';
  }

  /// "Karimova Dilnoza" → "KD".
  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    final a = parts.first[0];
    final b = parts.length > 1 ? parts[1][0] : '';
    return (a + b).toUpperCase();
  }

  /// "Karimova Dilnoza" → "Dilnoza".
  static String firstName(String full) {
    final parts = full.trim().split(RegExp(r'\s+'));
    return parts.length > 1 ? parts[1] : parts.first;
  }
}
