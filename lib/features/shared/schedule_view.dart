import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/ui/ui.dart';
import 'data.dart';
import 'lesson_row.dart';
import 'models.dart';

/// Haftalik jadval (M-PAR-08, M-STD-02, M-TCH-07): kun tanlagich + kun darslari.
///
/// [student] — ota-ona rejimida farzand ID; xodim/o'quvchi uchun `null`.
class ScheduleTab extends ConsumerStatefulWidget {
  const ScheduleTab({super.key, this.student, this.header, this.teacher = false, this.onLessonTap});

  final int? student;
  final Widget? header;

  /// O'qituvchi ko'rinishi: o'qituvchi o'rniga sinf ko'rsatiladi.
  final bool teacher;
  final void Function(Lesson lesson, DateTime day)? onLessonTap;

  @override
  ConsumerState<ScheduleTab> createState() => _ScheduleTabState();
}

class _ScheduleTabState extends ConsumerState<ScheduleTab> {
  late DateTime _day = _initialDay();

  static DateTime _initialDay() {
    final now = Fmt.dateOnly(DateTime.now());
    // Yakshanba — dushanbani ko'rsatamiz
    return now.weekday == DateTime.sunday ? now.add(const Duration(days: 1)) : now;
  }

  @override
  Widget build(BuildContext context) {
    final key = scheduleKey(_day, widget.student);
    final value = ref.watch(scheduleProvider(key));
    return AppPage(
      title: context.t('Jadval', 'Расписание'),
      root: true,
      header: widget.header,
      onRefresh: () => ref.refresh(scheduleProvider(key).future),
      children: [
        WeekStrip(
          selected: _day,
          onChanged: (d) => setState(() => _day = d),
          onPrevWeek: () => setState(() => _day = _day.subtract(const Duration(days: 7))),
          onNextWeek: () => setState(() => _day = _day.add(const Duration(days: 7))),
        ),
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(scheduleProvider(key)),
          data: (d) => [
            if (d.lessons.isEmpty)
              EmptyState(
                icon: Icons.event_available_outlined,
                tone: Tone.neutral,
                title: context.t("Dars yo'q", 'Уроков нет'),
                text: context.t("Bu kunga darslar rejalashtirilmagan", 'На этот день уроки не запланированы'),
              )
            else
              InsetGroup(
                header: '${Fmt.weekday(_day)}, ${Fmt.longDate(_day)}',
                indent: 76,
                footer: d.lessons.any((l) => l.cancelled || l.substituted)
                    ? context.t("O'zgarishlar belgilangan: bekor qilingan va o'rinbosar darslar", 'Отмечены изменения: отмены и замены')
                    : null,
                children: [
                  for (final l in d.lessons)
                    LessonRow(
                      lesson: l,
                      day: _day,
                      showTeacher: !widget.teacher,
                      showClass: widget.teacher,
                      onTap: widget.onLessonTap == null || l.cancelled ? null : () => widget.onLessonTap!(l, _day),
                    ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
