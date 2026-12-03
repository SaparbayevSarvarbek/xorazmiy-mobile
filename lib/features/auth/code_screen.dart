import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/api/api_error.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/l10n/l10n.dart';
import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import 'auth_layout.dart';
import 'login_flow.dart';

/// M-AUTH-04: tasdiqlash kodi — avtomatik to'ldirish, qayta yuborish taymeri, SMS zaxira.
class CodeScreen extends ConsumerStatefulWidget {
  const CodeScreen({super.key});

  @override
  ConsumerState<CodeScreen> createState() => _CodeScreenState();
}

class _CodeScreenState extends ConsumerState<CodeScreen> {
  static const _length = 6;
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _ticker;
  bool _busy = false;
  bool _invalid = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  int _secondsLeft(LoginFlow f) {
    final at = f.at ?? DateTime.now();
    final left = f.resendIn - DateTime.now().difference(at).inSeconds;
    return left < 0 ? 0 : left;
  }

  Future<void> _verify(String code) async {
    if (code.length != _length || _busy) return;
    setState(() => _busy = true);
    try {
      final flow = ref.read(loginFlowProvider.notifier);
      final r = await flow.verify(code);
      if (!mounted) return;
      final step = r.strN('step');
      if (step == 'password') {
        unawaited(context.push('/login/password'));
      } else if (step == 'new_password') {
        unawaited(context.push('/login/new-password'));
      } else {
        flow.clear();
        await ref.read(sessionProvider.notifier).completeLogin(r);
      }
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _invalid = true);
      _ctrl.clear();
      _focus.requestFocus();
      if (e.code == 'challenge_not_found' || e.code == 'step_expired' || e.code == 'code_expired') {
        Snack.error(e.message, actionLabel: context.t('Qayta boshlash', 'Начать заново'), onAction: () => context.go('/login'));
      } else {
        Snack.error(e.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend(String channel) async {
    try {
      await ref.read(loginFlowProvider.notifier).resend(channel: channel);
      _ctrl.clear();
      Snack.ok(channel == 'sms'
          ? L.tr('Kod SMS orqali yuborildi', 'Код отправлен по SMS')
          : L.tr("Kod Telegram'ga yuborildi", 'Код отправлен в Telegram'));
    } on ApiException catch (e) {
      Snack.error(e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(loginFlowProvider);
    final left = _secondsLeft(f);
    final viaSms = f.channel == 'sms';
    final debug = f.debugCode;
    return AuthLayout(
      icon: viaSms ? Icons.sms_outlined : Icons.send_outlined,
      iconTone: viaSms ? Tone.accent : Tone.info,
      title: context.t('Kodni kiriting', 'Введите код'),
      text: viaSms
          ? context.t('${Fmt.phone(f.fullPhone)} raqamiga SMS orqali 6 xonali kod yuborildi.',
              '6-значный код отправлен по SMS на ${Fmt.phone(f.fullPhone)}.')
          : context.t("6 xonali kod maktab Telegram botiga yuborildi.", '6-значный код отправлен в Telegram-бот школы.'),
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          AppButton(
            context.t('Tasdiqlash', 'Подтвердить'),
            busy: _busy,
            onPressed: _ctrl.text.length == _length ? () => _verify(_ctrl.text) : null,
          ),
          const SizedBox(height: 4),
          if (left > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Text(
                context.t('Kodni qayta yuborish: ${Fmt.two(left ~/ 60)}:${Fmt.two(left % 60)}',
                    'Отправить код повторно: ${Fmt.two(left ~/ 60)}:${Fmt.two(left % 60)}'),
                style: context.ty.sub.copyWith(color: context.c.label3),
              ),
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              children: [
                TextButton(
                  onPressed: () => _resend(f.channel ?? 'telegram'),
                  child: Text(context.t('Kodni qayta yuborish', 'Отправить повторно')),
                ),
                if (!viaSms && f.smsAvailable)
                  TextButton(onPressed: () => _resend('sms'), child: Text(context.t('SMS orqali olish', 'Получить по SMS'))),
              ],
            ),
        ],
      ),
      children: [
        _CodeInput(
          controller: _ctrl,
          focusNode: _focus,
          length: _length,
          invalid: _invalid,
          onChanged: (v) {
            setState(() => _invalid = false);
            if (v.length == _length) _verify(v);
          },
        ),
        if (debug != null) ...[
          const SizedBox(height: 16),
          Text(
            context.t('Sinov rejimi: kod $debug', 'Тестовый режим: код $debug'),
            textAlign: TextAlign.center,
            style: context.ty.foot.copyWith(color: context.c.label3),
          ),
        ],
        const SizedBox(height: 8),
        Center(
          child: TextButton(
            onPressed: () => context.go('/login'),
            child: Text(context.t("Raqamni o'zgartirish", 'Изменить номер')),
          ),
        ),
      ],
    );
  }
}

/// 6 katakli kod: bitta yashirin maydon (avtomatik to'ldirish `oneTimeCode`) va ko'rinadigan kataklar.
class _CodeInput extends StatelessWidget {
  const _CodeInput({
    required this.controller,
    required this.focusNode,
    required this.length,
    required this.invalid,
    required this.onChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final int length;
  final bool invalid;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      label: context.t('Tasdiqlash kodi', 'Код подтверждения'),
      textField: true,
      child: Stack(
        children: [
          // Ko'rinmas haqiqiy maydon — klaviatura, joylashtirish va SMS avtomatik to'ldirish uchun
          Opacity(
            opacity: 0,
            child: TextField(
              controller: controller,
              focusNode: focusNode,
              autofocus: true,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              maxLength: length,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onChanged: onChanged,
              decoration: const InputDecoration(counterText: '', border: InputBorder.none, filled: false),
            ),
          ),
          GestureDetector(
            onTap: focusNode.requestFocus,
            child: ListenableBuilder(
              listenable: Listenable.merge([controller, focusNode]),
              builder: (context, _) {
                final text = controller.text;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (var i = 0; i < length; i++)
                      Container(
                        width: 48,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: c.fill,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            width: 2,
                            color: invalid
                                ? c.bad
                                : (focusNode.hasFocus && i == text.length.clamp(0, length - 1) ? c.accent : Colors.transparent),
                          ),
                        ),
                        child: Text(
                          i < text.length ? text[i] : '',
                          style: context.ty.t2.copyWith(fontWeight: FontWeight.w600, color: c.label),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
