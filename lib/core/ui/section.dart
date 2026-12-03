import 'package:flutter/material.dart';

import 'ext.dart';

/// Inset guruhlangan ro'yxat (`.list`): radius iOS 12 / Android 16, chegarasiz, ajratgich matn boshidan.
class InsetGroup extends StatelessWidget {
  const InsetGroup({
    super.key,
    required this.children,
    this.header,
    this.actionLabel,
    this.onAction,
    this.footer,
    this.indent = 16,
  });

  final List<Widget> children;
  final String? header;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? footer;

  /// Ajratgich chap chekkasi: ikonkali qatorlarda 60.
  final double indent;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final items = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) items.add(Divider(height: 0.5, thickness: 0.5, indent: indent, color: c.sep));
      items.add(children[i]);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (header != null) GroupHeader(header!, actionLabel: actionLabel, onAction: onAction),
        Material(
          color: c.cell,
          borderRadius: BorderRadius.circular(context.m.groupRadius),
          clipBehavior: Clip.antiAlias,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: items),
        ),
        if (footer != null) GroupFooter(footer!),
      ],
    );
  }
}

/// Guruh sarlavhasi (sentence case) va ixtiyoriy havola ("Hammasi").
class GroupHeader extends StatelessWidget {
  const GroupHeader(this.title, {super.key, this.actionLabel, this.onAction});

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 0, 6),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title, style: context.ty.head.copyWith(fontWeight: FontWeight.w600)),
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(minimumSize: const Size(48, 32), padding: const EdgeInsets.symmetric(horizontal: 8)),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class GroupFooter extends StatelessWidget {
  const GroupFooter(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Text(text, style: context.ty.foot.copyWith(color: context.c.label3)),
      );
}

/// Hero/xulosa kartochkasi (`.mcard`): faqat haqiqiy asosiy blok uchun, chegara va soyasiz.
class HeroCard extends StatelessWidget {
  const HeroCard({super.key, required this.child, this.onTap, this.color, this.padding = const EdgeInsets.all(16)});

  final Widget child;
  final VoidCallback? onTap;
  final Color? color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? context.c.cell,
        borderRadius: BorderRadius.circular(context.m.groupRadius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}
