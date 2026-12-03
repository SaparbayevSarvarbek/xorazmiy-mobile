import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/providers.dart';
import 'core/restart.dart';
import 'core/storage/prefs.dart';
import 'core/storage/token_store.dart';

/// Ishga tushirish tartibi: xato ushlagichlar → sozlamalar (birinchi kadr to'g'ri mavzu/tilda) → ilova.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  WidgetsBinding.instance.platformDispatcher.onError = (error, stack) {
    debugPrint('Ushlanmagan xato: $error\n$stack');
    return true;
  };

  final prefs = await AppPrefs.load();
  final tokens = TokenStore();

  runApp(AppRoot(prefs: prefs, tokens: tokens));
}

/// Kompozitsiya ildizi. Chiqishda [restartApp] butun provayder konteynerini yangisiga almashtiradi.
class AppRoot extends StatefulWidget {
  const AppRoot({super.key, required this.prefs, required this.tokens});

  final AppPrefs prefs;
  final TokenStore tokens;

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  Key _scope = UniqueKey();

  @override
  void initState() {
    super.initState();
    restartApp = () {
      if (mounted) setState(() => _scope = UniqueKey());
    };
  }

  @override
  void dispose() {
    restartApp = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      key: _scope,
      overrides: [
        prefsProvider.overrideWithValue(widget.prefs),
        tokenStoreProvider.overrideWithValue(widget.tokens),
      ],
      // So'rov xatolari ekranda "Qayta urinish" bilan ko'rsatiladi — avtomatik takrorlash o'chirilgan
      retry: (retryCount, error) => null,
      child: const SchoolApp(),
    );
  }
}
