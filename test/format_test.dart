import 'package:flutter_test/flutter_test.dart';
import 'package:xorazmiy_app/core/format.dart';
import 'package:xorazmiy_app/core/json.dart';
import 'package:xorazmiy_app/core/l10n/l10n.dart';

void main() {
  setUp(() => L.lang = 'uz');

  group('Fmt', () {
    test('pul minglik bo\'shliq bilan', () {
      expect(Fmt.number(1250000), '1 250 000');
      expect(Fmt.money(700000), "700 000 so'm");
      L.lang = 'ru';
      expect(Fmt.money(0), '0 сум');
    });

    test('sana va vaqt', () {
      final d = DateTime(2026, 12, 3, 9, 5);
      expect(Fmt.date(d), '03.12.2026');
      expect(Fmt.time(d), '09:05');
      expect(Fmt.iso(d), '2026-12-03');
      expect(Fmt.isoMonth(d), '2026-12');
      expect(Fmt.longDate(d), '3 dekabr');
      expect(Fmt.weekday(d), 'Payshanba');
    });

    test('telefon va bosh harflar', () {
      expect(Fmt.phone('+998901234567'), '+998 90 123 45 67');
      expect(Fmt.initials('Karimova Dilnoza'), 'KD');
      expect(Fmt.firstName('Karimova Dilnoza'), 'Dilnoza');
    });

    test('o\'nlik vergul bilan', () {
      expect(Fmt.decimal(4.4), '4,4');
      expect(Fmt.decimal(null), '—');
    });
  });

  group('Json', () {
    test('turi boshqacha bo\'lsa ham yiqilmaydi', () {
      final Json j = {'a': '5', 'b': 3.7, 'c': null, 'd': [1, 2], 'e': {'x': 1}};
      expect(j.integer('a'), 5);
      expect(j.integer('b'), 3);
      expect(j.str('c', '-'), '-');
      expect(j.ints('d'), [1, 2]);
      expect(j.obj('e').integer('x'), 1);
      expect(j.list('missing'), isEmpty);
    });

    test('sahifalangan javob ro\'yxatga aylanadi', () {
      expect(asJsonList({'count': 1, 'results': [{'id': 1}]}).single['id'], 1);
      expect(asJsonList([{'id': 2}]).single['id'], 2);
    });
  });
}
