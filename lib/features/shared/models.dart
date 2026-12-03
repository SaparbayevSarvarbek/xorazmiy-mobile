import '../../core/format.dart';
import '../../core/json.dart';

/// Farzand (`GET /me/children/`).
class Child {
  const Child({required this.id, required this.fullName, this.photo, this.className, this.branch});

  factory Child.fromJson(Json j) => Child(
        id: j.integer('id'),
        fullName: j.str('full_name'),
        photo: j.strN('photo'),
        className: j.strN('class_name'),
        branch: j.intN('branch'),
      );

  final int id;
  final String fullName;
  final String? photo;
  final String? className;
  final int? branch;

  String get firstName => Fmt.firstName(fullName);
}

/// Dars (`GET /me/schedule/` → `lessons[]`).
class Lesson {
  const Lesson({
    required this.lessonId,
    required this.number,
    required this.start,
    required this.end,
    required this.groupId,
    required this.group,
    this.className,
    required this.subject,
    this.teacherId,
    required this.teacher,
    this.room,
    required this.status,
    this.substituted = false,
  });

  factory Lesson.fromJson(Json j) => Lesson(
        lessonId: j.integer('lesson_id'),
        number: j.integer('number'),
        start: j.str('start'),
        end: j.str('end'),
        groupId: j.integer('group_id'),
        group: j.str('group'),
        className: j.strN('class_name'),
        subject: j.str('subject'),
        teacherId: j.intN('teacher_id'),
        teacher: j.str('teacher'),
        room: j.strN('room'),
        status: j.str('status', 'normal'),
        substituted: j.intN('original_teacher_id') != null && j.intN('original_teacher_id') != j.intN('teacher_id'),
      );

  final int lessonId;
  final int number;
  final String start;
  final String end;
  final int groupId;
  final String group;
  final String? className;
  final String subject;
  final int? teacherId;
  final String teacher;
  final String? room;

  /// `normal` | `cancelled` | `changed` …
  final String status;
  final bool substituted;

  bool get cancelled => status == 'cancelled';

  /// Shu daqiqada davom etayotgan dars.
  bool isNow(DateTime day, DateTime now) {
    if (!Fmt.isSameDay(day, now)) return false;
    final s = Fmt.atTime(day, start), e = Fmt.atTime(day, end);
    return !now.isBefore(s) && now.isBefore(e);
  }

  bool isOver(DateTime day, DateTime now) => now.isAfter(Fmt.atTime(day, end));
}

class DaySchedule {
  const DaySchedule(this.date, this.lessons);
  final DateTime date;
  final List<Lesson> lessons;
}

/// Uy vazifasi.
class Homework {
  const Homework({
    required this.id,
    required this.groupId,
    required this.groupName,
    required this.subject,
    required this.title,
    required this.description,
    required this.assignedOn,
    required this.dueDate,
    this.attachment,
  });

  factory Homework.fromJson(Json j) => Homework(
        id: j.integer('id'),
        groupId: j.integer('group'),
        groupName: j.str('group_name'),
        subject: j.str('subject'),
        title: j.str('title'),
        description: j.str('description'),
        assignedOn: j.date('assigned_on') ?? DateTime.now(),
        dueDate: j.date('due_date') ?? DateTime.now(),
        attachment: j.strN('attachment'),
      );

  final int id;
  final int groupId;
  final String groupName;
  final String subject;
  final String title;
  final String description;
  final DateTime assignedOn;
  final DateTime dueDate;
  final String? attachment;

  bool get overdue => Fmt.dateOnly(dueDate).isBefore(Fmt.dateOnly(DateTime.now()));
}

/// Fan bo'yicha o'zlashtirish (`GET /grades/students/{id}/` → `subjects[]`).
class SubjectProgress {
  const SubjectProgress({required this.groupId, required this.subject, required this.periods, this.trend, required this.count});

  factory SubjectProgress.fromJson(Json j) => SubjectProgress(
        groupId: j.integer('group_id'),
        subject: j.str('subject'),
        periods: j
            .list('periods')
            .map((p) => PeriodGrade(p.integer('period'), p.dbl('average'), p.dbl('final')))
            .toList(),
        trend: j.strN('trend'),
        count: j.integer('count'),
      );

  final int groupId;
  final String subject;
  final List<PeriodGrade> periods;

  /// `up` | `down` | `flat` | null
  final String? trend;
  final int count;

  PeriodGrade? period(int n) {
    for (final p in periods) {
      if (p.period == n) return p;
    }
    return null;
  }
}

class PeriodGrade {
  const PeriodGrade(this.period, this.average, this.finalGrade);
  final int period;
  final double? average;
  final double? finalGrade;
}

/// Kirish/chiqish hodisasi (NFC).
class AccessEvent {
  const AccessEvent({required this.at, required this.inbound, this.late, required this.branch, this.manual = false});

  factory AccessEvent.fromJson(Json j) => AccessEvent(
        at: j.date('at') ?? DateTime.now(),
        inbound: j.str('direction') == 'in',
        late: j['late'] is bool ? j.flag('late') : null,
        branch: j.str('branch'),
        manual: j.flag('manual'),
      );

  final DateTime at;
  final bool inbound;
  final bool? late;
  final String branch;
  final bool manual;
}

class LessonMark {
  const LessonMark({required this.date, required this.time, required this.subject, required this.status, this.note = ''});

  factory LessonMark.fromJson(Json j) => LessonMark(
        date: j.date('date') ?? DateTime.now(),
        time: j.str('time'),
        subject: j.str('subject'),
        status: j.str('status'),
        note: j.str('note'),
      );

  final DateTime date;
  final String time;
  final String subject;

  /// `present` | `absent` | `late` | `excused`
  final String status;
  final String note;
}

class Excuse {
  const Excuse({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.from,
    required this.to,
    required this.reason,
    required this.status,
    required this.submittedBy,
    required this.decisionNote,
  });

  factory Excuse.fromJson(Json j) => Excuse(
        id: j.integer('id'),
        studentId: j.integer('student'),
        studentName: j.str('student_name'),
        from: j.date('date_from') ?? DateTime.now(),
        to: j.date('date_to') ?? DateTime.now(),
        reason: j.str('reason'),
        status: j.str('status'),
        submittedBy: j.str('submitted_by'),
        decisionNote: j.str('decision_note'),
      );

  final int id;
  final int studentId;
  final String studentName;
  final DateTime from;
  final DateTime to;
  final String reason;

  /// `pending` | `approved` | `rejected`
  final String status;
  final String submittedBy;
  final String decisionNote;

  bool covers(DateTime d) {
    final x = Fmt.dateOnly(d);
    return !x.isBefore(Fmt.dateOnly(from)) && !x.isAfter(Fmt.dateOnly(to));
  }
}

/// O'quvchi davomati (`GET /attendance/students/{id}/`).
class StudentAttendance {
  const StudentAttendance(this.events, this.lessons, this.excuses);

  factory StudentAttendance.fromJson(Json j) => StudentAttendance(
        j.list('events').map(AccessEvent.fromJson).toList(),
        j.list('lessons').map(LessonMark.fromJson).toList(),
        j.list('excuses').map(Excuse.fromJson).toList(),
      );

  final List<AccessEvent> events;
  final List<LessonMark> lessons;
  final List<Excuse> excuses;

  /// Kun holati: `excused` | `absent` | `late` | `present` | null (ma'lumot yo'q).
  String? dayStatus(DateTime d) {
    final marks = lessons.where((l) => Fmt.isSameDay(l.date, d)).toList();
    final ins = events.where((e) => e.inbound && Fmt.isSameDay(e.at, d)).toList();
    if (excuses.any((e) => e.status == 'approved' && e.covers(d))) return 'excused';
    if (marks.any((m) => m.status == 'excused')) return 'excused';
    if (marks.isNotEmpty && marks.every((m) => m.status == 'absent') && ins.isEmpty) return 'absent';
    if (marks.any((m) => m.status == 'late') || ins.any((e) => e.late == true)) return 'late';
    if (ins.isNotEmpty || marks.any((m) => m.status == 'present')) return 'present';
    if (marks.any((m) => m.status == 'absent')) return 'absent';
    return null;
  }
}
