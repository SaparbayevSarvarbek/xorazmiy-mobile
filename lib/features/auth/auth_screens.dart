import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/session/models.dart';
import '../../core/session/session.dart';
import '../../core/session/workspace.dart';
import '../../core/settings.dart';
import '../../core/ui/ui.dart';
import 'auth_layout.dart';
import 'login_flow.dart';

/// M-AUTH-01: splash — sessiya va ilova holati tekshirilguncha.
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Scaffold(
      backgroundColor: c.accent,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
              child: Icon(Icons.school, size: 48, color: c.accent),
            ),
            const SizedBox(height: 20),
            Text(context.t('Maktab', 'Школа'), style: context.ty.t1.copyWith(color: Colors.white)),
            const SizedBox(height: 28),
            const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

/// M-AUTH-02: tilni tanlash (birinchi ishga tushirishda).
class LanguageScreen extends ConsumerWidget {
  const LanguageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(localeProvider).languageCode;
    Future<void> pick(String code) async {
      await ref.read(localeProvider.notifier).set(code);
      if (context.mounted) context.go('/login');
    }

    return AuthLayout(
      back: false,
      icon: Icons.translate,
      title: "Tilni tanlang · Выберите язык",
      text: "Keyinroq profil sozlamalarida o'zgartirish mumkin.\nМожно изменить позже в профиле.",
      children: [
        InsetGroup(
          children: [
            ListRow(title: "O'zbekcha", subtitle: 'Lotin yozuvi', selected: current == 'uz', onTap: () => pick('uz')),
            ListRow(title: 'Русский', subtitle: 'Русский язык', selected: current == 'ru', onTap: () => pick('ru')),
          ],
        ),
      ],
    );
  }
}

/// M-AUTH-05: xodim paroli (kod tasdiqlangandan keyin).
class StaffPasswordScreen extends ConsumerStatefulWidget {
  const StaffPasswordScreen({super.key});

  @override
  ConsumerState<StaffPasswordScreen> createState() => _StaffPasswordScreenState();
}

class _StaffPasswordScreenState extends ConsumerState<StaffPasswordScreen> {
  final _ctrl = TextEditingController();
  bool _busy = false;
  bool _invalid = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_ctrl.text.isEmpty) {
      setState(() => _invalid = true);
      Snack.error(context.t('Parolni kiriting', 'Введите пароль'));
      return;
    }
    setState(() => _busy = true);
    try {
      final flow = ref.read(loginFlowProvider.notifier);
      final r = await flow.staffPassword(_ctrl.text);
      flow.clear();
      await ref.read(sessionProvider.notifier).completeLogin(r);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _invalid = true);
      if (e.code == 'step_expired') {
        Snack.error(e.message, actionLabel: context.t('Qayta boshlash', 'Начать заново'), onAction: () => context.go('/login'));
      } else {
        Snack.error(e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      icon: Icons.lock_outline,
      title: context.t('Parolni kiriting', 'Введите пароль'),
      text: context.t('Xodim hisobingiz paroli.', 'Пароль вашей учётной записи сотрудника.'),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(context.t('Kirish', 'Войти'), busy: _busy, onPressed: _submit),
          const SizedBox(height: 4),
          AppButton(
            context.t('Parolni unutdim', 'Забыли пароль?'),
            kind: ButtonKind.tertiary,
            onPressed: () => context.push('/login/reset'),
          ),
        ],
      ),
      children: [
        AutofillGroup(
          child: AppTextField(
            controller: _ctrl,
            label: context.t('Parol', 'Пароль'),
            obscure: true,
            autofocus: true,
            invalid: _invalid,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onChanged: (_) {
              if (_invalid) setState(() => _invalid = false);
            },
            onSubmitted: (_) => _submit(),
          ),
        ),
      ],
    );
  }
}

/// M-AUTH-11: o'quvchi kirishi — login va parol (telefon/Telegram yo'q).
class StudentLoginScreen extends ConsumerStatefulWidget {
  const StudentLoginScreen({super.key});

  @override
  ConsumerState<StudentLoginScreen> createState() => _StudentLoginScreenState();
}

class _StudentLoginScreenState extends ConsumerState<StudentLoginScreen> {
  final _login = TextEditingController();
  final _pass = TextEditingController();
  bool _busy = false;
  bool _invalid = false;

  @override
  void dispose() {
    _login.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_login.text.trim().isEmpty || _pass.text.isEmpty) {
      setState(() => _invalid = true);
      Snack.error(context.t('Login va parolni kiriting', 'Введите логин и пароль'));
      return;
    }
    setState(() => _busy = true);
    try {
      final flow = ref.read(loginFlowProvider.notifier);
      final r = await flow.student(_login.text.trim(), _pass.text);
      if (!mounted) return;
      if (r.strN('step') == 'new_password') {
        unawaited(context.push('/login/new-password'));
      } else {
        flow.clear();
        await ref.read(sessionProvider.notifier).completeLogin(r);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _invalid = true);
      Snack.error(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      icon: Icons.backpack_outlined,
      title: context.t("O'quvchi kirishi", 'Вход для ученика'),
      text: context.t(
        "Login va parol sinf rahbaringiz bergan varaqchada yozilgan.",
        'Логин и пароль указаны на карточке, которую выдал классный руководитель.',
      ),
      footer: AppButton(context.t('Kirish', 'Войти'), busy: _busy, onPressed: _submit),
      children: [
        AutofillGroup(
          child: Column(
            children: [
              AppTextField(
                controller: _login,
                label: context.t('Login', 'Логин'),
                hint: 'ism.familiya',
                autofocus: true,
                invalid: _invalid,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _pass,
                label: context.t('Parol', 'Пароль'),
                obscure: true,
                invalid: _invalid,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Parol talablari (backend: kamida 10 belgi).
const minPasswordLength = 10;

/// M-AUTH-12: yangi parol (o'quvchining birinchi kirishi yoki parolni tiklash).
class NewPasswordScreen extends ConsumerStatefulWidget {
  const NewPasswordScreen({super.key});

  @override
  ConsumerState<NewPasswordScreen> createState() => _NewPasswordScreenState();
}

class _NewPasswordScreenState extends ConsumerState<NewPasswordScreen> {
  final _p1 = TextEditingController();
  final _p2 = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _p1.dispose();
    _p2.dispose();
    super.dispose();
  }

  bool get _longEnough => _p1.text.length >= minPasswordLength;
  bool get _match => _p1.text.isNotEmpty && _p1.text == _p2.text;

  Future<void> _submit() async {
    if (!_longEnough || !_match) {
      Snack.error(!_longEnough
          ? context.t('Parol kamida $minPasswordLength belgidan iborat bo\'lsin', 'Пароль должен быть не короче $minPasswordLength символов')
          : context.t('Parollar mos kelmadi', 'Пароли не совпадают'));
      return;
    }
    setState(() => _busy = true);
    try {
      final flow = ref.read(loginFlowProvider.notifier);
      final r = await flow.setPassword(_p1.text);
      flow.clear();
      await ref.read(sessionProvider.notifier).completeLogin(r);
    } on ApiException catch (e) {
      Snack.error(e.firstMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AuthLayout(
      icon: Icons.key_outlined,
      title: context.t("Yangi parol o'rnating", 'Задайте новый пароль'),
      text: context.t('Bu parol bilan keyingi safar kirasiz.', 'С этим паролем вы будете входить в следующий раз.'),
      footer: AppButton(context.t('Parolni saqlash', 'Сохранить пароль'), busy: _busy, onPressed: _submit),
      children: [
        AutofillGroup(
          child: Column(
            children: [
              AppTextField(
                controller: _p1,
                label: context.t('Yangi parol', 'Новый пароль'),
                obscure: true,
                autofocus: true,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 16),
              AppTextField(
                controller: _p2,
                label: context.t('Parolni takrorlang', 'Повторите пароль'),
                obscure: true,
                invalid: _p2.text.isNotEmpty && !_match,
                autofillHints: const [AutofillHints.newPassword],
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _Rule(ok: _longEnough, text: context.t('Kamida $minPasswordLength ta belgi', 'Не менее $minPasswordLength символов')),
        _Rule(ok: _match, text: context.t('Ikkala maydon bir xil', 'Пароли совпадают')),
      ],
    );
  }
}

class _Rule extends StatelessWidget {
  const _Rule({required this.ok, required this.text});
  final bool ok;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Icon(ok ? Icons.check_circle : Icons.radio_button_unchecked, size: 20, color: ok ? context.c.ok : context.c.label3),
            const SizedBox(width: 8),
            Text(text, style: context.ty.sub.copyWith(color: ok ? context.c.label : context.c.label2)),
          ],
        ),
      );
}

/// M-AUTH-08: bloklangan yoki faol rol yo'q.
class BlockedScreen extends ConsumerWidget {
  const BlockedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    final blocked = s.deniedKind == 'blocked';
    return AuthLayout(
      back: false,
      icon: blocked ? Icons.block : Icons.person_off_outlined,
      iconTone: blocked ? Tone.bad : Tone.warn,
      title: blocked ? context.t('Hisob bloklangan', 'Учётная запись заблокирована') : context.t("Kirish huquqi yo'q", 'Нет доступа'),
      text: s.message ??
          (blocked
              ? context.t("Hisobingiz maktab ma'muriyati tomonidan bloklangan. Sababini bilish uchun maktabga murojaat qiling.",
                  'Ваша учётная запись заблокирована администрацией школы. Обратитесь в школу.')
              : context.t("Hisobingizga hali rol berilmagan yoki farzandingiz faol o'quvchi emas. Maktab ma'muriyatiga murojaat qiling.",
                  'Учётной записи ещё не назначена роль или ребёнок не числится учеником. Обратитесь в школу.')),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(context.t('Qayta tekshirish', 'Проверить снова'), onPressed: () => ref.read(sessionProvider.notifier).reload()),
          const SizedBox(height: 4),
          AppButton(
            context.t('Boshqa raqam bilan kirish', 'Войти с другим номером'),
            kind: ButtonKind.tertiary,
            onPressed: () => ref.read(sessionProvider.notifier).logout(),
          ),
        ],
      ),
      children: const [],
    );
  }
}

/// M-AUTH-09: rejim (xodim / ota-ona / o'quvchi) va rolni tanlash.
class SelectContextScreen extends ConsumerStatefulWidget {
  const SelectContextScreen({super.key});

  @override
  ConsumerState<SelectContextScreen> createState() => _SelectContextScreenState();
}

class _SelectContextScreenState extends ConsumerState<SelectContextScreen> {
  String? _busyKey;

  Future<void> _choose(String mode, String? role) async {
    setState(() => _busyKey = '$mode/$role');
    await runAction(() => ref.read(sessionProvider.notifier).selectContext(mode: mode, role: role));
    if (mounted) setState(() => _busyKey = null);
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(sessionProvider);
    final a = s.access;
    final me = s.me;
    final ru = L.ru;
    final options = <({String mode, String? role, String title, String sub, IconData icon})>[
      if (a != null && a.modes.contains('staff'))
        for (final RoleRef r in a.roles)
          (mode: 'staff', role: r.code, title: r.name, sub: modeLabel('staff', ru: ru), icon: Icons.badge_outlined),
      if (a != null && a.modes.contains('staff') && a.roles.isEmpty)
        (mode: 'staff', role: null, title: modeLabel('staff', ru: ru), sub: '', icon: Icons.badge_outlined),
      if (a != null && a.modes.contains('parent'))
        (
          mode: 'parent',
          role: null,
          title: modeLabel('parent', ru: ru),
          sub: context.t("Farzandlaringiz davomati, baholari, to'lovlari", 'Посещаемость, оценки и оплата детей'),
          icon: Icons.family_restroom_outlined,
        ),
      if (a != null && a.modes.contains('student'))
        (mode: 'student', role: null, title: modeLabel('student', ru: ru), sub: '', icon: Icons.backpack_outlined),
    ];
    return AuthLayout(
      back: false,
      icon: Icons.switch_account_outlined,
      title: context.t('Qaysi rejimda ishlaysiz?', 'В каком режиме работать?'),
      text: me == null
          ? null
          : context.t('${me.fullName}, keyin profil sahifasida almashtirishingiz mumkin.',
              '${me.fullName}, позже можно сменить в профиле.'),
      footer: AppButton(
        context.t('Chiqish', 'Выйти'),
        kind: ButtonKind.tertiary,
        onPressed: () => ref.read(sessionProvider.notifier).logout(),
      ),
      children: [
        InsetGroup(
          indent: context.ios ? 58 : 68,
          children: [
            for (final o in options)
              ListRow(
                leading: RowIcon(o.icon, tone: o.mode == 'parent' ? Tone.ok : Tone.accent),
                title: o.title,
                subtitle: o.sub.isEmpty ? null : o.sub,
                trailing: _busyKey == '${o.mode}/${o.role}'
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : null,
                onTap: _busyKey != null ? null : () => _choose(o.mode, o.role),
              ),
          ],
        ),
      ],
    );
  }
}

/// Profil: rejimni almashtirish uchun bir xil ro'yxat (sheet ichida).
Future<void> showSwitchContext(BuildContext context, WidgetRef ref) async {
  final a = ref.read(sessionProvider).access;
  if (a == null) return;
  final ru = L.ru;
  final items = <({({String mode, String? role}) value, String label, String? sub})>[
    for (final r in a.roles) (value: (mode: 'staff', role: r.code), label: r.name, sub: modeLabel('staff', ru: ru)),
    if (a.modes.contains('parent')) (value: (mode: 'parent', role: null), label: modeLabel('parent', ru: ru), sub: null),
    if (a.modes.contains('student')) (value: (mode: 'student', role: null), label: modeLabel('student', ru: ru), sub: null),
  ];
  final picked = await pickOption<({String mode, String? role})>(
    context,
    title: L.tr('Rejimni almashtirish', 'Сменить режим'),
    options: items,
    selected: (mode: a.mode ?? '', role: a.mode == 'staff' ? a.role : null),
  );
  if (picked == null) return;
  await runAction(() => ref.read(sessionProvider.notifier).selectContext(mode: picked.mode, role: picked.role));
}

/// Javob tokenlar bilanmi (kirish tugadi).
bool isTokens(Json r) => r.strN('access') != null;
