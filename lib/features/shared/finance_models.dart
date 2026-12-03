import '../../core/json.dart';

/// O'quvchi hisobi (`GET /me/finance/`, `GET /finance/debtors/{id}/`).
class FinanceAccount {
  const FinanceAccount({
    required this.studentId,
    required this.fullName,
    required this.paidTotal,
    required this.debt,
    required this.advance,
    required this.overdueDays,
    required this.charges,
    required this.payments,
    this.planAmount,
    this.planKind,
    this.dueDay,
    this.contract,
    this.nextDue,
    this.notes = const [],
  });

  factory FinanceAccount.fromJson(Json j) {
    final plan = j.objN('plan');
    final next = j.objN('next_due');
    return FinanceAccount(
      studentId: j.integer('student_id'),
      fullName: j.str('full_name'),
      paidTotal: j.integer('paid_total'),
      debt: j.integer('debt'),
      advance: j.integer('advance'),
      overdueDays: j.integer('overdue_days'),
      charges: j.list('charges').map(Charge.fromJson).toList(),
      payments: j.list('payments').map(PaymentRef.fromJson).toList(),
      planAmount: plan?.intN('amount'),
      planKind: plan?.strN('kind'),
      dueDay: plan?.intN('due_day'),
      contract: j.objN('contract') == null ? null : ContractRef.fromJson(j.obj('contract')),
      nextDue: next == null ? null : Charge.fromJson(next),
      notes: j.list('notes').map(DebtNote.fromJson).toList(),
    );
  }

  final int studentId;
  final String fullName;
  final int paidTotal;
  final int debt;
  final int advance;
  final int overdueDays;
  final List<Charge> charges;
  final List<PaymentRef> payments;
  final int? planAmount;
  final String? planKind;
  final int? dueDay;
  final ContractRef? contract;
  final Charge? nextDue;
  final List<DebtNote> notes;

  /// To'lash uchun taklif qilinadigan summa: qarz, bo'lmasa keyingi oy to'lovi.
  int get suggestedAmount => debt > 0 ? debt : (nextDue?.net ?? planAmount ?? 0);
}

class Charge {
  const Charge({required this.id, required this.label, this.dueDate, required this.net, required this.paid, required this.status});

  factory Charge.fromJson(Json j) => Charge(
        id: j.integer('id'),
        label: j.str('label'),
        dueDate: j.date('due_date'),
        net: j.integer('net', j.integer('amount')),
        paid: j.integer('paid'),
        status: j.str('status'),
      );

  final int id;

  /// "2026-09" — oy.
  final String label;
  final DateTime? dueDate;
  final int net;
  final int paid;

  /// `paid` | `partial` | `unpaid` | `overdue`
  final String status;

  DateTime? get month {
    final p = label.split('-');
    if (p.length < 2) return null;
    final y = int.tryParse(p[0]), m = int.tryParse(p[1]);
    return y == null || m == null ? null : DateTime(y, m);
  }
}

class PaymentRef {
  const PaymentRef({
    required this.id,
    required this.number,
    required this.amount,
    required this.method,
    required this.status,
    this.paidAt,
    this.receiptUrl,
  });

  factory PaymentRef.fromJson(Json j) => PaymentRef(
        id: j.integer('id'),
        number: j.str('number'),
        amount: j.integer('amount'),
        method: j.str('method'),
        status: j.str('status'),
        paidAt: j.date('paid_at'),
        receiptUrl: j.strN('receipt_url'),
      );

  final int id;
  final String number;
  final int amount;

  /// `cash` | `card` | `transfer` | `payme` | `click`
  final String method;

  /// `completed` | `corrected` | `reversal`
  final String status;
  final DateTime? paidAt;
  final String? receiptUrl;
}

class ContractRef {
  const ContractRef({required this.id, required this.number, required this.status, this.pdfUrl});

  factory ContractRef.fromJson(Json j) =>
      ContractRef(id: j.integer('id'), number: j.str('number'), status: j.str('status'), pdfUrl: j.strN('pdf_url'));

  final int id;
  final String number;

  /// `draft` | `signed` …
  final String status;
  final String? pdfUrl;
}

class DebtNote {
  const DebtNote({required this.id, required this.kind, required this.text, this.promisedDate, this.createdAt, this.by});

  factory DebtNote.fromJson(Json j) => DebtNote(
        id: j.integer('id'),
        kind: j.str('kind'),
        text: j.str('text'),
        promisedDate: j.date('promised_date'),
        createdAt: j.date('created_at'),
        by: j.strN('by'),
      );

  final int id;
  final String kind;
  final String text;
  final DateTime? promisedDate;
  final DateTime? createdAt;
  final String? by;
}
