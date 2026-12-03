import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'api/api_client.dart';
import 'config.dart';
import 'storage/prefs.dart';
import 'storage/token_store.dart';

/// Kompozitsiya ildizi `main()` da yaratadi va `ProviderScope(overrides: ...)` bilan beradi.
final prefsProvider = Provider<AppPrefs>((ref) => throw UnimplementedError('prefsProvider main() da beriladi'));

final tokenStoreProvider = Provider<TokenStore>((ref) => throw UnimplementedError('tokenStoreProvider main() da beriladi'));

final apiProvider = Provider<ApiClient>((ref) {
  final api = ApiClient(baseUrl: AppConfig.apiUrl, tokens: ref.watch(tokenStoreProvider), prefs: ref.watch(prefsProvider));
  ref.onDispose(api.offlineSince.dispose);
  return api;
});
