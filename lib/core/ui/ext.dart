import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Dizayn tokenlariga qisqa yo'l: `context.c.accent`, `context.ty.head`, `context.m.groupRadius`.
extension ThemeTokens on BuildContext {
  AppColors get c => Theme.of(this).extension<AppColors>()!;
  AppMetrics get m => Theme.of(this).extension<AppMetrics>()!;
  AppType get ty => Theme.of(this).extension<AppType>()!;
  bool get ios => m.ios;
}

/// Holat ohangi: faqat ma'no uchun (DESIGN-MOBILE §4).
enum Tone { accent, ok, warn, bad, info, neutral }

extension ToneColors on Tone {
  Color fg(BuildContext context) {
    final c = context.c;
    return switch (this) {
      Tone.accent => c.accentText,
      Tone.ok => c.ok,
      Tone.warn => c.warn,
      Tone.bad => c.bad,
      Tone.info => c.info,
      Tone.neutral => c.label3,
    };
  }

  Color bg(BuildContext context) {
    final c = context.c;
    return switch (this) {
      Tone.accent => c.accentSoft,
      Tone.ok => c.okSoft,
      Tone.warn => c.warnSoft,
      Tone.bad => c.badSoft,
      Tone.info => c.infoSoft,
      Tone.neutral => c.fill,
    };
  }
}
