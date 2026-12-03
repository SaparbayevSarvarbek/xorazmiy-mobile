import 'package:flutter_test/flutter_test.dart';
import 'package:xorazmiy_app/core/session/models.dart';
import 'package:xorazmiy_app/core/session/workspace.dart';
import 'package:xorazmiy_app/features/shared/finance_models.dart';
import 'package:xorazmiy_app/features/shared/models.dart';

void main() {
  test("Access: o'qituvchi + sinf rahbari — yagona ish maydoni (DEC-16)", () {
    final a = Access.fromJson({
      'modes': ['staff', 'parent'],
      'roles': [
        {'code': 'TCH', 'name': "O'qituvchi", 'branches': [1]},
      ],
      'active': {
        'mode': 'staff',
        'role': 'TCH',
        'branches': [1],
        'permissions': {
          'grades': {'level': 'edit', 'scope': 'own'},
        },
      },
      'reason': null,
      'homeroom': [
        {'id': 3, 'name': '7-B'},
      ],
    });
    expect(workspaceOf(a), Workspace.homeroomTeacher);
    expect(a.can('grades', edit: true), isTrue);
    expect(a.can('payments'), isFalse);
    expect(a.hasChoice, isTrue);
  });

  test('Access: ota-ona va direktor ish maydonlari', () {
    expect(workspaceOf(Access.fromJson({'modes': ['parent'], 'active': {'mode': 'parent', 'role': 'PAR'}})), Workspace.parent);
    expect(
      workspaceOf(Access.fromJson({'modes': ['staff'], 'active': {'mode': 'staff', 'role': 'BD'}})),
      Workspace.director,
    );
  });

  test('Moliya hisobi: qarz bo\'lsa taklif summasi — qarz', () {
    final f = FinanceAccount.fromJson({
      'student_id': 1,
      'full_name': 'Karimova Dilnoza',
      'paid_total': 1400000,
      'debt': 700000,
      'advance': 0,
      'overdue_days': 12,
      'charges': [
        {'id': 1, 'label': '2026-11', 'due_date': '2026-11-10', 'amount': 700000, 'discount': 0, 'net': 700000, 'paid': 0, 'status': 'overdue'},
      ],
      'plan': {'amount': 700000, 'kind': 'monthly', 'due_day': 10},
      'contract': {'id': 1, 'number': '2026-0001', 'status': 'signed', 'pdf_url': '/api/v1/finance/contracts/1/pdf/'},
      'payments': [],
    });
    expect(f.suggestedAmount, 700000);
    expect(f.charges.single.month, DateTime(2026, 11));
    expect(f.contract!.number, '2026-0001');
  });

  test('Davomat: kun holati sababli > kelmadi > kechikdi > keldi', () {
    final att = StudentAttendance.fromJson({
      'events': [
        {'at': '2026-12-02T07:45:00+05:00', 'direction': 'in', 'late': true, 'branch': 'Chilonzor'},
      ],
      'lessons': [
        {'date': '2026-12-01', 'time': '08:00', 'subject': 'Matematika', 'status': 'absent'},
      ],
      'excuses': [
        {'id': 1, 'student': 1, 'date_from': '2026-11-30', 'date_to': '2026-11-30', 'reason': 'Kasal', 'status': 'approved'},
      ],
    });
    expect(att.dayStatus(DateTime(2026, 11, 30)), 'excused');
    expect(att.dayStatus(DateTime(2026, 12, 1)), 'absent');
    expect(att.dayStatus(DateTime(2026, 12, 2)), 'late');
    expect(att.dayStatus(DateTime(2026, 12, 3)), isNull);
  });

  test('Dars: hozirgi darsni aniqlash', () {
    final l = Lesson.fromJson({
      'lesson_id': 1,
      'number': 1,
      'start': '08:00',
      'end': '08:45',
      'group_id': 1,
      'group': '7-B matematika',
      'subject': 'Matematika',
      'teacher_id': 5,
      'original_teacher_id': 5,
      'teacher': 'Rasulova Nodira',
      'status': 'normal',
    });
    final day = DateTime(2026, 12, 3);
    expect(l.isNow(day, DateTime(2026, 12, 3, 8, 30)), isTrue);
    expect(l.isNow(day, DateTime(2026, 12, 3, 9)), isFalse);
    expect(l.substituted, isFalse);
  });
}
