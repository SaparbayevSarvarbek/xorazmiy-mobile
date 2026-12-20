import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/providers.dart';
import '../../core/ui/ui.dart';
import 'data.dart';
import 'labels.dart';
import 'models.dart';

/// Baholar (M-PAR-06, M-STD-03): chorak tanlovi, o'rtacha, fanlar ro'yxati.
class GradesTab extends ConsumerStatefulWidget {
  const GradesTab({super.key, this.header});

  final Widget? header;

  @override
  ConsumerState<GradesTab> createState() => _GradesTabState();
}

class _GradesTabState extends ConsumerState<GradesTab> {
  int? _period;

  @override
  Widget build(BuildContext context) {
    final student = ref.watch(subjectStudentProvider);
    return AppPage(
      title: context.t('Baholar', 'Оценки'),
      root: true,
      header: widget.header,
      onRefresh: () async {
        final s = student.value;
        if (s != null) {
          ref.invalidate(progressProvider(s.id));
          await ref.read(progressProvider(s.id).future);
        }
      },
      children: asyncChildren(
        student,
        onRetry: () => ref.invalidate(subjectStudentProvider),
        data: (s) {
          if (s == null) {
            return [EmptyState(icon: Icons.person_off_outlined, title: context.t("O'quvchi topilmadi", 'Ученик не найден'))];
          }
          final progress = ref.watch(progressProvider(s.id));
          return asyncChildren(
            progress,
            onRetry: () => ref.invalidate(progressProvider(s.id)),
            data: (subjects) => _content(context, s, subjects),
          );
        },
      ),
    );
  }

  List<Widget> _content(BuildContext context, Child s, List<SubjectProgress> subjects) {
    if (subjects.isEmpty) {
      return [
        EmptyState(
          icon: Icons.menu_book_outlined,
          title: context.t("Hali baho yo'q", 'Оценок пока нет'),
          text: context.t("O'qituvchi baho qo'yganda shu yerda ko'rinadi", 'Здесь появятся оценки от учителей'),
        ),
      ];
    }
    final periods = <int>{for (final sp in subjects) for (final p in sp.periods) p.period}.toList()..sort();
    // Joriy chorak — o'rtachasi bor oxirgi chorak
    final current = periods.lastWhere(
      (p) => subjects.any((sp) => sp.period(p)?.average != null),
      orElse: () => periods.isEmpty ? 1 : periods.first,
    );
    final period = _period ?? current;
    final avgs = [for (final sp in subjects) sp.period(period)?.average].whereType<double>().toList();
    final overall = avgs.isEmpty ? null : avgs.reduce((a, b) => a + b) / avgs.length;
    final total = subjects.fold<int>(0, (a, sp) => a + sp.count);
    return [
      if (periods.length > 1)
        Segmented<int>(
          items: [for (final p in periods.take(4)) (p, Labels.period(p))],
          value: period,
          onChanged: (p) => setState(() => _period = p),
        ),
      HeroCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${Labels.period(period)} · ${context.t("o'rtacha", 'средний балл')}',
                    style: context.ty.sub.copyWith(color: context.c.label2),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Fmt.decimal(overall),
                    style: TextStyle(
                      fontSize: 48,
                      height: 1.1,
                      fontWeight: FontWeight.w700,
                      color: GradeChip.toneOf(overall).fg(context),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(context.t('$total ta baho', '$total оценок'), style: context.ty.head),
                Text(context.t('${subjects.length} ta fan', 'предметов: ${subjects.length}'), style: context.ty.sub.copyWith(color: context.c.label2)),
              ],
            ),
          ],
        ),
      ),
      InsetGroup(
        header: context.t('Fanlar', 'Предметы'),
        children: [
          for (final sp in subjects)
            ListRow(
              title: sp.subject,
              subtitle: context.t('${sp.count} ta baho', 'оценок: ${sp.count}'),
              trailing: _Avg(sp.period(period)?.average),
              onTap: () => context.push('/subject/${s.id}/${sp.groupId}'),
            ),
        ],
      ),
    ];
  }
}

class _Avg extends StatelessWidget {
  const _Avg(this.value);
  final double? value;

  @override
  Widget build(BuildContext context) => Text(
        Fmt.decimal(value),
        style: context.ty.head.copyWith(
          color: value == null ? context.c.label3 : (value! < 3.5 ? context.c.warn : context.c.label),
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
}

typedef _SubjectKey = ({int student, int group});

/// Fan bo'yicha baholar ro'yxati: jurnal (o'qituvchi ruxsati bo'lsa) yoki choraklar xulosasi.
final _subjectProvider = FutureProvider.family<SubjectProgress?, _SubjectKey>((ref, k) async {
  final list = await ref.watch(progressProvider(k.student).future);
  for (final s in list) {
    if (s.groupId == k.group) return s;
  }
  return null;
});

/// O'quvchining fan bo'yicha alohida baholari (jurnal kataklari). Ruxsat bo'lmasa — bo'sh ro'yxat.
final _marksProvider = FutureProvider.family<List<({DateTime date, int value, String comment})>, _SubjectKey>((ref, k) async {
  try {
    final j = await ref.read(apiProvider).getJson('grades/journal/', query: {'group': k.group});
    final cells = j.obj('cells').objN('${k.student}') ?? const <String, dynamic>{};
    final out = <({DateTime date, int value, String comment})>[];
    cells.forEach((date, v) {
      final m = asJson(v);
      final d = DateTime.tryParse(date);
      final val = m.intN('value');
      if (d != null && val != null) out.add((date: d, value: val, comment: m.str('comment')));
    });
    out.sort((a, b) => b.date.compareTo(a.date));
    return out;
  } on Exception {
    return const [];
  }
});

/// Fan tafsiloti (M-PAR-07, M-STD-03): o'rtacha, trend, choraklar, baholar.
class SubjectScreen extends ConsumerWidget {
  const SubjectScreen({super.key, required this.studentId, required this.groupId});

  final int studentId;
  final int groupId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (student: studentId, group: groupId);
    final value = ref.watch(_subjectProvider(key));
    final marks = ref.watch(_marksProvider(key));
    return AppPage(
      title: value.value?.subject ?? context.t('Fan', 'Предмет'),
      onRefresh: () async {
        ref.invalidate(progressProvider(studentId));
        ref.invalidate(_marksProvider(key));
      },
      children: asyncChildren(
        value,
        skeleton: SkeletonKind.detail,
        onRetry: () => ref.invalidate(progressProvider(studentId)),
        data: (sp) {
          if (sp == null) return [EmptyState(icon: Icons.search_off, title: context.t('Fan topilmadi', 'Предмет не найден'))];
          final withAvg = sp.periods.where((p) => p.average != null).toList();
          final cur = withAvg.isEmpty ? null : withAvg.last;
          final (trendText, trendTone) = switch (sp.trend) {
            'up' => (context.t("O'smoqda", 'Растёт'), Tone.ok),
            'down' => (context.t('Pasaymoqda', 'Снижается'), Tone.warn),
            _ => (context.t('Barqaror', 'Стабильно'), Tone.neutral),
          };
          return [
            HeroCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cur == null
                              ? context.t("O'rtacha", 'Средний балл')
                              : '${context.t("O'rtacha", 'Средний балл')} · ${Labels.period(cur.period)}',
                          style: context.ty.sub.copyWith(color: context.c.label2),
                        ),
                        Text(
                          Fmt.decimal(cur?.average),
                          style: TextStyle(fontSize: 44, fontWeight: FontWeight.w700, color: GradeChip.toneOf(cur?.average).fg(context)),
                        ),
                      ],
                    ),
                  ),
                  if (sp.count > 1) StatusText(trendText, trendTone),
                ],
              ),
            ),
            InsetGroup(
              header: context.t('Choraklar', 'Четверти'),
              children: [
                for (final p in sp.periods)
                  ListRow(
                    title: Labels.period(p.period),
                    subtitle: p.finalGrade != null ? context.t('Chorak bahosi qo\'yilgan', 'Итоговая выставлена') : null,
                    value: p.average == null ? context.t("Baho yo'q", 'Нет оценок') : null,
                    trailing: p.average == null ? null : GradeChip(p.finalGrade ?? p.average),
                  ),
              ],
            ),
            ...asyncChildren(
              marks,
              data: (list) => list.isEmpty
                  ? <Widget>[]
                  : [
                      InsetGroup(
                        header: context.t('Baholar', 'Оценки'),
                        indent: 60,
                        children: [
                          for (final m in list.take(40))
                            ListRow(
                              leading: GradeChip(m.value),
                              title: Fmt.relativeDay(m.date),
                              subtitle: m.comment.isEmpty ? null : m.comment,
                              subtitleLines: 3,
                            ),
                        ],
                      ),
                    ],
            ),
          ];
        },
      ),
    );
  }
}
