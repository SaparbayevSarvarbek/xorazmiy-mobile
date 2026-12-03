import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/config.dart';
import '../../core/format.dart';
import '../../core/l10n/l10n.dart';
import '../../core/settings.dart';
import '../../core/ui/ui.dart';
import '../shared/files.dart';
import 'auth_layout.dart';
import 'login_flow.dart';

/// Challenge javobiga qarab keyingi ekran: kanal bor — kod, yo'q — Telegram botni ulash.
String nextAfterChallenge(LoginFlow f) => f.channel != null ? '/login/code' : '/login/telegram';

/// M-AUTH-03: telefon raqami.
class PhoneScreen extends ConsumerStatefulWidget {
  const PhoneScreen({super.key, this.reset = false});

  /// Xodim parolini tiklash oqimi.
  final bool reset;

  @override
  ConsumerState<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends ConsumerState<PhoneScreen> {
  final _ctrl = TextEditingController();
  bool _busy = false;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    final prev = ref.read(loginFlowProvider).phone;
    if (prev != null) _ctrl.text = PhoneMaskFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: prev)).text;
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String get _digits => _ctrl.text.replaceAll(RegExp(r'\D'), '');

  Future<void> _submit() async {
    if (_digits.length != 9) {
      setState(() => _invalid = true);
      Snack.error(context.t("Raqamni to'liq kiriting: 9 ta raqam, masalan 90 123 45 67", 'Введите номер полностью: 9 цифр, например 90 123 45 67'));
      return;
    }
    setState(() => _busy = true);
    try {
      final f = await ref.read(loginFlowProvider.notifier).start(_digits, reset: widget.reset);
      if (!mounted) return;
      unawaited(context.push(nextAfterChallenge(f)));
    } on ApiException catch (e) {
      setState(() => _invalid = e.fields.containsKey('phone'));
      Snack.error(e.firstMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(localeProvider).languageCode;
    return AuthLayout(
      icon: Icons.school_outlined,
      back: widget.reset,
      title: widget.reset ? context.t('Parolni tiklash', 'Восстановление пароля') : context.t('Kirish', 'Вход'),
      text: widget.reset
          ? context.t('Raqamingizga tasdiqlash kodi yuboriladi, so\'ng yangi parol o\'rnatasiz', 'На номер придёт код, затем вы зададите новый пароль')
          : context.t("Maktabda ro'yxatdan o'tgan telefon raqamingizni kiriting. Kod Telegram yoki SMS orqali keladi.",
              'Введите номер телефона, зарегистрированный в школе. Код придёт в Telegram или по SMS.'),
      actions: [
        if (!widget.reset)
          TextButton(
            onPressed: () => ref.read(localeProvider.notifier).set(lang == 'uz' ? 'ru' : 'uz'),
            child: Text(lang == 'uz' ? 'Русский' : "O'zbekcha"),
          ),
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(context.t('Kodni olish', 'Получить код'), busy: _busy, onPressed: _submit),
          if (!widget.reset) ...[
            const SizedBox(height: 4),
            AppButton(
              context.t("O'quvchi sifatida kirish", 'Войти как ученик'),
              kind: ButtonKind.tertiary,
              onPressed: () => context.push('/login/student'),
            ),
          ],
        ],
      ),
      children: [
        AppTextField(
          controller: _ctrl,
          label: context.t('Telefon raqami', 'Номер телефона'),
          hint: '90 123 45 67',
          prefixText: '+998 ',
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.telephoneNumberNational],
          inputFormatters: [PhoneMaskFormatter()],
          autofocus: true,
          invalid: _invalid,
          onChanged: (_) {
            if (_invalid) setState(() => _invalid = false);
          },
          onSubmitted: (_) => _submit(),
        ),
      ],
    );
  }
}

/// M-AUTH-10: Telegram botni ulash. Bot ulanishi kutiladi (3 soniyada bir so'raladi).
class TelegramLinkScreen extends ConsumerStatefulWidget {
  const TelegramLinkScreen({super.key});

  @override
  ConsumerState<TelegramLinkScreen> createState() => _TelegramLinkScreenState();
}

class _TelegramLinkScreenState extends ConsumerState<TelegramLinkScreen> {
  Timer? _timer;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 3), (_) => _poll());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _poll() async {
    try {
      final f = await ref.read(loginFlowProvider.notifier).poll();
      if (!mounted) return;
      if (f.channel == 'telegram') {
        _timer?.cancel();
        Snack.ok(context.t("Bot ulandi. Kod Telegram'ga yuborildi", 'Бот подключён. Код отправлен в Telegram'));
        context.pushReplacement('/login/code');
      }
    } on ApiException catch (e) {
      if (e.code == 'challenge_not_found' || e.code == 'step_expired') {
        _timer?.cancel();
        Snack.error(L.tr('Kirish seansi tugadi. Qaytadan boshlang', 'Сеанс входа истёк. Начните заново'));
        if (mounted) context.go('/login');
      }
    }
  }

  Future<void> _sms() async {
    setState(() => _busy = true);
    try {
      await ref.read(loginFlowProvider.notifier).resend(channel: 'sms');
      _timer?.cancel();
      if (mounted) context.pushReplacement('/login/code');
    } on ApiException catch (e) {
      Snack.error(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(loginFlowProvider);
    final link = f.telegramLink ??
        (AppConfig.telegramBot.isNotEmpty ? 'https://t.me/${AppConfig.telegramBot.replaceFirst('@', '')}' : null);
    final mismatch = f.challenge['telegram_link_status'] == 'mismatch';
    return AuthLayout(
      icon: Icons.send_outlined,
      iconTone: Tone.info,
      title: context.t('Telegram botni ulang', 'Подключите Telegram-бота'),
      text: context.t(
        '${Fmt.phone(f.fullPhone)} raqami maktab botiga hali ulanmagan. Kirish kodini olish uchun botni bir marta ulang.',
        'Номер ${Fmt.phone(f.fullPhone)} ещё не подключён к боту школы. Подключите бота один раз, чтобы получать код.',
      ),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            context.t('Botni ochish', 'Открыть бота'),
            icon: Icons.open_in_new,
            onPressed: link == null ? null : () => openExternal(link),
          ),
          if (f.smsAvailable) ...[
            const SizedBox(height: 4),
            AppButton(context.t('Kodni SMS orqali olish', 'Получить код по SMS'), kind: ButtonKind.tertiary, busy: _busy, onPressed: _sms),
          ],
        ],
      ),
      children: [
        if (mismatch) ...[
          _Note(
            tone: Tone.bad,
            text: context.t(
              "Botda ulashilgan raqam siz kiritgan raqamga mos emas. O'z akkauntingizdan «Raqamni ulashish» tugmasini bosing yoki kodni SMS orqali oling.",
              'Номер в боте не совпадает с введённым. Нажмите «Поделиться номером» со своего аккаунта или получите код по SMS.',
            ),
          ),
          const SizedBox(height: 16),
        ],
        InsetGroup(
          children: [
            ListRow(leading: const _Step(1), title: context.t('Botni oching', 'Откройте бота'), subtitle: context.t('Pastdagi tugma orqali', 'Кнопкой ниже')),
            ListRow(leading: const _Step(2), title: context.t('«Start» ni bosing', 'Нажмите «Start»')),
            ListRow(
              leading: const _Step(3),
              title: context.t('Raqamingizni ulashing', 'Поделитесь номером'),
              subtitle: context.t('Kod shu zahoti Telegram\'ga keladi', 'Код сразу придёт в Telegram'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.t('Bot ulanishini kutyapmiz…', 'Ожидаем подключения бота…'),
                style: context.ty.sub.copyWith(color: context.c.label2),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Matnli qisqa izoh (inline, chegarasiz).
class _Note extends StatelessWidget {
  const _Note({required this.tone, required this.text});
  final Tone tone;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: tone.bg(context), borderRadius: BorderRadius.circular(12)),
        child: Text(text, style: context.ty.sub.copyWith(color: context.c.label)),
      );
}

class _Step extends StatelessWidget {
  const _Step(this.n);
  final int n;

  @override
  Widget build(BuildContext context) => Container(
        width: 28,
        height: 28,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: context.c.accentSoft, shape: BoxShape.circle),
        child: Text('$n', style: context.ty.sub.copyWith(color: context.c.accentText, fontWeight: FontWeight.w700)),
      );
}
