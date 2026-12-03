import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/ui/ui.dart';
import '../shared/files.dart';
import '../shared/finance_models.dart';
import '../shared/labels.dart';

/// Moliya (FIN): qarzdorlar, qarzdor tafsiloti, to'lovni qayd etish, bugungi kassa, chek.

typedef DebtorFilter = ({int? overdueMin, bool noPromise});

final debtorListProvider = FutureProvider.family<Json, DebtorFilter>((ref, f) async {
  return ref.read(apiProvider).getJson(
    'finance/debtors/',
    query: {'overdue_min': f.overdueMin, 'no_promise': f.noPromise ? 'true' : null},
    cache: true,
  );
});

final debtCaseProvider = FutureProvider.family<FinanceAccount, int>((ref, id) async {
  return FinanceAccount.fromJson(await ref.read(apiProvider).getJson('finance/debtors/$id/'));
});

final _guardiansProvider = FutureProvider.family<List<Json>, int>((ref, id) async {
  try {
    return (await ref.read(apiProvider).getJson('students/$id/')).list('guardians');
  } on ApiException {
    return const [];
  }
});

final cashProvider = FutureProvider.family<Json, String>((ref, date) async {
  return ref.read(apiProvider).getJson('finance/cash/', query: {'date': date}, cache: true);
});

/// M-FIN-01: qarzdorlar — filtr, jami, muddati va va'da qilingan sana.
class DebtorsTab extends ConsumerStatefulWidget {
  const DebtorsTab({super.key});

  @override
  ConsumerState<DebtorsTab> createState() => _DebtorsTabState();
}

class _DebtorsTabState extends ConsumerState<DebtorsTab> {
  String _filter = 'all';

  DebtorFilter get _key => switch (_filter) {
        'over30' => (overdueMin: 30, noPromise: false),
        'nopromise' => (overdueMin: null, noPromise: true),
        _ => (overdueMin: null, noPromise: false),
      };

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(debtorListProvider(_key));
    return AppPage(
      title: context.t('Qarzdorlar', 'Должники'),
      root: true,
      onRefresh: () => ref.refresh(debtorListProvider(_key).future),
      children: [
        FilterChips<String>(
          items: [
            ('all', context.t('Hammasi', 'Все')),
            ('over30', context.t('30+ kun', '30+ дней')),
            ('nopromise', context.t("Va'dasiz", 'Без обещания')),
          ],
          value: _filter,
          onChanged: (v) => setState(() => _filter = v),
        ),
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(debtorListProvider(_key)),
          data: (d) {
            final totals = d.obj('totals');
            final rows = d.list('results');
            return [
              StatsRow(
                items: [
                  StatItem(Fmt.number(totals.integer('debt') ~/ 1000), context.t("ming so'm", 'тыс. сум'), tone: Tone.bad),
                  StatItem('${totals.integer('count')}', context.t('qarzdor', 'должников')),
                  StatItem('${totals.integer('over_30')}', context.t('30+ kun', '30+ дней'), tone: totals.integer('over_30') > 0 ? Tone.warn : null),
                ],
              ),
              if (rows.isEmpty)
                EmptyState(icon: Icons.verified_outlined, tone: Tone.ok, title: context.t("Qarzdor yo'q", 'Должников нет'))
              else
                InsetGroup(
                  children: [
                    for (final r in rows)
                      ListRow(
                        title: r.str('full_name'),
                        subtitle: [
                          if (r.strN('class_name') != null) r.str('class_name'),
                          if (r.date('promised_date') != null)
                            context.t("va'da ${Fmt.dayMonth(r.date('promised_date')!)}", 'обещал ${Fmt.dayMonth(r.date('promised_date')!)}')
                          else
                            context.t('${r.integer('overdue_days')} kun', '${r.integer('overdue_days')} дн.'),
                        ].join(' · '),
                        value: Fmt.money(r.integer('debt')),
                        trailing: r.flag('promise_broken') ? StatusText(context.t('Buzildi', 'Нарушено'), Tone.bad) : null,
                        onTap: () => context.push('/f/debtor/${r.integer('student_id')}'),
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

/// M-FIN-02: qarzdor tafsiloti — qarz tarkibi, aloqa jurnali, va'da qilingan sana, to'lov.
class DebtorScreen extends ConsumerWidget {
  const DebtorScreen({super.key, required this.studentId});

  final int studentId;

  Future<void> _log(BuildContext context, WidgetRef ref, {required bool call}) async {
    final text = await promptText(
      context,
      title: call ? L.tr("Qo'ng'iroq natijasi", 'Итог звонка') : L.tr('Izoh', 'Комментарий'),
      label: L.tr('Matn', 'Текст'),
      confirmLabel: L.tr('Saqlash', 'Сохранить'),
      minLength: 2,
    );
    if (text == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('finance/debtors/$studentId/', {'kind': call ? 'call' : 'note', 'note': text}),
      success: L.tr('Saqlandi', 'Сохранено'),
    );
    if (r != null) ref.invalidate(debtCaseProvider(studentId));
  }

  Future<void> _promise(BuildContext context, WidgetRef ref) async {
    final d = await pickDate(context, first: DateTime.now(), last: DateTime.now().add(const Duration(days: 90)));
    if (d == null) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('finance/debtors/$studentId/', {'promised_date': Fmt.iso(d), 'kind': 'call', 'note': L.tr("Va'da: ${Fmt.date(d)}", 'Обещание: ${Fmt.date(d)}')}),
      success: L.tr("Va'da qilingan sana saqlandi. Eslatmalar shu sanagacha to'xtatiladi", 'Дата сохранена. Напоминания приостановлены до неё'),
    );
    if (r != null) {
      ref
        ..invalidate(debtCaseProvider(studentId))
        ..invalidate(debtorListProvider);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(debtCaseProvider(studentId));
    final guardians = ref.watch(_guardiansProvider(studentId)).value ?? const <Json>[];
    return AppPage(
      title: value.value?.fullName ?? context.t('Qarzdor', 'Должник'),
      onRefresh: () => ref.refresh(debtCaseProvider(studentId).future),
      footer: FooterBar(
        children: [AppButton(context.t("To'lovni qayd etish", 'Принять платёж'), onPressed: () => context.push('/f/pay?student=$studentId'))],
      ),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(debtCaseProvider(studentId)),
        data: (f) {
          final unpaid = f.charges.where((c) => c.status != 'paid').toList()..sort((a, b) => a.label.compareTo(b.label));
          return [
            HeroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.t('Qarz', 'Долг'), style: context.ty.sub.copyWith(color: context.c.label2)),
                  Text(Fmt.money(f.debt), style: context.ty.t1.copyWith(fontWeight: FontWeight.w700, color: f.debt > 0 ? context.c.bad : context.c.label)),
                  if (f.overdueDays > 0) StatusText(context.t('${f.overdueDays} kun kechikkan', 'Просрочка ${f.overdueDays} дн.'), Tone.bad),
                ],
              ),
            ),
            if (guardians.isNotEmpty)
              InsetGroup(
                header: context.t('Ota-onalar', 'Родители'),
                children: [
                  for (final g in guardians)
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
            InsetGroup(
              indent: context.ios ? 58 : 68,
              children: [
                ListRow(
                  leading: const RowIcon(Icons.phone_callback_outlined, tone: Tone.info),
                  title: context.t("Qo'ng'iroqni yozish", 'Записать звонок'),
                  onTap: () => _log(context, ref, call: true),
                ),
                ListRow(
                  leading: const RowIcon(Icons.event_outlined, tone: Tone.warn),
                  title: context.t("Va'da qilingan sana", 'Обещанная дата'),
                  onTap: () => _promise(context, ref),
                ),
                ListRow(
                  leading: const RowIcon(Icons.notes_outlined, tone: Tone.neutral),
                  title: context.t("Izoh qo'shish", 'Добавить комментарий'),
                  onTap: () => _log(context, ref, call: false),
                ),
              ],
            ),
            if (unpaid.isNotEmpty)
              InsetGroup(
                header: context.t('Qarz tarkibi', 'Состав долга'),
                children: [
                  for (final c in unpaid)
                    ListRow(
                      title: c.month == null ? c.label : Fmt.monthYear(c.month!),
                      subtitle: c.dueDate == null ? null : context.t('Muddat ${Fmt.date(c.dueDate)}', 'Срок ${Fmt.date(c.dueDate)}'),
                      value: Fmt.money(c.net - c.paid),
                    ),
                ],
              ),
            if (f.notes.isNotEmpty)
              InsetGroup(
                header: context.t('Aloqa jurnali', 'Журнал контактов'),
                children: [
                  for (final n in f.notes)
                    ListRow(
                      title: n.text,
                      subtitle: [
                        n.kind == 'call' ? context.t("Qo'ng'iroq", 'Звонок') : context.t('Izoh', 'Заметка'),
                        if (n.by != null) n.by!,
                        Fmt.ago(n.createdAt),
                      ].join(' · '),
                      subtitleLines: 2,
                    ),
                ],
              ),
            if (f.payments.isNotEmpty)
              InsetGroup(
                header: context.t("To'lovlar", 'Платежи'),
                children: [
                  for (final p in f.payments.take(10))
                    ListRow(
                      title: Fmt.money(p.amount),
                      subtitle: '${Fmt.date(p.paidAt)} · ${Labels.method(p.method)}',
                      onTap: () => context.push('/receipt/$studentId/${p.id}'),
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}

/// M-FIN-03: to'lovni qayd etish (naqd, karta, o'tkazma). Tab yoki qarzdor sahifasidan.
class AcceptPaymentScreen extends ConsumerStatefulWidget {
  const AcceptPaymentScreen({super.key, this.studentId, this.asTab = false});

  final int? studentId;
  final bool asTab;

  @override
  ConsumerState<AcceptPaymentScreen> createState() => _AcceptPaymentScreenState();
}

class _AcceptPaymentScreenState extends ConsumerState<AcceptPaymentScreen> {
  Json? _student;
  final _amount = TextEditingController();
  final _payer = TextEditingController();
  String _method = 'cash';
  bool _busy = false;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    final id = widget.studentId;
    if (id != null) {
      unawaited(_loadStudent(id));
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _payer.dispose();
    super.dispose();
  }

  Future<void> _loadStudent(int id) async {
    try {
      final s = await ref.read(apiProvider).getJson('students/$id/');
      final acc = await ref.read(debtCaseProvider(id).future);
      if (!mounted) return;
      setState(() => _student = s);
      if (acc.debt > 0 && _amount.text.isEmpty) {
        _amount.text = MoneyFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: '${acc.debt}')).text;
      }
    } on ApiException catch (e) {
      Snack.error(e.message);
    }
  }

  Future<void> _pickStudent() async {
    final picked = await showAppSheet<Json>(
      context,
      title: context.t("O'quvchini tanlang", 'Выберите ученика'),
      builder: (_) => const _StudentSearch(),
    );
    if (picked != null) {
      setState(() => _student = picked);
      unawaited(_loadStudent(picked.integer('id')));
    }
  }

  Future<void> _submit() async {
    final s = _student;
    final amount = MoneyFormatter.parse(_amount.text);
    if (s == null) {
      Snack.error(context.t("O'quvchini tanlang", 'Выберите ученика'));
      return;
    }
    if (amount <= 0) {
      setState(() => _invalid = true);
      Snack.error(context.t('Summani kiriting', 'Введите сумму'));
      return;
    }
    final ok = await confirmAction(
      context,
      title: context.t("To'lovni qayd etish?", 'Провести платёж?'),
      message: '${s.str('full_name')} · ${Fmt.money(amount)} · ${Labels.method(_method)}\n'
          '${context.t("Qayd etilgan to'lovni faqat moliya bo'limi sabab bilan tuzatadi.", 'Исправить проведённый платёж можно только с указанием причины.')}',
      confirmLabel: context.t('Qayd etish', 'Провести'),
    );
    if (!ok) return;
    setState(() => _busy = true);
    try {
      final r = asJson(await ref.read(apiProvider).post('finance/payments/accept/', {
        'student': s.integer('id'),
        'amount': amount,
        'method': _method,
        if (_payer.text.trim().isNotEmpty) 'payer_name': _payer.text.trim(),
      }));
      if (!mounted) return;
      ref
        ..invalidate(debtorListProvider)
        ..invalidate(debtCaseProvider(s.integer('id')))
        ..invalidate(cashProvider);
      Snack.ok(context.t("To'lov qayd etildi: ${r.str('number')}", 'Платёж проведён: ${r.str('number')}'));
      final route = '/receipt/${s.integer('id')}/${r.integer('id')}';
      if (widget.asTab) {
        setState(() {
          _student = null;
          _amount.clear();
          _payer.clear();
        });
        unawaited(context.push(route));
      } else {
        context.pushReplacement(route);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _invalid = e.fields.containsKey('amount'));
      Snack.error(e.firstMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _student;
    final methods = ['cash', 'card', 'transfer'];
    return AppPage(
      title: context.t("To'lovni qayd etish", 'Приём платежа'),
      root: widget.asTab,
      footer: FooterBar(children: [AppButton(context.t("To'lovni qayd etish", 'Провести платёж'), busy: _busy, onPressed: _submit)]),
      children: [
        InsetGroup(
          header: context.t("O'quvchi", 'Ученик'),
          indent: 68,
          children: [
            ListRow(
              leading: s == null ? const RowIcon(Icons.person_search_outlined) : Avatar(s.str('full_name')),
              title: s?.str('full_name') ?? context.t("O'quvchini tanlang", 'Выберите ученика'),
              subtitle: s?.strN('class_name'),
              value: s?.intN('debt') != null && s!.integer('debt') > 0 ? context.t('Qarz ${Fmt.money(s.integer('debt'))}', 'Долг ${Fmt.money(s.integer('debt'))}') : null,
              onTap: _pickStudent,
            ),
          ],
        ),
        AppTextField(
          controller: _amount,
          label: context.t("Summa, so'm", 'Сумма, сум'),
          keyboardType: TextInputType.number,
          inputFormatters: [MoneyFormatter()],
          invalid: _invalid,
          onChanged: (_) {
            if (_invalid) setState(() => _invalid = false);
          },
        ),
        Segmented<String>(
          items: [for (final m in methods) (m, Labels.method(m))],
          value: _method,
          onChanged: (m) => setState(() => _method = m),
        ),
        AppTextField(
          controller: _payer,
          label: context.t("To'lovchi (ixtiyoriy)", 'Плательщик (необязательно)'),
          textCapitalization: TextCapitalization.words,
        ),
      ],
    );
  }
}

/// O'quvchini qidirish (ism yoki ota-ona telefoni).
class _StudentSearch extends ConsumerStatefulWidget {
  const _StudentSearch();

  @override
  ConsumerState<_StudentSearch> createState() => _StudentSearchState();
}

class _StudentSearchState extends ConsumerState<_StudentSearch> {
  final _q = TextEditingController();
  Timer? _debounce;
  List<Json> _results = const [];
  bool _loading = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _q.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _search(v.trim()));
  }

  Future<void> _search(String q) async {
    if (q.length < 2) {
      setState(() => _results = const []);
      return;
    }
    setState(() => _loading = true);
    try {
      final r = await ref.read(apiProvider).getList('students/', query: {'q': q, 'status': 'active', 'page_size': 20});
      if (mounted) setState(() => _results = r);
    } on ApiException catch (e) {
      Snack.error(e.message);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppTextField(
          controller: _q,
          label: context.t('Qidirish', 'Поиск'),
          hint: context.t('Ism yoki ota-ona telefoni', 'Имя или телефон родителя'),
          autofocus: true,
          onChanged: _onChanged,
        ),
        const SizedBox(height: 12),
        if (_loading) const LinearProgressIndicator(),
        if (!_loading && _q.text.trim().length >= 2 && _results.isEmpty)
          EmptyState(icon: Icons.search_off, tone: Tone.neutral, title: context.t('Topilmadi', 'Не найдено')),
        if (_results.isNotEmpty)
          InsetGroup(
            indent: 68,
            children: [
              for (final s in _results)
                ListRow(
                  leading: Avatar(s.str('full_name')),
                  title: s.str('full_name'),
                  subtitle: s.strN('class_name'),
                  value: s.integer('debt') > 0 ? Fmt.money(s.integer('debt')) : null,
                  onTap: () => Navigator.pop(context, s),
                ),
            ],
          ),
        SizedBox(height: MediaQuery.of(context).size.height * 0.3),
      ],
    );
  }
}

/// M-FIN-04: bugungi kassa — qoldiq, kirim usullar bo'yicha, xarajat, yozuvlar; kunni yopish.
class CashTab extends ConsumerStatefulWidget {
  const CashTab({super.key});

  @override
  ConsumerState<CashTab> createState() => _CashTabState();
}

class _CashTabState extends ConsumerState<CashTab> {
  DateTime _day = Fmt.dateOnly(DateTime.now());

  Future<void> _close() async {
    final ok = await confirmAction(
      context,
      title: context.t('Kassani yopish?', 'Закрыть кассу?'),
      message: context.t("Yopilgan kunga yangi naqd yozuv qo'shib bo'lmaydi.", 'В закрытый день нельзя добавить наличные записи.'),
      confirmLabel: context.t('Yopish', 'Закрыть'),
      destructive: true,
    );
    if (!ok) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('finance/cash/close/', {'date': Fmt.iso(_day)}),
      success: L.tr('Kassa yopildi', 'Касса закрыта'),
    );
    if (r != null) ref.invalidate(cashProvider(Fmt.iso(_day)));
  }

  Future<void> _expense() async {
    final amountCtrl = TextEditingController();
    final desc = await promptText(
      context,
      title: L.tr('Xarajat', 'Расход'),
      message: L.tr("Naqd puldan chiqim. Summa keyingi qadamda so'raladi.", 'Расход наличных. Сумму укажете далее.'),
      label: L.tr('Nima uchun', 'На что'),
      confirmLabel: L.tr('Davom etish', 'Далее'),
      minLength: 3,
    );
    if (desc == null || !mounted) return;
    final sum = await showAppSheet<int>(
      context,
      title: L.tr('Xarajat summasi', 'Сумма расхода'),
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            controller: amountCtrl,
            label: L.tr("Summa, so'm", 'Сумма, сум'),
            keyboardType: TextInputType.number,
            inputFormatters: [MoneyFormatter()],
            autofocus: true,
          ),
          const SizedBox(height: 16),
          AppButton(L.tr('Saqlash', 'Сохранить'), onPressed: () => Navigator.pop(ctx, MoneyFormatter.parse(amountCtrl.text))),
        ],
      ),
    );
    if (sum == null || sum <= 0) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('finance/cash/expenses/', {
        'date': Fmt.iso(_day),
        'amount': sum,
        'category': 'other',
        'description': desc,
      }),
      success: L.tr('Xarajat yozildi', 'Расход записан'),
    );
    if (r != null) ref.invalidate(cashProvider(Fmt.iso(_day)));
  }

  @override
  Widget build(BuildContext context) {
    final key = Fmt.iso(_day);
    final value = ref.watch(cashProvider(key));
    final isToday = Fmt.isSameDay(_day, DateTime.now());
    return AppPage(
      title: context.t('Kassa', 'Касса'),
      root: true,
      onRefresh: () => ref.refresh(cashProvider(key).future),
      children: [
        Row(
          children: [
            IconButton(
              onPressed: () => setState(() => _day = _day.subtract(const Duration(days: 1))),
              icon: const Icon(Icons.chevron_left),
              color: context.c.accentText,
            ),
            Expanded(
              child: Text(
                isToday ? context.t('Bugun, ${Fmt.longDate(_day)}', 'Сегодня, ${Fmt.longDate(_day)}') : '${Fmt.weekday(_day)}, ${Fmt.longDate(_day)}',
                textAlign: TextAlign.center,
                style: context.ty.head,
              ),
            ),
            IconButton(
              onPressed: isToday ? null : () => setState(() => _day = _day.add(const Duration(days: 1))),
              icon: const Icon(Icons.chevron_right),
              color: context.c.accentText,
            ),
          ],
        ),
        ...asyncChildren(
          value,
          onRetry: () => ref.invalidate(cashProvider(key)),
          data: (d) {
            final income = d.obj('income');
            final totalIncome = income.keys.fold<int>(0, (a, k) => a + income.integer(k));
            final entries = d.list('entries');
            final closed = d.flag('closed');
            return [
              HeroCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(context.t('Kassada naqd', 'Наличные в кассе'), style: context.ty.sub.copyWith(color: context.c.label2))),
                        closed ? StatusText(context.t('Yopilgan', 'Закрыта'), Tone.neutral) : StatusText(context.t('Ochiq', 'Открыта'), Tone.ok),
                      ],
                    ),
                    Text(Fmt.money(d.integer('closing')), style: context.ty.t1.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    InfoLine(context.t("Kun boshidagi qoldiq", 'Остаток на начало'), Fmt.money(d.integer('opening'))),
                    InfoLine(context.t('Jami kirim', 'Всего приход'), Fmt.money(totalIncome)),
                    InfoLine(context.t('Naqd xarajat', 'Расход наличных'), Fmt.money(d.integer('expense'))),
                  ],
                ),
              ),
              InsetGroup(
                header: context.t("Kirim usullar bo'yicha", 'Приход по способам'),
                children: [
                  for (final k in income.keys)
                    if (income.integer(k) > 0 || k == 'cash') ListRow(title: Labels.method(k), value: Fmt.money(income.integer(k))),
                ],
              ),
              if (!closed && isToday)
                Row(
                  children: [
                    Expanded(child: AppButton(context.t("Xarajat qo'shish", 'Добавить расход'), kind: ButtonKind.secondary, compact: true, onPressed: _expense)),
                    const SizedBox(width: 10),
                    Expanded(child: AppButton(context.t('Kassani yopish', 'Закрыть кассу'), kind: ButtonKind.secondary, compact: true, onPressed: _close)),
                  ],
                ),
              InsetGroup(
                header: context.t('Yozuvlar', 'Записи'),
                indent: context.ios ? 58 : 68,
                children: entries.isEmpty
                    ? [ListRow(title: context.t("Bu kunda yozuv yo'q", 'Записей за день нет'))]
                    : [
                        for (final e in entries)
                          ListRow(
                            leading: RowIcon(
                              e.str('kind') == 'income' ? Icons.south_west : Icons.north_east,
                              tone: e.str('kind') == 'income' ? Tone.ok : Tone.bad,
                            ),
                            title: e.strN('description') ?? Labels.method(e.str('method')),
                            subtitle: [Labels.method(e.str('method')), if (e.strN('created_by_name') != null) e.str('created_by_name')].join(' · '),
                            value: '${e.str('kind') == 'income' ? '+' : '−'}${Fmt.money(e.integer('amount'))}',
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
