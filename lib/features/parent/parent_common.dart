import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/ui/ui.dart';
import '../shared/data.dart';
import '../shared/models.dart';

/// Farzandning Telegram ulanish so'rovlari (M-PAR-18).
final linkRequestsProvider = FutureProvider.family<List<Json>, int>((ref, studentId) async {
  final data = await ref.read(apiProvider).get('telegram/requests/', query: {'student': studentId});
  return asJsonList(data);
});

/// Farzandni tanlash (M-PAR-02).
Future<void> showChildPicker(BuildContext context, WidgetRef ref) async {
  final kids = ref.read(childrenProvider).value ?? const <Child>[];
  if (kids.length < 2) return;
  final cur = ref.read(currentChildProvider).value;
  final id = await pickOption<int>(
    context,
    title: context.t('Farzandni tanlang', 'Выберите ребёнка'),
    selected: cur?.id,
    footer: context.t("Faqat o'z farzandlaringiz ko'rinadi.", 'Видны только ваши дети.'),
    options: [for (final k in kids) (value: k.id, label: k.fullName, sub: k.className)],
  );
  if (id != null) {
    ref.read(selectedChildIdProvider.notifier).select(id);
    final k = kids.firstWhere((x) => x.id == id);
    Snack.info(L.tr('${k.firstName} tanlandi', 'Выбран(а): ${k.firstName}'), icon: Icons.person_outline);
  }
}

/// Root tab sarlavhasi: farzand almashtirgich + bildirishnomalar (`.phead`).
class ChildHeader extends ConsumerWidget {
  const ChildHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final kids = ref.watch(childrenProvider).value ?? const <Child>[];
    final child = ref.watch(currentChildProvider).value;
    final unread = ref.watch(unreadCountProvider).value ?? 0;
    final now = DateTime.now();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: kids.length > 1,
              label: kids.length > 1 ? context.t('Farzandni almashtirish', 'Сменить ребёнка') : null,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: kids.length > 1 ? () => showChildPicker(context, ref) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: [
                      Avatar(child?.fullName ?? '…', size: 44, photoUrl: child?.photo),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    child?.fullName ?? context.t('Yuklanmoqda…', 'Загрузка…'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: context.ty.t3,
                                  ),
                                ),
                                if (kids.length > 1) Icon(Icons.expand_more, color: c.label2),
                              ],
                            ),
                            Text(
                              [
                                if (child?.className != null) context.t('${child!.className} sinf', '${child!.className} класс'),
                                '${Fmt.weekday(now)}, ${Fmt.longDate(now)}',
                              ].join(' · '),
                              style: context.ty.sub.copyWith(color: c.label2),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: context.t('Bildirishnomalar', 'Уведомления'),
            onPressed: () => context.push('/notifications'),
            icon: unread > 0
                ? Badge(label: Text('$unread'), child: Icon(Icons.notifications_none, color: c.accentText))
                : Icon(Icons.notifications_none, color: c.accentText),
          ),
        ],
      ),
    );
  }
}

/// Push ekranlar sarlavhasi ostidagi qator: "Dilnoza, 7-B".
String childSubtitle(Child? c) {
  if (c == null) return '';
  return c.className == null ? c.firstName : '${c.firstName}, ${c.className}';
}
