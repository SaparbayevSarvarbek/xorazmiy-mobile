import 'package:flutter/material.dart';

import '../format.dart';
import 'ext.dart';

/// Ro'yxat qatori (`.li`): ikonka/avatar, sarlavha, izoh, o'ngda qiymat yoki holat, chevron.
class ListRow extends StatelessWidget {
  const ListRow({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.value,
    this.trailing,
    this.onTap,
    this.chevron,
    this.selected,
    this.titleStyle,
    this.subtitleLines = 1,
    this.enabled = true,
    this.semanticLabel,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;

  /// O'ngdagi qiymat matni (ikkilamchi rangda).
  final String? value;

  /// O'ngdagi vidjet (holat, baho, hisoblagich).
  final Widget? trailing;
  final VoidCallback? onTap;

  /// `null` — bosiladigan qatorda avtomatik.
  final bool? chevron;

  /// `true/false` — tanlov ro'yxati (belgi ko'rsatiladi).
  final bool? selected;
  final TextStyle? titleStyle;
  final int subtitleLines;
  final bool enabled;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final showChevron = (chevron ?? (onTap != null && selected == null));
    final content = ConstrainedBox(
      constraints: BoxConstraints(minHeight: context.m.rowHeight),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 10, showChevron ? 8 : 16, 10),
        child: Row(
          children: [
            if (leading != null) ...[leading!, const SizedBox(width: 12)],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle ?? context.ty.body.copyWith(color: enabled ? c.label : c.label3),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: subtitleLines,
                      overflow: TextOverflow.ellipsis,
                      style: context.ty.sub.copyWith(color: c.label2),
                    ),
                  ],
                ],
              ),
            ),
            if (value != null) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 180),
                child: Text(
                  value!,
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.ty.body.copyWith(color: c.label2),
                ),
              ),
            ],
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
            if (selected == true) ...[const SizedBox(width: 8), Icon(Icons.check, color: c.accentText, size: 22)],
            if (showChevron) ...[
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: c.label3, size: 22),
            ],
          ],
        ),
      ),
    );
    if (onTap == null || !enabled) return Semantics(label: semanticLabel, child: content);
    return Semantics(
      button: true,
      label: semanticLabel,
      child: InkWell(onTap: onTap, child: content),
    );
  }
}

/// Qator boshidagi ikonka: iOS — 30px rangli plitka, Android — 40px tonal doira.
class RowIcon extends StatelessWidget {
  const RowIcon(this.icon, {super.key, this.tone = Tone.accent});

  final IconData icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    if (context.ios) {
      return Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(color: tone == Tone.neutral ? context.c.label3 : tone.fg(context), borderRadius: BorderRadius.circular(7)),
        child: Icon(icon, size: 18, color: Colors.white),
      );
    }
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: tone.bg(context), shape: BoxShape.circle),
      child: Icon(icon, size: 22, color: tone.fg(context)),
    );
  }
}

/// Ism bosh harflari bilan avatar (rasm bo'lsa — rasm).
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 40, this.photoUrl});

  final String name;
  final double size;
  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: c.avatarBg,
      foregroundImage: photoUrl != null ? NetworkImage(photoUrl!) : null,
      child: Text(
        Fmt.initials(name),
        style: TextStyle(fontSize: size * 0.38, fontWeight: FontWeight.w600, color: c.avatarFg),
      ),
    );
  }
}
