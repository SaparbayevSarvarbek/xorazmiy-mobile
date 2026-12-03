import 'dart:io' show Platform;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/json.dart';
import '../../core/providers.dart';

/// Kirish oqimi holati (sahifalar orasida xotirada): telefon, challenge, qadam tokeni.
class LoginFlow {
  const LoginFlow({this.phone, this.challenge = const {}, this.at, this.stepToken, this.reset = false});

  /// "901234567"
  final String? phone;
  final Json challenge;

  /// Challenge olingan vaqt — qayta yuborish taymeri shundan hisoblanadi.
  final DateTime? at;
  final String? stepToken;

  /// Parolni tiklash oqimi (kod → yangi parol).
  final bool reset;

  String get challengeId => challenge.str('challenge_id');
  String? get channel => challenge.strN('channel');
  int get resendIn => challenge.integer('resend_in', 60);
  bool get smsAvailable => challenge.flag('sms_available', true);
  String? get debugCode => challenge.strN('debug_code');
  String? get telegramLink => challenge.strN('telegram_link');

  String get fullPhone => '+998${phone ?? ''}';

  LoginFlow copyWith({String? phone, Json? challenge, DateTime? at, String? stepToken, bool? reset}) => LoginFlow(
        phone: phone ?? this.phone,
        challenge: challenge ?? this.challenge,
        at: at ?? this.at,
        stepToken: stepToken ?? this.stepToken,
        reset: reset ?? this.reset,
      );
}

final loginFlowProvider = NotifierProvider<LoginFlowController, LoginFlow>(LoginFlowController.new);

class LoginFlowController extends Notifier<LoginFlow> {
  @override
  LoginFlow build() => const LoginFlow();

  String get _platform => Platform.isIOS ? 'ios' : 'android';

  /// Telefon → kod yuborish (yoki parolni tiklash).
  Future<LoginFlow> start(String phoneDigits, {bool reset = false}) async {
    final api = ref.read(apiProvider);
    final body = {'phone': '+998$phoneDigits', 'platform': _platform};
    final c = asJson(await api.public('POST', reset ? 'auth/password/reset/' : 'auth/phone/', body: body));
    state = LoginFlow(phone: phoneDigits, challenge: c, at: DateTime.now(), reset: reset);
    return state;
  }

  Future<LoginFlow> resend({required String channel}) async {
    final c = asJson(
      await ref.read(apiProvider).public('POST', 'auth/code/resend/', body: {'challenge_id': state.challengeId, 'channel': channel}),
    );
    state = state.copyWith(challenge: c, at: DateTime.now());
    return state;
  }

  /// Challenge holati (Telegram bot ulanishini kutish).
  Future<LoginFlow> poll() async {
    final c = asJson(await ref.read(apiProvider).public('GET', 'auth/challenge/${state.challengeId}/'));
    state = state.copyWith(challenge: c);
    return state;
  }

  /// Kodni tekshirish: tokenlar yoki keyingi qadam (`password` / `new_password`).
  Future<Json> verify(String code) async {
    final r = asJson(
      await ref.read(apiProvider).public('POST', 'auth/code/verify/', body: {'challenge_id': state.challengeId, 'code': code}),
    );
    if (r.strN('step_token') != null) state = state.copyWith(stepToken: r.str('step_token'));
    return r;
  }

  Future<Json> staffPassword(String password) async => asJson(
        await ref.read(apiProvider).public('POST', 'auth/password/', body: {'step_token': state.stepToken, 'password': password}),
      );

  Future<Json> student(String login, String password) async {
    final r = asJson(await ref.read(apiProvider).public('POST', 'auth/student/', body: {'login': login, 'password': password}));
    if (r.strN('step_token') != null) state = LoginFlow(stepToken: r.str('step_token'));
    return r;
  }

  Future<Json> setPassword(String password) async => asJson(
        await ref
            .read(apiProvider)
            .public('POST', 'auth/password/set/', body: {'step_token': state.stepToken, 'new_password': password}),
      );

  void clear() => state = const LoginFlow();
}
