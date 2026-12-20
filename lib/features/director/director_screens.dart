import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import '../shared/files.dart';
import '../shared/labels.dart';

/// Direktor (GD, BD): panel, filial almashtirgich, qabul, xodimlar, moliya.

final branchesProvider = FutureProvider<List<Json>>((ref) async {
  return ref.read(apiProvider).getList('branches/', query: {'page_size': 100}, cache: true);
});

/// Tanlangan filial (`X-Branch`): `null` — barcha filiallar.
final branchFilterProvider = NotifierProvider<BranchFilter, int?>(BranchFilter.new);

class BranchFilter extends Notifier<int?> {
  @override
  int? build() => int.tryParse(ref.read(tokenStoreProvider).branch ?? '');

  Future<void> select(int? id) async {
    final t = ref.read(tokenStoreProvider);
    await t.saveContext(mode: t.mode, role: t.role, branch: id?.toString());
    state = id;
  }
}

final dashboardProvider = FutureProvider<Json>((ref) async {
  ref.watch(branchFilterProvider);
  return ref.read(apiProvider).getJson('reports/dashboard/', cache: true);
});

final admissionsProvider = FutureProvider<List<Json>>((ref) async {
  ref.watch(branchFilterProvider);
  return ref.read(apiProvider).getList('students/', query: {'status': 'admission', 'page_size': 100}, cache: true);
});

final staffListProvider = FutureProvider<List<Json>>((ref) async {
  ref.watch(branchFilterProvider);
  return ref.read(apiProvider).getList('staff/', query: {'page_size': 200, 'ordering': 'full_name'}, cache: true);
});

final timesheetProvider = FutureProvider<Json>((ref) async {
  ref.watch(branchFilterProvider);
  return ref.read(apiProvider).getJson('staff/timesheet/', query: {'month': Fmt.isoMonth(DateTime.now())}, cache: true);
});

final debtorsProvider = FutureProvider<Json>((ref) async {
  ref.watch(branchFilterProvider);
  return ref.read(apiProvider).getJson('finance/debtors/', cache: true);
});

/// M-DIR-02: filial almashtirgich (faqat bir nechta filialga ruxsat bo'lsa).
class BranchSwitcher extends ConsumerWidget {
  const BranchSwitcher({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final branches = ref.watch(branchesProvider).value ?? const <Json>[];
    final allowed = ref.watch(sessionProvider.select((s) => s.access?.branches));
    final visible = allowed == null ? branches : branches.where((b) => allowed.contains(b.integer('id'))).toList();
    if (visible.length < 2) return const SizedBox.shrink();
    final cur = ref.watch(branchFilterProvider);
    final name = cur == null
        ? context.t('Barcha filiallar', 'Все филиалы')
        : visible.where((b) => b.integer('id') == cur).firstOrNull?.str('name') ?? '—';
    return TextButton.icon(
      onPressed: () async {
        final v = await pickOption<int>(
          context,
          title: context.t('Filial', 'Филиал'),
          selected: cur ?? 0,
          options: [
            (value: 0, label: context.t('Barcha filiallar', 'Все филиалы'), sub: null),
            for (final b in visible) (value: b.integer('id'), label: b.str('name'), sub: b.strN('address')),
          ],
        );
        if (v == null) return;
        await ref.read(branchFilterProvider.notifier).select(v == 0 ? null : v);
      },
      icon: const Icon(Icons.store_mall_directory_outlined, size: 20),
      label: Text(name, overflow: TextOverflow.ellipsis),
    );
  }
}

/// M-DIR-01: direktor paneli — tushum, qarz, davomat, leadlar, signallar.
class DirectorPanelTab extends ConsumerWidget {
  const DirectorPanelTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(dashboardProvider);
    return AppPage(
      title: context.t('Panel', 'Панель'),
      root: true,
      actions: const [BranchSwitcher()],
      onRefresh: () => ref.refresh(dashboardProvider.future),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.home,
        onRetry: () => ref.invalidate(dashboardProvider),
        data: (d) {
          final rev = d.obj('revenue');
          final att = d.obj('attendance');
          final leads = d.obj('leads');
          final alerts = d.obj('alerts');
          final debt = d.obj('debt');
          final students = d.obj('students');
          final month = rev.integer('month'), prev = rev.integer('prev_month');
          final delta = prev == 0 ? null : (month - prev) / prev * 100;
          return [
            HeroCard(
              onTap: () => context.push('/d/finance'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('Shu oy tushum', 'Поступления за месяц'), style: context.ty.sub.copyWith(color: context.c.label2)),
                  const SizedBox(height: 4),
                  Text(
                    Fmt.money(month),
                    style: context.ty.t1.copyWith(fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 12,
                    children: [
                      Text(context.t('Bugun ${Fmt.money(rev.integer('today'))}', 'Сегодня ${Fmt.money(rev.integer('today'))}'),
                          style: context.ty.sub.copyWith(color: context.c.label2)),
                      if (delta != null)
                        StatusText(
                          context.t("o'tgan oyga ${delta >= 0 ? '+' : ''}${Fmt.decimal(delta)}%", 'к прошлому месяцу ${delta >= 0 ? '+' : ''}${Fmt.decimal(delta)}%'),
                          delta >= 0 ? Tone.ok : Tone.warn,
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  RevenueBars(days: rev.list('by_day')),
                ],
              ),
            ),
            StatsRow(
              items: [
                StatItem('${Fmt.decimal(att.dbl('rate') ?? 0, 0)}%', context.t('davomat bugun', 'посещ. сегодня')),
                StatItem('${students.integer('active')}', context.t("faol o'quvchi", 'учеников')),
                StatItem(Fmt.number(debt.integer('total') ~/ 1000), context.t('ming qarz', 'тыс. долг'), tone: debt.integer('total') > 0 ? Tone.bad : null),
              ],
            ),
            InsetGroup(
              header: context.t('Diqqat talab qiladi', 'Требует внимания'),
              indent: context.ios ? 58 : 68,
              children: [
                ListRow(
                  leading: const RowIcon(Icons.how_to_reg_outlined, tone: Tone.accent),
                  title: context.t('Qabulni tasdiqlash', 'Подтверждение приёма'),
                  trailing: CountBadge(alerts.integer('admission'), tone: Tone.accent),
                  onTap: () => context.push('/d/admissions'),
                ),
                ListRow(
                  leading: const RowIcon(Icons.account_balance_wallet_outlined, tone: Tone.bad),
                  title: context.t('Qarzdorlar', 'Должники'),
                  value: '${debt.integer('count')}',
                  onTap: () => context.push('/d/finance'),
                ),
                ListRow(
                  leading: const RowIcon(Icons.logout, tone: Tone.warn),
                  title: context.t("Chiqish qayd etilmagan", 'Нет отметки выхода'),
                  value: '${alerts.integer('missing_exits')}',
                ),
                ListRow(
                  leading: const RowIcon(Icons.description_outlined, tone: Tone.info),
                  title: context.t("Sababli so'rovlar", 'Заявки на уваж. причину'),
                  value: '${alerts.integer('pending_excuses')}',
                ),
                ListRow(
                  leading: const RowIcon(Icons.contactless_outlined, tone: Tone.neutral),
                  title: context.t('Bloklangan kartalar', 'Заблокированные карты'),
                  value: '${alerts.integer('blocked_cards')}',
                ),
              ],
            ),
            InsetGroup(
              header: context.t('Bugun maktabda', 'Сегодня в школе'),
              children: [
                ListRow(title: context.t('Keldi', 'Пришли'), value: '${att.integer('in_school')} / ${att.integer('enrolled')}'),
                ListRow(title: context.t('Kechikdi', 'Опоздали'), trailing: StatusText('${att.integer('late')}', Tone.warn)),
                ListRow(title: context.t('Kelmadi', 'Отсутствуют'), trailing: StatusText('${att.integer('absent')}', Tone.bad)),
              ],
            ),
            InsetGroup(
              header: context.t('Leadlar', 'Лиды'),
              children: [
                ListRow(title: context.t('Bugun yangi', 'Новых сегодня'), value: '${leads.integer('new_today')}'),
                ListRow(title: context.t('Ochiq', 'Открытых'), value: '${leads.integer('open')}'),
                ListRow(title: context.t('Shu oy qabul qilindi', 'Принято за месяц'), value: '${leads.integer('admitted_month')}'),
              ],
            ),
            if (d.list('branches').length > 1)
              InsetGroup(
                header: context.t("Filiallar bo'yicha", 'По филиалам'),
                children: [
                  for (final b in d.list('branches'))
                    ListRow(
                      title: b.str('name'),
                      subtitle: context.t(
                        "${b.integer('students')} o'quvchi · davomat ${b.dbl('attendance_rate') == null ? '—' : '${Fmt.decimal(b.dbl('attendance_rate'), 0)}%'}",
                        '${b.integer('students')} уч. · посещ. ${b.dbl('attendance_rate') == null ? '—' : '${Fmt.decimal(b.dbl('attendance_rate'), 0)}%'}',
                      ),
                      value: Fmt.money(b.integer('revenue_month')),
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}

/// Oxirgi 30 kun tushumi — oddiy ustunli grafik (eng yuqori kun belgilanadi).
class RevenueBars extends StatelessWidget {
  const RevenueBars({super.key, required this.days});

  final List<Json> days;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    if (days.isEmpty) return const SizedBox.shrink();
    final values = [for (final d in days) d.integer('amount')];
    final maxV = values.fold<int>(0, math.max);
    final total = values.fold<int>(0, (a, b) => a + b);
    return Semantics(
      label: L.tr('30 kunlik tushum: jami ${Fmt.money(total)}', 'Поступления за 30 дней: всего ${Fmt.money(total)}'),
      excludeSemantics: true,
      child: SizedBox(
        height: 56,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final v in values)
              Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  height: maxV == 0 ? 2.0 : math.max(2.0, 56 * v / maxV),
                  decoration: BoxDecoration(
                    color: v == maxV && maxV > 0 ? c.accent : c.accent.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// M-DIR-04: qabulni tasdiqlash ro'yxati.
class AdmissionsScreen extends ConsumerWidget {
  const AdmissionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(admissionsProvider);
    return AppPage(
      title: context.t('Qabulni tasdiqlash', 'Подтверждение приёма'),
      onRefresh: () => ref.refresh(admissionsProvider.future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(admissionsProvider),
        data: (list) => list.isEmpty
            ? [
                EmptyState(
                  icon: Icons.how_to_reg_outlined,
                  tone: Tone.ok,
                  title: context.t("Tasdiq kutayotgan o'quvchi yo'q", 'Нет учеников на подтверждении'),
                ),
              ]
            : [
                InsetGroup(
                  indent: 68,
                  children: [
                    for (final s in list)
                      ListRow(
                        leading: Avatar(s.str('full_name'), photoUrl: s.strN('photo')),
                        title: s.str('full_name'),
                        subtitle: [
                          if (s.strN('class_name') != null) s.str('class_name'),
                          Fmt.date(s.date('created_at')),
                        ].join(' · '),
                        onTap: () => context.push('/d/admission/${s.integer('id')}'),
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}

final _studentProvider = FutureProvider.family<Json, int>((ref, id) async {
  return ref.read(apiProvider).getJson('students/$id/');
});

/// M-DIR-08: qabul tafsiloti — tasdiqlash yoki bekor qilish (sabab bilan).
class AdmissionScreen extends ConsumerWidget {
  const AdmissionScreen({super.key, required this.studentId});

  final int studentId;

  Future<void> _approve(BuildContext context, WidgetRef ref, String name) async {
    final ok = await confirmAction(
      context,
      title: context.t('Qabulni tasdiqlash?', 'Подтвердить приём?'),
      message: context.t("$name faol o'quvchiga aylanadi va ota-onasi ilovaga kira oladi.", '$name станет учеником, родители получат доступ к приложению.'),
      confirmLabel: context.t('Tasdiqlash', 'Подтвердить'),
    );
    if (!ok) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('students/$studentId/approve-admission/'),
      success: L.tr('Qabul tasdiqlandi', 'Приём подтверждён'),
    );
    if (r != null) {
      ref
        ..invalidate(admissionsProvider)
        ..invalidate(dashboardProvider);
      if (context.mounted) context.pop();
    }
  }

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    final reason = await promptText(
      context,
      title: L.tr('Qabulni bekor qilish', 'Отменить приём'),
      message: L.tr("O'quvchi qabul qilinmaydi. Sabab tarixda saqlanadi.", 'Ученик не будет принят. Причина сохранится в истории.'),
      label: L.tr('Sabab', 'Причина'),
      confirmLabel: L.tr('Bekor qilish', 'Отменить приём'),
      minLength: 3,
      destructive: true,
    );
    if (reason == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('students/$studentId/cancel-admission/', {'reason': reason}),
      success: L.tr('Qabul bekor qilindi', 'Приём отменён'),
    );
    if (r != null) {
      ref.invalidate(admissionsProvider);
      if (context.mounted) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_studentProvider(studentId));
    final s = value.value;
    final pending = s?.str('status') == 'admission';
    return AppPage(
      title: s?.str('full_name') ?? context.t('Qabul', 'Приём'),
      footer: pending
          ? FooterBar(
              children: [
                AppButton(context.t('Bekor qilish', 'Отменить'), kind: ButtonKind.secondary, onPressed: () => _cancel(context, ref)),
                AppButton(context.t('Tasdiqlash', 'Подтвердить'), onPressed: () => _approve(context, ref, s?.str('full_name') ?? '')),
              ],
            )
          : null,
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(_studentProvider(studentId)),
        data: (s) {
          final checklist = s.obj('admission_checklist');
          return [
            InsetGroup(
              children: [
                ListRow(title: context.t('Sinf', 'Класс'), value: s.str('class_name', '—')),
                if (s.date('birth_date') != null) ListRow(title: context.t("Tug'ilgan sana", 'Дата рождения'), value: Fmt.date(s.date('birth_date'))),
                ListRow(title: context.t('Yaratilgan', 'Создан'), value: Fmt.date(s.date('created_at'))),
                ListRow(
                  title: context.t('Holat', 'Статус'),
                  trailing: pending
                      ? StatusText(context.t('Tasdiq kutilmoqda', 'Ожидает подтверждения'), Tone.warn)
                      : StatusText(context.t('Faol', 'Активен'), Tone.ok),
                ),
              ],
            ),
            if (checklist.isNotEmpty)
              InsetGroup(
                header: context.t('Qabul bosqichlari', 'Этапы приёма'),
                children: [
                  for (final e in checklist.entries)
                    ListRow(
                      title: _checkLabel(e.key),
                      trailing: e.value == true
                          ? StatusText(context.t('Bajarildi', 'Готово'), Tone.ok)
                          : StatusText(context.t('Kutilmoqda', 'Ожидается'), Tone.neutral),
                    ),
                ],
              ),
            if (s.list('guardians').isNotEmpty)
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
          ];
        },
      ),
    );
  }

  static String _checkLabel(String k) => switch (k) {
        'contract' => L.tr('Shartnoma', 'Договор'),
        'finance' || 'finance_approved' => L.tr("Moliya tasdig'i", 'Подтверждение финансов'),
        'documents' => L.tr('Hujjatlar', 'Документы'),
        'payment' => L.tr("Birinchi to'lov", 'Первый платёж'),
        _ => k,
      };
}

/// M-DIR-05: xodimlar nazorati — bugun keldi/kelmadi (NFC).
class StaffTab extends ConsumerWidget {
  const StaffTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(staffListProvider);
    final sheet = ref.watch(timesheetProvider).value;
    final today = Fmt.iso(DateTime.now());
    Json? todayOf(int staffId) {
      for (final r in sheet?.list('staff') ?? const <Json>[]) {
        if (r.integer('staff_id') == staffId) return r.obj('days').objN(today);
      }
      return null;
    }

    return AppPage(
      title: context.t('Xodimlar', 'Сотрудники'),
      root: true,
      actions: const [BranchSwitcher()],
      onRefresh: () async {
        ref
          ..invalidate(timesheetProvider)
          ..invalidate(staffListProvider);
        await ref.read(staffListProvider.future);
      },
      children: asyncChildren(
        staff,
        onRetry: () => ref.invalidate(staffListProvider),
        data: (list) {
          final active = list.where((s) => s.str('status') == 'active').toList();
          final came = active.where((s) => todayOf(s.integer('id'))?.strN('in') != null).length;
          return [
            StatsRow(
              items: [
                StatItem('$came', context.t('keldi', 'пришли'), tone: Tone.ok),
                StatItem('${active.length - came}', context.t('kelmadi', 'нет'), tone: active.length - came > 0 ? Tone.warn : null),
                StatItem('${active.length}', context.t('jami', 'всего')),
              ],
            ),
            InsetGroup(
              indent: 68,
              children: [
                for (final s in active)
                  ListRow(
                    leading: Avatar(s.str('full_name')),
                    title: s.str('full_name'),
                    subtitle: s.str('position'),
                    trailing: () {
                      final t = todayOf(s.integer('id'));
                      if (t == null || t.strN('in') == null) return StatusText(context.t('Kelmadi', 'Нет'), Tone.neutral);
                      if (t.flag('missing_exit')) return StatusText(context.t('Ichkarida', 'Внутри'), Tone.ok);
                      return StatusText('${t.str('in')}–${t.strN('out') ?? ''}', Tone.ok);
                    }(),
                    onTap: () => context.push('/d/staff/${s.integer('id')}'),
                  ),
              ],
            ),
          ];
        },
      ),
    );
  }
}

final _staffProvider = FutureProvider.family<Json, int>((ref, id) async {
  return ref.read(apiProvider).getJson('staff/$id/');
});

/// M-DIR-06: xodim tafsiloti — rollar, aloqa, oy davomida kelib-ketishi.
class StaffDetailScreen extends ConsumerWidget {
  const StaffDetailScreen({super.key, required this.staffId});

  final int staffId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_staffProvider(staffId));
    final sheet = ref.watch(timesheetProvider).value;
    final row = sheet?.list('staff').where((r) => r.integer('staff_id') == staffId).firstOrNull;
    return AppPage(
      title: value.value?.str('full_name') ?? context.t('Xodim', 'Сотрудник'),
      subtitle: value.value?.str('position'),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(_staffProvider(staffId)),
        data: (s) {
          final days = row?.obj('days') ?? const <String, dynamic>{};
          final keys = days.keys.toList()..sort((a, b) => b.compareTo(a));
          return [
            HeroCard(
              child: Row(
                children: [
                  Avatar(s.str('full_name'), size: 56),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.str('full_name'), style: context.ty.t3),
                        Text(s.list('roles').map((r) => r.str('name')).join(', '), style: context.ty.sub.copyWith(color: context.c.label2)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: context.t("Qo'ng'iroq qilish", 'Позвонить'),
                    icon: Icon(Icons.call_outlined, color: context.c.accentText),
                    onPressed: () => callPhone(s.strN('phone')),
                  ),
                ],
              ),
            ),
            if (row != null)
              StatsRow(
                items: [
                  StatItem(Fmt.decimal(row.dbl('total_hours') ?? 0), context.t('soat shu oy', 'часов за месяц')),
                  StatItem('${keys.length}', context.t('kun keldi', 'дней')),
                  StatItem('${row.integer('missing_exits')}', context.t("chiqish yo'q", 'без выхода'), tone: row.integer('missing_exits') > 0 ? Tone.bad : null),
                ],
              ),
            InsetGroup(
              children: [
                ListRow(title: context.t('Telefon', 'Телефон'), value: Fmt.phone(s.strN('phone'))),
                ListRow(
                  title: 'Telegram',
                  trailing: s.flag('telegram_linked') ? StatusText(context.t('Ulangan', 'Подключён'), Tone.ok) : StatusText(context.t('Ulanmagan', 'Нет'), Tone.neutral),
                ),
                ListRow(
                  title: context.t('Holat', 'Статус'),
                  trailing: s.str('status') == 'active' ? StatusText(context.t('Faol', 'Активен'), Tone.ok) : StatusText(context.t('Faol emas', 'Неактивен'), Tone.neutral),
                ),
              ],
            ),
            if (keys.isNotEmpty)
              InsetGroup(
                header: context.t('Shu oy', 'Этот месяц'),
                children: [
                  for (final k in keys)
                    ListRow(
                      title: Fmt.relativeDay(DateTime.parse(k)),
                      subtitle: '${asJson(days[k]).strN('in') ?? '—'} – ${asJson(days[k]).strN('out') ?? '—'}',
                      value: Fmt.decimal(asJson(days[k]).integer('minutes') / 60),
                      trailing: asJson(days[k]).flag('missing_exit') ? StatusText(context.t("Chiqish yo'q", 'Нет выхода'), Tone.bad) : null,
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}

/// M-DIR-07: qarz va tushum — umumiy ko'rsatkichlar va eng katta qarzdorlar.
class DirectorFinanceScreen extends ConsumerWidget {
  const DirectorFinanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dash = ref.watch(dashboardProvider);
    final debtors = ref.watch(debtorsProvider);
    return AppPage(
      title: context.t('Qarz va tushum', 'Долги и поступления'),
      actions: const [BranchSwitcher()],
      onRefresh: () async {
        ref
          ..invalidate(debtorsProvider)
          ..invalidate(dashboardProvider);
        await ref.read(dashboardProvider.future);
      },
      children: [
        ...asyncChildren(
          dash,
          onRetry: () => ref.invalidate(dashboardProvider),
          data: (d) {
            final rev = d.obj('revenue');
            final byMethod = rev.obj('by_method');
            return [
              HeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('Shu oy tushum', 'Поступления за месяц'), style: context.ty.sub.copyWith(color: context.c.label2)),
                    Text(Fmt.money(rev.integer('month')), style: context.ty.t1.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 12),
                    RevenueBars(days: rev.list('by_day')),
                  ],
                ),
              ),
              if (byMethod.isNotEmpty)
                InsetGroup(
                  header: context.t("To'lov usullari", 'Способы оплаты'),
                  children: [
                    for (final k in byMethod.keys) ListRow(title: Labels.method(k), value: Fmt.money(byMethod.integer(k))),
                  ],
                ),
            ];
          },
        ),
        ...asyncChildren(
          debtors,
          onRetry: () => ref.invalidate(debtorsProvider),
          data: (d) {
            final totals = d.obj('totals');
            final rows = [...d.list('results')]..sort((a, b) => b.integer('debt').compareTo(a.integer('debt')));
            return [
              StatsRow(
                items: [
                  StatItem(Fmt.number(totals.integer('debt') ~/ 1000), context.t('ming so\'m qarz', 'тыс. сум долг'), tone: Tone.bad),
                  StatItem('${totals.integer('count')}', context.t('qarzdor', 'должников')),
                  StatItem('${totals.integer('over_30')}', context.t('30+ kun', '30+ дней'), tone: totals.integer('over_30') > 0 ? Tone.warn : null),
                ],
              ),
              InsetGroup(
                header: context.t('Eng katta qarzlar', 'Крупнейшие долги'),
                children: rows.isEmpty
                    ? [ListRow(title: context.t("Qarzdor yo'q", 'Должников нет'))]
                    : [
                        for (final r in rows.take(15))
                          ListRow(
                            title: r.str('full_name'),
                            subtitle: [
                              if (r.strN('class_name') != null) r.str('class_name'),
                              context.t('${r.integer('overdue_days')} kun', '${r.integer('overdue_days')} дн.'),
                            ].join(' · '),
                            value: Fmt.money(r.integer('debt')),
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
