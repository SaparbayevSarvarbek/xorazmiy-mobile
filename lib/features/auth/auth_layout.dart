import 'package:flutter/material.dart';

import '../../core/ui/ui.dart';

/// Kirish ekranlari andozasi: oq fon, ikonka, sarlavha, izoh, kontent va pastda asosiy amal.
class AuthLayout extends StatelessWidget {
  const AuthLayout({
    super.key,
    required this.icon,
    required this.title,
    this.text,
    required this.children,
    this.footer,
    this.back = true,
    this.actions = const [],
    this.iconTone = Tone.accent,
  });

  final IconData icon;
  final String title;
  final String? text;
  final List<Widget> children;
  final Widget? footer;
  final bool back;
  final List<Widget> actions;
  final Tone iconTone;

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final bg = Theme.of(context).brightness == Brightness.light ? c.cell : c.canvas;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        automaticallyImplyLeading: back,
        actions: actions,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: iconTone.bg(context), borderRadius: BorderRadius.circular(18)),
                    child: Icon(icon, size: 32, color: iconTone.fg(context)),
                  ),
                ),
                const SizedBox(height: 20),
                Semantics(header: true, child: Text(title, style: context.ty.t1)),
                if (text != null) ...[
                  const SizedBox(height: 8),
                  Text(text!, style: context.ty.call.copyWith(color: c.label2)),
                ],
                const SizedBox(height: 28),
                ...children,
              ],
            ),
          ),
          if (footer != null)
            SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: 12),
              child: Padding(padding: const EdgeInsets.fromLTRB(24, 8, 24, 4), child: footer),
            ),
        ],
      ),
    );
  }
}
