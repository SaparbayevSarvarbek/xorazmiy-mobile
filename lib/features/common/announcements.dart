import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';

class Announcement {
  const Announcement({required this.id, required this.title, required this.body, this.publishedAt, required this.author, required this.read});

  factory Announcement.fromJson(Json j) => Announcement(
        id: j.integer('id'),
        title: j.str('title'),
        body: j.str('body'),
        publishedAt: j.date('published_at'),
        author: j.str('author_name'),
        read: j.strN('read_at') != null,
      );

  final int id;
  final String title;
  final String body;
  final DateTime? publishedAt;
  final String author;
  final bool read;
}

final announcementsProvider = FutureProvider<List<Announcement>>((ref) async {
  ref.watch(sessionProvider.select((s) => '${s.access?.mode}/${s.access?.role}'));
  final rows = await ref.read(apiProvider).getList('me/announcements/', cache: true);
  return rows.map(Announcement.fromJson).toList();
});

/// M-COM-02: e'lonlar ro'yxati.
class AnnouncementsScreen extends ConsumerWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(announcementsProvider);
    return AppPage(
      title: context.t("E'lonlar", 'Объявления'),
      onRefresh: () => ref.refresh(announcementsProvider.future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(announcementsProvider),
        data: (list) => list.isEmpty
            ? [EmptyState(icon: Icons.campaign_outlined, tone: Tone.neutral, title: context.t("E'lon yo'q", 'Объявлений нет'))]
            : [
                InsetGroup(
                  children: [
                    for (final a in list)
                      ListRow(
                        title: a.title,
                        titleStyle: context.ty.body.copyWith(fontWeight: a.read ? FontWeight.w400 : FontWeight.w600),
                        subtitle: '${Fmt.relativeDay(a.publishedAt ?? DateTime.now())} · ${a.author}',
                        onTap: () => context.push('/announcements/${a.id}'),
                      ),
                  ],
                ),
              ],
      ),
    );
  }
}

/// M-COM-03: e'lon matni. Ochilganda o'qilgan deb belgilanadi.
class AnnouncementScreen extends ConsumerStatefulWidget {
  const AnnouncementScreen({super.key, required this.id});

  final int id;

  @override
  ConsumerState<AnnouncementScreen> createState() => _AnnouncementScreenState();
}

class _AnnouncementScreenState extends ConsumerState<AnnouncementScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(
      ref.read(apiProvider).post('me/announcements/', {'id': widget.id}).then(
            (_) => ref.invalidate(announcementsProvider),
            onError: (Object _) {},
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final value = ref.watch(announcementsProvider);
    return AppPage(
      title: context.t("E'lon", 'Объявление'),
      surface: true,
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(announcementsProvider),
        data: (list) {
          final a = list.where((x) => x.id == widget.id).firstOrNull;
          if (a == null) return [EmptyState(icon: Icons.search_off, title: context.t("E'lon topilmadi", 'Объявление не найдено'))];
          return [
            Text(a.title, style: context.ty.t2),
            Text(
              '${Fmt.dateTime(a.publishedAt)} · ${a.author}',
              style: context.ty.sub.copyWith(color: context.c.label2),
            ),
            SelectableText(a.body, style: context.ty.body.copyWith(height: 1.45)),
          ];
        },
      ),
    );
  }
}
