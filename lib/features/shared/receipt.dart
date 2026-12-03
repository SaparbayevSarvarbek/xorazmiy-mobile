import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import 'data.dart';
import 'files.dart';
import 'finance_models.dart';
import 'labels.dart';

/// Chek (M-PAR-12, M-FIN-05): to'lov ma'lumotlari va PDF.
///
/// Ota-ona — o'z hisobidan (`me/finance`), moliya — `finance/payments/{id}/`.
final _paymentProvider = FutureProvider.family<Json, ({int student, int payment})>((ref, k) async {
  final api = ref.read(apiProvider);
  final mode = ref.read(sessionProvider).access?.mode;
  if (mode == 'staff') return api.getJson('finance/payments/${k.payment}/');
  final acc = await ref.watch(financeProvider(k.student).future);
  final p = acc.payments.where((x) => x.id == k.payment).firstOrNull;
  if (p == null) return <String, dynamic>{};
  return {
    'id': p.id,
    'number': p.number,
    'amount': p.amount,
    'method': p.method,
    'status': p.status,
    'paid_at': p.paidAt?.toIso8601String(),
    'student_name': acc.fullName,
    'receipt_url': p.receiptUrl,
  };
});

class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({super.key, required this.studentId, required this.paymentId});

  final int studentId;
  final int paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_paymentProvider((student: studentId, payment: paymentId)));
    return AppPage(
      title: context.t('Chek', 'Чек'),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(_paymentProvider((student: studentId, payment: paymentId))),
        data: (p) {
          if (p.isEmpty) return [EmptyState(icon: Icons.receipt_long_outlined, title: context.t('Chek topilmadi', 'Чек не найден'))];
          final pay = PaymentRef.fromJson(p);
          final reversed = pay.status != 'completed';
          return [
            HeroCard(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
              child: Column(
                children: [
                  Icon(
                    reversed ? Icons.undo_outlined : Icons.check_circle,
                    size: 48,
                    color: reversed ? context.c.warn : context.c.ok,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    Fmt.money(pay.amount),
                    style: context.ty.t1.copyWith(fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                  Text(
                    reversed ? context.t('Tuzatilgan to\'lov', 'Исправленный платёж') : context.t("To'lov qabul qilindi", 'Платёж принят'),
                    style: context.ty.sub.copyWith(color: context.c.label2),
                  ),
                  const SizedBox(height: 16),
                  Divider(color: context.c.sep),
                  const SizedBox(height: 8),
                  InfoLine(context.t("O'quvchi", 'Ученик'), p.str('student_name', '—')),
                  InfoLine(context.t('Chek raqami', 'Номер чека'), pay.number),
                  InfoLine(context.t('Sana', 'Дата'), Fmt.dateTime(pay.paidAt)),
                  InfoLine(context.t("To'lov usuli", 'Способ оплаты'), Labels.method(pay.method)),
                  if (p.strN('received_by_name') != null) InfoLine(context.t('Qabul qildi', 'Принял'), p.str('received_by_name')),
                  if (p.strN('payer_name') != null) InfoLine(context.t("To'lovchi", 'Плательщик'), p.str('payer_name')),
                ],
              ),
            ),
            AppButton(
              context.t('PDF chekni ochish', 'Открыть PDF-чек'),
              kind: ButtonKind.secondary,
              icon: Icons.picture_as_pdf_outlined,
              onPressed: () => openPdf(ref.read(apiProvider), pay.receiptUrl ?? 'finance/payments/${pay.id}/receipt/', 'chek-${pay.number}.pdf'),
            ),
          ];
        },
      ),
    );
  }
}
