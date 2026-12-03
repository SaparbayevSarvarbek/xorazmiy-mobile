import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers.dart';
import 'ext.dart';
import 'states.dart';

/// Sahifa qobig'i.
///
/// - Root tab: iOS — katta sarlavha (scroll'da ingichka sarlavhaga o'tadi), Android — M3 top app bar.
/// - Push ekran: orqaga tugmasi platforma odatida (iOS — markazda sarlavha).
/// - Kontent — guruhlangan kanvasda vertikal ro'yxat; [footer] — pastdagi asosiy amal.
/// - Oflayn bo'lsa yuqorida "Internet yo'q · vaqt" satri.
class AppPage extends ConsumerWidget {
  const AppPage({
    super.key,
    this.title,
    this.subtitle,
    this.root = false,
    this.actions = const [],
    required this.children,
    this.footer,
    this.onRefresh,
    this.header,
    this.surface = false,
    this.gap = 16,
    this.leading,
  });

  final String? title;
  final String? subtitle;
  final bool root;
  final List<Widget> actions;
  final List<Widget> children;
  final Widget? footer;
  final Future<void> Function()? onRefresh;

  /// Root tabda navigatsiya paneli o'rniga o'z sarlavhasi (masalan, farzand almashtirgich).
  final Widget? header;

  /// Oq fon (kirish ekranlari, uzun formalar).
  final bool surface;
  final double gap;
  final Widget? leading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.c;
    final bg = surface && Theme.of(context).brightness == Brightness.light ? c.cell : c.canvas;
    final offline = ref.watch(apiProvider).offlineSince;

    final slivers = <Widget>[
      if (header != null)
        SliverSafeArea(
          bottom: false,
          sliver: SliverToBoxAdapter(child: header),
        )
      else if (title != null)
        _appBar(context, bg),
      SliverToBoxAdapter(
        child: ValueListenableBuilder<DateTime?>(
          valueListenable: offline,
          builder: (_, since, __) => since == null ? const SizedBox.shrink() : OfflineBanner(since),
        ),
      ),
      SliverPadding(
        padding: EdgeInsets.fromLTRB(context.m.side, 8, context.m.side, 32),
        sliver: SliverList.list(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) SizedBox(height: gap),
              children[i],
            ],
          ],
        ),
      ),
    ];

    Widget body = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
      slivers: slivers,
    );
    if (onRefresh != null) {
      body = RefreshIndicator.adaptive(onRefresh: onRefresh!, child: body);
    }
    return Scaffold(
      backgroundColor: bg,
      // Asosiy amal klaviatura ustida turishi uchun pastki panel tanaga qo'shiladi
      body: footer == null ? body : Column(children: [Expanded(child: body), footer!]),
    );
  }

  Widget _appBar(BuildContext context, Color bg) {
    final titleWidget = subtitle == null
        ? Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis)
        : Column(
            crossAxisAlignment: context.ios ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.ty.foot.copyWith(color: context.c.label2, fontWeight: FontWeight.w400),
              ),
            ],
          );
    if (root && context.ios) {
      return SliverAppBar.large(
        backgroundColor: bg,
        title: Text(title!),
        actions: [...actions, const SizedBox(width: 4)],
        automaticallyImplyLeading: false,
      );
    }
    return SliverAppBar(
      pinned: true,
      backgroundColor: bg,
      title: titleWidget,
      leading: leading,
      automaticallyImplyLeading: !root,
      toolbarHeight: !context.ios ? 64 : kToolbarHeight,
      actions: [...actions, const SizedBox(width: 4)],
    );
  }
}

/// Bir nechta bo'lim orasida bo'shliqsiz ustun (sahifa ichida guruhlash uchun).
class Gap extends StatelessWidget {
  const Gap(this.size, {super.key});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox(height: size, width: size);
}
