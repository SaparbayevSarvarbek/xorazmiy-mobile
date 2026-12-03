import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/providers.dart';
import '../../core/ui/ui.dart';
import '../shared/data.dart';
import '../shared/labels.dart';
import '../shared/models.dart';
import 'parent_common.dart';

/// M-PAR-03: kirish va chiqish jurnali (NFC), oy bo'yicha.
class EntriesScreen extends ConsumerStatefulWidget {
  const EntriesScreen({super.key});

  @override
  ConsumerState<EntriesScreen> createState() => _EntriesScreenState();
}

class _EntriesScreenState extends ConsumerState<EntriesScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(currentChildProvider).value;
    if (child == null) return AppPage(title: context.t('Kirish va chiqish', 'Входы и выходы'), children: const [Skeleton()]);
    final key = monthKey(child.id, _month);
    final value = ref.watch(studentAttendanceProvider(key));
    final now = DateTime.now();
    return AppPage(
      title: context.t('Kirish va chiqish', 'Входы и выходы'),
      subtitle: childSubtitle(child),
      onRefresh: () => ref.refresh(studentAttendanceProvider(key).future),
      children: [
        Segmented<int>(
          items: [
            for (var i = 0; i < 3; i++) (i, Fmt.monthName(DateTime(now.year, now.month - i).month)),
          ],
          value: (now.year - _month.year) * 12 + now.month - _month.month,
          onChanged: (i) => setState(() => _month = DateTime(now.year, now.month - i)),
        ),
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(studentAttendanceProvider(key)),
          data: (att) {
            final byDay = <DateTime, List<AccessEvent>>{};
            for (final e in att.events) {
              byDay.putIfAbsent(Fmt.dateOnly(e.at), () => []).add(e);
            }
            final days = byDay.keys.toList()..sort((a, b) => b.compareTo(a));
            final onTime = byDay.values.where((l) => l.any((e) => e.inbound && e.late != true)).length;
            final late = byDay.values.where((l) => l.any((e) => e.inbound && e.late == true)).length;
            final noExit = byDay.entries
                .where((e) => !Fmt.isSameDay(e.key, now) && e.value.any((x) => x.inbound) && !e.value.any((x) => !x.inbound))
                .length;
            if (days.isEmpty) {
              return [
                EmptyState(
                  icon: Icons.badge_outlined,
                  tone: Tone.neutral,
                  title: context.t('Kirish qayd etilmagan', 'Входов не зафиксировано'),
                  text: context.t("Bu oyda NFC karta orqali kirish yoki chiqish yozilmagan.", 'В этом месяце нет входов и выходов по NFC-карте.'),
                ),
              ];
            }
            return [
              StatsRow(
                items: [
                  StatItem('$onTime', context.t("O'z vaqtida", 'Вовремя'), tone: Tone.ok),
                  StatItem('$late', context.t('Kechikdi', 'Опоздания'), tone: late > 0 ? Tone.warn : null),
                  StatItem('$noExit', context.t("Chiqish yo'q", 'Без выхода'), tone: noExit > 0 ? Tone.bad : null),
                ],
              ),
              for (final d in days)
                InsetGroup(
                  header: '${Fmt.relativeDay(d)}, ${Fmt.weekday(d).toLowerCase()}',
                  indent: context.ios ? 58 : 68,
                  children: [
                    for (final e in (byDay[d]!..sort((a, b) => a.at.compareTo(b.at))))
                      ListRow(
                        leading: RowIcon(
                          e.inbound ? Icons.login : Icons.logout,
                          tone: e.inbound ? (e.late == true ? Tone.warn : Tone.ok) : Tone.neutral,
                        ),
                        title: '${e.inbound ? context.t('Kirdi', 'Вход') : context.t('Chiqdi', 'Выход')}  ${Fmt.time(e.at)}',
                        subtitle: e.manual ? context.t("${e.branch} · qo'lda kiritilgan", '${e.branch} · вручную') : e.branch,
                        trailing: e.late == true ? StatusText(context.t('Kechikdi', 'Опоздал'), Tone.warn) : null,
                      ),
                    if (!Fmt.isSameDay(d, now) && !byDay[d]!.any((x) => !x.inbound))
                      ListRow(
                        leading: const RowIcon(Icons.logout, tone: Tone.bad),
                        title: context.t('Chiqish qayd etilmagan', 'Выход не зафиксирован'),
                        subtitle: context.t("Karta o'qilmagan", 'Карта не считана'),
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

/// M-PAR-04: davomat kalendari; kun bosilsa — o'sha kungi darslar.
class AttendanceScreen extends ConsumerStatefulWidget {
  const AttendanceScreen({super.key});

  @override
  ConsumerState<AttendanceScreen> createState() => _AttendanceScreenState();
}

class _AttendanceScreenState extends ConsumerState<AttendanceScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _showDay(BuildContext context, StudentAttendance att, DateTime day) {
    final marks = att.lessons.where((l) => Fmt.isSameDay(l.date, day)).toList()..sort((a, b) => a.time.compareTo(b.time));
    final events = att.events.where((e) => Fmt.isSameDay(e.at, day)).toList()..sort((a, b) => a.at.compareTo(b.at));
    final exc = att.excuses.where((e) => e.covers(day)).toList();
    showAppSheet<void>(
      context,
      title: '${Fmt.weekday(day)}, ${Fmt.longDate(day)}',
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (marks.isEmpty && events.isEmpty && exc.isEmpty)
            EmptyState(icon: Icons.event_busy_outlined, tone: Tone.neutral, title: ctx.t("Ma'lumot yo'q", 'Нет данных')),
          if (events.isNotEmpty)
            InsetGroup(
              header: ctx.t('Kirish va chiqish', 'Вход и выход'),
              children: [
                for (final e in events)
                  ListRow(
                    title: e.inbound ? ctx.t('Kirdi', 'Вход') : ctx.t('Chiqdi', 'Выход'),
                    value: Fmt.time(e.at),
                    trailing: e.late == true ? StatusText(ctx.t('Kechikdi', 'Опоздал'), Tone.warn) : null,
                  ),
              ],
            ),
          if (marks.isNotEmpty) ...[
            const SizedBox(height: 12),
            InsetGroup(
              header: ctx.t('Darslar', 'Уроки'),
              children: [
                for (final m in marks)
                  ListRow(
                    title: m.subject,
                    subtitle: m.note.isEmpty ? m.time : '${m.time} · ${m.note}',
                    trailing: StatusText(Labels.attendance(m.status).$1, Labels.attendance(m.status).$2),
                  ),
              ],
            ),
          ],
          if (exc.isNotEmpty) ...[
            const SizedBox(height: 12),
            InsetGroup(
              header: ctx.t('Sababli qoldirish', 'Уважительная причина'),
              children: [
                for (final e in exc)
                  ListRow(
                    title: e.reason,
                    subtitle: '${Fmt.date(e.from)} – ${Fmt.date(e.to)}',
                    trailing: StatusText(Labels.excuse(e.status).$1, Labels.excuse(e.status).$2),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(currentChildProvider).value;
    if (child == null) return AppPage(title: context.t('Davomat', 'Посещаемость'), children: const [Skeleton()]);
    final key = monthKey(child.id, _month);
    final value = ref.watch(studentAttendanceProvider(key));
    final now = DateTime.now();
    final isCurrent = _month.year == now.year && _month.month == now.month;
    return AppPage(
      title: context.t('Davomat', 'Посещаемость'),
      subtitle: childSubtitle(child),
      onRefresh: () => ref.refresh(studentAttendanceProvider(key).future),
      footer: FooterBar(
        children: [
          AppButton(context.t('Sababli qoldirish yuborish', 'Отправить справку'), onPressed: () => context.push('/p/excuse')),
        ],
      ),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(studentAttendanceProvider(key)),
        data: (att) {
          final first = DateTime(_month.year, _month.month);
          final last = isCurrent ? Fmt.dateOnly(now) : DateTime(_month.year, _month.month + 1, 0);
          final counts = <String, int>{};
          for (var d = first; !d.isAfter(last); d = d.add(const Duration(days: 1))) {
            final st = att.dayStatus(d);
            if (st != null) counts[st] = (counts[st] ?? 0) + 1;
          }
          return [
            StatsRow(
              items: [
                StatItem('${counts['present'] ?? 0}', context.t('Keldi', 'Пришёл'), tone: Tone.ok),
                StatItem('${counts['late'] ?? 0}', context.t('Kechikdi', 'Опоздал'), tone: Tone.warn),
                StatItem('${counts['excused'] ?? 0}', context.t('Sababli', 'Уваж.'), tone: Tone.info),
                StatItem('${counts['absent'] ?? 0}', context.t('Kelmadi', 'Отсутств.'), tone: Tone.bad),
              ],
            ),
            MonthGrid(
              month: _month,
              toneOf: (d) => switch (att.dayStatus(d)) {
                'present' => Tone.ok,
                'late' => Tone.warn,
                'excused' => Tone.info,
                'absent' => Tone.bad,
                _ => null,
              },
              onTap: (d) => _showDay(context, att, d),
              onPrev: () => setState(() => _month = DateTime(_month.year, _month.month - 1)),
              onNext: isCurrent ? null : () => setState(() => _month = DateTime(_month.year, _month.month + 1)),
            ),
            Legend(
              items: [
                (Tone.ok, context.t('Keldi', 'Пришёл')),
                (Tone.warn, context.t('Kechikdi', 'Опоздал')),
                (Tone.info, context.t('Sababli', 'Уважительная')),
                (Tone.bad, context.t('Kelmadi', 'Отсутствовал')),
              ],
            ),
            GroupFooter(context.t("Kunni bosing — o'sha kungi darslar bo'yicha davomat ochiladi.", 'Нажмите на день, чтобы увидеть посещаемость уроков.')),
          ];
        },
      ),
    );
  }
}

/// M-PAR-05: sababli qoldirish yuborish (sana oralig'i va sabab).
class ExcuseScreen extends ConsumerStatefulWidget {
  const ExcuseScreen({super.key});

  @override
  ConsumerState<ExcuseScreen> createState() => _ExcuseScreenState();
}

class _ExcuseScreenState extends ConsumerState<ExcuseScreen> {
  late DateTime _from = Fmt.dateOnly(DateTime.now());
  late DateTime _to = _from;
  final _reason = TextEditingController();
  String _kind = 'ill';
  bool _busy = false;
  bool _invalid = false;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Map<String, String> _kinds(BuildContext context) => {
        'ill': context.t('Kasallik', 'Болезнь'),
        'family': context.t('Oilaviy sabab', 'Семейные обстоятельства'),
        'trip': context.t('Safar', 'Поездка'),
        'other': context.t('Boshqa', 'Другое'),
      };

  Future<void> _submit(int studentId) async {
    final text = _reason.text.trim();
    final kindLabel = _kinds(context)[_kind]!;
    if (_kind == 'other' && text.length < 3) {
      setState(() => _invalid = true);
      Snack.error(context.t('Sababni qisqacha yozing', 'Кратко опишите причину'));
      return;
    }
    if (_to.isBefore(_from)) {
      Snack.error(context.t("Tugash sanasi boshlanishdan oldin bo'lmasin", 'Дата окончания не может быть раньше начала'));
      return;
    }
    setState(() => _busy = true);
    final ok = await runAction(
      () => ref.read(apiProvider).post('attendance/excuses/', {
        'student': studentId,
        'date_from': Fmt.iso(_from),
        'date_to': Fmt.iso(_to),
        'reason': text.isEmpty ? kindLabel : '$kindLabel: $text',
      }),
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok != null) {
      ref.invalidate(excusesProvider(studentId));
      ref.invalidate(studentAttendanceProvider);
      Snack.ok(context.t("Yuborildi. Sinf rahbari ko'rib chiqadi", 'Отправлено. Классный руководитель рассмотрит'));
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(currentChildProvider).value;
    final history = child == null ? null : ref.watch(excusesProvider(child.id));
    final kinds = _kinds(context);
    return AppPage(
      title: context.t('Sababli qoldirish', 'Уважительная причина'),
      subtitle: childSubtitle(child),
      footer: FooterBar(
        hint: context.t('Sinf rahbari tasdiqlagach, davomatda "Sababli" bo\'lib ko\'rinadi', 'После одобрения в посещаемости будет «Уважительная»'),
        children: [
          AppButton(
            context.t('Yuborish', 'Отправить'),
            busy: _busy,
            onPressed: child == null ? null : () => _submit(child.id),
          ),
        ],
      ),
      children: [
        InsetGroup(
          header: context.t('Sanalar', 'Даты'),
          children: [
            ListRow(
              title: context.t('Boshlanishi', 'С'),
              value: '${Fmt.date(_from)}, ${Fmt.weekday(_from).toLowerCase()}',
              onTap: () async {
                final d = await pickDate(context, initial: _from, first: DateTime.now().subtract(const Duration(days: 30)));
                if (d == null) return;
                setState(() {
                  _from = d;
                  if (_to.isBefore(d)) _to = d;
                });
              },
            ),
            ListRow(
              title: context.t('Tugashi', 'По'),
              value: '${Fmt.date(_to)}, ${Fmt.weekday(_to).toLowerCase()}',
              onTap: () async {
                final d = await pickDate(context, initial: _to, first: _from);
                if (d != null) setState(() => _to = d);
              },
            ),
          ],
          footer: context.t('${_to.difference(_from).inDays + 1} kun', 'Дней: ${_to.difference(_from).inDays + 1}'),
        ),
        InsetGroup(
          header: context.t('Sabab', 'Причина'),
          children: [
            for (final e in kinds.entries)
              ListRow(title: e.value, selected: _kind == e.key, onTap: () => setState(() => _kind = e.key)),
          ],
        ),
        AppTextField(
          controller: _reason,
          label: _kind == 'other' ? context.t('Sabab (majburiy)', 'Причина (обязательно)') : context.t('Izoh (ixtiyoriy)', 'Комментарий (необязательно)'),
          hint: context.t('Masalan: shifokor ko\'rigi', 'Например: визит к врачу'),
          maxLines: 3,
          minLines: 2,
          invalid: _invalid,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) {
            if (_invalid) setState(() => _invalid = false);
          },
        ),
        if (history != null)
          ...asyncChildren(
            history,
            data: (list) => list.isEmpty
                ? const <Widget>[]
                : [
                    InsetGroup(
                      header: context.t('Yuborilganlar', 'Отправленные'),
                      children: [
                        for (final e in list.take(10))
                          ListRow(
                            title: e.reason,
                            subtitle: e.decisionNote.isNotEmpty
                                ? '${Fmt.date(e.from)} – ${Fmt.date(e.to)} · ${e.decisionNote}'
                                : '${Fmt.date(e.from)} – ${Fmt.date(e.to)}',
                            trailing: StatusText(Labels.excuse(e.status).$1, Labels.excuse(e.status).$2),
                          ),
                      ],
                    ),
                  ],
          ),
      ],
    );
  }
}
