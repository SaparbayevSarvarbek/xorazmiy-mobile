import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import '../shared/data.dart';

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.data,
    this.createdAt,
    required this.read,
  });

  factory AppNotification.fromJson(Json j) => AppNotification(
        id: j.integer('id'),
        kind: j.str('kind'),
        title: j.str('title'),
        body: j.str('body'),
        data: j.obj('data'),
        createdAt: j.date('created_at'),
        read: j.strN('read_at') != null,
      );

  final int id;
  final String kind;
  final String title;
  final String body;
  final Json data;
  final DateTime? createdAt;
  final bool read;

  IconData get icon {
    final k = kind.toLowerCase();
    if (k.contains('pay') || k.contains('debt') || k.contains('finance')) return Icons.credit_card_outlined;
    if (k.contains('attend') || k.contains('entry') || k.contains('nfc')) return Icons.login;
    if (k.contains('grade')) return Icons.menu_book_outlined;
    if (k.contains('lead')) return Icons.track_changes_outlined;
    if (k.contains('announce')) return Icons.campaign_outlined;
    if (k.contains('excuse')) return Icons.description_outlined;
    return Icons.notifications_none;
  }

  Tone get tone {
    final k = kind.toLowerCase();
    if (k.contains('debt') || k.contains('absent') || k.contains('block')) return Tone.bad;
    if (k.contains('late') || k.contains('overdue')) return Tone.warn;
    if (k.contains('pay')) return Tone.ok;
    return Tone.accent;
  }
}

final notificationsProvider = FutureProvider<List<AppNotification>>((ref) async {
  final mode = ref.watch(sessionProvider.select((s) => s.access?.mode));
  final rows = await ref
      .read(apiProvider)
      .getList('notifications/', query: {'mode': mode, 'page_size': 100, 'ordering': '-created_at'}, cache: true);
  return rows.map(AppNotification.fromJson).toList();
});

/// M-COM-01: bildirishnomalar (tab yoki push ekran).
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key, this.root = false});

  final bool root;

  Future<void> _markAll(WidgetRef ref) async {
    final ok = await runAction(() => ref.read(apiProvider).post('notifications/read/', {'all': true}));
    if (ok != null) {
      ref.invalidate(notificationsProvider);
      ref.invalidate(unreadCountProvider);
    }
  }

  Future<void> _open(BuildContext context, WidgetRef ref, AppNotification n) async {
    if (!n.read) {
      unawaited(
        ref.read(apiProvider).post('notifications/read/', {'ids': [n.id]}).then((_) {
          ref.invalidate(notificationsProvider);
          ref.invalidate(unreadCountProvider);
        }, onError: (Object _) {}),
      );
    }
    final route = _routeFor(n);
    if (route != null && context.mounted) unawaited(context.push(route));
  }

  /// Bildirishnoma ma'lumotiga qarab tegishli ekran.
  String? _routeFor(AppNotification n) {
    final d = n.data;
    if (d.intN('announcement') != null) return '/announcements/${d.integer('announcement')}';
    if (d.intN('lead') != null) return '/lead/${d.integer('lead')}';
    final k = n.kind.toLowerCase();
    if (k.contains('attend') || k.contains('entry')) return '/p/entries';
    if (k.contains('excuse')) return '/p/attendance';
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(notificationsProvider);
    final hasUnread = value.value?.any((n) => !n.read) ?? false;
    return AppPage(
      title: context.t('Bildirishnomalar', 'Уведомления'),
      root: root,
      actions: [
        if (hasUnread)
          TextButton(onPressed: () => _markAll(ref), child: Text(context.t("Hammasi o'qildi", 'Прочитать все'))),
      ],
      onRefresh: () async {
        ref
          ..invalidate(unreadCountProvider)
          ..invalidate(notificationsProvider);
        await ref.read(notificationsProvider.future);
      },
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(notificationsProvider),
        data: (list) {
          if (list.isEmpty) {
            return [
              EmptyState(
                icon: Icons.notifications_none,
                tone: Tone.neutral,
                title: context.t("Bildirishnoma yo'q", 'Уведомлений нет'),
                text: context.t('Muhim xabarlar shu yerda paydo bo\'ladi', 'Здесь появятся важные сообщения'),
              ),
            ];
          }
          final groups = <String, List<AppNotification>>{};
          for (final n in list) {
            groups.putIfAbsent(n.createdAt == null ? '' : Fmt.relativeDay(n.createdAt!), () => []).add(n);
          }
          return [
            for (final e in groups.entries)
              InsetGroup(
                header: e.key.isEmpty ? null : e.key,
                indent: context.ios ? 58 : 68,
                children: [
                  for (final n in e.value)
                    ListRow(
                      leading: RowIcon(n.icon, tone: n.tone),
                      title: n.title,
                      titleStyle: context.ty.body.copyWith(fontWeight: n.read ? FontWeight.w400 : FontWeight.w600),
                      subtitle: n.body,
                      subtitleLines: 3,
                      trailing: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(Fmt.time(n.createdAt), style: context.ty.foot.copyWith(color: context.c.label3)),
                          if (!n.read) ...[
                            const SizedBox(height: 6),
                            Container(width: 9, height: 9, decoration: BoxDecoration(color: context.c.accent, shape: BoxShape.circle)),
                          ],
                        ],
                      ),
                      chevron: false,
                      semanticLabel: n.read ? null : context.t("O'qilmagan", 'Непрочитано'),
                      onTap: () => _open(context, ref, n),
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}
