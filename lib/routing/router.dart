import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/providers.dart';
import '../core/session/session.dart';
import '../features/auth/auth_screens.dart';
import '../features/auth/code_screen.dart';
import '../features/auth/phone_screen.dart';
import '../features/auth/system_screens.dart';
import '../features/common/announcements.dart';
import '../features/common/notifications.dart';
import '../features/common/profile.dart';
import '../features/director/director_screens.dart';
import '../features/finance/finance_screens.dart';
import '../features/homeroom/homeroom_screens.dart';
import '../features/leads/lead_screens.dart';
import '../features/parent/attendance_screens.dart';
import '../features/parent/child_screens.dart';
import '../features/parent/payment_screens.dart';
import '../features/shared/grades_view.dart';
import '../features/shared/receipt.dart';
import '../features/shell/home_shell.dart';
import '../features/student/student_screens.dart';
import '../features/teacher/lesson_screens.dart';
import '../features/teacher/teacher_screens.dart';

/// Ilova marshrutlari. Shell (`/home`) rolga mos pastki menyuni ko'rsatadi; qolgan ekranlar ustiga ochiladi.
final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, __) => refresh.value++);
  ref.onDispose(refresh.dispose);

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) => _redirect(ref, state.matchedLocation),
    errorBuilder: (context, state) => const NotFoundScreen(),
    routes: [
      // ---- Kirish va tizim ----
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/lang', builder: (_, __) => const LanguageScreen()),
      GoRoute(path: '/login', builder: (_, __) => const PhoneScreen()),
      GoRoute(path: '/login/reset', builder: (_, __) => const PhoneScreen(reset: true)),
      GoRoute(path: '/login/telegram', builder: (_, __) => const TelegramLinkScreen()),
      GoRoute(path: '/login/code', builder: (_, __) => const CodeScreen()),
      GoRoute(path: '/login/password', builder: (_, __) => const StaffPasswordScreen()),
      GoRoute(path: '/login/student', builder: (_, __) => const StudentLoginScreen()),
      GoRoute(path: '/login/new-password', builder: (_, __) => const NewPasswordScreen()),
      GoRoute(path: '/blocked', builder: (_, __) => const BlockedScreen()),
      GoRoute(path: '/select', builder: (_, __) => const SelectContextScreen()),
      GoRoute(path: '/maintenance', builder: (_, __) => const MaintenanceScreen()),
      GoRoute(path: '/update', builder: (_, __) => const UpdateScreen()),
      GoRoute(path: '/offline', builder: (_, __) => const OfflineStartScreen()),

      // ---- Ish maydoni ----
      GoRoute(path: '/home', builder: (_, __) => const HomeShell()),

      // ---- Umumiy ----
      GoRoute(path: '/notifications', builder: (_, __) => const NotificationsScreen()),
      GoRoute(path: '/announcements', builder: (_, __) => const AnnouncementsScreen()),
      GoRoute(path: '/announcements/:id', builder: (_, s) => AnnouncementScreen(id: _id(s))),
      GoRoute(path: '/profile/password', builder: (_, __) => const ChangePasswordScreen()),

      // ---- Ota-ona ----
      GoRoute(path: '/p/entries', builder: (_, __) => const EntriesScreen()),
      GoRoute(path: '/p/attendance', builder: (_, __) => const AttendanceScreen()),
      GoRoute(path: '/p/excuse', builder: (_, __) => const ExcuseScreen()),
      GoRoute(path: '/p/pay', builder: (_, __) => const PayScreen()),
      GoRoute(path: '/p/pay/:invoice', builder: (_, s) => PayResultScreen(invoiceId: int.parse(s.pathParameters['invoice']!))),
      GoRoute(path: '/p/contract', builder: (_, __) => const ContractScreen()),
      GoRoute(path: '/p/child', builder: (_, __) => const ChildProfileScreen()),
      GoRoute(path: '/p/links', builder: (_, __) => const LinkRequestsScreen()),

      // ---- Baho (ota-ona va o'quvchi) va chek ----
      GoRoute(
        path: '/subject/:student/:group',
        builder: (_, s) => SubjectScreen(
          studentId: int.parse(s.pathParameters['student']!),
          groupId: int.parse(s.pathParameters['group']!),
        ),
      ),
      GoRoute(
        path: '/receipt/:student/:payment',
        builder: (_, s) => ReceiptScreen(
          studentId: int.parse(s.pathParameters['student']!),
          paymentId: int.parse(s.pathParameters['payment']!),
        ),
      ),

      // ---- O'quvchi ----
      GoRoute(path: '/s/homework/:id', builder: (_, s) => HomeworkScreen(id: _id(s))),

      // ---- O'qituvchi ----
      GoRoute(
        path: '/t/lesson/:lesson',
        builder: (_, s) => LessonScreen(lessonId: int.parse(s.pathParameters['lesson']!), date: _date(s)),
      ),
      GoRoute(
        path: '/t/lesson/:lesson/attendance',
        builder: (_, s) => LessonAttendanceScreen(lessonId: int.parse(s.pathParameters['lesson']!), date: _date(s)),
      ),
      GoRoute(
        path: '/t/grades/:group',
        builder: (_, s) => LessonGradesScreen(groupId: int.parse(s.pathParameters['group']!), date: _date(s)),
      ),
      GoRoute(path: '/t/journal/:group', builder: (_, s) => JournalScreen(groupId: int.parse(s.pathParameters['group']!))),
      GoRoute(
        path: '/t/homework/new',
        builder: (_, s) => HomeworkFormScreen(groupId: int.tryParse(s.uri.queryParameters['group'] ?? '')),
      ),
      GoRoute(path: '/t/hours', builder: (_, __) => const WorkHoursScreen()),
      GoRoute(path: '/t/salary', builder: (_, __) => const SalaryScreen()),

      // ---- Sinf rahbari ----
      GoRoute(path: '/c/attendance', builder: (_, __) => const ClassAttendanceScreen()),
      GoRoute(path: '/c/student/:id', builder: (_, s) => ClassStudentScreen(studentId: _id(s))),
      GoRoute(path: '/c/parents', builder: (_, __) => const ClassParentsScreen()),
      GoRoute(path: '/c/report', builder: (_, __) => const ClassReportScreen()),
      GoRoute(path: '/c/alerts', builder: (_, __) => const AbsenceAlertsScreen()),

      // ---- Leadlar (operator va direktor) ----
      GoRoute(path: '/lead/new', builder: (_, __) => const LeadFormScreen()),
      GoRoute(path: '/lead/:id', builder: (_, s) => LeadScreen(id: _id(s))),

      // ---- Direktor ----
      GoRoute(path: '/d/admissions', builder: (_, __) => const AdmissionsScreen()),
      GoRoute(path: '/d/admission/:id', builder: (_, s) => AdmissionScreen(studentId: _id(s))),
      GoRoute(path: '/d/staff/:id', builder: (_, s) => StaffDetailScreen(staffId: _id(s))),
      GoRoute(path: '/d/finance', builder: (_, __) => const DirectorFinanceScreen()),

      // ---- Moliya ----
      GoRoute(path: '/f/debtor/:id', builder: (_, s) => DebtorScreen(studentId: _id(s))),
      GoRoute(
        path: '/f/pay',
        builder: (_, s) => AcceptPaymentScreen(studentId: int.tryParse(s.uri.queryParameters['student'] ?? '')),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

int _id(GoRouterState s) => int.parse(s.pathParameters['id']!);

DateTime _date(GoRouterState s) => DateTime.tryParse(s.uri.queryParameters['date'] ?? '') ?? DateTime.now();

const _systemPaths = {'/splash', '/select', '/blocked', '/maintenance', '/update', '/offline'};

String? _redirect(Ref ref, String loc) {
  final s = ref.read(sessionProvider);
  final inAuth = loc == '/lang' || loc.startsWith('/login');
  switch (s.phase) {
    case SessionPhase.booting:
      return loc == '/splash' ? null : '/splash';
    case SessionPhase.maintenance:
      return loc == '/maintenance' ? null : '/maintenance';
    case SessionPhase.update:
      return loc == '/update' ? null : '/update';
    case SessionPhase.offline:
      return loc == '/offline' ? null : '/offline';
    case SessionPhase.denied:
      return loc == '/blocked' ? null : '/blocked';
    case SessionPhase.choose:
      return loc == '/select' ? null : '/select';
    case SessionPhase.signedOut:
      final languageChosen = ref.read(prefsProvider).language != null;
      if (!languageChosen) return loc == '/lang' ? null : '/lang';
      return inAuth ? null : '/login';
    case SessionPhase.ready:
      return inAuth || _systemPaths.contains(loc) ? '/home' : null;
  }
}
