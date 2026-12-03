import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/ui/ui.dart';
import '../common/announcements.dart';
import '../shared/data.dart';
import '../shared/finance_models.dart';
import '../shared/labels.dart';
import '../shared/lesson_row.dart';
import '../shared/models.dart';
import '../shell/home_shell.dart';
import 'parent_common.dart';

/// M-PAR-01: ota-ona bosh sahifasi — "Hozir", tezkor amallar, bugungi darslar, baholar, to'lov, e'lonlar.
class ParentHomeTab extends ConsumerWidget {
  const ParentHomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final childValue = ref.watch(currentChildProvider);
    return AppPage(
      root: true,
      header: const ChildHeader(),
      onRefresh: () async {
        ref.invalidate(childrenProvider);
        final c = ref.read(currentChildProvider).value;
        if (c != null) {
          final now = DateTime.now();
          ref
            ..invalidate(scheduleProvider(scheduleKey(now, c.id)))
            ..invalidate(studentAttendanceProvider(monthKey(c.id, now)))
            ..invalidate(financeProvider(c.id))
            ..invalidate(progressProvider(c.id))
            ..invalidate(linkRequestsProvider(c.id));
        }
        ref.invalidate(announcementsProvider);
      },
      children: asyncChildren(
        childValue,
        skeleton: SkeletonKind.home,
        onRetry: () => ref.invalidate(childrenProvider),
        data: (child) {
          if (child == null) {
            return [
              EmptyState(
                icon: Icons.child_care,
                title: context.t('Farzand topilmadi', 'Ребёнок не найден'),
                text: context.t(
                  "Telefon raqamingiz hech bir faol o'quvchiga bog'lanmagan. Maktab bilan bog'laning.",
                  'Ваш номер не привязан ни к одному ученику. Свяжитесь со школой.',
                ),
              ),
            ];
          }
          return _content(context, ref, child);
        },
      ),
    );
  }

  List<Widget> _content(BuildContext context, WidgetRef ref, Child child) {
    final now = DateTime.now();
    final tabs = ref.read(homeTabProvider.notifier);
    final attendance = ref.watch(studentAttendanceProvider(monthKey(child.id, now)));
    final schedule = ref.watch(scheduleProvider(scheduleKey(now, child.id)));
    final finance = ref.watch(financeProvider(child.id));
    final progress = ref.watch(progressProvider(child.id));
    final links = ref.watch(linkRequestsProvider(child.id)).value ?? const [];
    final news = ref.watch(announcementsProvider).value ?? const <Announcement>[];
    return [
      _NowBlock(child: child, attendance: attendance.value),
      QuickActions(
        items: [
          QuickAction(Icons.event_available_outlined, context.t('Davomat', 'Посещаемость'), () => context.push('/p/attendance')),
          QuickAction(Icons.menu_book_outlined, context.t('Baholar', 'Оценки'), () => tabs.select(2)),
          QuickAction(Icons.credit_card_outlined, context.t("To'lov", 'Оплата'), () => tabs.select(3)),
          QuickAction(Icons.description_outlined, context.t('Sababli', 'Справка'), () => context.push('/p/excuse')),
        ],
      ),
      if (links.isNotEmpty)
        HeroCard(
          color: context.c.infoSoft,
          onTap: () => context.push('/p/links'),
          child: Row(
            children: [
              Icon(Icons.send_outlined, color: context.c.info),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('${child.firstName} botga ulanmoqchi', '${child.firstName} хочет подключить бота'), style: context.ty.head),
                    Text(
                      context.t("Tasdiqlasangiz, botda jadval va eslatmalarni ko'radi", 'После подтверждения увидит в боте расписание и напоминания'),
                      style: context.ty.sub.copyWith(color: context.c.label2),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: context.c.label3),
            ],
          ),
        ),
      ...asyncChildren(
        schedule,
        onRetry: () => ref.invalidate(scheduleProvider(scheduleKey(now, child.id))),
        data: (d) => [
          InsetGroup(
            header: context.t('Bugungi darslar', 'Уроки сегодня'),
            actionLabel: context.t('Jadval', 'Расписание'),
            onAction: () => tabs.select(1),
            indent: 76,
            children: d.lessons.isEmpty
                ? [ListRow(title: context.t("Bugun dars yo'q", 'Сегодня уроков нет'), subtitle: Fmt.weekday(now))]
                : [
                    for (final l in d.lessons.take(6))
                      LessonRow(
                        lesson: l,
                        day: now,
                        status: _lessonStatus(attendance.value, l),
                      ),
                  ],
          ),
        ],
      ),
      ...asyncChildren(
        progress,
        data: (subjects) {
          final withAvg = subjects.where((s) => s.periods.any((p) => p.average != null)).toList();
          if (withAvg.isEmpty) return const <Widget>[];
          double? last(SubjectProgress s) => s.periods.lastWhere((p) => p.average != null).average;
          return [
            InsetGroup(
              header: context.t('Baholar', 'Оценки'),
              actionLabel: context.t('Hammasi', 'Все'),
              onAction: () => tabs.select(2),
              indent: 60,
              children: [
                for (final s in withAvg.take(3))
                  ListRow(
                    leading: GradeChip(last(s)),
                    title: s.subject,
                    subtitle: context.t("${s.count} ta baho · o'rtacha", '${s.count} оценок · средний'),
                    onTap: () => context.push('/subject/${child.id}/${s.groupId}'),
                  ),
              ],
            ),
          ];
        },
      ),
      ...asyncChildren(
        finance,
        data: (f) => [_PaymentBlock(account: f, onMore: () => tabs.select(3))],
      ),
      InsetGroup(
        indent: context.ios ? 58 : 68,
        children: [
          ListRow(
            leading: const RowIcon(Icons.badge_outlined, tone: Tone.info),
            title: context.t('Farzand profili va NFC karta', 'Профиль ребёнка и NFC-карта'),
            onTap: () => context.push('/p/child'),
          ),
          ListRow(
            leading: const RowIcon(Icons.description_outlined, tone: Tone.neutral),
            title: context.t('Shartnoma', 'Договор'),
            onTap: () => context.push('/p/contract'),
          ),
        ],
      ),
      if (news.isNotEmpty)
        InsetGroup(
          header: context.t("E'lonlar", 'Объявления'),
          actionLabel: context.t('Barchasi', 'Все'),
          onAction: () => context.push('/announcements'),
          children: [
            for (final a in news.take(2))
              ListRow(
                title: a.title,
                titleStyle: context.ty.body.copyWith(fontWeight: a.read ? FontWeight.w400 : FontWeight.w600),
                subtitle: '${Fmt.relativeDay(a.publishedAt ?? now)} · ${a.author}',
                onTap: () => context.push('/announcements/${a.id}'),
              ),
          ],
        ),
    ];
  }

  Widget? _lessonStatus(StudentAttendance? att, Lesson l) {
    if (att == null) return null;
    final m = att.lessons.where((x) => Fmt.isSameDay(x.date, DateTime.now()) && x.time == l.start).firstOrNull;
    if (m == null) return null;
    final (text, tone) = Labels.attendance(m.status);
    return StatusText(text, tone);
  }
}

/// "Hozir" bloki: maktabdami, qachon kirdi/chiqdi; bosilsa — kirish/chiqish tarixi.
class _NowBlock extends StatelessWidget {
  const _NowBlock({required this.child, required this.attendance});

  final Child child;
  final StudentAttendance? attendance;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final now = DateTime.now();
    final today = (attendance?.events ?? const <AccessEvent>[]).where((e) => Fmt.isSameDay(e.at, now)).toList()
      ..sort((a, b) => a.at.compareTo(b.at));
    final lastEvent = today.isEmpty ? null : today.last;
    final firstIn = today.where((e) => e.inbound).firstOrNull;
    final String title;
    final String sub;
    final Tone tone;
    if (lastEvent == null) {
      title = context.t('Hali kelmagan', 'Ещё не пришёл');
      sub = now.weekday == DateTime.sunday
          ? context.t('Bugun dam olish kuni', 'Сегодня выходной')
          : context.t('Bugun kirish qayd etilmagan. Kirganda xabar olasiz.', 'Сегодня вход не отмечен. Вы получите уведомление.');
      tone = Tone.neutral;
    } else if (lastEvent.inbound) {
      title = context.t('Maktabda', 'В школе');
      final late = firstIn?.late == true;
      sub = context.t(
        '${Fmt.time(firstIn?.at)} da kirdi · ${late ? 'kechikdi' : "o'z vaqtida"}',
        'Вошёл в ${Fmt.time(firstIn?.at)} · ${late ? 'опоздал' : 'вовремя'}',
      );
      tone = late ? Tone.warn : Tone.ok;
    } else {
      title = context.t('Maktabdan chiqdi', 'Ушёл из школы');
      sub = context.t('${Fmt.time(lastEvent.at)} da chiqdi', 'Вышел в ${Fmt.time(lastEvent.at)}');
      tone = Tone.info;
    }
    return HeroCard(
      onTap: () => context.push('/p/entries'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                context.t('Hozir · ${Fmt.time(now)}', 'Сейчас · ${Fmt.time(now)}'),
                style: context.ty.foot.copyWith(color: c.label2, fontWeight: FontWeight.w600),
              ),
              const Spacer(),
              Text(context.t('Tarix', 'История'), style: context.ty.foot.copyWith(color: c.accentText, fontWeight: FontWeight.w600)),
              Icon(Icons.chevron_right, size: 18, color: c.accentText),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: tone.fg(context), shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Text(title, style: context.ty.t2.copyWith(fontWeight: FontWeight.w700)),
            ],
          ),
          const SizedBox(height: 4),
          Text(sub, style: context.ty.sub.copyWith(color: c.label2)),
          const SizedBox(height: 14),
          _DayLine(events: today, now: now),
        ],
      ),
    );
  }
}

/// Kun chizig'i 07:00–15:00: maktabda bo'lgan vaqt va hozirgi lahza.
class _DayLine extends StatelessWidget {
  const _DayLine({required this.events, required this.now});

  final List<AccessEvent> events;
  final DateTime now;

  static double _pct(DateTime t) => (((t.hour - 7) * 60 + t.minute) / 480).clamp(0.0, 1.0).toDouble();

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final firstIn = events.where((e) => e.inbound).firstOrNull;
    final lastOut = events.isNotEmpty && !events.last.inbound ? events.last : null;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth;
            final start = firstIn == null ? null : _pct(firstIn.at) * w;
            final end = (lastOut != null ? _pct(lastOut.at) : _pct(now)) * w;
            return SizedBox(
              height: 14,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 5,
                    child: Container(height: 4, decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(2))),
                  ),
                  if (start != null && end > start)
                    Positioned(
                      left: start,
                      width: end - start,
                      top: 5,
                      child: Container(height: 4, decoration: BoxDecoration(color: c.ok, borderRadius: BorderRadius.circular(2))),
                    ),
                  Positioned(
                    left: (_pct(now) * w - 1).clamp(0.0, w - 2).toDouble(),
                    top: 0,
                    child: Container(width: 2, height: 14, color: c.accent),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final t in ['07:00', '09:00', '11:00', '13:00', '15:00'])
              Text(t, style: context.ty.cap.copyWith(color: c.label3)),
          ],
        ),
      ],
    );
  }
}

/// To'lov bloki: qarz bo'lsa — summa va "To'lash", bo'lmasa — "To'langan".
class _PaymentBlock extends StatelessWidget {
  const _PaymentBlock({required this.account, required this.onMore});

  final FinanceAccount account;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final debt = account.debt > 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupHeader(context.t("To'lov", 'Оплата'), actionLabel: context.t('Batafsil', 'Подробнее'), onAction: onMore),
        HeroCard(
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Fmt.money(debt ? account.debt : 0),
                      style: context.ty.t2.copyWith(fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                    const SizedBox(height: 4),
                    debt
                        ? StatusText(
                            account.overdueDays > 0
                                ? context.t('Qarz · ${account.overdueDays} kun kechikdi', 'Долг · просрочка ${account.overdueDays} дн.')
                                : context.t("To'lov kutilmoqda", 'Ожидается оплата'),
                            account.overdueDays > 0 ? Tone.bad : Tone.warn,
                          )
                        : StatusText(
                            account.nextDue?.dueDate != null
                                ? context.t("To'langan · keyingisi ${Fmt.dayMonth(account.nextDue!.dueDate!)}",
                                    'Оплачено · следующий ${Fmt.dayMonth(account.nextDue!.dueDate!)}')
                                : context.t("To'langan", 'Оплачено'),
                            Tone.ok,
                          ),
                  ],
                ),
              ),
              if (debt)
                AppButton(
                  context.t("To'lash", 'Оплатить'),
                  expand: false,
                  compact: true,
                  onPressed: () => context.push('/p/pay'),
                )
              else
                Icon(Icons.check_circle, color: c.ok, size: 28),
            ],
          ),
        ),
      ],
    );
  }
}
