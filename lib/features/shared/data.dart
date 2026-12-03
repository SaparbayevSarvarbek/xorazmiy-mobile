import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import 'finance_models.dart';
import 'models.dart';

/// Umumiy ma'lumot provayderlari: jadval, baholar, davomat, moliya, vazifalar (ota-ona va o'quvchi).

// ---------------- Farzandlar (ota-ona) ----------------

final childrenProvider = FutureProvider<List<Child>>((ref) async {
  ref.watch(sessionProvider.select((s) => s.access?.mode));
  final rows = await ref.read(apiProvider).getList('me/children/', cache: true);
  return rows.map(Child.fromJson).toList();
});

/// Tanlangan farzand (M-PAR-02). Qurilmada eslab qolinadi.
final selectedChildIdProvider = NotifierProvider<SelectedChild, int?>(SelectedChild.new);

class SelectedChild extends Notifier<int?> {
  @override
  int? build() => ref.read(prefsProvider).selectedChild;

  void select(int id) {
    state = id;
    ref.read(prefsProvider).setSelectedChild(id);
  }
}

/// Joriy farzand: tanlangan yoki birinchisi.
final currentChildProvider = FutureProvider<Child?>((ref) async {
  final kids = await ref.watch(childrenProvider.future);
  if (kids.isEmpty) return null;
  final id = ref.watch(selectedChildIdProvider);
  return kids.firstWhere((k) => k.id == id, orElse: () => kids.first);
});

// ---------------- O'quvchining o'zi ----------------

/// O'quvchi rejimida o'z yozuvi (`GET /students/` — faqat o'zi qaytadi).
final ownStudentProvider = FutureProvider<Child?>((ref) async {
  final rows = await ref.read(apiProvider).getList('students/', cache: true);
  return rows.isEmpty ? null : Child.fromJson(rows.first);
});

/// Ota-ona — tanlangan farzand, o'quvchi — o'zi.
final subjectStudentProvider = FutureProvider<Child?>((ref) async {
  final mode = ref.watch(sessionProvider.select((s) => s.access?.mode));
  return mode == 'student' ? ref.watch(ownStudentProvider.future) : ref.watch(currentChildProvider.future);
});

// ---------------- Jadval ----------------

typedef ScheduleKey = ({String date, int? student});

final scheduleProvider = FutureProvider.family<DaySchedule, ScheduleKey>((ref, key) async {
  final data = await ref
      .read(apiProvider)
      .getJson('me/schedule/', query: {'date': key.date, 'student': key.student}, cache: true);
  final lessons = data.list('lessons').map(Lesson.fromJson).toList()..sort((a, b) => a.start.compareTo(b.start));
  return DaySchedule(DateTime.parse(key.date), lessons);
});

ScheduleKey scheduleKey(DateTime d, [int? student]) => (date: Fmt.iso(d), student: student);

// ---------------- Baholar ----------------

final progressProvider = FutureProvider.family<List<SubjectProgress>, int>((ref, studentId) async {
  final data = await ref.read(apiProvider).getJson('grades/students/$studentId/', cache: true);
  return data.list('subjects').map(SubjectProgress.fromJson).toList();
});

// ---------------- Davomat ----------------

typedef AttendanceKey = ({int student, String from, String to});

final studentAttendanceProvider = FutureProvider.family<StudentAttendance, AttendanceKey>((ref, k) async {
  final data = await ref
      .read(apiProvider)
      .getJson('attendance/students/${k.student}/', query: {'from': k.from, 'to': k.to}, cache: true);
  return StudentAttendance.fromJson(data);
});

AttendanceKey monthKey(int student, DateTime month) {
  final first = DateTime(month.year, month.month);
  final last = DateTime(month.year, month.month + 1, 0);
  final today = Fmt.dateOnly(DateTime.now());
  return (student: student, from: Fmt.iso(first), to: Fmt.iso(last.isAfter(today) ? today : last));
}

final excusesProvider = FutureProvider.family<List<Excuse>, int>((ref, studentId) async {
  final rows = await ref.read(apiProvider).getList('attendance/excuses/', query: {'student': studentId, 'page_size': 50});
  return rows.map(Excuse.fromJson).toList();
});

// ---------------- Moliya ----------------

final financeProvider = FutureProvider.family<FinanceAccount, int>((ref, studentId) async {
  final data = await ref.read(apiProvider).getJson('me/finance/', query: {'student': studentId}, cache: true);
  return FinanceAccount.fromJson(data);
});

// ---------------- Uy vazifalari ----------------

final homeworkListProvider = FutureProvider<List<Homework>>((ref) async {
  final rows = await ref
      .read(apiProvider)
      .getList('homework/', query: {'page_size': 100, 'ordering': '-assigned_on'}, cache: true);
  return rows.map(Homework.fromJson).toList();
});

final homeworkProvider = FutureProvider.family<Homework, int>((ref, id) async {
  return Homework.fromJson(await ref.read(apiProvider).getJson('homework/$id/'));
});

// ---------------- Bildirishnomalar ----------------

final unreadCountProvider = FutureProvider<int>((ref) async {
  ref.watch(sessionProvider.select((s) => '${s.access?.mode}/${s.access?.role}'));
  final data = await ref.read(apiProvider).getJson('notifications/', query: {'unread': true, 'page_size': 1});
  return data.integer('unread', data.integer('count'));
});
