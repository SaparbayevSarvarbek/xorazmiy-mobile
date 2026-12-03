import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../api/api_error.dart';
import '../config.dart';
import '../json.dart';
import '../l10n/l10n.dart';
import '../providers.dart';
import '../restart.dart';
import 'models.dart';
import 'workspace.dart';

enum SessionPhase {
  /// Ishga tushish: sessiya va ilova holati tekshirilmoqda (splash).
  booting,

  /// Kirilmagan.
  signedOut,

  /// Bir nechta rejim/rol — tanlash kerak (M-AUTH-09).
  choose,

  /// Ish maydoni tayyor.
  ready,

  /// Bloklangan yoki faol rol yo'q (M-AUTH-08).
  denied,

  /// Texnik ishlar / majburiy yangilash.
  maintenance,
  update,

  /// Ishga tushishda server bilan bog'lanib bo'lmadi va kesh ham yo'q.
  offline,
}

class SessionState {
  const SessionState(this.phase, {this.me, this.access, this.languageChosen = true, this.message, this.deniedKind});

  final SessionPhase phase;
  final Me? me;
  final Access? access;
  final bool languageChosen;
  final String? message;

  /// `blocked` | `norole`
  final String? deniedKind;

  Workspace get workspace => access == null ? Workspace.other : workspaceOf(access!);
}

final sessionProvider = NotifierProvider<SessionController, SessionState>(SessionController.new);

/// Sessiya hayot sikli: ishga tushirish, kirishni yakunlash, rejim/rol tanlash, chiqish.
class SessionController extends Notifier<SessionState> {
  ApiClient get _api => ref.read(apiProvider);

  @override
  SessionState build() {
    _api.onExpired = _expired;
    Future.microtask(boot);
    return const SessionState(SessionPhase.booting);
  }

  bool get _languageChosen => ref.read(prefsProvider).language != null;

  Future<void> boot() async {
    state = SessionState(SessionPhase.booting, languageChosen: _languageChosen);
    // 1) Ilova holati (texnik ishlar / majburiy yangilash). Tarmoq bo'lmasa — o'tkazib yuboramiz.
    try {
      final st = asJson(
        await _api.public('GET', 'app/status/', query: {
          'platform': Platform.isIOS ? 'ios' : 'android',
          'version': AppConfig.appVersion,
        }),
      );
      if (st.flag('maintenance')) {
        state = SessionState(SessionPhase.maintenance, message: st.strN('maintenance_message'));
        return;
      }
      if (st.flag('update_required')) {
        state = SessionState(SessionPhase.update, message: st.strN('min_version'));
        return;
      }
    } on ApiException {
      // oflayn — davom etamiz
    }
    // 2) Saqlangan sessiya
    final tokens = ref.read(tokenStoreProvider);
    await tokens.load();
    if (!tokens.hasSession) {
      state = SessionState(SessionPhase.signedOut, languageChosen: _languageChosen);
      return;
    }
    await _load(fresh: false);
  }

  /// Kod/parol tasdiqlangandan keyin: tokenlarni saqlash va ish maydonini aniqlash.
  Future<void> completeLogin(Json tokensJson) async {
    final tokens = ref.read(tokenStoreProvider);
    await tokens.saveTokens(access: tokensJson.str('access'), refresh: tokensJson.strN('refresh'));
    await tokens.saveContext();
    await _load(fresh: true);
    // Tanlangan tilni profilga yozamiz (server xabarlari va bildirishnomalar shu tilda keladi)
    final me = state.me;
    if (me != null && me.language != L.lang) {
      unawaited(_api.patch('me/', {'language': L.lang}).then((_) {}, onError: (Object _) {}));
    }
  }

  /// Rejim va rolni tanlash (M-AUTH-09) yoki profildan almashtirish.
  Future<void> selectContext({required String mode, String? role}) async {
    await ref.read(tokenStoreProvider).saveContext(mode: mode, role: role);
    await ref.read(prefsProvider).clearUserData();
    await _load(fresh: false, afterChoice: true);
  }

  /// Ruxsatlarni qayta yuklash (masalan, sinf rahbarligi tayinlanganda).
  Future<void> reload() => _load(fresh: false, afterChoice: true);

  Future<void> logout({bool everywhere = false}) async {
    final tokens = ref.read(tokenStoreProvider);
    try {
      if (everywhere) {
        await _api.post('auth/logout-all/');
      } else if (tokens.refresh != null) {
        await _api.post('auth/logout/', {'refresh': tokens.refresh});
      }
    } on ApiException {
      // Server javob bermasa ham qurilmadan chiqamiz
    }
    await _signOut();
  }

  Future<void> _signOut() async {
    await ref.read(tokenStoreProvider).clear();
    await ref.read(prefsProvider).clearUserData();
    if (!ref.mounted) return;
    state = SessionState(SessionPhase.signedOut, languageChosen: _languageChosen);
    // Oldingi foydalanuvchi ma'lumotlari xotirada qolmasligi uchun provayderlar qayta yaratiladi
    final restart = restartApp;
    if (restart != null) Future.microtask(restart);
  }

  void _expired() {
    if (state.phase == SessionPhase.signedOut || state.phase == SessionPhase.booting) return;
    unawaited(_signOut());
  }

  Future<void> _load({required bool fresh, bool afterChoice = false}) async {
    final tokens = ref.read(tokenStoreProvider);
    try {
      final me = Me.fromJson(await _api.getJson('me/', cache: true));
      if (me.blocked) {
        state = SessionState(SessionPhase.denied, me: me, deniedKind: 'blocked');
        return;
      }
      final access = Access.fromJson(await _api.getJson('me/access/', cache: true));
      state = _resolve(me, access, ask: fresh && access.hasChoice && !afterChoice);
      // Faol kontekstni saqlaymiz: keyingi ishga tushishda xuddi shu ish maydoni ochiladi
      if (state.phase == SessionPhase.ready && (tokens.mode != access.mode || tokens.role != access.role)) {
        await tokens.saveContext(mode: access.mode, role: access.mode == 'staff' ? access.role : null, branch: tokens.branch);
      }
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _signOut();
      } else if (e.isForbidden && e.reason == 'account_blocked') {
        state = SessionState(SessionPhase.denied, message: e.message, deniedKind: 'blocked');
      } else if (e.isForbidden && e.reason == 'role_not_active' && afterChoice) {
        // Tanlangan rol endi faol emas — tanlovni tozalab, qayta urinamiz
        await tokens.saveContext();
        await _load(fresh: true);
      } else if (e.isForbidden) {
        state = SessionState(SessionPhase.denied, message: e.message, deniedKind: 'norole');
      } else {
        state = SessionState(SessionPhase.offline, message: e.message);
      }
    }
  }

  SessionState _resolve(Me me, Access access, {required bool ask}) {
    if (access.modes.isEmpty) {
      return SessionState(SessionPhase.denied, me: me, access: access, deniedKind: 'norole', message: access.reasonMessage);
    }
    final needsRole = access.mode == 'staff' && access.role == null;
    if (ask || access.mode == null || needsRole) {
      return SessionState(SessionPhase.choose, me: me, access: access);
    }
    return SessionState(SessionPhase.ready, me: me, access: access);
  }
}
