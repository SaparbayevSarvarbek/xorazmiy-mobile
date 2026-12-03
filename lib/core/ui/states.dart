import 'package:flutter/material.dart';

import '../api/api_error.dart';
import '../l10n/l10n.dart';
import 'buttons.dart';
import 'ext.dart';

/// Bo'sh holat: 72px rangli doira + sarlavha + bir qator + amal (bo'sh ekran — harakatga taklif).
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    this.actionLabel,
    this.onAction,
    this.tone = Tone.accent,
  });

  final IconData icon;
  final String title;
  final String? text;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(color: tone.bg(context), shape: BoxShape.circle),
            child: Icon(icon, size: 34, color: tone.fg(context)),
          ),
          const SizedBox(height: 16),
          Text(title, textAlign: TextAlign.center, style: context.ty.t3.copyWith(color: c.label)),
          if (text != null) ...[
            const SizedBox(height: 6),
            Text(text!, textAlign: TextAlign.center, style: context.ty.sub.copyWith(color: c.label2)),
          ],
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 20),
            AppButton(actionLabel!, onPressed: onAction, kind: ButtonKind.secondary, expand: false),
          ],
        ],
      ),
    );
  }
}

/// Yuklab bo'lmadi: sabab va "Qayta urinish". 403 — "Ruxsat yo'q" holati (ekran bo'lib qoladi).
class ErrorState extends StatelessWidget {
  const ErrorState(this.error, {super.key, this.onRetry});

  final Object error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final e = error;
    if (e is ApiException && e.isForbidden) {
      return EmptyState(
        icon: Icons.lock_outline,
        tone: Tone.neutral,
        title: context.t("Ruxsat yo'q", 'Нет доступа'),
        text: e.message,
      );
    }
    if (e is ApiException && e.isNotFound) {
      return EmptyState(
        icon: Icons.search_off,
        tone: Tone.neutral,
        title: context.t('Topilmadi', 'Не найдено'),
        text: context.t("Ma'lumot o'chirilgan yoki ko'chirilgan bo'lishi mumkin", 'Данные могли быть удалены или перемещены'),
      );
    }
    final network = e is ApiException && e.isNetwork;
    return EmptyState(
      icon: network ? Icons.wifi_off : Icons.error_outline,
      tone: network ? Tone.neutral : Tone.bad,
      title: network ? context.t("Internet yo'q", 'Нет интернета') : context.t("Ma'lumot yuklanmadi", 'Не удалось загрузить'),
      text: network ? context.t("Ulanishni tekshiring va qayta urinib ko'ring", 'Проверьте подключение и попробуйте снова') : errorText(e),
      actionLabel: onRetry == null ? null : context.t('Qayta urinish', 'Повторить'),
      onAction: onRetry,
    );
  }
}

enum SkeletonKind { list, home, detail }

/// Skelet: haqiqiy qatorlar shaklida, yumshoq pulsatsiya (harakat kamaytirilgan bo'lsa — statik).
class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.kind = SkeletonKind.list});

  final SkeletonKind kind;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _ac = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      _ac.stop();
    } else if (!_ac.isAnimating) {
      _ac.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ac.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    Widget bar(double w, double h) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(6)),
        );
    Widget rows(int n) => Container(
          decoration: BoxDecoration(color: c.cell, borderRadius: BorderRadius.circular(context.m.groupRadius)),
          child: Column(
            children: [
              for (var i = 0; i < n; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Container(width: 32, height: 32, decoration: BoxDecoration(color: c.fill, borderRadius: BorderRadius.circular(8))),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [bar(160.0 - i * 12 % 50, 14), const SizedBox(height: 8), bar(100, 11)],
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
    final content = switch (widget.kind) {
      SkeletonKind.home => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(height: 120, decoration: BoxDecoration(color: c.cell, borderRadius: BorderRadius.circular(context.m.groupRadius))),
            const SizedBox(height: 20),
            rows(3),
            const SizedBox(height: 20),
            rows(2),
          ],
        ),
      SkeletonKind.detail => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [bar(220, 26), const SizedBox(height: 10), bar(140, 14), const SizedBox(height: 24), rows(4)],
        ),
      SkeletonKind.list => rows(6),
    };
    return Semantics(
      label: context.t('Yuklanmoqda', 'Загрузка'),
      child: FadeTransition(opacity: Tween(begin: 1.0, end: 0.55).animate(_ac), child: content),
    );
  }
}

/// Oflayn satri: "Internet yo'q · 09:12 holati" (APP-0.5).
class OfflineBanner extends StatelessWidget {
  const OfflineBanner(this.since, {super.key});

  final DateTime since;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final hh = since.hour.toString().padLeft(2, '0');
    final mm = since.minute.toString().padLeft(2, '0');
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: c.warnSoft,
        child: Row(
          children: [
            Icon(Icons.cloud_off_outlined, size: 18, color: c.warn),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                L.tr("Internet yo'q · $hh:$mm holati ko'rsatilmoqda", 'Нет интернета · показаны данные на $hh:$mm'),
                style: context.ty.foot.copyWith(color: c.label, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
