import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import '../shared/files.dart';
import '../shared/labels.dart';

/// Leadlar (M-OPR-01…07, M-DIR-03): ro'yxat, tafsilot, izoh, uchrashuv, rad etish, yaratish.

const _stages = ['new', 'contacted', 'meeting', 'visited', 'contract', 'admitted', 'rejected'];

final leadCountsProvider = FutureProvider<Json>((ref) async {
  return ref.read(apiProvider).getJson('leads/counts/', cache: true);
});

final leadsProvider = FutureProvider.family<List<Json>, String?>((ref, stage) async {
  return ref.read(apiProvider).getList(
    'leads/',
    query: {'stage': stage, 'page_size': 100, 'ordering': '-created_at'},
    cache: true,
  );
});

final leadProvider = FutureProvider.family<Json, int>((ref, id) async {
  return ref.read(apiProvider).getJson('leads/$id/');
});

final leadNotesProvider = FutureProvider.family<List<Json>, int>((ref, id) async {
  return ref.read(apiProvider).getList('leads/$id/notes/', query: {'page_size': 50, 'ordering': '-created_at'});
});

final meetingsProvider = FutureProvider.family<List<Json>, String>((ref, from) async {
  final to = Fmt.iso(DateTime.parse(from).add(const Duration(days: 14)));
  final rows = await ref.read(apiProvider).getList('leads/meetings/', query: {'from': from, 'to': to}, cache: true);
  return [...rows]..sort((a, b) => a.str('starts_at').compareTo(b.str('starts_at')));
});

bool _canEditLeads(WidgetRef ref) => ref.watch(sessionProvider).access?.can('leads', edit: true) ?? false;

void _refreshLeads(WidgetRef ref, [int? id]) {
  ref
    ..invalidate(leadsProvider)
    ..invalidate(leadCountsProvider);
  if (id != null) {
    ref
      ..invalidate(leadProvider(id))
      ..invalidate(leadNotesProvider(id));
  }
}

/// Leadlar ro'yxati: bosqich filtri, muddati o'tganlar belgisi.
class LeadsTab extends ConsumerStatefulWidget {
  const LeadsTab({super.key});

  @override
  ConsumerState<LeadsTab> createState() => _LeadsTabState();
}

class _LeadsTabState extends ConsumerState<LeadsTab> {
  String? _stage;

  @override
  Widget build(BuildContext context) {
    final counts = ref.watch(leadCountsProvider).value ?? const <String, dynamic>{};
    final value = ref.watch(leadsProvider(_stage));
    final canEdit = _canEditLeads(ref);
    final open = ['new', 'contacted', 'meeting', 'visited', 'contract'].fold<int>(0, (a, s) => a + counts.integer(s));
    return AppPage(
      title: context.t('Leadlar', 'Лиды'),
      root: true,
      actions: [
        if (canEdit)
          IconButton(
            tooltip: context.t('Yangi lead', 'Новый лид'),
            icon: const Icon(Icons.add),
            onPressed: () => context.push('/lead/new'),
          ),
      ],
      onRefresh: () async {
        ref
          ..invalidate(leadCountsProvider)
          ..invalidate(leadsProvider(_stage));
        await ref.read(leadsProvider(_stage).future);
      },
      children: [
        FilterChips<String?>(
          items: [
            (null, context.t('Hammasi · $open', 'Все · $open')),
            for (final s in _stages)
              if (counts.integer(s) > 0 || s == 'new') (s, '${Labels.stage(s)} · ${counts.integer(s)}'),
          ],
          value: _stage,
          onChanged: (s) => setState(() => _stage = s),
        ),
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(leadsProvider(_stage)),
          data: (list) {
            final rows = _stage == null ? list.where((l) => !{'admitted', 'rejected'}.contains(l.str('stage'))).toList() : list;
            if (rows.isEmpty) {
              return [
                EmptyState(
                  icon: Icons.track_changes_outlined,
                  tone: Tone.neutral,
                  title: context.t("Lead yo'q", 'Лидов нет'),
                  text: canEdit ? context.t("Yangi murojaatni qo'lda qo'shishingiz mumkin", 'Новое обращение можно добавить вручную') : null,
                  actionLabel: canEdit ? context.t("Lead qo'shish", 'Добавить лид') : null,
                  onAction: canEdit ? () => context.push('/lead/new') : null,
                ),
              ];
            }
            return [
              InsetGroup(
                children: [
                  for (final l in rows)
                    ListRow(
                      title: l.str('full_name'),
                      subtitle: [
                        if (l.strN('child_name') != null) l.str('child_name'),
                        if (l.intN('desired_grade') != null) context.t('${l.integer('desired_grade')}-sinf', '${l.integer('desired_grade')} класс'),
                        Labels.source(l.str('source')),
                        Fmt.ago(l.date('created_at')),
                      ].join(' · '),
                      trailing: l.flag('overdue')
                          ? StatusText(context.t('Javobsiz', 'Без ответа'), Tone.bad)
                          : StatusText(Labels.stage(l.str('stage')), Labels.stageTone(l.str('stage'))),
                      onTap: () => context.push('/lead/${l.integer('id')}'),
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

/// Lead tafsiloti: aloqa, bosqich, uchrashuv, izohlar tarixi; amallar (operator).
class LeadScreen extends ConsumerWidget {
  const LeadScreen({super.key, required this.id});

  final int id;

  Future<void> _stage(BuildContext context, WidgetRef ref, String current) async {
    final next = await pickOption<String>(
      context,
      title: context.t("Bosqichni o'zgartirish", 'Изменить этап'),
      selected: current,
      options: [
        for (final s in ['new', 'contacted', 'meeting', 'visited']) (value: s, label: Labels.stage(s), sub: null),
      ],
    );
    if (next == null || next == current) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('leads/$id/stage/', {'stage': next}),
      success: L.tr('Bosqich yangilandi', 'Этап обновлён'),
    );
    if (r != null) _refreshLeads(ref, id);
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final reason = await promptText(
      context,
      title: L.tr('Leadni rad etish', 'Отклонить лид'),
      message: L.tr("Sabab hisobotlarda ko'rinadi.", 'Причина попадёт в отчёты.'),
      label: L.tr('Sabab', 'Причина'),
      hint: L.tr("Masalan: narx to'g'ri kelmadi", 'Например: не устроила цена'),
      confirmLabel: L.tr('Rad etish', 'Отклонить'),
      minLength: 3,
      destructive: true,
    );
    if (reason == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('leads/$id/stage/', {'stage': 'rejected', 'reason': reason}),
      success: L.tr('Lead rad etildi', 'Лид отклонён'),
    );
    if (r != null) _refreshLeads(ref, id);
  }

  Future<void> _note(BuildContext context, WidgetRef ref, {bool call = false}) async {
    final text = await promptText(
      context,
      title: call ? L.tr("Qo'ng'iroq natijasi", 'Итог звонка') : L.tr('Izoh', 'Комментарий'),
      label: L.tr('Matn', 'Текст'),
      hint: call ? L.tr("Masalan: ertaga qayta qo'ng'iroq", 'Например: перезвонить завтра') : null,
      confirmLabel: L.tr('Saqlash', 'Сохранить'),
      minLength: 2,
    );
    if (text == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('leads/$id/notes/', {'kind': call ? 'call' : 'note', 'text': text}),
      success: L.tr('Saqlandi', 'Сохранено'),
    );
    if (r != null) _refreshLeads(ref, id);
  }

  Future<void> _meeting(BuildContext context, WidgetRef ref) async {
    final at = await pickDateTime(context, initial: DateTime.now().add(const Duration(days: 1)));
    if (at == null) return;
    if (at.isBefore(DateTime.now())) {
      Snack.error(L.tr("Uchrashuv vaqti o'tgan bo'lmasin", 'Время встречи не может быть в прошлом'));
      return;
    }
    final r = await runAction(
      () => ref.read(apiProvider).post('leads/$id/meetings/', {'starts_at': at.toUtc().toIso8601String()}),
      success: L.tr('Uchrashuv belgilandi: ${Fmt.dateTime(at)}', 'Встреча назначена: ${Fmt.dateTime(at)}'),
    );
    if (r != null) {
      _refreshLeads(ref, id);
      ref.invalidate(meetingsProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(leadProvider(id));
    final notes = ref.watch(leadNotesProvider(id));
    final canEdit = _canEditLeads(ref);
    return AppPage(
      title: value.value?.str('full_name') ?? context.t('Lead', 'Лид'),
      subtitle: value.value == null ? null : Labels.stage(value.value!.str('stage')),
      onRefresh: () async => _refreshLeads(ref, id),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(leadProvider(id)),
        data: (l) {
          final stage = l.str('stage');
          final closed = stage == 'admitted' || stage == 'rejected';
          final next = l.strN('next_meeting') == null ? null : DateTime.tryParse(l.str('next_meeting'))?.toLocal();
          return [
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(l.str('full_name'), style: context.ty.t3)),
                      StatusText(Labels.stage(stage), Labels.stageTone(stage)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(Fmt.phone(l.strN('phone')), style: context.ty.call.copyWith(color: context.c.label2)),
                  if (l.flag('overdue')) ...[
                    const SizedBox(height: 6),
                    StatusText(context.t("Javob berish muddati o'tdi", 'Просрочен ответ'), Tone.bad),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: AppButton(
                          context.t("Qo'ng'iroq", 'Позвонить'),
                          icon: Icons.call_outlined,
                          compact: true,
                          onPressed: l.strN('phone') == null ? null : () => callPhone(l.str('phone')),
                        ),
                      ),
                      if (canEdit && !closed) ...[
                        const SizedBox(width: 10),
                        Expanded(
                          child: AppButton(
                            context.t('Natijani yozish', 'Записать итог'),
                            kind: ButtonKind.secondary,
                            compact: true,
                            onPressed: () => _note(context, ref, call: true),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            InsetGroup(
              children: [
                if (l.strN('child_name') != null) ListRow(title: context.t('Farzand', 'Ребёнок'), value: l.str('child_name')),
                if (l.intN('desired_grade') != null)
                  ListRow(title: context.t('Sinf', 'Класс'), value: context.t('${l.integer('desired_grade')}-sinf', '${l.integer('desired_grade')} класс')),
                ListRow(title: context.t('Manba', 'Источник'), value: Labels.source(l.str('source'))),
                ListRow(title: context.t('Filial', 'Филиал'), value: l.str('branch_name', '—')),
                ListRow(title: context.t('Operator', 'Оператор'), value: l.str('operator_name', '—')),
                ListRow(title: context.t('Murojaat', 'Обращение'), value: Fmt.dateTime(l.date('created_at'))),
                if (next != null) ListRow(title: context.t('Uchrashuv', 'Встреча'), value: Fmt.dateTime(next)),
                if (l.strN('reject_reason') != null) ListRow(title: context.t('Rad sababi', 'Причина отказа'), value: l.str('reject_reason')),
              ],
            ),
            if (l.strN('first_message') != null)
              InsetGroup(
                header: context.t('Birinchi xabar', 'Первое сообщение'),
                children: [Padding(padding: const EdgeInsets.all(16), child: Text(l.str('first_message'), style: context.ty.body))],
              ),
            if (canEdit && !closed)
              InsetGroup(
                header: context.t('Amallar', 'Действия'),
                indent: context.ios ? 58 : 68,
                children: [
                  ListRow(
                    leading: const RowIcon(Icons.swap_horiz),
                    title: context.t("Bosqichni o'zgartirish", 'Изменить этап'),
                    onTap: () => _stage(context, ref, stage),
                  ),
                  ListRow(
                    leading: const RowIcon(Icons.event_outlined, tone: Tone.info),
                    title: context.t('Uchrashuv belgilash', 'Назначить встречу'),
                    onTap: () => _meeting(context, ref),
                  ),
                  ListRow(
                    leading: const RowIcon(Icons.notes_outlined, tone: Tone.neutral),
                    title: context.t("Izoh qo'shish", 'Добавить комментарий'),
                    onTap: () => _note(context, ref),
                  ),
                  ListRow(
                    leading: const RowIcon(Icons.block, tone: Tone.bad),
                    title: context.t('Rad etish', 'Отклонить'),
                    titleStyle: context.ty.body.copyWith(color: context.c.bad),
                    onTap: () => _reject(context, ref),
                  ),
                ],
              ),
            ...asyncChildren(
              notes,
              data: (list) => list.isEmpty
                  ? const <Widget>[]
                  : [
                      InsetGroup(
                        header: context.t('Tarix', 'История'),
                        children: [
                          for (final n in list)
                            ListRow(
                              title: n.str('text'),
                              subtitle: '${n.str('created_by_name')} · ${Fmt.ago(n.date('created_at'))}',
                              subtitleLines: 1,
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

/// M-OPR-06: lead yaratish (dublikat tekshiruvi bilan).
class LeadFormScreen extends ConsumerStatefulWidget {
  const LeadFormScreen({super.key});

  @override
  ConsumerState<LeadFormScreen> createState() => _LeadFormScreenState();
}

class _LeadFormScreenState extends ConsumerState<LeadFormScreen> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _child = TextEditingController();
  final _note = TextEditingController();
  int? _grade;
  String _source = 'call';
  bool _busy = false;
  String? _invalid;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _child.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _submit({bool confirmDuplicate = false}) async {
    final digits = _phone.text.replaceAll(RegExp(r'\D'), '');
    if (_name.text.trim().length < 2) {
      setState(() => _invalid = 'name');
      Snack.error(context.t('Ismni kiriting', 'Введите имя'));
      return;
    }
    if (digits.length != 9) {
      setState(() => _invalid = 'phone');
      Snack.error(context.t("Telefon raqamini to'liq kiriting", 'Введите номер полностью'));
      return;
    }
    setState(() => _busy = true);
    try {
      final r = asJson(await ref.read(apiProvider).post('leads/', {
        'full_name': _name.text.trim(),
        'phone': '+998$digits',
        'child_name': _child.text.trim(),
        'desired_grade': _grade,
        'source': _source,
        'first_message': _note.text.trim(),
        'confirm_duplicate': confirmDuplicate,
      }));
      if (!mounted) return;
      _refreshLeads(ref);
      Snack.ok(context.t("Lead qo'shildi", 'Лид добавлен'));
      context.pushReplacement('/lead/${r.integer('id')}');
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code.contains('duplicate')) {
        final ok = await confirmAction(
          context,
          title: context.t('Bu raqam bilan lead bor', 'Лид с этим номером уже есть'),
          message: e.message,
          confirmLabel: context.t('Baribir qo\'shish', 'Всё равно добавить'),
        );
        if (ok) return _submit(confirmDuplicate: true);
      } else {
        setState(() => _invalid = e.fields.keys.firstOrNull == 'phone' ? 'phone' : null);
        Snack.error(e.firstMessage);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final sources = ['call', 'walk_in', 'instagram', 'telegram', 'website', 'manual'];
    return AppPage(
      title: context.t('Yangi lead', 'Новый лид'),
      surface: true,
      footer: FooterBar(children: [AppButton(context.t("Lead qo'shish", 'Добавить лид'), busy: _busy, onPressed: _submit)]),
      children: [
        AppTextField(
          controller: _name,
          label: context.t('Ota-ona ismi', 'Имя родителя'),
          invalid: _invalid == 'name',
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          controller: _phone,
          label: context.t('Telefon', 'Телефон'),
          prefixText: '+998 ',
          hint: '90 123 45 67',
          keyboardType: TextInputType.phone,
          inputFormatters: [PhoneMaskFormatter()],
          invalid: _invalid == 'phone',
          textInputAction: TextInputAction.next,
        ),
        AppTextField(
          controller: _child,
          label: context.t('Farzand ismi (ixtiyoriy)', 'Имя ребёнка (необязательно)'),
          textCapitalization: TextCapitalization.words,
        ),
        InsetGroup(
          children: [
            ListRow(
              title: context.t('Sinf', 'Класс'),
              value: _grade == null ? context.t('Tanlanmagan', 'Не выбран') : context.t('$_grade-sinf', '$_grade класс'),
              onTap: () async {
                final g = await pickOption<int>(
                  context,
                  title: context.t('Qaysi sinfga', 'В какой класс'),
                  selected: _grade,
                  options: [for (var i = 1; i <= 11; i++) (value: i, label: L.tr('$i-sinf', '$i класс'), sub: null)],
                );
                if (g != null) setState(() => _grade = g);
              },
            ),
            ListRow(
              title: context.t('Manba', 'Источник'),
              value: Labels.source(_source),
              onTap: () async {
                final s = await pickOption<String>(
                  context,
                  title: context.t('Manba', 'Источник'),
                  selected: _source,
                  options: [for (final s in sources) (value: s, label: Labels.source(s), sub: null)],
                );
                if (s != null) setState(() => _source = s);
              },
            ),
          ],
        ),
        AppTextField(
          controller: _note,
          label: context.t('Izoh (ixtiyoriy)', 'Комментарий (необязательно)'),
          maxLines: 4,
          minLines: 2,
          textCapitalization: TextCapitalization.sentences,
        ),
      ],
    );
  }
}

/// M-OPR-07: uchrashuvlar — bugundan 2 hafta; natijani belgilash.
class MeetingsTab extends ConsumerWidget {
  const MeetingsTab({super.key});

  Future<void> _status(BuildContext context, WidgetRef ref, Json m) async {
    final s = await pickOption<String>(
      context,
      title: m.str('lead_name'),
      options: [
        (value: 'done', label: L.tr("Bo'lib o'tdi", 'Состоялась'), sub: null),
        (value: 'missed', label: L.tr('Kelmadi', 'Не пришёл'), sub: null),
        (value: 'cancelled', label: L.tr('Bekor qilindi', 'Отменена'), sub: null),
      ],
    );
    if (s == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('leads/meetings/${m.integer('id')}/status/', {'status': s}),
      success: L.tr('Saqlandi', 'Сохранено'),
    );
    if (r != null) {
      ref.invalidate(meetingsProvider);
      _refreshLeads(ref, m.integer('lead'));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final from = Fmt.iso(DateTime.now().subtract(const Duration(days: 1)));
    final value = ref.watch(meetingsProvider(from));
    return AppPage(
      title: context.t('Uchrashuvlar', 'Встречи'),
      root: true,
      onRefresh: () => ref.refresh(meetingsProvider(from).future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(meetingsProvider(from)),
        data: (list) {
          if (list.isEmpty) {
            return [
              EmptyState(
                icon: Icons.event_available_outlined,
                tone: Tone.neutral,
                title: context.t("Uchrashuv yo'q", 'Встреч нет'),
                text: context.t('Lead sahifasidan uchrashuv belgilang', 'Назначьте встречу на странице лида'),
              ),
            ];
          }
          final byDay = <DateTime, List<Json>>{};
          for (final m in list) {
            final at = DateTime.tryParse(m.str('starts_at'))?.toLocal() ?? DateTime.now();
            byDay.putIfAbsent(Fmt.dateOnly(at), () => []).add(m);
          }
          return [
            for (final e in byDay.entries)
              InsetGroup(
                header: '${Fmt.relativeDay(e.key)}, ${Fmt.weekday(e.key).toLowerCase()}',
                children: [
                  for (final m in e.value)
                    ListRow(
                      leading: SizedBox(
                        width: 48,
                        child: Text(
                          Fmt.time(DateTime.tryParse(m.str('starts_at'))?.toLocal()),
                          style: context.ty.sub.copyWith(fontWeight: FontWeight.w600),
                        ),
                      ),
                      title: m.str('lead_name'),
                      subtitle: Fmt.phone(m.strN('lead_phone')),
                      trailing: switch (m.str('status')) {
                        'done' => StatusText(context.t("Bo'ldi", 'Состоялась'), Tone.ok),
                        'missed' => StatusText(context.t('Kelmadi', 'Не пришёл'), Tone.bad),
                        'cancelled' => StatusText(context.t('Bekor', 'Отмена'), Tone.neutral),
                        _ => IconButton(
                            tooltip: context.t('Natijani belgilash', 'Отметить итог'),
                            icon: Icon(Icons.more_horiz, color: context.c.accentText),
                            onPressed: () => _status(context, ref, m),
                          ),
                      },
                      onTap: () => context.push('/lead/${m.integer('lead')}'),
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}
