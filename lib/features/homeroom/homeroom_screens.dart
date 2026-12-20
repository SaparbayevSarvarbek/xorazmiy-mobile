import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import '../shared/data.dart';
import '../shared/files.dart';
import '../shared/labels.dart';
import '../shared/models.dart';

/// Sinf rahbari ish maydoni (DEC-16): sinf ID — `me/access` dagi `homeroom`.
final homeroomClassProvider = Provider<({int id, String name})?>((ref) {
  final h = ref.watch(sessionProvider.select((s) => s.access?.homeroom));
  if (h == null || h.isEmpty) return null;
  return (id: h.first.id, name: h.first.name);
});

final classStudentsProvider = FutureProvider<List<Json>>((ref) async {
  final cls = ref.watch(homeroomClassProvider);
  if (cls == null) return const [];
  return ref.read(apiProvider).getList('students/', query: {'school_class': cls.id, 'page_size': 200, 'ordering': 'full_name'}, cache: true);
});

final classTodayProvider = FutureProvider<Json?>((ref) async {
  final cls = ref.watch(homeroomClassProvider);
  if (cls == null) return null;
  final d = await ref.read(apiProvider).getJson('attendance/daily/', cache: true);
  return d.list('classes').where((c) => c.integer('class_id') == cls.id).firstOrNull;
});

final classMonthProvider = FutureProvider.family<Json, String>((ref, month) async {
  final cls = ref.watch(homeroomClassProvider);
  if (cls == null) return const {};
  return ref.read(apiProvider).getJson('attendance/classes/${cls.id}/month/', query: {'month': month}, cache: true);
});

final pendingExcusesProvider = FutureProvider<List<Excuse>>((ref) async {
  final rows = await ref.read(apiProvider).getList('attendance/excuses/', query: {'status': 'pending', 'page_size': 50});
  return rows.map(Excuse.fromJson).toList();
});

final absenceAlertsProvider = FutureProvider<List<Json>>((ref) async {
  final cls = ref.watch(homeroomClassProvider);
  final rows = asJsonList(await ref.read(apiProvider).get('attendance/alerts/absence/'));
  return cls == null ? rows : rows.where((r) => r.str('class_name') == cls.name).toList();
});

/// M-CLS-01: "Sinfim" — bugungi holat, so'rovlar, o'quvchilar va bo'limlar.
class MyClassTab extends ConsumerWidget {
  const MyClassTab({super.key});

  Future<void> _decide(BuildContext context, WidgetRef ref, Excuse e, bool approve) async {
    String? note;
    if (!approve) {
      note = await promptText(
        context,
        title: L.tr('Rad etish sababi', 'Причина отказа'),
        label: L.tr('Sabab', 'Причина'),
        confirmLabel: L.tr('Rad etish', 'Отклонить'),
        minLength: 3,
        destructive: true,
      );
      if (note == null) return;
    }
    final r = await runAction(
      () => ref.read(apiProvider).post('attendance/excuses/${e.id}/${approve ? 'approve' : 'reject'}/', {'note': note ?? ''}),
      success: approve ? L.tr('Tasdiqlandi', 'Одобрено') : L.tr('Rad etildi', 'Отклонено'),
    );
    if (r != null) {
      ref
        ..invalidate(pendingExcusesProvider)
        ..invalidate(classTodayProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cls = ref.watch(homeroomClassProvider);
    final today = ref.watch(classTodayProvider);
    final students = ref.watch(classStudentsProvider);
    final pending = ref.watch(pendingExcusesProvider).value ?? const <Excuse>[];
    final alerts = ref.watch(absenceAlertsProvider).value ?? const <Json>[];
    return AppPage(
      title: cls == null ? context.t('Sinfim', 'Мой класс') : context.t('${cls.name} sinf', 'Класс ${cls.name}'),
      root: true,
      onRefresh: () async {
        ref
          ..invalidate(pendingExcusesProvider)
          ..invalidate(absenceAlertsProvider)
          ..invalidate(classStudentsProvider)
          ..invalidate(classTodayProvider);
        await ref.read(classTodayProvider.future);
      },
      children: [
        ...asyncChildren(
          today,
          skeleton: SkeletonKind.home,
          onRetry: () => ref.invalidate(classTodayProvider),
          data: (t) => t == null
              ? const <Widget>[]
              : [
                  HeroCard(
                    onTap: () => context.push('/c/attendance'),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(context.t('Bugun · ${Fmt.time(DateTime.now())}', 'Сегодня · ${Fmt.time(DateTime.now())}'),
                            style: context.ty.foot.copyWith(color: context.c.label2, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 6),
                        Text(
                          context.t('Maktabda ${t.integer('in_school')} / ${t.integer('enrolled')}', 'В школе ${t.integer('in_school')} / ${t.integer('enrolled')}'),
                          style: context.ty.t2.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 16,
                          runSpacing: 6,
                          children: [
                            StatusText(context.t('Kechikdi: ${t.integer('late')}', 'Опоздали: ${t.integer('late')}'), Tone.warn),
                            StatusText(context.t('Kelmadi: ${t.integer('absent')}', 'Нет: ${t.integer('absent')}'), Tone.bad),
                            StatusText(context.t('Sababli: ${t.integer('excused')}', 'Уваж.: ${t.integer('excused')}'), Tone.info),
                          ],
                        ),
                        if (t.integer('in_school_not_in_lesson') > 0) ...[
                          const SizedBox(height: 8),
                          Text(
                            context.t('${t.integer('in_school_not_in_lesson')} nafari maktabda, lekin darsda emas',
                                '${t.integer('in_school_not_in_lesson')} в школе, но не на уроке'),
                            style: context.ty.sub.copyWith(color: context.c.warn),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
        ),
        if (pending.isNotEmpty)
          InsetGroup(
            header: context.t("Sababli qoldirish so'rovlari", 'Запросы на уважительную причину'),
            children: [
              for (final e in pending)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(e.studentName, style: context.ty.head),
                      Text('${Fmt.date(e.from)} – ${Fmt.date(e.to)} · ${e.reason}', style: context.ty.sub.copyWith(color: context.c.label2)),
                      Text(context.t('Yubordi: ${e.submittedBy}', 'Отправил(а): ${e.submittedBy}'), style: context.ty.foot.copyWith(color: context.c.label3)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: AppButton(context.t('Rad etish', 'Отклонить'), kind: ButtonKind.secondary, compact: true, onPressed: () => _decide(context, ref, e, false)),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: AppButton(context.t('Tasdiqlash', 'Одобрить'), compact: true, onPressed: () => _decide(context, ref, e, true)),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
            ],
          ),
        InsetGroup(
          indent: context.ios ? 58 : 68,
          children: [
            ListRow(
              leading: const RowIcon(Icons.calendar_month_outlined, tone: Tone.ok),
              title: context.t('Sinf davomati', 'Посещаемость класса'),
              onTap: () => context.push('/c/attendance'),
            ),
            ListRow(
              leading: const RowIcon(Icons.warning_amber_outlined, tone: Tone.bad),
              title: context.t('Qoldirish signallari', 'Сигналы о пропусках'),
              trailing: alerts.isEmpty ? null : CountBadge(alerts.length),
              onTap: () => context.push('/c/alerts'),
            ),
            ListRow(
              leading: const RowIcon(Icons.contacts_outlined, tone: Tone.info),
              title: context.t('Ota-onalar', 'Родители'),
              onTap: () => context.push('/c/parents'),
            ),
            ListRow(
              leading: const RowIcon(Icons.insights_outlined, tone: Tone.accent),
              title: context.t('Sinf hisoboti', 'Отчёт по классу'),
              onTap: () => context.push('/c/report'),
            ),
          ],
        ),
        ...asyncChildren(
          students,
          onRetry: () => ref.invalidate(classStudentsProvider),
          data: (list) => [
            InsetGroup(
              header: context.t("O'quvchilar · ${list.length}", 'Ученики · ${list.length}'),
              indent: 68,
              children: [
                for (final s in list)
                  ListRow(
                    leading: Avatar(s.str('full_name'), size: 40, photoUrl: s.strN('photo')),
                    title: s.str('full_name'),
                    trailing: s.objN('nfc_card')?.str('status') == 'blocked'
                        ? StatusText(context.t('Karta bloklangan', 'Карта заблок.'), Tone.bad)
                        : null,
                    onTap: () => context.push('/c/student/${s.integer('id')}'),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

/// M-CLS-02: sinf davomati — oy bo'yicha har o'quvchi.
class ClassAttendanceScreen extends ConsumerStatefulWidget {
  const ClassAttendanceScreen({super.key});

  @override
  ConsumerState<ClassAttendanceScreen> createState() => _ClassAttendanceScreenState();
}

class _ClassAttendanceScreenState extends ConsumerState<ClassAttendanceScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final key = Fmt.isoMonth(_month);
    final value = ref.watch(classMonthProvider(key));
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    return AppPage(
      title: context.t('Sinf davomati', 'Посещаемость класса'),
      subtitle: ref.watch(homeroomClassProvider)?.name,
      onRefresh: () => ref.refresh(classMonthProvider(key).future),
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
          onRetry: () => ref.invalidate(classMonthProvider(key)),
          data: (m) {
            final students = m.list('students');
            if (students.isEmpty) return [EmptyState(icon: Icons.group_off_outlined, tone: Tone.neutral, title: context.t("Ma'lumot yo'q", 'Нет данных'))];
            return [
              InsetGroup(
                footer: context.t("Kunlik chiziq: yashil — keldi, sariq — kechikdi, ko'k — sababli, qizil — kelmadi.",
                    'Полоса дней: зелёный — был, жёлтый — опоздал, синий — уваж., красный — отсутствовал.'),
                children: [
                  for (final s in students)
                    InkWell(
                      onTap: () => context.push('/c/student/${s.integer('student_id')}'),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(child: Text(s.str('full_name'), style: context.ty.body)),
                                Text(
                                  context.t(
                                    '${s.obj('totals').integer('absent')} kelmadi · ${s.obj('totals').integer('late')} kech.',
                                    'нет ${s.obj('totals').integer('absent')} · опозд. ${s.obj('totals').integer('late')}',
                                  ),
                                  style: context.ty.foot.copyWith(color: context.c.label2),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            _DayStrip(days: s.strings('days'), month: _month),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ];
          },
        ),
      ],
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({required this.days, required this.month});

  final List<String> days;
  final DateTime month;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Color colorOf(String s) => switch (s) {
          'present' => c.ok,
          'late' => c.warn,
          'excused' => c.info,
          'absent' => c.bad,
          _ => c.fill,
        };
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < days.length; i++)
            Expanded(
              child: Container(
                height: 14,
                margin: const EdgeInsets.symmetric(horizontal: 0.75),
                decoration: BoxDecoration(
                  color: DateTime(month.year, month.month, i + 1).weekday == DateTime.sunday ? Colors.transparent : colorOf(days[i]),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// M-CLS-03: o'quvchi davomati va sababli qoldirish qo'shish; M-CLS-09: kartani bloklash.
class ClassStudentScreen extends ConsumerWidget {
  const ClassStudentScreen({super.key, required this.studentId});

  final int studentId;

  Future<void> _addExcuse(BuildContext context, WidgetRef ref) async {
    final from = await pickDate(context, first: DateTime.now().subtract(const Duration(days: 60)));
    if (from == null || !context.mounted) return;
    final to = await pickDate(context, initial: from, first: from);
    if (to == null || !context.mounted) return;
    final reason = await promptText(
      context,
      title: L.tr('Sababli qoldirish', 'Уважительная причина'),
      message: '${Fmt.date(from)} – ${Fmt.date(to)}',
      label: L.tr('Sabab', 'Причина'),
      confirmLabel: L.tr("Qo'shish", 'Добавить'),
      minLength: 3,
    );
    if (reason == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('attendance/excuses/', {
        'student': studentId,
        'date_from': Fmt.iso(from),
        'date_to': Fmt.iso(to),
        'reason': reason,
      }),
      success: L.tr("Sababli qoldirish qo'shildi", 'Уважительная причина добавлена'),
    );
    if (r != null) ref.invalidate(studentAttendanceProvider);
  }

  Future<void> _blockCard(BuildContext context, WidgetRef ref, int cardId, String name) async {
    final reason = await pickOption<String>(
      context,
      title: L.tr('Kartani bloklash sababi', 'Причина блокировки'),
      options: [
        (value: 'lost', label: L.tr("Yo'qolgan", 'Утеряна'), sub: null),
        (value: 'damaged', label: L.tr('Shikastlangan', 'Повреждена'), sub: null),
        (value: 'other', label: L.tr('Boshqa', 'Другое'), sub: null),
      ],
      footer: L.tr("$name kartasi darhol ishlamay qoladi.", 'Карта ученика $name сразу перестанет работать.'),
    );
    if (reason == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('nfc/cards/$cardId/block/', {'reason': reason}),
      success: L.tr('Karta bloklandi', 'Карта заблокирована'),
    );
    if (r != null) ref.invalidate(classStudentsProvider);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final students = ref.watch(classStudentsProvider).value ?? const <Json>[];
    final s = students.where((x) => x.integer('id') == studentId).firstOrNull;
    final key = monthKey(studentId, DateTime.now());
    final value = ref.watch(studentAttendanceProvider(key));
    final card = s?.objN('nfc_card');
    return AppPage(
      title: s?.str('full_name') ?? context.t("O'quvchi", 'Ученик'),
      subtitle: s?.strN('class_name'),
      onRefresh: () => ref.refresh(studentAttendanceProvider(key).future),
      footer: FooterBar(
        children: [AppButton(context.t("Sababli qoldirish qo'shish", 'Добавить уважительную причину'), kind: ButtonKind.secondary, onPressed: () => _addExcuse(context, ref))],
      ),
      children: [
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(studentAttendanceProvider(key)),
          data: (att) {
            final marks = [...att.lessons]..sort((a, b) => b.date.compareTo(a.date));
            final counts = <String, int>{};
            for (final m in marks) {
              counts[m.status] = (counts[m.status] ?? 0) + 1;
            }
            return [
              StatsRow(
                items: [
                  StatItem('${counts['present'] ?? 0}', context.t('Keldi', 'Был'), tone: Tone.ok),
                  StatItem('${counts['late'] ?? 0}', context.t('Kechikdi', 'Опоздал'), tone: Tone.warn),
                  StatItem('${counts['excused'] ?? 0}', context.t('Sababli', 'Уваж.'), tone: Tone.info),
                  StatItem('${counts['absent'] ?? 0}', context.t('Kelmadi', 'Нет'), tone: Tone.bad),
                ],
              ),
              InsetGroup(
                header: context.t("So'nggi darslar", 'Последние уроки'),
                children: marks.isEmpty
                    ? [ListRow(title: context.t("Belgi yo'q", 'Отметок нет'))]
                    : [
                        for (final m in marks.take(20))
                          ListRow(
                            title: m.subject,
                            subtitle: '${Fmt.relativeDay(m.date)} · ${m.time}',
                            trailing: StatusText(Labels.attendance(m.status).$1, Labels.attendance(m.status).$2),
                          ),
                      ],
              ),
            ];
          },
        ),
        if (s != null && s.list('guardians').isNotEmpty)
          InsetGroup(
            header: context.t('Ota-onalar', 'Родители'),
            children: [
              for (final g in s.list('guardians'))
                ListRow(
                  title: g.str('full_name'),
                  subtitle: '${Labels.relation(g.str('relation'))} · ${Fmt.phone(g.strN('phone'))}',
                  trailing: IconButton(
                    tooltip: context.t("Qo'ng'iroq qilish", 'Позвонить'),
                    icon: Icon(Icons.call_outlined, color: context.c.accentText),
                    onPressed: () => callPhone(g.strN('phone')),
                  ),
                ),
            ],
          ),
        if (card != null)
          InsetGroup(
            header: context.t('NFC karta', 'NFC-карта'),
            children: [
              ListRow(
                title: card.str('uid'),
                trailing: card.str('status') == 'issued'
                    ? StatusText(context.t('Faol', 'Активна'), Tone.ok)
                    : StatusText(context.t('Bloklangan', 'Заблокирована'), Tone.bad),
              ),
              if (card.str('status') == 'issued')
                ListRow(
                  title: context.t('Kartani bloklash', 'Заблокировать карту'),
                  titleStyle: context.ty.body.copyWith(color: context.c.bad),
                  chevron: false,
                  onTap: () => _blockCard(context, ref, card.integer('id'), s?.str('full_name') ?? ''),
                ),
            ],
          ),
      ],
    );
  }
}

/// M-CLS-04: ota-onalar ro'yxati va qo'ng'iroq.
class ClassParentsScreen extends ConsumerWidget {
  const ClassParentsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(classStudentsProvider);
    return AppPage(
      title: context.t('Ota-onalar', 'Родители'),
      onRefresh: () => ref.refresh(classStudentsProvider.future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(classStudentsProvider),
        data: (list) => [
          for (final s in list)
            InsetGroup(
              header: s.str('full_name'),
              children: s.list('guardians').isEmpty
                  ? [ListRow(title: context.t("Ota-ona biriktirilmagan", 'Родитель не привязан'), enabled: false)]
                  : [
                      for (final g in s.list('guardians'))
                        ListRow(
                          title: g.str('full_name'),
                          subtitle: '${Labels.relation(g.str('relation'))} · ${Fmt.phone(g.strN('phone'))}',
                          trailing: IconButton(
                            tooltip: context.t("Qo'ng'iroq qilish", 'Позвонить'),
                            icon: Icon(Icons.call_outlined, color: context.c.accentText),
                            onPressed: () => callPhone(g.strN('phone')),
                          ),
                        ),
                    ],
            ),
        ],
      ),
    );
  }
}

final _classReportProvider = FutureProvider<Json>((ref) async {
  final cls = ref.watch(homeroomClassProvider);
  if (cls == null) return const {};
  return ref.read(apiProvider).getJson('reports/class/${cls.id}/', cache: true);
});

/// M-CLS-06: sinf hisoboti — davomat foizi va o'rtacha baho.
class ClassReportScreen extends ConsumerWidget {
  const ClassReportScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_classReportProvider);
    return AppPage(
      title: context.t('Sinf hisoboti', 'Отчёт по классу'),
      onRefresh: () => ref.refresh(_classReportProvider.future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(_classReportProvider),
        data: (r) {
          final totals = r.obj('totals');
          final rows = r.list('rows');
          return [
            Text('${Fmt.date(r.date('from'))} – ${Fmt.date(r.date('to'))}', style: context.ty.sub.copyWith(color: context.c.label2)),
            StatsRow(
              items: [
                StatItem('${Fmt.decimal(totals.dbl('rate'))}%', context.t('davomat', 'посещаемость')),
                StatItem(Fmt.decimal(totals.dbl('avg')), context.t("o'rtacha baho", 'средний балл')),
                StatItem('${r.obj('extra').integer('school_days')}', context.t("o'quv kuni", 'учебных дней')),
              ],
            ),
            InsetGroup(
              header: context.t("O'quvchilar", 'Ученики'),
              children: [
                for (final row in rows)
                  ListRow(
                    title: row.str('name'),
                    subtitle: context.t('Davomat ${Fmt.decimal(row.dbl('rate'))}%', 'Посещаемость ${Fmt.decimal(row.dbl('rate'))}%'),
                    trailing: GradeChip(row.dbl('avg')),
                  ),
              ],
            ),
          ];
        },
      ),
    );
  }
}

/// M-CLS-07: qoldirish signallari — ketma-ket kelmagan o'quvchilar.
class AbsenceAlertsScreen extends ConsumerWidget {
  const AbsenceAlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(absenceAlertsProvider);
    return AppPage(
      title: context.t('Qoldirish signallari', 'Сигналы о пропусках'),
      onRefresh: () => ref.refresh(absenceAlertsProvider.future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(absenceAlertsProvider),
        data: (list) => list.isEmpty
            ? [
                EmptyState(
                  icon: Icons.verified_outlined,
                  tone: Tone.ok,
                  title: context.t("Signal yo'q", 'Сигналов нет'),
                  text: context.t('Ketma-ket dars qoldirgan o\'quvchi yo\'q', 'Нет учеников с пропусками подряд'),
                ),
              ]
            : [
                InsetGroup(
                  children: [
                    for (final a in list)
                      ListRow(
                        leading: const RowIcon(Icons.warning_amber_outlined, tone: Tone.bad),
                        title: a.str('full_name'),
                        subtitle: context.t(
                          '${a.integer('days')} kun kelmadi · ${Fmt.date(a.date('since'))} dan',
                          'Нет ${a.integer('days')} дн. · с ${Fmt.date(a.date('since'))}',
                        ),
                        trailing: a.strings('parent_phones').isEmpty
                            ? null
                            : IconButton(
                                tooltip: context.t("Ota-onaga qo'ng'iroq", 'Позвонить родителю'),
                                icon: Icon(Icons.call_outlined, color: context.c.accentText),
                                onPressed: () => callPhone(a.strings('parent_phones').first),
                              ),
                        onTap: () => context.push('/c/student/${a.integer('student_id')}'),
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}
