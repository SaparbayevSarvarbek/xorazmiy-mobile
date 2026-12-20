import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/ui/ui.dart';
import '../shared/data.dart';
import '../shared/labels.dart';
import 'teacher_data.dart';

/// Saqlash: backend "sabab majburiy" desa — sabab so'rab qayta yuboriladi (baho/davomatni o'zgartirish).
Future<bool> saveWithReason(BuildContext context, Future<void> Function(String? reason) save, {required String successText}) async {
  try {
    await save(null);
    Snack.ok(successText);
    return true;
  } on ApiException catch (e) {
    if (e.code != 'reason_required' || !context.mounted) {
      Snack.error(e.firstMessage);
      return false;
    }
    final reason = await promptText(
      context,
      title: L.tr("O'zgartirish sababi", 'Причина изменения'),
      message: e.message,
      label: L.tr('Sabab', 'Причина'),
      hint: L.tr('Masalan: xato belgilangan edi', 'Например: отмечено по ошибке'),
      confirmLabel: L.tr('Saqlash', 'Сохранить'),
      minLength: 3,
    );
    if (reason == null) return false;
    final ok = await runAction<bool>(
      () async {
        await save(reason);
        return true;
      },
      success: successText,
    );
    return ok ?? false;
  }
}

/// M-TCH-02: dars markazi — davomat, baho, uy vazifasi bir joyda.
class LessonScreen extends ConsumerWidget {
  const LessonScreen({super.key, required this.lessonId, required this.date});

  final int lessonId;
  final DateTime date;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (lesson: lessonId, date: Fmt.iso(date));
    final value = ref.watch(lessonAttendanceProvider(key));
    final schedule = ref.watch(scheduleProvider(scheduleKey(date))).value;
    final lesson = schedule?.lessons.where((l) => l.lessonId == lessonId).firstOrNull;
    return AppPage(
      title: lesson?.subject ?? value.value?.str('subject') ?? context.t('Dars', 'Урок'),
      subtitle: lesson == null
          ? null
          : '${lesson.className ?? lesson.group} · ${lesson.start}–${lesson.end}${lesson.room != null ? ' · ${lesson.room}' : ''}',
      onRefresh: () => ref.refresh(lessonAttendanceProvider(key).future),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(lessonAttendanceProvider(key)),
        data: (d) {
          final students = d.list('students');
          final marked = students.where((s) => s.strN('status') != null).length;
          final counts = <String, int>{};
          for (final s in students) {
            final st = s.strN('status');
            if (st != null) counts[st] = (counts[st] ?? 0) + 1;
          }
          final done = students.isNotEmpty && marked == students.length;
          final groupId = lesson?.groupId;
          return [
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${Fmt.weekday(date)}, ${Fmt.longDate(date)}', style: context.ty.sub.copyWith(color: context.c.label2)),
                  const SizedBox(height: 4),
                  Text(d.str('group'), style: context.ty.t3),
                  const SizedBox(height: 8),
                  done
                      ? StatusText(context.t('Davomat belgilangan', 'Посещаемость отмечена'), Tone.ok)
                      : StatusText(
                          context.t('Davomat belgilanmagan · $marked/${students.length}', 'Не отмечено · $marked/${students.length}'),
                          Tone.warn,
                        ),
                ],
              ),
            ),
            if (counts.isNotEmpty)
              StatsRow(
                items: [
                  StatItem('${counts['present'] ?? 0}', context.t('Keldi', 'Пришли'), tone: Tone.ok),
                  StatItem('${counts['late'] ?? 0}', context.t('Kechikdi', 'Опоздали'), tone: Tone.warn),
                  StatItem('${counts['absent'] ?? 0}', context.t('Kelmadi', 'Нет'), tone: Tone.bad),
                  StatItem('${counts['excused'] ?? 0}', context.t('Sababli', 'Уваж.'), tone: Tone.info),
                ],
              ),
            InsetGroup(
              indent: context.ios ? 58 : 68,
              children: [
                ListRow(
                  leading: const RowIcon(Icons.fact_check_outlined, tone: Tone.ok),
                  title: context.t('Davomatni belgilash', 'Отметить посещаемость'),
                  subtitle: context.t('${students.length} o\'quvchi', 'учеников: ${students.length}'),
                  onTap: () => context.push('/t/lesson/$lessonId/attendance?date=${Fmt.iso(date)}'),
                ),
                if (groupId != null)
                  ListRow(
                    leading: const RowIcon(Icons.grade_outlined, tone: Tone.accent),
                    title: context.t("Baho qo'yish", 'Поставить оценки'),
                    onTap: () => context.push('/t/grades/$groupId?date=${Fmt.iso(date)}'),
                  ),
                if (groupId != null)
                  ListRow(
                    leading: const RowIcon(Icons.assignment_outlined, tone: Tone.info),
                    title: context.t('Uy vazifasi berish', 'Задать домашнее задание'),
                    onTap: () => context.push('/t/homework/new?group=$groupId'),
                  ),
                if (groupId != null)
                  ListRow(
                    leading: const RowIcon(Icons.menu_book_outlined, tone: Tone.neutral),
                    title: context.t('Guruh jurnali', 'Журнал группы'),
                    onTap: () => context.push('/t/journal/$groupId'),
                  ),
              ],
            ),
          ];
        },
      ),
    );
  }
}

/// M-TCH-03: davomat belgilash (faqat onlayn). NFC holati taklif sifatida ko'rsatiladi.
class LessonAttendanceScreen extends ConsumerStatefulWidget {
  const LessonAttendanceScreen({super.key, required this.lessonId, required this.date});

  final int lessonId;
  final DateTime date;

  @override
  ConsumerState<LessonAttendanceScreen> createState() => _LessonAttendanceScreenState();
}

class _LessonAttendanceScreenState extends ConsumerState<LessonAttendanceScreen> {
  final Map<int, String> _marks = {};
  final Map<int, String> _saved = {};
  bool _init = false;
  bool _busy = false;

  LessonKey get _key => (lesson: widget.lessonId, date: Fmt.iso(widget.date));

  void _seed(List<Json> students) {
    if (_init) return;
    _init = true;
    for (final s in students) {
      final id = s.integer('student_id');
      final saved = s.strN('status');
      if (saved != null) _saved[id] = saved;
      // Taklif: avval saqlangan, keyin backend taklifi, so'ng NFC bo'yicha
      final guess = saved ?? s.strN('suggested') ?? (s.str('nfc') == 'in' ? 'present' : null);
      if (guess != null) _marks[id] = guess;
    }
  }

  Future<void> _save(List<Json> students) async {
    final missing = students.where((s) => !_marks.containsKey(s.integer('student_id'))).length;
    if (missing > 0) {
      Snack.error(context.t("$missing ta o'quvchi belgilanmagan", 'Не отмечено учеников: $missing'));
      return;
    }
    setState(() => _busy = true);
    final ok = await saveWithReason(
      context,
      (reason) async {
        await ref.read(apiProvider).put('attendance/lessons/${widget.lessonId}/', {
          'date': Fmt.iso(widget.date),
          'marks': [for (final e in _marks.entries) {'student': e.key, 'status': e.value}],
          if (reason != null) 'reason': reason,
        });
      },
      successText: context.t('Davomat saqlandi', 'Посещаемость сохранена'),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ref.invalidate(lessonAttendanceProvider(_key));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(lessonAttendanceProvider(_key));
    final students = value.value?.list('students') ?? const <Json>[];
    if (value.hasValue) _seed(students);
    final present = _marks.values.where((v) => v == 'present' || v == 'late').length;
    return AppPage(
      title: context.t('Davomat', 'Посещаемость'),
      subtitle: value.value == null ? null : '${value.value!.str('group')} · ${Fmt.dayMonth(widget.date)}',
      actions: [
        if (students.isNotEmpty)
          TextButton(
            onPressed: () => setState(() {
              for (final s in students) {
                _marks[s.integer('student_id')] = 'present';
              }
            }),
            child: Text(context.t('Hammasi keldi', 'Все пришли')),
          ),
      ],
      footer: students.isEmpty
          ? null
          : FooterBar(
              hint: context.t('Keldi: $present / ${students.length}', 'Присутствуют: $present / ${students.length}'),
              children: [AppButton(context.t('Davomatni saqlash', 'Сохранить посещаемость'), busy: _busy, onPressed: () => _save(students))],
            ),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(lessonAttendanceProvider(_key)),
        data: (d) => students.isEmpty
            ? [EmptyState(icon: Icons.group_off_outlined, tone: Tone.neutral, title: context.t("Guruhda o'quvchi yo'q", 'В группе нет учеников'))]
            : [
                InsetGroup(
                  footer: context.t("NFC — maktabga kirgan-kirmagani. Kerak bo'lsa holatni o'zgartiring.",
                      'NFC — вошёл ли ученик в школу. При необходимости измените статус.'),
                  children: [
                    for (final s in students)
                      _MarkRow(
                        name: s.str('full_name'),
                        nfcIn: s.str('nfc') == 'in',
                        nfcTime: s.strN('nfc_in'),
                        value: _marks[s.integer('student_id')],
                        changed: _saved.containsKey(s.integer('student_id')) &&
                            _saved[s.integer('student_id')] != _marks[s.integer('student_id')],
                        onChanged: (v) => setState(() => _marks[s.integer('student_id')] = v),
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}

class _MarkRow extends StatelessWidget {
  const _MarkRow({
    required this.name,
    required this.nfcIn,
    this.nfcTime,
    required this.value,
    required this.changed,
    required this.onChanged,
  });

  final String name;
  final bool nfcIn;
  final String? nfcTime;
  final String? value;
  final bool changed;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    const options = ['present', 'late', 'absent', 'excused'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(name, style: context.ty.body)),
              if (changed) Padding(padding: const EdgeInsets.only(right: 8), child: StatusText(context.t("O'zgardi", 'Изменено'), Tone.warn)),
              Text(
                nfcIn ? 'NFC ${nfcTime == null ? '' : Fmt.time(DateTime.tryParse(nfcTime!)?.toLocal())}' : context.t('NFC yo\'q', 'Нет NFC'),
                style: context.ty.foot.copyWith(color: nfcIn ? c.ok : c.label3),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (final o in options) ...[
                if (o != options.first) const SizedBox(width: 6),
                Expanded(
                  child: _MarkChip(
                    label: Labels.attendance(o).$1,
                    tone: Labels.attendance(o).$2,
                    selected: value == o,
                    onTap: () => onChanged(o),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MarkChip extends StatelessWidget {
  const _MarkChip({required this.label, required this.tone, required this.selected, required this.onTap});

  final String label;
  final Tone tone;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? tone.bg(context) : c.fill.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: selected ? tone.fg(context) : Colors.transparent, width: 1.5),
            ),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.ty.foot.copyWith(
                color: selected ? tone.fg(context) : c.label2,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// M-TCH-04/05: baho qo'yish va o'zgartirish (o'zgartirish/o'chirish — sabab bilan).
class LessonGradesScreen extends ConsumerStatefulWidget {
  const LessonGradesScreen({super.key, required this.groupId, required this.date});

  final int groupId;
  final DateTime date;

  @override
  ConsumerState<LessonGradesScreen> createState() => _LessonGradesScreenState();
}

class _LessonGradesScreenState extends ConsumerState<LessonGradesScreen> {
  final Map<int, int?> _edits = {};
  bool _busy = false;

  JournalKey get _key => (group: widget.groupId, period: null);

  int? _saved(Json j, int student) => j.obj('cells').objN('$student')?.objN(Fmt.iso(widget.date))?.intN('value');

  Future<void> _pick(BuildContext context, Json j, Json s) async {
    final id = s.integer('id');
    final scale = j.integer('scale', 5);
    final cur = _edits.containsKey(id) ? _edits[id] : _saved(j, id);
    final v = await pickOption<int>(
      context,
      title: s.str('full_name'),
      selected: cur ?? -1,
      options: [
        for (var g = scale; g >= 2; g--) (value: g, label: '$g', sub: null),
        if (cur != null) (value: 0, label: context.t("Bahoni olib tashlash", 'Убрать оценку'), sub: null),
      ],
    );
    if (v == null) return;
    setState(() => _edits[id] = v == 0 ? null : v);
  }

  Future<void> _save() async {
    if (_edits.isEmpty) {
      context.pop();
      return;
    }
    setState(() => _busy = true);
    final ok = await saveWithReason(
      context,
      (reason) async {
        await ref.read(apiProvider).put('grades/journal/', {
          'group': widget.groupId,
          'date': Fmt.iso(widget.date),
          'marks': [for (final e in _edits.entries) {'student': e.key, 'value': e.value}],
          if (reason != null) 'reason': reason,
        });
      },
      successText: context.t('Baholar saqlandi', 'Оценки сохранены'),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      ref.invalidate(journalProvider);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(journalProvider(_key));
    return AppPage(
      title: context.t("Baho qo'yish", 'Оценки'),
      subtitle: value.value == null ? null : '${value.value!.obj('group').str('name')} · ${Fmt.dayMonth(widget.date)}',
      footer: FooterBar(
        hint: _edits.isEmpty ? null : context.t("${_edits.length} ta o'zgarish", 'Изменений: ${_edits.length}'),
        children: [AppButton(context.t('Baholarni saqlash', 'Сохранить оценки'), busy: _busy, onPressed: _save)],
      ),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(journalProvider(_key)),
        data: (j) {
          final students = j.list('students');
          if (!j.flag('can_edit', true)) {
            return [EmptyState(icon: Icons.lock_outline, tone: Tone.neutral, title: context.t('Jurnal yopilgan', 'Журнал закрыт'))];
          }
          return [
            InsetGroup(
              footer: context.t("Bosing va baho tanlang. Qo'yilgan bahoni o'zgartirish uchun sabab so'raladi.",
                  'Нажмите и выберите оценку. Для изменения выставленной оценки потребуется причина.'),
              children: [
                for (final s in students)
                  ListRow(
                    title: s.str('full_name'),
                    subtitle: _edits.containsKey(s.integer('id')) ? context.t('Saqlanmagan', 'Не сохранено') : null,
                    trailing: GradeChip(
                      _edits.containsKey(s.integer('id')) ? _edits[s.integer('id')] : _saved(j, s.integer('id')),
                    ),
                    onTap: () => _pick(context, j, s),
                  ),
              ],
            ),
          ];
        },
      ),
    );
  }
}
