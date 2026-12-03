import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/l10n/l10n.dart';
import '../../core/providers.dart';
import '../../core/session/models.dart';
import '../../core/session/session.dart';
import '../../core/session/workspace.dart';
import '../../core/settings.dart';
import '../../core/ui/ui.dart';
import '../auth/auth_screens.dart';
import '../shared/files.dart';

/// M-COM-04: profil va sozlamalar — til, mavzu, Telegram, parol, rejim, chiqish.
class ProfileTab extends ConsumerWidget {
  const ProfileTab({super.key});

  static String _roleName(Access? a) {
    if (a == null) return '';
    if (a.mode != 'staff') return modeLabel(a.mode ?? '', ru: L.ru);
    for (final r in a.roles) {
      if (r.code == a.role) return r.name;
    }
    return modeLabel('staff', ru: L.ru);
  }

  Future<void> _logout(BuildContext context, WidgetRef ref, {bool everywhere = false}) async {
    final ok = await confirmAction(
      context,
      title: everywhere ? context.t('Barcha qurilmalardan chiqish?', 'Выйти на всех устройствах?') : context.t('Chiqish?', 'Выйти?'),
      message: everywhere
          ? context.t('Telefon, planshet va brauzerdagi barcha seanslar yopiladi.', 'Будут закрыты все сеансы на телефонах, планшетах и в браузере.')
          : context.t('Qayta kirish uchun telefon raqamingizga kod keladi.', 'Для повторного входа на номер придёт код.'),
      confirmLabel: context.t('Chiqish', 'Выйти'),
      destructive: true,
    );
    if (ok) await ref.read(sessionProvider.notifier).logout(everywhere: everywhere);
  }

  /// App Store talabi: ilovadan hisobni o'chirishni so'rash (ma'muriyat ko'rib chiqadi).
  Future<void> _requestDeletion(BuildContext context, WidgetRef ref) async {
    final reason = await promptText(
      context,
      title: context.t("Hisobni o'chirishni so'rash", 'Запрос на удаление аккаунта'),
      message: context.t(
        "So'rov maktab ma'muriyatiga yuboriladi. Hisob bloklanadi va shaxsiy ma'lumotlar maxfiylik siyosatidagi muddatda o'chiriladi. "
            "To'lov va davomat tarixi qonun talabiga ko'ra saqlanadi.",
        'Запрос получит администрация школы. Аккаунт будет заблокирован, персональные данные удалены в срок по политике '
            'конфиденциальности. История оплат и посещаемости хранится по закону.',
      ),
      label: context.t('Sabab (ixtiyoriy)', 'Причина (необязательно)'),
      confirmLabel: context.t("So'rov yuborish", 'Отправить запрос'),
      minLength: 0,
      destructive: true,
    );
    if (reason == null) return;
    await runAction(
      () => ref.read(apiProvider).post('me/delete-request/', {'reason': reason}),
      success: L.tr("So'rov yuborildi. Maktab siz bilan bog'lanadi", 'Запрос отправлен. Школа свяжется с вами'),
    );
  }

  Future<void> _pickLanguage(BuildContext context, WidgetRef ref) async {
    final cur = ref.read(localeProvider).languageCode;
    final v = await pickOption<String>(
      context,
      title: context.t('Til', 'Язык'),
      selected: cur,
      options: const [(value: 'uz', label: "O'zbekcha", sub: null), (value: 'ru', label: 'Русский', sub: null)],
    );
    if (v != null && v != cur) await ref.read(localeProvider.notifier).set(v);
  }

  Future<void> _pickTheme(BuildContext context, WidgetRef ref) async {
    final cur = ref.read(themeModeProvider);
    final v = await pickOption<ThemeMode>(
      context,
      title: context.t('Mavzu', 'Тема'),
      selected: cur,
      options: [
        (value: ThemeMode.system, label: context.t('Tizim bo\'yicha', 'Как в системе'), sub: null),
        (value: ThemeMode.light, label: context.t("Yorug'", 'Светлая'), sub: null),
        (value: ThemeMode.dark, label: context.t("Qorong'i", 'Тёмная'), sub: null),
      ],
    );
    if (v != null) ref.read(themeModeProvider.notifier).set(v);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final me = s.me;
    final a = s.access;
    final w = s.workspace;
    final lang = ref.watch(localeProvider).languageCode;
    final theme = ref.watch(themeModeProvider);
    final roleName = _roleName(a);
    final isTeacher = w == Workspace.teacher || w == Workspace.homeroomTeacher;
    final hasPassword = a?.mode == 'staff' || a?.mode == 'student';
    return AppPage(
      title: context.t('Profil', 'Профиль'),
      root: true,
      children: [
        HeroCard(
          child: Row(
            children: [
              Avatar(me?.fullName ?? '?', size: 60),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(me?.fullName ?? '', style: context.ty.t3),
                    const SizedBox(height: 2),
                    Text(roleName, style: context.ty.sub.copyWith(color: context.c.label2)),
                    Text(
                      me?.phone != null ? Fmt.phone(me!.phone) : (me?.login ?? ''),
                      style: context.ty.sub.copyWith(color: context.c.label3),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (a != null && a.hasChoice)
          InsetGroup(
            indent: context.ios ? 58 : 68,
            children: [
              ListRow(
                leading: const RowIcon(Icons.switch_account_outlined),
                title: context.t('Rejimni almashtirish', 'Сменить режим'),
                value: roleName,
                onTap: () => showSwitchContext(context, ref),
              ),
            ],
          ),
        if (isTeacher)
          InsetGroup(
            header: context.t('Ish', 'Работа'),
            indent: context.ios ? 58 : 68,
            children: [
              ListRow(
                leading: const RowIcon(Icons.schedule_outlined, tone: Tone.info),
                title: context.t('Ish soatlari', 'Рабочие часы'),
                onTap: () => context.push('/t/hours'),
              ),
              ListRow(
                leading: const RowIcon(Icons.payments_outlined, tone: Tone.ok),
                title: context.t('Oylik', 'Зарплата'),
                onTap: () => context.push('/t/salary'),
              ),
            ],
          ),
        InsetGroup(
          header: context.t('Sozlamalar', 'Настройки'),
          indent: context.ios ? 58 : 68,
          children: [
            ListRow(
              leading: const RowIcon(Icons.translate, tone: Tone.info),
              title: context.t('Til', 'Язык'),
              value: lang == 'ru' ? 'Русский' : "O'zbekcha",
              onTap: () => _pickLanguage(context, ref),
            ),
            ListRow(
              leading: const RowIcon(Icons.dark_mode_outlined, tone: Tone.neutral),
              title: context.t('Mavzu', 'Тема'),
              value: switch (theme) {
                ThemeMode.light => context.t("Yorug'", 'Светлая'),
                ThemeMode.dark => context.t("Qorong'i", 'Тёмная'),
                ThemeMode.system => context.t('Tizim', 'Системная'),
              },
              onTap: () => _pickTheme(context, ref),
            ),
            ListRow(
              leading: const RowIcon(Icons.campaign_outlined, tone: Tone.warn),
              title: context.t("E'lonlar", 'Объявления'),
              onTap: () => context.push('/announcements'),
            ),
          ],
        ),
        InsetGroup(
          header: context.t('Hisob', 'Учётная запись'),
          indent: context.ios ? 58 : 68,
          children: [
            if (a?.mode != 'student')
              ListRow(
                leading: const RowIcon(Icons.send_outlined, tone: Tone.info),
                title: 'Telegram',
                trailing: me?.telegramLinked == true
                    ? StatusText(context.t('Ulangan', 'Подключён'), Tone.ok)
                    : StatusText(context.t('Ulanmagan', 'Не подключён'), Tone.neutral),
                onTap: me?.telegramLinked == true || AppConfig.telegramBot.isEmpty
                    ? null
                    : () => openExternal('https://t.me/${AppConfig.telegramBot.replaceFirst('@', '')}'),
              ),
            if (hasPassword)
              ListRow(
                leading: const RowIcon(Icons.key_outlined, tone: Tone.neutral),
                title: context.t("Parolni o'zgartirish", 'Сменить пароль'),
                onTap: () => context.push('/profile/password'),
              ),
          ],
        ),
        InsetGroup(
          children: [
            ListRow(
              title: context.t('Chiqish', 'Выйти'),
              titleStyle: context.ty.body.copyWith(color: context.c.bad),
              chevron: false,
              onTap: () => _logout(context, ref),
            ),
            ListRow(
              title: context.t('Barcha qurilmalardan chiqish', 'Выйти на всех устройствах'),
              titleStyle: context.ty.body.copyWith(color: context.c.bad),
              chevron: false,
              onTap: () => _logout(context, ref, everywhere: true),
            ),
            ListRow(
              title: context.t("Hisobni o'chirishni so'rash", 'Удалить аккаунт'),
              titleStyle: context.ty.body.copyWith(color: context.c.bad),
              chevron: false,
              onTap: () => _requestDeletion(context, ref),
            ),
          ],
          footer: context.t('Versiya ${AppConfig.appVersion}', 'Версия ${AppConfig.appVersion}'),
        ),
      ],
    );
  }
}

/// Parolni o'zgartirish (xodim, o'quvchi).
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _new = TextEditingController();
  final _rep = TextEditingController();
  bool _busy = false;
  String? _invalid;

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    _rep.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    String? err;
    String? field;
    if (_old.text.isEmpty) {
      err = context.t('Joriy parolni kiriting', 'Введите текущий пароль');
      field = 'old';
    } else if (_new.text.length < minPasswordLength) {
      err = context.t("Yangi parol kamida $minPasswordLength belgi bo'lsin", 'Новый пароль — не менее $minPasswordLength символов');
      field = 'new';
    } else if (_new.text != _rep.text) {
      err = context.t('Parollar mos kelmadi', 'Пароли не совпадают');
      field = 'rep';
    }
    if (err != null) {
      setState(() => _invalid = field);
      Snack.error(err);
      return;
    }
    setState(() => _busy = true);
    try {
      await ref.read(apiProvider).post('auth/password/change/', {'old_password': _old.text, 'new_password': _new.text});
      if (!mounted) return;
      Snack.ok(context.t("Parol o'zgartirildi", 'Пароль изменён'));
      context.pop();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _invalid = e.fields.containsKey('old_password') ? 'old' : 'new');
      Snack.error(e.firstMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: context.t("Parolni o'zgartirish", 'Смена пароля'),
      surface: true,
      footer: FooterBar(children: [AppButton(context.t('Parolni saqlash', 'Сохранить пароль'), busy: _busy, onPressed: _save)]),
      children: [
        AutofillGroup(
          child: Column(
            children: [
              AppTextField(
                controller: _old,
                label: context.t('Joriy parol', 'Текущий пароль'),
                obscure: true,
                invalid: _invalid == 'old',
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _new,
                label: context.t('Yangi parol', 'Новый пароль'),
                obscure: true,
                invalid: _invalid == 'new',
                helper: context.t('Kamida $minPasswordLength belgi', 'Не менее $minPasswordLength символов'),
                autofillHints: const [AutofillHints.newPassword],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _rep,
                label: context.t('Yangi parolni takrorlang', 'Повторите новый пароль'),
                obscure: true,
                invalid: _invalid == 'rep',
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: (_) => _save(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
