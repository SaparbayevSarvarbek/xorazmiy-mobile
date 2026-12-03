import 'package:flutter/material.dart';

import '../../core/l10n/l10n.dart';
import '../../core/ui/ui.dart';
import 'models.dart';

/// Dars qatori: vaqt ustuni + fan + bitta holat (`.li.les`). Joriy dars — aksent chiziq bilan.
class LessonRow extends StatelessWidget {
  const LessonRow({
    super.key,
    required this.lesson,
    required this.day,
    this.showTeacher = true,
    this.showClass = false,
    this.status,
    this.onTap,
  });

  final Lesson lesson;
  final DateTime day;
  final bool showTeacher;
  final bool showClass;

  /// Holat o'rniga boshqa belgi (masalan, davomat belgilandi).
  final Widget? status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final now = DateTime.now();
    final isNow = lesson.isNow(day, now);
    final off = lesson.cancelled;
    final parts = <String>[
      if (showClass && lesson.className != null) lesson.className!,
      if (showTeacher) lesson.teacher,
      if (lesson.room != null) L.tr('${lesson.room}-xona', 'каб. ${lesson.room}'),
    ];
    final sub = off ? L.tr('Dars bekor qilindi', 'Урок отменён') : parts.join(' · ');
    final Widget? trail = status ??
        (off
            ? StatusText(L.tr('Bekor', 'Отменён'), Tone.bad)
            : isNow
                ? StatusText(L.tr('Hozir', 'Сейчас'), Tone.accent)
                : lesson.substituted
                    ? StatusText(L.tr("O'rinbosar", 'Замена'), Tone.warn)
                    : null);
    final content = Container(
      decoration: BoxDecoration(
        border: isNow ? Border(left: BorderSide(color: c.accent, width: 3)) : null,
      ),
      constraints: BoxConstraints(minHeight: context.m.rowHeight + 8),
      padding: EdgeInsets.fromLTRB(isNow ? 13 : 16, 10, onTap != null ? 8 : 16, 10),
      child: Row(
        children: [
          SizedBox(
            width: 52,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson.start,
                  style: context.ty.sub.copyWith(
                    fontWeight: FontWeight.w600,
                    color: off ? c.label3 : c.label,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  lesson.end,
                  style: context.ty.foot.copyWith(color: c.label3, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  lesson.subject,
                  style: context.ty.body.copyWith(
                    color: off ? c.label3 : c.label,
                    decoration: off ? TextDecoration.lineThrough : null,
                    fontWeight: isNow ? FontWeight.w600 : null,
                  ),
                ),
                if (sub.isNotEmpty)
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.ty.sub.copyWith(color: c.label2)),
              ],
            ),
          ),
          if (trail != null) ...[const SizedBox(width: 8), trail],
          if (onTap != null) ...[const SizedBox(width: 4), Icon(Icons.chevron_right, color: c.label3)],
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}
