import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import '../common/announcements.dart';
import '../shared/data.dart';
import '../shared/lesson_row.dart';
import '../shared/models.dart';
import '../shell/home_shell.dart';

/// M-STD-01: o'quvchining "Bugun" sahifasi — hozirgi/keyingi dars, darslar, yaqin vazifalar.
class StudentTodayTab extends ConsumerWidget {
  const StudentTodayTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final me = ref.watch(sessionProvider).me;
    final schedule = ref.watch(scheduleProvider(scheduleKey(now)));
    final homework = ref.watch(homeworkListProvider);
    final news = ref.watch(announcementsProvider).value ?? const <Announcement>[];
    final tabs = ref.read(homeTabProvider.notifier);
    return AppPage(
      root: true,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${Fmt.weekday(now)}, ${Fmt.longDate(now)}', style: context.ty.sub.copyWith(color: context.c.label2)),
            const SizedBox(height: 2),
            Text(
              context.t('Salom, ${Fmt.firstName(me?.fullName ?? '')}!', 'Привет, ${Fmt.firstName(me?.fullName ?? '')}!'),
              style: context.ty.large,
            ),
          ],
        ),
      ),
      onRefresh: () async {
        ref
          ..invalidate(homeworkListProvider)
          ..invalidate(announcementsProvider)
          ..invalidate(scheduleProvider(scheduleKey(now)));
        await ref.read(scheduleProvider(scheduleKey(now)).future);
      },
      children: [
        ...asyncChildren(
          schedule,
          skeleton: SkeletonKind.home,
          onRetry: () => ref.invalidate(scheduleProvider(scheduleKey(now))),
          data: (d) {
            final active = d.lessons.where((l) => !l.cancelled).toList();
            final current = active.where((l) => l.isNow(now, now)).firstOrNull;
            final next = active.where((l) => now.isBefore(Fmt.atTime(now, l.start))).firstOrNull;
            return [
              _NowCard(current: current, next: next, done: active.isNotEmpty && current == null && next == null),
              InsetGroup(
                header: context.t('Bugungi darslar', 'Уроки сегодня'),
                actionLabel: context.t('Jadval', 'Расписание'),
                onAction: () => tabs.select(1),
                indent: 76,
                children: d.lessons.isEmpty
                    ? [ListRow(title: context.t("Bugun dars yo'q", 'Сегодня уроков нет'))]
                    : [for (final l in d.lessons) LessonRow(lesson: l, day: now)],
              ),
            ];
          },
        ),
        ...asyncChildren(
          homework,
          data: (list) {
            final upcoming = list.where((h) => !h.overdue).toList()..sort((a, b) => a.dueDate.compareTo(b.dueDate));
            if (upcoming.isEmpty) return const <Widget>[];
            return [
              InsetGroup(
                header: context.t('Uy vazifalari', 'Домашние задания'),
                actionLabel: context.t('Hammasi', 'Все'),
                onAction: () => tabs.select(3),
                children: [for (final h in upcoming.take(3)) _HomeworkRow(h)],
              ),
            ];
          },
        ),
        if (news.isNotEmpty)
          InsetGroup(
            header: context.t("E'lonlar", 'Объявления'),
            children: [
              for (final a in news.take(2))
                ListRow(
                  title: a.title,
                  subtitle: Fmt.relativeDay(a.publishedAt ?? now),
                  onTap: () => context.push('/announcements/${a.id}'),
                ),
            ],
          ),
      ],
    );
  }
}

class _NowCard extends StatelessWidget {
  const _NowCard({this.current, this.next, required this.done});

  final Lesson? current;
  final Lesson? next;
  final bool done;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final l = current ?? next;
    final label = current != null
        ? context.t('Hozir', 'Сейчас')
        : next != null
            ? context.t('Keyingi dars · ${next!.start}', 'Следующий урок · ${next!.start}')
            : done
                ? context.t('Darslar tugadi', 'Уроки закончились')
                : context.t('Bugun dars yo\'q', 'Сегодня уроков нет');
    return HeroCard(
      color: current != null ? c.accent : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.ty.foot.copyWith(color: current != null ? c.onAccent : c.label2, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            l?.subject ?? context.t('Dam oling!', 'Отдыхайте!'),
            style: context.ty.t2.copyWith(fontWeight: FontWeight.w700, color: current != null ? c.onAccent : c.label),
          ),
          if (l != null)
            Text(
              [l.start, l.end].join('–') + (l.room != null ? context.t(' · ${l.room}-xona', ' · каб. ${l.room}') : '') + ' · ${l.teacher}',
              style: context.ty.sub.copyWith(color: current != null ? c.onAccent.withValues(alpha: 0.85) : c.label2),
            ),
        ],
      ),
    );
  }
}

class _HomeworkRow extends StatelessWidget {
  const _HomeworkRow(this.h);
  final Homework h;

  @override
  Widget build(BuildContext context) {
    final days = Fmt.dateOnly(h.dueDate).difference(Fmt.dateOnly(DateTime.now())).inDays;
    final (text, tone) = h.overdue
        ? (context.t("Muddati o'tdi", 'Просрочено'), Tone.bad)
        : days == 0
            ? (context.t('Bugun', 'Сегодня'), Tone.warn)
            : days == 1
                ? (context.t('Ertaga', 'Завтра'), Tone.warn)
                : (Fmt.dayMonth(h.dueDate), Tone.neutral);
    return ListRow(
      title: h.title,
      subtitle: h.subject,
      trailing: StatusText(text, tone),
      onTap: () => context.push('/s/homework/${h.id}'),
    );
  }
}

/// M-STD-04: uy vazifalari ro'yxati (joriy / o'tgan).
class HomeworkTab extends ConsumerStatefulWidget {
  const HomeworkTab({super.key});

  @override
  ConsumerState<HomeworkTab> createState() => _HomeworkTabState();
}

class _HomeworkTabState extends ConsumerState<HomeworkTab> {
  bool _past = false;

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(homeworkListProvider);
    return AppPage(
      title: context.t('Vazifalar', 'Задания'),
      root: true,
      onRefresh: () => ref.refresh(homeworkListProvider.future),
      children: [
        Segmented<bool>(
          items: [(false, context.t('Joriy', 'Текущие')), (true, context.t("O'tgan", 'Прошедшие'))],
          value: _past,
          onChanged: (v) => setState(() => _past = v),
        ),
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(homeworkListProvider),
          data: (list) {
            final items = list.where((h) => h.overdue == _past).toList()
              ..sort((a, b) => _past ? b.dueDate.compareTo(a.dueDate) : a.dueDate.compareTo(b.dueDate));
            if (items.isEmpty) {
              return [
                EmptyState(
                  icon: Icons.assignment_turned_in_outlined,
                  tone: _past ? Tone.neutral : Tone.ok,
                  title: _past ? context.t("O'tgan vazifa yo'q", 'Прошедших заданий нет') : context.t("Hozircha vazifa yo'q", 'Заданий пока нет'),
                  text: _past ? null : context.t("O'qituvchi vazifa berganda shu yerda ko'rinadi", 'Здесь появятся задания от учителей'),
                ),
              ];
            }
            final byDue = <DateTime, List<Homework>>{};
            for (final h in items) {
              byDue.putIfAbsent(Fmt.dateOnly(h.dueDate), () => []).add(h);
            }
            return [
              for (final e in byDue.entries)
                InsetGroup(
                  header: context.t('Muddat: ${Fmt.relativeDay(e.key)}', 'Срок: ${Fmt.relativeDay(e.key)}'),
                  children: [for (final h in e.value) _HomeworkRow(h)],
                ),
            ];
          },
        ),
      ],
    );
  }
}

/// M-STD-05: uy vazifasi tafsiloti.
class HomeworkScreen extends ConsumerWidget {
  const HomeworkScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(homeworkProvider(id));
    return AppPage(
      title: context.t('Uy vazifasi', 'Домашнее задание'),
      surface: true,
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(homeworkProvider(id)),
        data: (h) => [
          Text(h.subject, style: context.ty.sub.copyWith(color: context.c.accentText, fontWeight: FontWeight.w600)),
          Text(h.title, style: context.ty.t2),
          InsetGroup(
            children: [
              ListRow(title: context.t('Berilgan', 'Задано'), value: Fmt.date(h.assignedOn)),
              ListRow(
                title: context.t('Muddat', 'Срок'),
                value: Fmt.date(h.dueDate),
                trailing: h.overdue ? StatusText(context.t("O'tdi", 'Прошёл'), Tone.bad) : null,
              ),
              ListRow(title: context.t('Guruh', 'Группа'), value: h.groupName),
            ],
          ),
          if (h.description.isNotEmpty) SelectableText(h.description, style: context.ty.body.copyWith(height: 1.45)),
        ],
      ),
    );
  }
}
