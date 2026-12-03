import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_colors.dart';
import 'palette.dart';

/// Tokenlar → `ThemeData` (APP-0.3). Platforma bo'yicha o'lcham va shrift shkalasi farq qiladi.
abstract final class AppTheme {
  static ThemeData build(Brightness brightness, TargetPlatform platform) {
    final dark = brightness == Brightness.dark;
    final c = dark ? AppColors.dark : AppColors.light;
    final ios = platform == TargetPlatform.iOS;
    final m = ios ? AppMetrics.iosMetrics : AppMetrics.androidMetrics;
    final ty = ios ? AppType.ios() : AppType.android();

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.accent,
      onPrimary: c.onAccent,
      primaryContainer: c.accentSoft,
      onPrimaryContainer: c.accentText,
      secondary: dark ? P.secondary300 : P.secondary600,
      onSecondary: P.n0,
      error: c.bad,
      onError: P.n0,
      errorContainer: c.badSoft,
      onErrorContainer: c.bad,
      surface: c.cell,
      onSurface: c.label,
      onSurfaceVariant: c.label2,
      surfaceContainerLowest: c.cell,
      surfaceContainerLow: c.cell,
      surfaceContainer: c.navBar,
      surfaceContainerHigh: c.elevated,
      surfaceContainerHighest: c.cellPressed,
      outline: dark ? P.n550 : P.n450,
      outlineVariant: c.sep,
      inverseSurface: dark ? P.n50 : P.n900,
      onInverseSurface: dark ? P.n900 : P.n50,
      inversePrimary: dark ? P.primary600 : P.primary300,
      shadow: Colors.black,
      scrim: Colors.black,
    );

    final textTheme = TextTheme(
      displaySmall: ty.large,
      headlineMedium: ty.t1,
      headlineSmall: ty.t2,
      titleLarge: ty.t3,
      titleMedium: ty.head,
      titleSmall: ty.sub.copyWith(fontWeight: FontWeight.w600),
      bodyLarge: ty.body,
      bodyMedium: ty.sub,
      bodySmall: ty.foot,
      labelLarge: ty.head.copyWith(fontSize: ios ? 17 : 14, letterSpacing: ios ? -0.2 : 0.1),
      labelMedium: ty.foot.copyWith(fontWeight: FontWeight.w500),
      labelSmall: ty.cap,
    ).apply(bodyColor: c.label, displayColor: c.label);

    final btnShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(m.buttonRadius));
    final btnSize = WidgetStatePropertyAll(Size(64, m.buttonHeight));
    final btnText = WidgetStatePropertyAll(textTheme.labelLarge);

    final overlay = dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      platform: platform,
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: c.canvas,
      canvasColor: c.canvas,
      dividerColor: c.sep,
      splashFactory: ios ? NoSplash.splashFactory : InkSparkle.splashFactory,
      extensions: [c, m, ty],
      visualDensity: VisualDensity.standard,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: c.canvas,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.label,
        elevation: 0,
        scrolledUnderElevation: ios ? 0 : 2,
        centerTitle: ios,
        systemOverlayStyle: overlay.copyWith(statusBarColor: Colors.transparent),
        titleTextStyle: (ios ? ty.head : ty.t2).copyWith(color: c.label),
        iconTheme: IconThemeData(color: ios ? c.accentText : c.label),
        actionsIconTheme: IconThemeData(color: ios ? c.accentText : c.label2),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: ios ? c.cell : c.navBar,
        indicatorColor: ios ? Colors.transparent : c.indicator,
        surfaceTintColor: Colors.transparent,
        height: ios ? 58 : 80,
        elevation: 0,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => (ios ? ty.cap.copyWith(fontSize: 11) : ty.foot).copyWith(
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? (ios ? c.accentText : c.label) : c.label2,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? (ios ? c.accentText : c.label) : c.label2,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(btnShape),
          minimumSize: btnSize,
          textStyle: btnText,
          elevation: const WidgetStatePropertyAll(0),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          shape: WidgetStatePropertyAll(btnShape),
          minimumSize: btnSize,
          textStyle: btnText,
          foregroundColor: WidgetStatePropertyAll(c.accentText),
          backgroundColor: WidgetStatePropertyAll(ios ? c.accentSoft : Colors.transparent),
          side: WidgetStatePropertyAll(ios ? BorderSide.none : BorderSide(color: scheme.outline)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(c.accentText),
          textStyle: WidgetStatePropertyAll(ty.call.copyWith(fontWeight: FontWeight.w500)),
          minimumSize: const WidgetStatePropertyAll(Size(48, 44)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: ios,
        fillColor: ios ? c.fill : null,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: ios ? 15 : 17),
        border: ios
            ? OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
            : OutlineInputBorder(borderRadius: BorderRadius.circular(4)),
        enabledBorder: ios
            ? OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none)
            : OutlineInputBorder(borderRadius: BorderRadius.circular(4), borderSide: BorderSide(color: scheme.outline)),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ios ? 12 : 4),
          borderSide: BorderSide(color: c.accent, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ios ? 12 : 4),
          borderSide: BorderSide(color: c.bad, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(ios ? 12 : 4),
          borderSide: BorderSide(color: c.bad, width: 2),
        ),
        hintStyle: ty.body.copyWith(color: c.label3),
        labelStyle: ty.body.copyWith(color: c.label2),
        // DEC-22: xato matni maydon ostida emas, snackbarda — maydon faqat qizil chegara oladi
        errorStyle: const TextStyle(height: 0, fontSize: 0),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: dark ? P.n800 : P.n900,
        contentTextStyle: ty.sub.copyWith(color: P.n50),
        actionTextColor: dark ? P.primary300 : P.primary300,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ios ? 14 : 4)),
        insetPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: ios ? c.canvas : c.elevated,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: c.label3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(ios ? 12 : 28))),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.elevated,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ios ? 14 : 28)),
        titleTextStyle: ty.t3.copyWith(color: c.label),
        contentTextStyle: ty.sub.copyWith(color: c.label2),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          textStyle: WidgetStatePropertyAll(ty.sub.copyWith(fontWeight: FontWeight.w500)),
          visualDensity: VisualDensity.compact,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.cell,
        selectedColor: c.accentSoft,
        labelStyle: ty.sub.copyWith(color: c.label),
        side: BorderSide(color: c.sep),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(ios ? 999 : 8)),
        showCheckmark: false,
      ),
      switchTheme: ios
          ? SwitchThemeData(
              trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? c.ok : c.fill),
              thumbColor: const WidgetStatePropertyAll(P.n0),
              trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
            )
          : null,
      progressIndicatorTheme: ProgressIndicatorThemeData(color: c.accent, linearTrackColor: c.fill),
      dividerTheme: DividerThemeData(color: c.sep, thickness: 0.5, space: 0.5),
      listTileTheme: ListTileThemeData(iconColor: c.label2, textColor: c.label),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      cupertinoOverrideTheme: CupertinoThemeData(primaryColor: c.accentText, brightness: brightness),
    );
  }
}
