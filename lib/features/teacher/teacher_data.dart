import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';

/// O'qituvchining guruhlari (`groups/?teacher=<staff_id>`).
final myGroupsProvider = FutureProvider<List<Json>>((ref) async {
  final staffId = ref.watch(sessionProvider.select((s) => s.me?.staffId));
  if (staffId == null) return const [];
  return ref.read(apiProvider).getList('groups/', query: {'teacher': staffId}, cache: true);
});

typedef LessonKey = ({int lesson, String date});

/// Dars davomati: o'quvchilar, NFC holati, qo'yilgan belgilar.
final lessonAttendanceProvider = FutureProvider.family<Json, LessonKey>((ref, k) async {
  return ref.read(apiProvider).getJson('attendance/lessons/${k.lesson}/', query: {'date': k.date});
});

typedef JournalKey = ({int group, int? period});

/// Guruh jurnali: o'quvchilar, sanalar, kataklar, o'rtachalar.
final journalProvider = FutureProvider.family<Json, JournalKey>((ref, k) async {
  return ref.read(apiProvider).getJson('grades/journal/', query: {'group': k.group, 'period': k.period}, cache: true);
});

final worktimeProvider = FutureProvider.family<Json, String>((ref, month) async {
  return ref.read(apiProvider).getJson('me/worktime/', query: {'month': month}, cache: true);
});

final payrollProvider = FutureProvider<List<Json>>((ref) async {
  return ref.read(apiProvider).getList('me/payroll/', cache: true);
});

final groupHomeworkProvider = FutureProvider.family<List<Json>, int>((ref, group) async {
  return ref.read(apiProvider).getList('homework/', query: {'group': group, 'page_size': 20, 'ordering': '-assigned_on'});
});
