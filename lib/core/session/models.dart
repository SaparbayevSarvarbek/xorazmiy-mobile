import '../json.dart';

/// Joriy foydalanuvchi (`GET /me/`).
class Me {
  const Me({
    required this.id,
    required this.fullName,
    this.phone,
    this.login,
    required this.language,
    required this.blocked,
    required this.kinds,
    required this.telegramLinked,
    this.staffId,
    required this.mustChangePassword,
  });

  factory Me.fromJson(Json j) => Me(
        id: j.integer('id'),
        fullName: j.str('full_name'),
        phone: j.strN('phone'),
        login: j.strN('login'),
        language: j.str('language', 'uz'),
        blocked: j.str('status') == 'blocked',
        kinds: j.strings('kinds'),
        telegramLinked: j.flag('telegram_linked'),
        staffId: j.intN('staff_id'),
        mustChangePassword: j.flag('must_change_password'),
      );

  final int id;
  final String fullName;
  final String? phone;
  final String? login;
  final String language;
  final bool blocked;

  /// `staff`, `parent`, `student`
  final List<String> kinds;
  final bool telegramLinked;
  final int? staffId;
  final bool mustChangePassword;
}

class RoleRef {
  const RoleRef(this.code, this.name, this.branches);
  final String code;
  final String name;

  /// `null` — barcha filiallar.
  final List<int>? branches;
}

class HomeroomClass {
  const HomeroomClass(this.id, this.name);
  final int id;
  final String name;
}

/// Kirish huquqlari (`GET /me/access/`): rejimlar, rollar, faol kontekst va ruxsatlar.
class Access {
  const Access({
    required this.modes,
    required this.roles,
    this.mode,
    this.role,
    this.branches,
    this.permissions = const {},
    this.reasonCode,
    this.reasonMessage,
    this.homeroom = const [],
  });

  factory Access.fromJson(Json j) {
    final active = j.objN('active');
    final reason = j.objN('reason');
    final perms = <String, ({String level, String scope})>{};
    active?.obj('permissions').forEach((k, v) {
      final m = asJson(v);
      perms[k] = (level: m.str('level'), scope: m.str('scope'));
    });
    return Access(
      modes: j.strings('modes'),
      roles: j
          .list('roles')
          .map((r) => RoleRef(r.str('code'), r.str('name'), r['branches'] is List ? r.ints('branches') : null))
          .toList(),
      mode: active?.strN('mode'),
      role: active?.strN('role'),
      branches: active != null && active['branches'] is List ? active.ints('branches') : null,
      permissions: perms,
      reasonCode: reason?.strN('code'),
      reasonMessage: reason?.strN('message'),
      homeroom: j.list('homeroom').map((c) => HomeroomClass(c.integer('id'), c.str('name'))).toList(),
    );
  }

  final List<String> modes;
  final List<RoleRef> roles;
  final String? mode;
  final String? role;
  final List<int>? branches;
  final Map<String, ({String level, String scope})> permissions;
  final String? reasonCode;
  final String? reasonMessage;
  final List<HomeroomClass> homeroom;

  bool can(String key, {bool edit = false}) {
    final p = permissions[key];
    if (p == null) return false;
    return !edit || p.level == 'edit';
  }

  /// Bir nechta rejim yoki rol — foydalanuvchi tanlashi kerak (M-AUTH-09).
  bool get hasChoice => modes.length > 1 || (modes.contains('staff') && roles.length > 1);
}
