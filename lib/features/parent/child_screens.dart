import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/ui/ui.dart';
import '../shared/data.dart';
import '../shared/labels.dart';
import 'parent_common.dart';

final _studentDetailProvider = FutureProvider.family<Json, int>((ref, id) async {
  return ref.read(apiProvider).getJson('students/$id/', cache: true);
});

/// M-PAR-16: farzand profili — sinf, NFC karta, ota-onalar; M-PAR-17: yo'qolgan kartani bloklash.
class ChildProfileScreen extends ConsumerWidget {
  const ChildProfileScreen({super.key});

  Future<void> _reportLost(BuildContext context, WidgetRef ref, int studentId, String name) async {
    final ok = await confirmAction(
      context,
      title: context.t('Kartani bloklash?', 'Заблокировать карту?'),
      message: context.t(
        "Karta darhol ishlamay qoladi: $name u bilan maktabga kira olmaydi. Yangi kartani maktab beradi.",
        'Карта сразу перестанет работать: $name не сможет пройти по ней. Новую карту выдаст школа.',
      ),
      confirmLabel: context.t('Bloklash', 'Заблокировать'),
      destructive: true,
    );
    if (!ok) return;
    final r = await runAction(
      () => ref.read(apiProvider).post('nfc/cards/report-lost/', {'student': studentId}),
      success: L.tr('Karta bloklandi. Maktabga xabar berildi', 'Карта заблокирована. Школа уведомлена'),
    );
    if (r != null) ref.invalidate(_studentDetailProvider(studentId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(currentChildProvider).value;
    if (child == null) return AppPage(title: context.t('Farzand', 'Ребёнок'), children: const [Skeleton(kind: SkeletonKind.detail)]);
    final value = ref.watch(_studentDetailProvider(child.id));
    return AppPage(
      title: child.fullName,
      onRefresh: () => ref.refresh(_studentDetailProvider(child.id).future),
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(_studentDetailProvider(child.id)),
        data: (s) {
          final card = s.objN('nfc_card');
          final cardStatus = card?.str('status');
          final guardians = s.list('guardians');
          return [
            HeroCard(
              child: Row(
                children: [
                  Avatar(s.str('full_name'), size: 64, photoUrl: s.strN('photo')),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.str('full_name'), style: context.ty.t3),
                        Text(
                          s.strN('class_name') != null ? context.t('${s.str('class_name')} sinf', '${s.str('class_name')} класс') : '',
                          style: context.ty.sub.copyWith(color: context.c.label2),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            InsetGroup(
              children: [
                if (s.date('birth_date') != null) ListRow(title: context.t("Tug'ilgan sana", 'Дата рождения'), value: Fmt.date(s.date('birth_date'))),
                ListRow(
                  title: context.t('Ilovaga kirish', 'Вход в приложение'),
                  trailing: switch (s.str('login_status')) {
                    'active' => StatusText(context.t('Faol', 'Активен'), Tone.ok),
                    'temporary' => StatusText(context.t('Vaqtinchalik parol', 'Временный пароль'), Tone.warn),
                    'blocked' => StatusText(context.t('Bloklangan', 'Заблокирован'), Tone.bad),
                    _ => StatusText(context.t('Berilmagan', 'Не выдан'), Tone.neutral),
                  },
                ),
              ],
            ),
            InsetGroup(
              header: context.t('NFC karta', 'NFC-карта'),
              indent: context.ios ? 58 : 68,
              children: [
                ListRow(
                  leading: RowIcon(Icons.contactless_outlined, tone: cardStatus == 'issued' ? Tone.ok : Tone.neutral),
                  title: card == null ? context.t('Karta berilmagan', 'Карта не выдана') : context.t('Karta', 'Карта'),
                  subtitle: card?.str('uid'),
                  trailing: switch (cardStatus) {
                    'issued' => StatusText(context.t('Faol', 'Активна'), Tone.ok),
                    'blocked' => StatusText(context.t('Bloklangan', 'Заблокирована'), Tone.bad),
                    'lost' => StatusText(context.t("Yo'qolgan", 'Утеряна'), Tone.bad),
                    _ => null,
                  },
                ),
                if (cardStatus == 'issued')
                  ListRow(
                    title: context.t("Karta yo'qoldi — bloklash", 'Карта утеряна — заблокировать'),
                    titleStyle: context.ty.body.copyWith(color: context.c.bad),
                    chevron: false,
                    onTap: () => _reportLost(context, ref, child.id, child.firstName),
                  ),
              ],
              footer: cardStatus == 'issued'
                  ? context.t("Bloklangan kartani qayta yoqib bo'lmaydi — maktab yangisini beradi.", 'Заблокированную карту нельзя включить снова — школа выдаст новую.')
                  : null,
            ),
            if (guardians.isNotEmpty)
              InsetGroup(
                header: context.t('Ota-onalar', 'Родители'),
                children: [
                  for (final g in guardians)
                    ListRow(
                      title: g.str('full_name'),
                      subtitle: '${Labels.relation(g.str('relation'))} · ${Fmt.phone(g.strN('phone'))}',
                      trailing: g.flag('telegram_linked') ? StatusText('Telegram', Tone.ok) : null,
                    ),
                ],
              ),
          ];
        },
      ),
    );
  }
}

/// M-PAR-18: farzandning Telegram botga ulanish so'rovlari — tasdiqlash yoki rad etish.
class LinkRequestsScreen extends ConsumerWidget {
  const LinkRequestsScreen({super.key});

  Future<void> _decide(BuildContext context, WidgetRef ref, int studentId, int id, bool approve) async {
    if (!approve) {
      final ok = await confirmAction(
        context,
        title: context.t("So'rovni rad etish?", 'Отклонить запрос?'),
        message: context.t("Bu Telegram akkaunt botdan foydalana olmaydi.", 'Этот Telegram-аккаунт не сможет пользоваться ботом.'),
        confirmLabel: context.t('Rad etish', 'Отклонить'),
        destructive: true,
      );
      if (!ok) return;
    }
    final r = await runAction(
      () => ref.read(apiProvider).post('telegram/requests/$id/decide/', {'approve': approve}),
      success: approve ? L.tr('Tasdiqlandi', 'Подтверждено') : L.tr('Rad etildi', 'Отклонено'),
    );
    if (r != null) ref.invalidate(linkRequestsProvider(studentId));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref.watch(currentChildProvider).value;
    if (child == null) return AppPage(title: 'Telegram', children: const [Skeleton()]);
    final value = ref.watch(linkRequestsProvider(child.id));
    return AppPage(
      title: context.t("Ulanish so'rovlari", 'Запросы на подключение'),
      subtitle: childSubtitle(child),
      onRefresh: () => ref.refresh(linkRequestsProvider(child.id).future),
      children: asyncChildren(
        value,
        onRetry: () => ref.invalidate(linkRequestsProvider(child.id)),
        data: (list) => list.isEmpty
            ? [
                EmptyState(
                  icon: Icons.send_outlined,
                  tone: Tone.neutral,
                  title: context.t("So'rov yo'q", 'Запросов нет'),
                  text: context.t('Farzandingiz botga ulanmoqchi bo\'lsa, shu yerda tasdiqlaysiz.', 'Здесь вы подтвердите подключение ребёнка к боту.'),
                ),
              ]
            : [
                for (final r in list)
                  HeroCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(r.str('tg_name', r.str('student')), style: context.ty.head),
                        Text(
                          [
                            if (r.strN('tg_username') != null) '@${r.str('tg_username')}',
                            Fmt.ago(r.date('created_at')),
                          ].join(' · '),
                          style: context.ty.sub.copyWith(color: context.c.label2),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          context.t("Tasdiqlasangiz, botda faqat jadval va eslatmalarni ko'radi.", 'После подтверждения в боте будут видны только расписание и напоминания.'),
                          style: context.ty.sub,
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: AppButton(
                                context.t('Rad etish', 'Отклонить'),
                                kind: ButtonKind.secondary,
                                compact: true,
                                onPressed: () => _decide(context, ref, child.id, r.integer('id'), false),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AppButton(
                                context.t('Tasdiqlash', 'Подтвердить'),
                                compact: true,
                                onPressed: () => _decide(context, ref, child.id, r.integer('id'), true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
              ],
      ),
    );
  }
}
