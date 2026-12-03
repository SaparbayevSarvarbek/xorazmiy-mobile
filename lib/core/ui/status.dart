import 'package:flutter/material.dart';

import '../format.dart';
import 'ext.dart';

/// Holat: nuqta + so'z. Bitta qatorda ko'pi bilan bittasi (rang yolg'iz ma'no tashimaydi — doim so'z bilan).
class StatusText extends StatelessWidget {
  const StatusText(this.text, this.tone, {super.key});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final color = tone.fg(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(width: 7, height: 7, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.ty.sub.copyWith(color: tone == Tone.neutral ? context.c.label2 : color, fontWeight: FontWeight.w500),
          ),
        ),
      ],
    );
  }
}

/// Baho chipi: 5 — yashil, 4 — aksent, 3 — sariq, 2 va past — qizil.
class GradeChip extends StatelessWidget {
  const GradeChip(this.value, {super.key, this.large = false});

  final num? value;
  final bool large;

  static Tone toneOf(num? v) {
    if (v == null) return Tone.neutral;
    if (v >= 4.5) return Tone.ok;
    if (v >= 3.5) return Tone.accent;
    if (v >= 2.5) return Tone.warn;
    return Tone.bad;
  }

  @override
  Widget build(BuildContext context) {
    final tone = toneOf(value);
    final size = large ? 40.0 : 32.0;
    final v = value;
    final text = v == null ? '—' : (v == v.roundToDouble() ? v.round().toString() : Fmt.decimal(v));
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: tone.bg(context), borderRadius: BorderRadius.circular(large ? 12 : 9)),
      child: Text(
        text,
        style: (large ? context.ty.t3 : context.ty.head).copyWith(
          color: tone.fg(context),
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Hisoblagich (faqat son uchun): qizil yoki aksent fonda.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key, this.tone = Tone.bad});

  final int count;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final bg = tone == Tone.bad ? context.c.bad : context.c.accent;
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(10)),
      child: Text(count > 99 ? '99+' : '$count', style: context.ty.cap.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
    );
  }
}

/// Tonga mos fonli kichik belgi (masalan, "Bekor qilingan" sarlavha yonida). Pill faqat hero blokda.
class TonePill extends StatelessWidget {
  const TonePill(this.text, this.tone, {super.key});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: tone.bg(context), borderRadius: BorderRadius.circular(999)),
        child: Text(text, style: context.ty.foot.copyWith(color: tone.fg(context), fontWeight: FontWeight.w600)),
      );
}
