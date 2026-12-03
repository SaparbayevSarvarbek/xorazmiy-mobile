import 'package:flutter/material.dart';

import '../format.dart';
import '../l10n/l10n.dart';
import 'ext.dart';

/// Oylik kalendar: har kun uchun holat rangi (nuqta) va tanlov. Rang yolg'iz emas — kun bosilganda tafsilot.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.toneOf,
    this.selected,
    this.onTap,
    this.onPrev,
    this.onNext,
  });

  final DateTime month;
  final Tone? Function(DateTime day) toneOf;
  final DateTime? selected;
  final ValueChanged<DateTime>? onTap;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final first = DateTime(month.year, month.month);
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - 1;
    final today = DateTime.now();
    final cells = <Widget>[
      for (var w = 1; w <= 7; w++)
        Center(child: Text(Fmt.weekdayShort(w), style: context.ty.cap.copyWith(color: c.label3, fontWeight: FontWeight.w600))),
      for (var i = 0; i < lead; i++) const SizedBox.shrink(),
      for (var d = 1; d <= days; d++) _day(context, DateTime(month.year, month.month, d), today),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      decoration: BoxDecoration(color: c.cell, borderRadius: BorderRadius.circular(context.m.groupRadius)),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 8),
              Expanded(child: Text(Fmt.monthYear(month), style: context.ty.head)),
              IconButton(
                tooltip: L.tr('Oldingi oy', 'Предыдущий месяц'),
                onPressed: onPrev,
                icon: const Icon(Icons.chevron_left),
                color: c.accentText,
              ),
              IconButton(
                tooltip: L.tr('Keyingi oy', 'Следующий месяц'),
                onPressed: onNext,
                icon: const Icon(Icons.chevron_right),
                color: c.accentText,
              ),
            ],
          ),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 1,
            children: cells,
          ),
        ],
      ),
    );
  }

  Widget _day(BuildContext context, DateTime day, DateTime today) {
    final c = context.c;
    final tone = toneOf(day);
    final isSel = selected != null && Fmt.isSameDay(selected!, day);
    final isToday = Fmt.isSameDay(today, day);
    final future = day.isAfter(today);
    return Padding(
      padding: const EdgeInsets.all(2),
      child: Material(
        color: isSel ? c.accentSoft : Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null || future ? null : () => onTap!(day),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${day.day}',
                style: context.ty.sub.copyWith(
                  color: future ? c.label3 : (isSel ? c.accentText : c.label),
                  fontWeight: isToday || isSel ? FontWeight.w700 : FontWeight.w400,
                ),
              ),
              const SizedBox(height: 3),
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: tone?.fg(context) ?? Colors.transparent, shape: BoxShape.circle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kalendar izohi: rang — ma'no.
class Legend extends StatelessWidget {
  const Legend({super.key, required this.items});

  final List<(Tone, String)> items;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          for (final (tone, label) in items)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 8, height: 8, decoration: BoxDecoration(color: tone.fg(context), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                Text(label, style: context.ty.foot.copyWith(color: context.c.label2)),
              ],
            ),
        ],
      );
}

/// Hafta kunlari tanlagichi (jadval): Du…Sh, bugun belgilangan.
class WeekStrip extends StatelessWidget {
  const WeekStrip({super.key, required this.selected, required this.onChanged, this.onPrevWeek, this.onNextWeek});

  final DateTime selected;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback? onPrevWeek;
  final VoidCallback? onNextWeek;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final monday = Fmt.dateOnly(selected).subtract(Duration(days: selected.weekday - 1));
    final days = [for (var i = 0; i < 6; i++) monday.add(Duration(days: i))];
    final today = DateTime.now();
    final saturday = days.last;
    return Column(
      children: [
        Row(
          children: [
            IconButton(
              tooltip: L.tr('Oldingi hafta', 'Предыдущая неделя'),
              onPressed: onPrevWeek,
              icon: const Icon(Icons.chevron_left),
              color: c.accentText,
            ),
            Expanded(
              child: Text(
                '${Fmt.longDate(monday)} – ${Fmt.longDate(saturday)}',
                textAlign: TextAlign.center,
                style: context.ty.head,
              ),
            ),
            IconButton(
              tooltip: L.tr('Keyingi hafta', 'Следующая неделя'),
              onPressed: onNextWeek,
              icon: const Icon(Icons.chevron_right),
              color: c.accentText,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            for (final d in days)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Semantics(
                    selected: Fmt.isSameDay(d, selected),
                    button: true,
                    child: Material(
                      color: Fmt.isSameDay(d, selected) ? c.accent : c.cell,
                      borderRadius: BorderRadius.circular(12),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => onChanged(d),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              Text(
                                Fmt.weekdayShort(d.weekday),
                                style: context.ty.cap.copyWith(
                                  color: Fmt.isSameDay(d, selected) ? c.onAccent : c.label2,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${d.day}',
                                style: context.ty.head.copyWith(
                                  color: Fmt.isSameDay(d, selected)
                                      ? c.onAccent
                                      : (Fmt.isSameDay(d, today) ? c.accentText : c.label),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
