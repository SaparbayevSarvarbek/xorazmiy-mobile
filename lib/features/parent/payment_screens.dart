import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/ui/ui.dart';
import '../shared/data.dart';
import '../shared/files.dart';
import '../shared/finance_models.dart';
import '../shared/labels.dart';
import 'parent_common.dart';

/// M-PAR-09: to'lovlar va qarz — balans, oylar bo'yicha hisob, to'lovlar tarixi, shartnoma.
class ParentPaymentsTab extends ConsumerWidget {
  const ParentPaymentsTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(currentChildProvider);
    return AppPage(
      root: true,
      header: const ChildHeader(),
      onRefresh: () async {
        final c = ref.read(currentChildProvider).value;
        if (c != null) {
          ref.invalidate(financeProvider(c.id));
          await ref.read(financeProvider(c.id).future);
        }
      },
      children: asyncChildren(
        child,
        skeleton: SkeletonKind.home,
        onRetry: () => ref.invalidate(childrenProvider),
        data: (c) {
          if (c == null) return [EmptyState(icon: Icons.child_care, title: context.t('Farzand topilmadi', 'Ребёнок не найден'))];
          final value = ref.watch(financeProvider(c.id));
          return asyncChildren(
            value,
            skeleton: SkeletonKind.home,
            onRetry: () => ref.invalidate(financeProvider(c.id)),
            data: (f) => _content(context, f),
          );
        },
      ),
    );
  }

  List<Widget> _content(BuildContext context, FinanceAccount f) {
    final c = context.c;
    final debt = f.debt > 0;
    final months = [...f.charges]..sort((a, b) => b.label.compareTo(a.label));
    return [
      HeroCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              debt ? context.t("To'lanishi kerak", 'К оплате') : (f.advance > 0 ? context.t('Avans', 'Аванс') : context.t('Balans', 'Баланс')),
              style: context.ty.sub.copyWith(color: c.label2),
            ),
            const SizedBox(height: 4),
            Text(
              Fmt.money(debt ? f.debt : f.advance),
              style: context.ty.t1.copyWith(
                fontWeight: FontWeight.w700,
                color: debt ? c.bad : c.label,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 6),
            if (debt)
              StatusText(
                f.overdueDays > 0
                    ? context.t('Muddati ${f.overdueDays} kun oldin o\'tgan', 'Просрочено на ${f.overdueDays} дн.')
                    : context.t("To'lov muddati yaqin", 'Скоро срок оплаты'),
                f.overdueDays > 0 ? Tone.bad : Tone.warn,
              )
            else
              StatusText(context.t("Qarz yo'q", 'Долгов нет'), Tone.ok),
            if (f.planAmount != null) ...[
              const SizedBox(height: 12),
              Text(
                context.t(
                  "Oylik to'lov ${Fmt.money(f.planAmount!)}${f.dueDay != null ? ' · har oyning ${f.dueDay}-sanasigacha' : ''}",
                  'Ежемесячно ${Fmt.money(f.planAmount!)}${f.dueDay != null ? ' · до ${f.dueDay} числа' : ''}',
                ),
                style: context.ty.sub.copyWith(color: c.label2),
              ),
            ],
            const SizedBox(height: 16),
            AppButton(
              debt ? context.t("Onlayn to'lash", 'Оплатить онлайн') : context.t("Oldindan to'lash", 'Оплатить заранее'),
              kind: debt ? ButtonKind.primary : ButtonKind.secondary,
              icon: Icons.credit_card,
              onPressed: () => context.push('/p/pay'),
            ),
          ],
        ),
      ),
      if (months.isNotEmpty)
        InsetGroup(
          header: context.t('Oylar', 'Месяцы'),
          children: [
            for (final ch in months.take(12))
              ListRow(
                title: ch.month == null ? ch.label : Fmt.monthYear(ch.month!),
                subtitle: ch.paid > 0 && ch.paid < ch.net
                    ? context.t("${Fmt.money(ch.paid)} to'langan", 'Оплачено ${Fmt.money(ch.paid)}')
                    : (ch.dueDate != null ? context.t('Muddat ${Fmt.date(ch.dueDate)}', 'Срок ${Fmt.date(ch.dueDate)}') : null),
                value: Fmt.money(ch.net),
                trailing: StatusText(Labels.chargeStatus(ch.status).$1, Labels.chargeStatus(ch.status).$2),
              ),
          ],
        ),
      InsetGroup(
        header: context.t("To'lovlar tarixi", 'История платежей'),
        indent: context.ios ? 58 : 68,
        children: f.payments.isEmpty
            ? [ListRow(title: context.t("Hali to'lov yo'q", 'Платежей пока нет'))]
            : [
                for (final p in f.payments.take(20))
                  ListRow(
                    leading: RowIcon(p.status == 'completed' ? Icons.check : Icons.undo, tone: p.status == 'completed' ? Tone.ok : Tone.warn),
                    title: Fmt.money(p.amount),
                    subtitle: '${Fmt.date(p.paidAt)} · ${Labels.method(p.method)}',
                    onTap: () => context.push('/receipt/${f.studentId}/${p.id}'),
                  ),
              ],
      ),
      if (f.contract != null)
        InsetGroup(
          children: [
            ListRow(
              leading: const RowIcon(Icons.description_outlined, tone: Tone.info),
              title: context.t('Shartnoma', 'Договор'),
              subtitle: '№ ${f.contract!.number}',
              trailing: f.contract!.status == 'signed'
                  ? StatusText(context.t('Imzolangan', 'Подписан'), Tone.ok)
                  : StatusText(context.t('Imzolanmagan', 'Не подписан'), Tone.warn),
              onTap: () => context.push('/p/contract'),
            ),
          ],
        ),
    ];
  }
}

/// Payme/Click hali ulanmagan: "Tez orada" xabari.
void _soon(BuildContext context) => Snack.info(
  context.t("Payme/Click orqali to'lov tez orada qo'shiladi", 'Оплата через Payme/Click скоро появится'),
  icon: Icons.schedule,
);

/// M-PAR-10: onlayn to'lash — summa va usul (Payme/Click). To'lov faqat provayder tasdig'i bilan hisoblanadi.
class PayScreen extends ConsumerStatefulWidget {
  const PayScreen({super.key});

  @override
  ConsumerState<PayScreen> createState() => _PayScreenState();
}

class _PayScreenState extends ConsumerState<PayScreen> {
  final _amount = TextEditingController();
  String _provider = 'payme';
  bool _busy = false;
  bool _invalid = false;
  bool _filled = false;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _setAmount(int v) {
    if (!mounted) return;
    _amount.text = MoneyFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: '$v')).text;
  }

  Future<void> _pay(int studentId) async {
    if (!AppConfig.onlinePay) {
      _soon(context);
      return;
    }
    final amount = MoneyFormatter.parse(_amount.text);
    if (amount < 1000) {
      setState(() => _invalid = true);
      Snack.error(context.t("Summani kiriting (kamida 1 000 so'm)", 'Введите сумму (не менее 1 000 сум)'));
      return;
    }
    setState(() => _busy = true);
    try {
      final r = asJson(
        await ref.read(apiProvider).post('finance/invoices/', {'student': studentId, 'amount': amount, 'provider': _provider}),
      );
      final url = r.strN('url');
      final id = r.integer('invoice_id');
      if (url != null) await openExternal(url);
      if (mounted) context.pushReplacement('/p/pay/$id');
    } on ApiException catch (e) {
      Snack.error(e.firstMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final child = ref.watch(currentChildProvider).value;
    final finance = child == null ? null : ref.watch(financeProvider(child.id)).value;
    if (!_filled && finance != null) {
      _filled = true;
      final s = finance.suggestedAmount;
      // Maydonni kadr chizilgandan keyin to'ldiramiz (build ichida controller o'zgartirilmaydi)
      if (s > 0) WidgetsBinding.instance.addPostFrameCallback((_) => _setAmount(s));
    }
    final providers = {'payme': 'Payme', 'click': 'Click'};
    return AppPage(
      title: context.t("Onlayn to'lov", 'Онлайн-оплата'),
      subtitle: childSubtitle(child),
      footer: FooterBar(
        hint: context.t("To'lov ilovasi ochiladi. To'lovdan keyin shu yerga qayting.", 'Откроется платёжное приложение. После оплаты вернитесь сюда.'),
        children: [
          AppButton(
            context.t("To'lovga o'tish", 'Перейти к оплате'),
            busy: _busy,
            onPressed: child == null ? null : () => _pay(child.id),
          ),
        ],
      ),
      children: [
        if (finance != null && finance.debt > 0)
          InsetGroup(
            children: [
              ListRow(
                title: context.t('Qarz', 'Долг'),
                value: Fmt.money(finance.debt),
                onTap: () => _setAmount(finance.debt),
                chevron: false,
              ),
            ],
            footer: context.t("Bosib, qarzni to'liq summaga qo'ying", 'Нажмите, чтобы подставить всю сумму долга'),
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
        InsetGroup(
          header: context.t("To'lov usuli", 'Способ оплаты'),
          indent: context.ios ? 58 : 68,
          children: [
            for (final e in providers.entries)
              ListRow(
                leading: RowIcon(Icons.account_balance_wallet_outlined, tone: e.key == 'payme' ? Tone.info : Tone.accent),
                title: e.value,
                subtitle: AppConfig.onlinePay ? null : context.t('Tez orada', 'Скоро'),
                selected: AppConfig.onlinePay && _provider == e.key,
                onTap: () {
                  if (!AppConfig.onlinePay) {
                    _soon(context);
                    return;
                  }
                  setState(() => _provider = e.key);
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// M-PAR-11: natija — provayder callback'ini kutish (5 soniyada bir so'raladi, 3 daqiqagacha).
class PayResultScreen extends ConsumerStatefulWidget {
  const PayResultScreen({super.key, required this.invoiceId});

  final int invoiceId;

  @override
  ConsumerState<PayResultScreen> createState() => _PayResultScreenState();
}

class _PayResultScreenState extends ConsumerState<PayResultScreen> with WidgetsBindingObserver {
  Json _inv = const {};
  Timer? _timer;
  int _ticks = 0;
  Object? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => _check());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // To'lov ilovasidan qaytganda darhol tekshiramiz
    if (state == AppLifecycleState.resumed) _check();
  }

  String get _status => _inv.str('status', 'created');

  Future<void> _check() async {
    if (++_ticks > 36) _timer?.cancel();
    try {
      final r = await ref.read(apiProvider).getJson('finance/invoices/${widget.invoiceId}/');
      if (!mounted) return;
      setState(() {
        _inv = r;
        _error = null;
      });
      if (_status == 'paid' || _status == 'cancelled') {
        _timer?.cancel();
        ref.invalidate(financeProvider);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final paid = _status == 'paid';
    final cancelled = _status == 'cancelled';
    final waiting = !paid && !cancelled;
    final (icon, tone, title, text) = paid
        ? (Icons.check_circle, Tone.ok, context.t("To'lov qabul qilindi", 'Платёж принят'),
            context.t("Chek tayyor. Balans yangilandi.", 'Чек готов. Баланс обновлён.'))
        : cancelled
            ? (Icons.cancel_outlined, Tone.bad, context.t("To'lov bekor qilindi", 'Платёж отменён'),
                context.t("Pul yechilmagan. Qayta urinib ko'rishingiz mumkin.", 'Деньги не списаны. Можно попробовать ещё раз.'))
            : (Icons.hourglass_top, Tone.warn, context.t("To'lov tasdiqlanmoqda", 'Платёж подтверждается'),
                context.t("Payme/Click tasdig'ini kutyapmiz. Odatda bir necha soniya, ba'zan 1–2 daqiqa.",
                    'Ждём подтверждения от Payme/Click. Обычно несколько секунд, иногда 1–2 минуты.'));
    return AppPage(
      title: context.t("To'lov holati", 'Статус платежа'),
      leading: IconButton(icon: const Icon(Icons.close), onPressed: () => context.go('/home')),
      footer: FooterBar(
        children: [
          if (paid && _inv.strN('payment') != null)
            AppButton(context.t('Bosh sahifaga', 'На главную'), kind: ButtonKind.secondary, onPressed: () => context.go('/home')),
          if (cancelled) AppButton(context.t('Qayta urinish', 'Повторить'), onPressed: () => context.pushReplacement('/p/pay')),
          if (waiting) AppButton(context.t('Tekshirish', 'Проверить'), kind: ButtonKind.secondary, onPressed: _check),
          if (paid && _inv.strN('payment') == null) AppButton(context.t('Tayyor', 'Готово'), onPressed: () => context.go('/home')),
        ],
      ),
      children: [
        const SizedBox(height: 24),
        EmptyState(icon: icon, tone: tone, title: title, text: text),
        if (waiting) const Center(child: SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 2.5))),
        if (_inv.isNotEmpty)
          InsetGroup(
            children: [
              ListRow(title: context.t('Summa', 'Сумма'), value: Fmt.money(_inv.integer('amount'))),
              if (_inv.strN('payment') != null) ListRow(title: context.t('Chek raqami', 'Номер чека'), value: _inv.str('payment')),
            ],
          ),
        if (_error != null)
          Text(errorText(_error!), textAlign: TextAlign.center, style: context.ty.foot.copyWith(color: c.label3)),
      ],
    );
  }
}

/// M-PAR-13: shartnoma — raqam, holat, PDF.
class ContractScreen extends ConsumerWidget {
  const ContractScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(currentChildProvider).value;
    final value = child == null ? const AsyncValue<FinanceAccount>.loading() : ref.watch(financeProvider(child.id));
    return AppPage(
      title: context.t('Shartnoma', 'Договор'),
      subtitle: childSubtitle(child),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: child == null ? null : () => ref.invalidate(financeProvider(child.id)),
        data: (f) {
          final k = f.contract;
          if (k == null) {
            return [
              EmptyState(
                icon: Icons.description_outlined,
                tone: Tone.neutral,
                title: context.t("Shartnoma hali yo'q", 'Договора пока нет'),
                text: context.t("Shartnoma qabul jarayonida tuziladi. Savollar bo'lsa maktabga murojaat qiling.",
                    'Договор составляется при приёме. По вопросам обращайтесь в школу.'),
              ),
            ];
          }
          return [
            InsetGroup(
              children: [
                ListRow(title: context.t('Raqam', 'Номер'), value: k.number),
                ListRow(
                  title: context.t('Holat', 'Статус'),
                  trailing: k.status == 'signed'
                      ? StatusText(context.t('Imzolangan', 'Подписан'), Tone.ok)
                      : StatusText(context.t('Imzolanmagan', 'Не подписан'), Tone.warn),
                ),
                if (f.planAmount != null) ListRow(title: context.t("Oylik to'lov", 'Ежемесячный платёж'), value: Fmt.money(f.planAmount!)),
                if (f.dueDay != null) ListRow(title: context.t("To'lov sanasi", 'Срок оплаты'), value: context.t('har oyning ${f.dueDay}-sanasi', '${f.dueDay} число')),
              ],
            ),
            AppButton(
              context.t('Shartnomani ochish (PDF)', 'Открыть договор (PDF)'),
              kind: ButtonKind.secondary,
              icon: Icons.picture_as_pdf_outlined,
              onPressed: () => openPdf(ref.read(apiProvider), k.pdfUrl ?? 'finance/contracts/${k.id}/pdf/', 'shartnoma-${k.number}.pdf'),
            ),
          ];
        },
      ),
    );
  }
}
