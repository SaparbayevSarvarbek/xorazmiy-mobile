import 'models.dart';

/// Pastki menyu va bosh sahifani belgilaydigan ish maydoni (APP-0.8).
enum Workspace { parent, student, teacher, homeroomTeacher, director, operator, finance, other }

Workspace workspaceOf(Access a) {
  switch (a.mode) {
    case 'parent':
      return Workspace.parent;
    case 'student':
      return Workspace.student;
  }
  switch (a.role) {
    case 'TCH':
    case 'CT':
      // DEC-16: o'qituvchi + sinf rahbari — yagona ish maydoni
      return a.homeroom.isNotEmpty ? Workspace.homeroomTeacher : Workspace.teacher;
    case 'GD':
    case 'BD':
      return Workspace.director;
    case 'OPR':
      return Workspace.operator;
    case 'FIN':
      return Workspace.finance;
  }
  return Workspace.other;
}

/// Rol kodi → foydalanuvchiga ko'rinadigan nom (rol nomi backenddan kelmasa).
String modeLabel(String mode, {bool ru = false}) => switch (mode) {
      'parent' => ru ? 'Родитель' : 'Ota-ona',
      'student' => ru ? 'Ученик' : "O'quvchi",
      _ => ru ? 'Сотрудник' : 'Xodim',
    };
