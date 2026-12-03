import 'package:flutter/material.dart';

import 'palette.dart';

/// Mobil semantik ranglar (`design/prototype/mobile/mobile-tokens.css`, `--m-*`).
///
/// Qoida: bitta aksent faqat interaktiv elementlar uchun; holat ranglari faqat holat ma'nosida.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.canvas,
    required this.cell,
    required this.cellPressed,
    required this.elevated,
    required this.sep,
    required this.fill,
    required this.label,
    required this.label2,
    required this.label3,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.onAccent,
    required this.ok,
    required this.okSoft,
    required this.warn,
    required this.warnSoft,
    required this.bad,
    required this.badSoft,
    required this.info,
    required this.infoSoft,
    required this.navBar,
    required this.indicator,
    required this.avatarBg,
    required this.avatarFg,
  });

  static final light = AppColors(
    canvas: P.n100,
    cell: P.n0,
    cellPressed: P.n200,
    elevated: P.n0,
    sep: P.n200,
    fill: const Color(0x1F767680),
    label: P.n900,
    label2: P.n600,
    label3: P.n500,
    accent: P.primary600,
    accentText: P.primary600,
    accentSoft: P.primary50,
    onAccent: P.n0,
    ok: P.green600,
    okSoft: P.green50,
    warn: P.amber600,
    warnSoft: P.amber50,
    bad: P.red600,
    badSoft: P.red50,
    info: P.blue600,
    infoSoft: P.blue50,
    navBar: Color.lerp(P.n0, P.primary600, .04)!,
    indicator: P.primary100,
    avatarBg: P.secondary50,
    avatarFg: P.secondary600,
  );

  static final dark = AppColors(
    canvas: P.n950,
    cell: P.n900,
    cellPressed: P.n800,
    elevated: P.n900,
    sep: P.n800,
    fill: const Color(0x3D767680),
    label: P.n50,
    label2: P.n300,
    label3: P.n400,
    accent: P.primary500,
    accentText: P.primary300,
    accentSoft: Color.lerp(P.n900, P.primary500, .18)!,
    onAccent: P.n0,
    ok: P.green400,
    okSoft: Color.lerp(P.n900, P.green500, .16)!,
    warn: P.amber400,
    warnSoft: Color.lerp(P.n900, P.amber500, .16)!,
    bad: P.red400,
    badSoft: Color.lerp(P.n900, P.red500, .16)!,
    info: P.blue400,
    infoSoft: Color.lerp(P.n900, P.blue500, .16)!,
    navBar: Color.lerp(P.n900, P.primary400, .06)!,
    indicator: P.primary800,
    avatarBg: Color.lerp(P.n900, P.secondary600, .3)!,
    avatarFg: P.secondary300,
  );

  final Color canvas, cell, cellPressed, elevated, sep, fill;
  final Color label, label2, label3;
  final Color accent, accentText, accentSoft, onAccent;
  final Color ok, okSoft, warn, warnSoft, bad, badSoft, info, infoSoft;
  final Color navBar, indicator, avatarBg, avatarFg;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) => other is AppColors && t >= .5 ? other : this;
}

/// Platformaga bog'liq o'lchamlar (iOS — HIG, Android — Material 3).
@immutable
class AppMetrics extends ThemeExtension<AppMetrics> {
  const AppMetrics({
    required this.ios,
    required this.groupRadius,
    required this.buttonRadius,
    required this.buttonHeight,
    required this.rowHeight,
    required this.side,
  });

  static const iosMetrics =
      AppMetrics(ios: true, groupRadius: 12, buttonRadius: 12, buttonHeight: 50, rowHeight: 52, side: 16);
  static const androidMetrics =
      AppMetrics(ios: false, groupRadius: 16, buttonRadius: 999, buttonHeight: 48, rowHeight: 56, side: 16);

  final bool ios;
  final double groupRadius, buttonRadius, buttonHeight, rowHeight, side;

  @override
  AppMetrics copyWith() => this;

  @override
  AppMetrics lerp(ThemeExtension<AppMetrics>? other, double t) => other is AppMetrics && t >= .5 ? other : this;
}

/// Tipografiya shkalasi: iOS Dynamic Type (Large) va Material 3.
@immutable
class AppType extends ThemeExtension<AppType> {
  const AppType({
    required this.large,
    required this.t1,
    required this.t2,
    required this.t3,
    required this.head,
    required this.body,
    required this.call,
    required this.sub,
    required this.foot,
    required this.cap,
  });

  factory AppType.ios() => const AppType(
        large: TextStyle(fontSize: 34, height: 41 / 34, fontWeight: FontWeight.w700, letterSpacing: -0.8),
        t1: TextStyle(fontSize: 28, height: 34 / 28, fontWeight: FontWeight.w700, letterSpacing: -0.5),
        t2: TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w600, letterSpacing: -0.3),
        t3: TextStyle(fontSize: 20, height: 25 / 20, fontWeight: FontWeight.w600, letterSpacing: -0.2),
        head: TextStyle(fontSize: 17, height: 22 / 17, fontWeight: FontWeight.w600, letterSpacing: -0.2),
        body: TextStyle(fontSize: 17, height: 22 / 17, letterSpacing: -0.2),
        call: TextStyle(fontSize: 16, height: 21 / 16, letterSpacing: -0.15),
        sub: TextStyle(fontSize: 15, height: 20 / 15, letterSpacing: -0.1),
        foot: TextStyle(fontSize: 13, height: 18 / 13),
        cap: TextStyle(fontSize: 12, height: 16 / 12),
      );

  factory AppType.android() => const AppType(
        large: TextStyle(fontSize: 28, height: 36 / 28, fontWeight: FontWeight.w400),
        t1: TextStyle(fontSize: 28, height: 36 / 28, fontWeight: FontWeight.w400),
        t2: TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w400),
        t3: TextStyle(fontSize: 22, height: 28 / 22, fontWeight: FontWeight.w400),
        head: TextStyle(fontSize: 16, height: 24 / 16, fontWeight: FontWeight.w500, letterSpacing: 0.15),
        body: TextStyle(fontSize: 16, height: 24 / 16, letterSpacing: 0.5),
        call: TextStyle(fontSize: 16, height: 24 / 16, letterSpacing: 0.15),
        sub: TextStyle(fontSize: 14, height: 20 / 14, letterSpacing: 0.25),
        foot: TextStyle(fontSize: 12, height: 16 / 12, letterSpacing: 0.4),
        cap: TextStyle(fontSize: 12, height: 16 / 12, letterSpacing: 0.4),
      );

  final TextStyle large, t1, t2, t3, head, body, call, sub, foot, cap;

  @override
  AppType copyWith() => this;

  @override
  AppType lerp(ThemeExtension<AppType>? other, double t) => other is AppType && t >= .5 ? other : this;
}
