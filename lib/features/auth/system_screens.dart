import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/session/session.dart';
import '../../core/ui/ui.dart';
import '../shared/files.dart';

/// Butun ekran tizim holati (APP-1.7): texnik ishlar, majburiy yangilash, oflayn ishga tushish, topilmadi.
class _SystemScreen extends StatelessWidget {
  const _SystemScreen({required this.icon, required this.tone, required this.title, required this.text, this.action});

  final IconData icon;
  final Tone tone;
  final String title;
  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Spacer(),
              EmptyState(icon: icon, tone: tone, title: title, text: text),
              const Spacer(),
              if (action != null) action!,
            ],
          ),
        ),
      ),
    );
  }
}

class MaintenanceScreen extends ConsumerWidget {
  const MaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final msg = ref.watch(sessionProvider).message;
    return _SystemScreen(
      icon: Icons.construction_outlined,
      tone: Tone.warn,
      title: context.t('Texnik ishlar olib borilmoqda', 'Идут технические работы'),
      text: (msg != null && msg.isNotEmpty)
          ? msg
          : context.t("Ilova tez orada yana ishlaydi. Birozdan keyin qayta kiring.", 'Приложение скоро снова заработает. Зайдите чуть позже.'),
      action: AppButton(context.t('Qayta tekshirish', 'Проверить снова'), onPressed: () => ref.read(sessionProvider.notifier).boot()),
    );
  }
}

class UpdateScreen extends StatelessWidget {
  const UpdateScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = Platform.isIOS ? 'https://apps.apple.com/' : 'https://play.google.com/store/apps/details?id=uz.xorazmiy.app';
    return _SystemScreen(
      icon: Icons.system_update_outlined,
      tone: Tone.accent,
      title: context.t('Ilovani yangilang', 'Обновите приложение'),
      text: context.t("Bu versiya endi qo'llab-quvvatlanmaydi. Davom etish uchun yangi versiyani o'rnating.",
          'Эта версия больше не поддерживается. Установите новую версию, чтобы продолжить.'),
      action: AppButton(context.t('Yangilash', 'Обновить'), icon: Icons.open_in_new, onPressed: () => openExternal(store)),
    );
  }
}

class OfflineStartScreen extends ConsumerWidget {
  const OfflineStartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _SystemScreen(
      icon: Icons.wifi_off,
      tone: Tone.neutral,
      title: context.t("Server bilan aloqa yo'q", 'Нет связи с сервером'),
      text: ref.watch(sessionProvider).message ??
          context.t("Internet ulanishini tekshiring va qayta urinib ko'ring.", 'Проверьте подключение к интернету и попробуйте снова.'),
      action: AppButton(context.t('Qayta urinish', 'Повторить'), onPressed: () => ref.read(sessionProvider.notifier).boot()),
    );
  }
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return _SystemScreen(
      icon: Icons.search_off,
      tone: Tone.neutral,
      title: context.t('Sahifa topilmadi', 'Страница не найдена'),
      text: context.t("Havola eskirgan yoki noto'g'ri.", 'Ссылка устарела или неверна.'),
      action: AppButton(context.t('Bosh sahifaga', 'На главную'), onPressed: () => context.go('/home')),
    );
  }
}
