import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xorazmiy_app/core/theme/app_theme.dart';
import 'package:xorazmiy_app/core/ui/ui.dart';

Widget _host(Widget child, {Brightness b = Brightness.light, TargetPlatform p = TargetPlatform.android}) => MaterialApp(
      theme: AppTheme.build(b, p),
      home: Scaffold(body: ListView(padding: const EdgeInsets.all(16), children: [child])),
    );

void main() {
  for (final p in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final b in Brightness.values) {
      testWidgets('komponentlar chiziladi: ${p.name} / ${b.name}', (tester) async {
        await tester.pumpWidget(
          _host(
            Column(
              children: [
                InsetGroup(
                  header: 'Fanlar',
                  children: [
                    ListRow(title: 'Matematika', subtitle: '5 ta baho', trailing: const GradeChip(4.4), onTap: () {}),
                    const ListRow(title: 'Holat', trailing: StatusText('Keldi', Tone.ok)),
                  ],
                ),
                const StatsRow(items: [StatItem('9', 'Keldi', tone: Tone.ok), StatItem('1', 'Kechikdi')]),
                AppButton('Saqlash', onPressed: () {}),
                const EmptyState(icon: Icons.inbox, title: "Bo'sh", text: 'Matn'),
              ],
            ),
            b: b,
            p: p,
          ),
        );
        expect(find.text('Matematika'), findsOneWidget);
        expect(find.text('4,4'), findsOneWidget);
        expect(find.text('Keldi'), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      });
    }
  }

  test('telefon maskasi', () {
    final f = PhoneMaskFormatter();
    final v = f.formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '+998901234567'));
    expect(v.text, '90 123 45 67');
  });

  test('pul maskasi', () {
    final v = MoneyFormatter().formatEditUpdate(TextEditingValue.empty, const TextEditingValue(text: '1250000'));
    expect(v.text, '1 250 000');
    expect(MoneyFormatter.parse(v.text), 1250000);
  });
}
