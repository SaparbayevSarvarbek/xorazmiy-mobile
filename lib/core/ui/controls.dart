import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'ext.dart';

/// Segment: iOS — segmented control, Android — M3 segmented buttons.
class Segmented<T extends Object> extends StatelessWidget {
  const Segmented({super.key, required this.items, required this.value, required this.onChanged});

  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    if (context.ios) {
      return SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<T>(
          groupValue: value,
          backgroundColor: context.c.fill,
          thumbColor: context.c.elevated,
          children: {
            for (final (v, label) in items)
              v: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.ty.foot.copyWith(fontWeight: FontWeight.w600, color: context.c.label)),
              ),
          },
          onValueChanged: (v) {
            if (v != null) onChanged(v);
          },
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        showSelectedIcon: false,
        segments: [
          for (final (v, label) in items) ButtonSegment<T>(value: v, label: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        ],
        selected: {value},
        onSelectionChanged: (s) => onChanged(s.first),
      ),
    );
  }
}

/// Filtr chiplari (gorizontal aylantiriladi).
class FilterChips<T> extends StatelessWidget {
  const FilterChips({super.key, required this.items, required this.value, required this.onChanged});

  final List<(T, String)> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      clipBehavior: Clip.none,
      child: Row(
        children: [
          for (final (v, label) in items)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: v == value,
                onSelected: (_) => onChanged(v),
                selectedColor: context.c.accentSoft,
                labelStyle: context.ty.sub.copyWith(
                  color: v == value ? context.c.accentText : context.c.label,
                  fontWeight: v == value ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Chegarasiz statistika qatori (2–4 ustun).
class StatsRow extends StatelessWidget {
  const StatsRow({super.key, required this.items});

  final List<StatItem> items;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(color: c.cell, borderRadius: BorderRadius.circular(context.m.groupRadius)),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) Container(width: 0.5, height: 36, color: c.sep),
            Expanded(
              child: Semantics(
                label: '${items[i].label}: ${items[i].value}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    Text(
                      items[i].value,
                      style: context.ty.t3.copyWith(
                        color: items[i].tone?.fg(context) ?? c.label,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      items[i].label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: context.ty.foot.copyWith(color: c.label2),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class StatItem {
  const StatItem(this.value, this.label, {this.tone});
  final String value;
  final String label;
  final Tone? tone;
}

/// Ma'lumot qatori "kalit — qiymat" uchun ixcham ko'rinish (chek, tafsilot).
class InfoLine extends StatelessWidget {
  const InfoLine(this.label, this.value, {super.key, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: context.ty.sub.copyWith(color: context.c.label2))),
            const SizedBox(width: 12),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                style: (strong ? context.ty.head : context.ty.sub).copyWith(color: context.c.label),
              ),
            ),
          ],
        ),
      );
}
