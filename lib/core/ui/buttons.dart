import 'package:flutter/material.dart';

import 'ext.dart';

enum ButtonKind { primary, secondary, tertiary, danger }

/// Tugma: iOS 50pt radius 12, Android 48dp pill. Yorliq — fe'l + ot ("To'lovni qayd etish").
class AppButton extends StatelessWidget {
  const AppButton(
    this.label, {
    super.key,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.icon,
    this.busy = false,
    this.expand = true,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final ButtonKind kind;
  final IconData? icon;

  /// So'rov ketayotganda: aylanuvchi belgi, bosib bo'lmaydi.
  final bool busy;
  final bool expand;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final action = busy ? null : onPressed;
    final fg = switch (kind) {
      ButtonKind.primary || ButtonKind.danger => Colors.white,
      _ => c.accentText,
    };
    final child = busy
        ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: fg))
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 20), const SizedBox(width: 8)],
              Flexible(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis)),
            ],
          );
    final size = compact ? Size(0, context.ios ? 36 : 40) : Size(expand ? double.infinity : 0, context.m.buttonHeight);
    final pad = compact ? const EdgeInsets.symmetric(horizontal: 16) : const EdgeInsets.symmetric(horizontal: 20);
    final Widget btn = switch (kind) {
      ButtonKind.primary => FilledButton(
          onPressed: action,
          style: FilledButton.styleFrom(minimumSize: size, padding: pad),
          child: child,
        ),
      ButtonKind.danger => FilledButton(
          onPressed: action,
          style: FilledButton.styleFrom(minimumSize: size, padding: pad, backgroundColor: c.bad, foregroundColor: Colors.white),
          child: child,
        ),
      ButtonKind.secondary => OutlinedButton(
          onPressed: action,
          style: OutlinedButton.styleFrom(minimumSize: size, padding: pad),
          child: child,
        ),
      ButtonKind.tertiary => TextButton(
          onPressed: action,
          style: TextButton.styleFrom(minimumSize: size, padding: pad),
          child: child,
        ),
    };
    return Semantics(button: true, enabled: action != null, label: busy ? label : null, child: btn);
  }
}

/// Pastdagi asosiy amal paneli (`.footbar`).
class FooterBar extends StatelessWidget {
  const FooterBar({super.key, required this.children, this.hint});

  final List<Widget> children;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return DecoratedBox(
      decoration: BoxDecoration(color: c.canvas, border: Border(top: BorderSide(color: c.sep, width: 0.5))),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (hint != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(hint!, textAlign: TextAlign.center, style: context.ty.foot.copyWith(color: c.label3)),
                ),
              if (children.length == 1)
                children.first
              else
                Row(
                  children: [
                    for (var i = 0; i < children.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: children[i]),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Tezkor amallar qatori: 56px doira tugmalar va yorliq.
class QuickActions extends StatelessWidget {
  const QuickActions({super.key, required this.items});

  final List<QuickAction> items;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Row(
      children: [
        for (final a in items)
          Expanded(
            child: Semantics(
              button: true,
              label: a.label,
              child: InkWell(
                onTap: a.onTap,
                borderRadius: BorderRadius.circular(16),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(color: c.cell, shape: BoxShape.circle),
                        child: Icon(a.icon, color: c.accentText),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        a.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.ty.foot.copyWith(color: c.label, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class QuickAction {
  const QuickAction(this.icon, this.label, this.onTap);
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}
