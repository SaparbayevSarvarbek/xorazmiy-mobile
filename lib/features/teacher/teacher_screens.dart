import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import '../common/announcements.dart';
import '../shared/data.dart';
import '../shared/labels.dart';
import '../shared/lesson_row.dart';
import '../shared/models.dart';
import '../shared/schedule_view.dart';
import 'teacher_data.dart';

void openLesson(BuildContext context, Lesson l, DateTime day) =>
    context.push('/t/lesson/${l.lessonId}?date=${Fmt.iso(day)}');

/// M-TCH-01: o'qituvchining "Bugun" sahifasi — hozirgi dars, kun darslari, tezkor havolalar.
class TeacherTodayTab extends ConsumerWidget {
  const TeacherTodayTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final s = ref.watch(sessionProvider);
    final schedule = ref.watch(scheduleProvider(scheduleKey(now)));
    final news = ref.watch(announcementsProvider).value ?? const <Announcement>[];
    final homeroom = s.access?.homeroom ?? const [];
    return AppPage(
      root: true,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${Fmt.weekday(now)}, ${Fmt.longDate(now)}', style: context.ty.sub.copyWith(color: context.c.label2)),
                  Text(context.t('Bugun', 'Сегодня'), style: context.ty.large),
                ],
              ),
            ),
            IconButton(
              tooltip: context.t('Bildirishnomalar', 'Уведомления'),
              onPressed: () => context.push('/notifications'),
              icon: Icon(Icons.notifications_none, color: context.c.accentText),
            ),
          ],
        ),
      ),
      onRefresh: () async {
        ref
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
            final focus = current ?? next;
            return [
              if (focus != null)
                HeroCard(
                  color: current != null ? context.c.accent : null,
                  onTap: () => openLesson(context, focus, now),
                  child: _FocusLesson(lesson: focus, now: current != null),
                ),
              StatsRow(
                items: [
                  StatItem('${active.length}', context.t('dars bugun', 'уроков сегодня')),
                  StatItem('${active.where((l) => l.isOver(now, now)).length}', context.t("o'tildi", 'проведено')),
                  StatItem('${active.where((l) => !l.isOver(now, now)).length}', context.t('qoldi', 'осталось')),
                ],
              ),
              InsetGroup(
                header: context.t('Darslarim', 'Мои уроки'),
                indent: 76,
                children: d.lessons.isEmpty
                    ? [ListRow(title: context.t("Bugun dars yo'q", 'Сегодня уроков нет'))]
                    : [
                        for (final l in d.lessons)
                          LessonRow(
                            lesson: l,
                            day: now,
                            showTeacher: false,
                            showClass: true,
                            onTap: l.cancelled ? null : () => openLesson(context, l, now),
                          ),
                      ],
              ),
            ];
          },
        ),
        InsetGroup(
          indent: context.ios ? 58 : 68,
          children: [
            if (homeroom.isNotEmpty)
              ListRow(
                leading: const RowIcon(Icons.groups_outlined, tone: Tone.ok),
                title: context.t('Sinfim: ${homeroom.first.name}', 'Мой класс: ${homeroom.first.name}'),
                subtitle: context.t('Bugungi davomat va signallar', 'Посещаемость и сигналы за сегодня'),
                onTap: () => context.push('/c/attendance'),
              ),
            ListRow(
              leading: const RowIcon(Icons.assignment_outlined, tone: Tone.info),
              title: context.t('Uy vazifasi berish', 'Задать домашнее задание'),
              onTap: () => context.push('/t/homework/new'),
            ),
            ListRow(
              leading: const RowIcon(Icons.schedule_outlined, tone: Tone.neutral),
              title: context.t('Ish soatlari', 'Рабочие часы'),
              onTap: () => context.push('/t/hours'),
            ),
          ],
        ),
        if (news.isNotEmpty)
          InsetGroup(
            header: context.t("E'lonlar", 'Объявления'),
            children: [
              for (final a in news.take(2))
                ListRow(title: a.title, subtitle: Fmt.relativeDay(a.publishedAt ?? now), onTap: () => context.push('/announcements/${a.id}')),
            ],
          ),
      ],
    );
  }
}

class _FocusLesson extends StatelessWidget {
  const _FocusLesson({required this.lesson, required this.now});

  final Lesson lesson;
  final bool now;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final fg = now ? c.onAccent : c.label;
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                now ? context.t('Hozir · ${lesson.start}–${lesson.end}', 'Сейчас · ${lesson.start}–${lesson.end}') : context.t('Keyingi · ${lesson.start}', 'Следующий · ${lesson.start}'),
                style: context.ty.foot.copyWith(color: now ? c.onAccent : c.label2, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text('${lesson.className ?? lesson.group} · ${lesson.subject}', style: context.ty.t3.copyWith(color: fg)),
              if (lesson.room != null)
                Text(context.t('${lesson.room}-xona', 'Кабинет ${lesson.room}'), style: context.ty.sub.copyWith(color: fg.withValues(alpha: 0.85))),
            ],
          ),
        ),
        Text(context.t('Ochish', 'Открыть'), style: context.ty.sub.copyWith(color: now ? c.onAccent : c.accentText, fontWeight: FontWeight.w600)),
        Icon(Icons.chevron_right, color: now ? c.onAccent : c.accentText),
      ],
    );
  }
}

/// M-TCH-07: o'qituvchi jadvali — dars bosilsa dars markazi.
class TeacherScheduleTab extends StatelessWidget {
  const TeacherScheduleTab({super.key});

  @override
  Widget build(BuildContext context) => ScheduleTab(teacher: true, onLessonTap: (l, d) => openLesson(context, l, d));
}

/// Jurnal: o'qituvchining guruhlari.
class JournalTab extends ConsumerWidget {
  const JournalTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(myGroupsProvider);
    return AppPage(
      title: context.t('Jurnal', 'Журнал'),
      root: true,
      onRefresh: () => ref.refresh(myGroupsProvider.future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(myGroupsProvider),
        data: (groups) => groups.isEmpty
            ? [EmptyState(icon: Icons.menu_book_outlined, tone: Tone.neutral, title: context.t("Guruh biriktirilmagan", 'Группы не назначены'))]
            : [
                InsetGroup(
                  header: context.t('Guruhlarim', 'Мои группы'),
                  indent: context.ios ? 58 : 68,
                  children: [
                    for (final g in groups)
                      ListRow(
                        leading: const RowIcon(Icons.class_outlined),
                        title: g.str('name'),
                        subtitle: g.str('subject_name'),
                        onTap: () => context.push('/t/journal/${g.integer('id')}'),
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}

/// Guruh jurnali: chorak bo'yicha o'quvchilar, o'rtacha va oxirgi baholar.
class JournalScreen extends ConsumerStatefulWidget {
  const JournalScreen({super.key, required this.groupId});

  final int groupId;

  @override
  ConsumerState<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends ConsumerState<JournalScreen> {
  int? _period;

  @override
  Widget build(BuildContext context) {
    final key = (group: widget.groupId, period: _period);
    final value = ref.watch(journalProvider(key));
    final homework = ref.watch(groupHomeworkProvider(widget.groupId));
    return AppPage(
      title: value.value?.obj('group').str('name') ?? context.t('Jurnal', 'Журнал'),
      subtitle: value.value?.obj('group').str('subject'),
      onRefresh: () => ref.refresh(journalProvider(key).future),
      actions: [
        IconButton(
          tooltip: context.t("Bugun baho qo'yish", 'Оценки за сегодня'),
          icon: const Icon(Icons.add),
          onPressed: () => context.push('/t/grades/${widget.groupId}?date=${Fmt.iso(DateTime.now())}'),
        ),
      ],
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(journalProvider(key)),
        data: (j) {
          final periods = j.list('periods');
          final cur = j.integer('period', 1);
          final students = j.list('students');
          final cells = j.obj('cells');
          final avgs = j.obj('averages');
          return [
            if (periods.length > 1)
              Segmented<int>(
                items: [for (final p in periods.take(4)) (p.integer('number'), Labels.period(p.integer('number')))],
                value: cur,
                onChanged: (p) => setState(() => _period = p),
              ),
            InsetGroup(
              header: context.t("O'quvchilar", 'Ученики'),
              children: [
                for (final s in students)
                  _JournalRow(
                    name: s.str('full_name'),
                    average: avgs.dbl('${s.integer('id')}'),
                    marks: () {
                      final m = cells.objN('${s.integer('id')}') ?? const <String, dynamic>{};
                      final keys = m.keys.toList()..sort();
                      return [for (final k in keys.reversed.take(6)) asJson(m[k]).intN('value')].whereType<int>().toList();
                    }(),
                  ),
              ],
            ),
            ...asyncChildren(
              homework,
              data: (list) => list.isEmpty
                  ? const <Widget>[]
                  : [
                      InsetGroup(
                        header: context.t('Uy vazifalari', 'Домашние задания'),
                        actionLabel: context.t('Yangi', 'Новое'),
                        onAction: () => context.push('/t/homework/new?group=${widget.groupId}'),
                        children: [
                          for (final h in list.take(5))
                            ListRow(
                              title: h.str('title'),
                              subtitle: context.t('Muddat ${Fmt.date(h.date('due_date'))}', 'Срок ${Fmt.date(h.date('due_date'))}'),
                            ),
                        ],
                      ),
                    ],
            ),
          ];
        },
      ),
    );
  }
}

class _JournalRow extends StatelessWidget {
  const _JournalRow({required this.name, required this.average, required this.marks});

  final String name;
  final double? average;
  final List<int> marks;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: context.ty.body),
                const SizedBox(height: 4),
                marks.isEmpty
                    ? Text(context.t("Baho yo'q", 'Нет оценок'), style: context.ty.sub.copyWith(color: context.c.label3))
                    : Wrap(
                        spacing: 6,
                        children: [
                          for (final m in marks)
                            Text('$m', style: context.ty.sub.copyWith(color: GradeChip.toneOf(m).fg(context), fontWeight: FontWeight.w700)),
                        ],
                      ),
              ],
            ),
          ),
          GradeChip(average),
        ],
      ),
    );
  }
}

/// M-TCH-06: uy vazifasi berish.
class HomeworkFormScreen extends ConsumerStatefulWidget {
  const HomeworkFormScreen({super.key, this.groupId});

  final int? groupId;

  @override
  ConsumerState<HomeworkFormScreen> createState() => _HomeworkFormScreenState();
}

class _HomeworkFormScreenState extends ConsumerState<HomeworkFormScreen> {
  late int? _group = widget.groupId;
  final _title = TextEditingController();
  final _desc = TextEditingController();
  DateTime _due = Fmt.dateOnly(DateTime.now()).add(const Duration(days: 2));
  bool _busy = false;
  bool _invalid = false;

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_group == null) {
      Snack.error(context.t('Guruhni tanlang', 'Выберите группу'));
      return;
    }
    if (_title.text.trim().length < 3) {
      setState(() => _invalid = true);
      Snack.error(context.t('Vazifa nomini yozing', 'Введите название задания'));
      return;
    }
    setState(() => _busy = true);
    final ok = await runAction(
      () => ref.read(apiProvider).post('homework/', {
        'group': _group,
        'title': _title.text.trim(),
        'description': _desc.text.trim(),
        'assigned_on': Fmt.iso(DateTime.now()),
        'due_date': Fmt.iso(_due),
      }),
      success: context.t('Vazifa berildi', 'Задание отправлено'),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) {
      ref.invalidate(groupHomeworkProvider(_group!));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = ref.watch(myGroupsProvider).value ?? const <Json>[];
    final group = groups.where((g) => g.integer('id') == _group).firstOrNull;
    return AppPage(
      title: context.t('Uy vazifasi', 'Домашнее задание'),
      surface: true,
      footer: FooterBar(children: [AppButton(context.t('Vazifani berish', 'Отправить задание'), busy: _busy, onPressed: _submit)]),
      children: [
        InsetGroup(
          children: [
            ListRow(
              title: context.t('Guruh', 'Группа'),
              value: group?.str('name') ?? context.t('Tanlang', 'Выберите'),
              onTap: () async {
                final v = await pickOption<int>(
                  context,
                  title: context.t('Guruh', 'Группа'),
                  selected: _group,
                  options: [for (final g in groups) (value: g.integer('id'), label: g.str('name'), sub: g.str('subject_name'))],
                );
                if (v != null) setState(() => _group = v);
              },
            ),
            ListRow(
              title: context.t('Muddat', 'Срок'),
              value: '${Fmt.date(_due)}, ${Fmt.weekday(_due).toLowerCase()}',
              onTap: () async {
                final d = await pickDate(context, initial: _due, first: DateTime.now());
                if (d != null) setState(() => _due = d);
              },
            ),
          ],
        ),
        AppTextField(
          controller: _title,
          label: context.t('Nomi', 'Название'),
          hint: context.t('Masalan: 45-mashq', 'Например: упражнение 45'),
          invalid: _invalid,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_invalid) setState(() => _invalid = false);
          },
        ),
        AppTextField(
          controller: _desc,
          label: context.t('Tavsif (ixtiyoriy)', 'Описание (необязательно)'),
          maxLines: 6,
          minLines: 3,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}

/// M-TCH-08: ish soatlari (NFC kirish/chiqish) va dars soatlari.
class WorkHoursScreen extends ConsumerStatefulWidget {
  const WorkHoursScreen({super.key});

  @override
  ConsumerState<WorkHoursScreen> createState() => _WorkHoursScreenState();
}

class _WorkHoursScreenState extends ConsumerState<WorkHoursScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final key = Fmt.isoMonth(_month);
    final value = ref.watch(worktimeProvider(key));
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    return AppPage(
      title: context.t('Ish soatlari', 'Рабочие часы'),
      onRefresh: () => ref.refresh(worktimeProvider(key).future),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
              icon: const Icon(Icons.chevron_left),
              color: context.c.accentText,
            ),
            Expanded(child: Text(Fmt.monthYear(_month), textAlign: TextAlign.center, style: context.ty.head)),
            IconButton(
              onPressed: isCurrent ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
              icon: const Icon(Icons.chevron_right),
              color: context.c.accentText,
            ),
          ],
        ),
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(worktimeProvider(key)),
          data: (w) {
            final days = w.list('days').reversed.toList();
            final missing = days.where((d) => d.flag('missing_exit')).length;
            return [
              StatsRow(
                items: [
                  StatItem(Fmt.decimal(w.dbl('total_hours') ?? 0), context.t('soat maktabda', 'часов в школе')),
                  StatItem('${w.integer('lesson_hours')}', context.t('dars soati', 'уроков')),
                  StatItem('$missing', context.t("chiqish yo'q", 'без выхода'), tone: missing > 0 ? Tone.bad : null),
                ],
              ),
              if (days.isEmpty)
                EmptyState(icon: Icons.schedule_outlined, tone: Tone.neutral, title: context.t("Bu oyda yozuv yo'q", 'Записей за месяц нет'))
              else
                InsetGroup(
                  header: context.t('Kunlar', 'Дни'),
                  children: [
                    for (final d in days)
                      ListRow(
                        title: '${Fmt.relativeDay(DateTime.parse(d.str('date')))}, ${Fmt.weekday(DateTime.parse(d.str('date'))).toLowerCase()}',
                        subtitle: '${d.strN('in') ?? '—'} – ${d.strN('out') ?? '—'}',
                        value: Fmt.decimal(d.integer('minutes') / 60),
                        trailing: d.flag('missing_exit') ? StatusText(context.t("Chiqish yo'q", 'Нет выхода'), Tone.bad) : null,
                      ),
                  ],
                  footer: context.t("Soatlar NFC kirish va chiqish bo'yicha hisoblanadi.", 'Часы считаются по входу и выходу NFC.'),
                ),
            ];
          },
        ),
      ],
    );
  }
}

/// M-TCH-09: oylik — yakunlangan oylar va joriy hisob-kitob.
class SalaryScreen extends ConsumerWidget {
  const SalaryScreen({super.key});

  void _detail(BuildContext context, Json p) {
    showAppSheet<void>(
      context,
      title: Fmt.monthYear(DateTime.parse('${p.str('month')}-01')),
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InsetGroup(
            children: [
              ListRow(title: ctx.t('Asosiy', 'Основная часть'), value: Fmt.money(p.integer('base'))),
              ListRow(title: ctx.t('Dars soatlari', 'Уроков'), value: '${p.integer('lesson_hours')}'),
              ListRow(title: ctx.t('Ishlagan soat', 'Отработано часов'), value: Fmt.decimal(p.dbl('worked_hours') ?? 0)),
              ListRow(title: ctx.t('Ustamalar', 'Надбавки'), value: Fmt.money(p.integer('bonuses'))),
              ListRow(title: ctx.t('Ushlanmalar', 'Удержания'), value: Fmt.money(p.integer('deductions'))),
              ListRow(
                title: ctx.t('Jami', 'Итого'),
                titleStyle: ctx.ty.head,
                value: Fmt.money(p.integer('total')),
              ),
            ],
          ),
          if (p.list('adjustments').isNotEmpty) ...[
            const SizedBox(height: 12),
            InsetGroup(
              header: ctx.t('Tuzatishlar', 'Корректировки'),
              children: [
                for (final a in p.list('adjustments'))
                  ListRow(title: a.str('reason'), value: Fmt.money(a.integer('amount'))),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(payrollProvider);
    return AppPage(
      title: context.t('Oylik', 'Зарплата'),
      onRefresh: () => ref.refresh(payrollProvider.future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(payrollProvider),
        data: (list) => list.isEmpty
            ? [
                EmptyState(
                  icon: Icons.payments_outlined,
                  tone: Tone.neutral,
                  title: context.t("Hali hisob-kitob yo'q", 'Расчётов пока нет'),
                  text: context.t("Oy yakunlangach shu yerda ko'rinadi", 'Появится после закрытия месяца'),
                ),
              ]
            : [
                InsetGroup(
                  children: [
                    for (final p in list)
                      ListRow(
                        title: Fmt.monthYear(DateTime.parse('${p.str('month')}-01')),
                        value: p.str('status') == 'final' ? Fmt.money(p.integer('total')) : null,
                        trailing: p.str('status') == 'final' ? null : StatusText(context.t('Hisoblanmoqda', 'Рассчитывается'), Tone.warn),
                        onTap: p.str('status') == 'final' ? () => _detail(context, p) : null,
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}
