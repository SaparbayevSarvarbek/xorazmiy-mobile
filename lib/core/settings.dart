import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_error.dart';
import 'config.dart';
import 'l10n/l10n.dart';
import 'providers.dart';
import 'session/session.dart';

/// Ilova tili (APP-0.7). Tanlov qurilmada saqlanadi va kirgan bo'lsa profilga ham yoziladi.
final localeProvider = NotifierProvider<LocaleController, Locale>(LocaleController.new);

class LocaleController extends Notifier<Locale> {
  @override
  Locale build() {
    final code = ref.read(prefsProvider).language ?? AppConfig.defaultLocale;
    L.lang = code == 'ru' ? 'ru' : 'uz';
    return Locale(L.lang);
  }

  Future<void> set(String code) async {
    L.lang = code == 'ru' ? 'ru' : 'uz';
    state = Locale(L.lang);
    await ref.read(prefsProvider).setLanguage(L.lang);
    if (ref.read(sessionProvider).me != null) {
      try {
        await ref.read(apiProvider).patch('me/', {'language': L.lang});
      } on ApiException {
        // Keyingi kirishda yana yoziladi
      }
    }
  }
}

/// Mavzu: tizim / yorug' / qorong'i.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(ThemeModeController.new);

class ThemeModeController extends Notifier<ThemeMode> {
  @override
  ThemeMode build() => switch (ref.read(prefsProvider).themeMode) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        _ => ThemeMode.system,
      };

  void set(ThemeMode mode) {
    state = mode;
    unawaited(ref.read(prefsProvider).setThemeMode(mode.name));
  }
}
