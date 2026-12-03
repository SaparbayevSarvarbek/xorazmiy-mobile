import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../api/api_error.dart';
import '../l10n/l10n.dart';
import 'buttons.dart';
import 'ext.dart';
import 'fields.dart';

/// Butun ilova uchun yagona snackbar joyi (DEC-22: barcha xatolar snackbarda).
final scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

abstract final class Snack {
  static void error(String message, {String? actionLabel, VoidCallback? onAction}) =>
      _show(message, Icons.error_outline, const Duration(milliseconds: 4500), actionLabel, onAction);

  static void ok(String message, {String? actionLabel, VoidCallback? onAction}) =>
      _show(message, Icons.check_circle_outline, const Duration(milliseconds: 3200), actionLabel, onAction);

  static void info(String message, {IconData icon = Icons.info_outline}) =>
      _show(message, icon, const Duration(milliseconds: 3200), null, null);

  static void _show(String message, IconData icon, Duration d, String? actionLabel, VoidCallback? onAction) {
    final m = scaffoldMessengerKey.currentState;
    if (m == null) return;
    m
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: d,
          content: Semantics(
            liveRegion: true,
            child: Row(
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(message)),
              ],
            ),
          ),
          action: actionLabel != null && onAction != null ? SnackBarAction(label: actionLabel, onPressed: onAction) : null,
        ),
      );
  }
}

/// Amalni bajarish: xato bo'lsa snackbarda ko'rsatiladi va `null` qaytadi.
Future<T?> runAction<T>(Future<T> Function() action, {String? success}) async {
  try {
    final r = await action();
    if (success != null) Snack.ok(success);
    return r;
  } on Object catch (e) {
    Snack.error(errorText(e));
    return null;
  }
}

/// Tasdiqlash: faqat qaytarib bo'lmaydigan amallar uchun. Oqibat matnda aniq aytiladi.
Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  String? message,
  required String confirmLabel,
  bool destructive = false,
}) async {
  final cancel = L.tr('Bekor qilish', 'Отмена');
  if (context.ios) {
    final r = await showCupertinoDialog<bool>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: Text(title),
        content: message == null ? null : Text(message),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(ctx, false), child: Text(cancel)),
          CupertinoDialogAction(
            isDefaultAction: !destructive,
            isDestructiveAction: destructive,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return r ?? false;
  }
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: message == null ? null : Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(cancel)),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: destructive ? TextButton.styleFrom(foregroundColor: ctx.c.bad) : null,
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// Pastdan chiquvchi panel (sheet) sarlavha bilan.
Future<T?> showAppSheet<T>(BuildContext context, {String? title, String? subtitle, required Widget Function(BuildContext) builder}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(title, style: ctx.ty.t3, textAlign: ctx.ios ? TextAlign.center : TextAlign.start),
              ),
            if (subtitle != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  subtitle,
                  style: ctx.ty.sub.copyWith(color: ctx.c.label2),
                  textAlign: ctx.ios ? TextAlign.center : TextAlign.start,
                ),
              ),
            const SizedBox(height: 8),
            builder(ctx),
          ],
        ),
      ),
    ),
  );
}

/// Bitta variantni tanlash (sheet ichida ro'yxat).
Future<T?> pickOption<T>(
  BuildContext context, {
  required String title,
  required List<({T value, String label, String? sub})> options,
  T? selected,
  String? footer,
}) {
  return showAppSheet<T>(
    context,
    title: title,
    builder: (ctx) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: ctx.c.cell,
          borderRadius: BorderRadius.circular(ctx.m.groupRadius),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              for (var i = 0; i < options.length; i++) ...[
                if (i > 0) Divider(height: 0.5, indent: 16, color: ctx.c.sep),
                InkWell(
                  onTap: () => Navigator.pop(ctx, options[i].value),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: ctx.m.rowHeight),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(options[i].label, style: ctx.ty.body),
                                if (options[i].sub != null)
                                  Text(options[i].sub!, style: ctx.ty.sub.copyWith(color: ctx.c.label2)),
                              ],
                            ),
                          ),
                          if (options[i].value == selected) Icon(Icons.check, color: ctx.c.accentText),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (footer != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 10, 4, 0),
            child: Text(footer, style: ctx.ty.foot.copyWith(color: ctx.c.label3)),
          ),
      ],
    ),
  );
}

/// Matn kiritish (sabab, izoh): kamida [minLength] belgi.
Future<String?> promptText(
  BuildContext context, {
  required String title,
  String? message,
  required String label,
  String? hint,
  required String confirmLabel,
  int minLength = 1,
  int maxLines = 3,
  String initial = '',
  bool destructive = false,
}) {
  final ctrl = TextEditingController(text: initial);
  return showAppSheet<String>(
    context,
    title: title,
    subtitle: message,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final ok = ctrl.text.trim().length >= minLength;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              controller: ctrl,
              label: label,
              hint: hint,
              maxLines: maxLines,
              minLines: maxLines > 1 ? 2 : 1,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            AppButton(
              confirmLabel,
              kind: destructive ? ButtonKind.danger : ButtonKind.primary,
              onPressed: ok ? () => Navigator.pop(ctx, ctrl.text.trim()) : null,
            ),
          ],
        );
      },
    ),
  ).whenComplete(() => Future<void>.delayed(const Duration(milliseconds: 500), ctrl.dispose));
}

/// Sana tanlash.
Future<DateTime?> pickDate(BuildContext context, {DateTime? initial, DateTime? first, DateTime? last}) {
  final now = DateTime.now();
  return showDatePicker(
    context: context,
    initialDate: initial ?? now,
    firstDate: first ?? DateTime(now.year - 1),
    lastDate: last ?? DateTime(now.year + 1, 12, 31),
  );
}

/// Sana va vaqt tanlash (uchrashuv).
Future<DateTime?> pickDateTime(BuildContext context, {DateTime? initial}) async {
  final d = await pickDate(context, initial: initial, first: DateTime.now());
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial ?? DateTime.now()));
  if (t == null) return null;
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}
