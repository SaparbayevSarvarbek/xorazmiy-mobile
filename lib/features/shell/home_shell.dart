import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n/l10n.dart';
import '../../core/settings.dart';
import '../../core/session/session.dart';
import '../../core/session/workspace.dart';
import '../../core/ui/ui.dart';
import '../common/notifications.dart';
import '../common/profile.dart';
import '../director/director_screens.dart';
import '../finance/finance_screens.dart';
import '../homeroom/homeroom_screens.dart';
import '../leads/lead_screens.dart';
import '../parent/parent_home.dart';
import '../parent/payment_screens.dart';
import '../shared/data.dart';
import '../shared/grades_view.dart';
import '../shared/schedule_view.dart';
import '../student/student_screens.dart';
import '../teacher/teacher_screens.dart';

/// Faol tab (bildirishnoma bosilganda kerakli tabga o'tish uchun ham ishlatiladi).
final homeTabProvider = NotifierProvider<HomeTab, int>(HomeTab.new);

class HomeTab extends Notifier<int> {
  @override
  int build() {
    // Ish maydoni almashsa — birinchi tab
    ref.watch(sessionProvider.select((s) => s.workspace));
    return 0;
  }

  void select(int i) => state = i;
}

class _Tab {
  const _Tab(this.icon, this.activeIcon, this.label, this.page, {this.badge = false});
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final Widget page;

  /// O'qilmagan bildirishnomalar hisoblagichi.
  final bool badge;
}

/// Rolga mos pastki menyu (APP-0.8). Tablar holati saqlanadi (IndexedStack).
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key});

  List<_Tab> _tabs(Workspace w) {
    final profile = _Tab(Icons.person_outline, Icons.person, L.tr('Profil', 'Профиль'), const ProfileTab());
    final inbox = _Tab(
      Icons.notifications_none,
      Icons.notifications,
      L.tr('Xabarlar', 'Сообщения'),
      const NotificationsScreen(root: true),
      badge: true,
    );
    final schedule = _Tab(Icons.calendar_today_outlined, Icons.calendar_today, L.tr('Jadval', 'Расписание'), const _MyScheduleTab());
    return switch (w) {
      Workspace.parent => [
          _Tab(Icons.home_outlined, Icons.home, L.tr('Bosh sahifa', 'Главная'), const ParentHomeTab()),
          _Tab(Icons.calendar_today_outlined, Icons.calendar_today, L.tr('Jadval', 'Расписание'), const _ChildScheduleTab()),
          _Tab(Icons.menu_book_outlined, Icons.menu_book, L.tr('Baholar', 'Оценки'), const GradesTab()),
          _Tab(Icons.credit_card_outlined, Icons.credit_card, L.tr("To'lov", 'Оплата'), const ParentPaymentsTab()),
          profile,
        ],
      Workspace.student => [
          _Tab(Icons.home_outlined, Icons.home, L.tr('Bugun', 'Сегодня'), const StudentTodayTab()),
          schedule,
          _Tab(Icons.menu_book_outlined, Icons.menu_book, L.tr('Baholar', 'Оценки'), const GradesTab()),
          _Tab(Icons.assignment_outlined, Icons.assignment, L.tr('Vazifalar', 'Задания'), const HomeworkTab()),
          profile,
        ],
      Workspace.teacher => [
          _Tab(Icons.home_outlined, Icons.home, L.tr('Bugun', 'Сегодня'), const TeacherTodayTab()),
          _Tab(Icons.calendar_today_outlined, Icons.calendar_today, L.tr('Jadval', 'Расписание'), const TeacherScheduleTab()),
          _Tab(Icons.menu_book_outlined, Icons.menu_book, L.tr('Jurnal', 'Журнал'), const JournalTab()),
          profile,
        ],
      Workspace.homeroomTeacher => [
          _Tab(Icons.home_outlined, Icons.home, L.tr('Bugun', 'Сегодня'), const TeacherTodayTab()),
          _Tab(Icons.calendar_today_outlined, Icons.calendar_today, L.tr('Jadval', 'Расписание'), const TeacherScheduleTab()),
          _Tab(Icons.groups_outlined, Icons.groups, L.tr('Sinfim', 'Мой класс'), const MyClassTab()),
          profile,
        ],
      Workspace.director => [
          _Tab(Icons.space_dashboard_outlined, Icons.space_dashboard, L.tr('Panel', 'Панель'), const DirectorPanelTab()),
          _Tab(Icons.track_changes_outlined, Icons.track_changes, L.tr('Leadlar', 'Лиды'), const LeadsTab()),
          _Tab(Icons.work_outline, Icons.work, L.tr('Xodimlar', 'Сотрудники'), const StaffTab()),
          inbox,
          profile,
        ],
      Workspace.operator => [
          _Tab(Icons.track_changes_outlined, Icons.track_changes, L.tr('Leadlar', 'Лиды'), const LeadsTab()),
          _Tab(Icons.event_outlined, Icons.event, L.tr('Uchrashuvlar', 'Встречи'), const MeetingsTab()),
          inbox,
          profile,
        ],
      Workspace.finance => [
          _Tab(Icons.account_balance_wallet_outlined, Icons.account_balance_wallet, L.tr('Qarzdorlar', 'Должники'), const DebtorsTab()),
          _Tab(Icons.payments_outlined, Icons.payments, L.tr("To'lov", 'Оплата'), const AcceptPaymentScreen(asTab: true)),
          _Tab(Icons.bar_chart_outlined, Icons.bar_chart, L.tr('Kassa', 'Касса'), const CashTab()),
          profile,
        ],
      Workspace.other => [inbox, profile],
    };
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final workspace = ref.watch(sessionProvider.select((s) => s.workspace));
    ref.watch(localeProvider);
    final tabs = _tabs(workspace);
    final index = ref.watch(homeTabProvider).clamp(0, tabs.length - 1);
    final unread = tabs.any((t) => t.badge) ? (ref.watch(unreadCountProvider).value ?? 0) : 0;
    return Scaffold(
      body: IndexedStack(index: index, children: [for (final t in tabs) t.page]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => ref.read(homeTabProvider.notifier).select(i),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: t.badge && unread > 0 ? Badge(label: Text('$unread'), child: Icon(t.icon)) : Icon(t.icon),
              selectedIcon: t.badge && unread > 0 ? Badge(label: Text('$unread'), child: Icon(t.activeIcon)) : Icon(t.activeIcon),
              label: t.label,
            ),
        ],
      ),
    );
  }
}

/// O'quvchi jadvali (o'zi).
class _MyScheduleTab extends StatelessWidget {
  const _MyScheduleTab();

  @override
  Widget build(BuildContext context) => const ScheduleTab();
}

/// Ota-ona: tanlangan farzand jadvali.
class _ChildScheduleTab extends ConsumerWidget {
  const _ChildScheduleTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(currentChildProvider).value;
    if (child == null) {
      return AppPage(
        title: context.t('Jadval', 'Расписание'),
        root: true,
        children: asyncChildren(
          ref.watch(currentChildProvider),
          onRetry: () => ref.invalidate(childrenProvider),
          data: (_) => [EmptyState(icon: Icons.child_care, title: context.t("Farzand topilmadi", 'Ребёнок не найден'))],
        ),
      );
    }
    return ScheduleTab(key: ValueKey(child.id), student: child.id);
  }
}
