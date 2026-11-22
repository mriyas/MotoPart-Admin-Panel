import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/app_state.dart';

void toast(BuildContext context, AppState app, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(app.tr(message)),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

String errorText(Object e) =>
    e is ApiException ? e.message : 'Something went wrong. Please try again.';

class PageHeading extends StatelessWidget {
  final AppState app;
  final String title, subtitle;
  final Widget? action;
  const PageHeading(
    this.app,
    this.title,
    this.subtitle, {
    this.action,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 28),
    child: LayoutBuilder(
      builder: (context, box) {
        final text = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              app.tr(title),
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                letterSpacing: -.8,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              app.tr(subtitle),
              style: const TextStyle(color: muted, height: 1.5),
            ),
          ],
        );
        if (box.maxWidth < 650) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              text,
              if (action != null)
                Padding(padding: const EdgeInsets.only(top: 16), child: action),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: text),
            ?action,
          ],
        );
      },
    ),
  );
}

class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const Panel({
    required this.child,
    this.padding = const EdgeInsets.all(24),
    super.key,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: line),
    ),
    child: Material(color: Colors.transparent, child: child),
  );
}

class StatusBadge extends StatelessWidget {
  final AppState app;
  final String status;
  const StatusBadge(this.app, this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'APPROVED' || 'VERIFIED' || 'Active' => const Color(0xFF17815E),
      'PENDING' => const Color(0xFFB77913),
      'Archived' || 'SUSPENDED' => const Color(0xFFBF3F45),
      _ => muted,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            app.tr(status),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final AppState app;
  final String title, subtitle;
  final IconData icon;
  const EmptyState(
    this.app,
    this.title,
    this.subtitle, {
    this.icon = Icons.inbox_outlined,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 20),
    child: Center(
      child: Column(
        children: [
          Icon(icon, size: 40, color: muted.withValues(alpha: .5)),
          const SizedBox(height: 16),
          Text(
            app.tr(title),
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            app.tr(subtitle),
            style: const TextStyle(color: muted),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class ErrorState extends StatelessWidget {
  final AppState app;
  final Object error;
  final VoidCallback retry;
  const ErrorState(this.app, this.error, this.retry, {super.key});
  @override
  Widget build(BuildContext context) => Panel(
    child: Center(
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, color: muted, size: 36),
          const SizedBox(height: 12),
          Text(
            app.tr('Unable to load data'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(app.tr(errorText(error)), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: retry,
            icon: const Icon(Icons.refresh),
            label: Text(app.tr('Retry')),
          ),
        ],
      ),
    ),
  );
}

class RemoteContent extends StatelessWidget {
  final AppState app;
  final Future<dynamic> future;
  final VoidCallback retry;
  final Widget Function(dynamic) builder;
  const RemoteContent({
    required this.app,
    required this.future,
    required this.retry,
    required this.builder,
    super.key,
  });
  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: future,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Padding(
          padding: EdgeInsets.all(70),
          child: Center(child: CircularProgressIndicator()),
        );
      }
      if (snapshot.hasError) return ErrorState(app, snapshot.error!, retry);
      return builder(snapshot.data);
    },
  );
}

class Pager extends StatelessWidget {
  final AppState app;
  final int page, total, size;
  final ValueChanged<int> onPage;
  const Pager(
    this.app, {
    required this.page,
    required this.total,
    required this.onPage,
    this.size = 10,
    super.key,
  });
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: [
        Text(
          '$total ${app.tr('records')}',
          style: const TextStyle(color: muted, fontSize: 13),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: app.tr('Previous'),
              onPressed: page > 0 ? () => onPage(page - 1) : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Text(
              '${app.tr('Page')} ${page + 1} ${app.tr('of')} ${((total + size - 1) ~/ size).clamp(1, 999999)}',
              style: const TextStyle(fontSize: 13),
            ),
            IconButton(
              tooltip: app.tr('Next'),
              onPressed: (page + 1) * size < total
                  ? () => onPage(page + 1)
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    ),
  );
}

Widget searchBox(
  AppState app,
  TextEditingController controller,
  VoidCallback submit,
  String hint,
) => SizedBox(
  width: 300,
  child: TextField(
    controller: controller,
    onSubmitted: (_) => submit(),
    decoration: InputDecoration(
      hintText: app.tr(hint),
      prefixIcon: const Icon(Icons.search, size: 20),
      suffixIcon: IconButton(
        tooltip: app.tr('Search'),
        onPressed: submit,
        icon: const Icon(Icons.arrow_forward, size: 18),
      ),
    ),
  ),
);

Future<bool> confirmAction(
  BuildContext context,
  AppState app,
  String title,
  String body,
) async =>
    await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.tr(title)),
        content: Text(app.tr(body)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.tr('Confirm')),
          ),
        ],
      ),
    ) ??
    false;

class NetworkPhoto extends StatelessWidget {
  final String? url;
  final double? width, height;
  final BoxFit fit;
  const NetworkPhoto(
    this.url, {
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    super.key,
  });
  @override
  Widget build(BuildContext context) {
    final placeholder = Container(
      width: width,
      height: height,
      color: const Color(0xFFEDF1F8),
      child: const Center(
        child: Icon(Icons.directions_car_outlined, color: brand, size: 32),
      ),
    );
    if (url == null || url!.isEmpty) return placeholder;
    return Image.network(
      url!,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, e, s) => placeholder,
    );
  }
}

Future<void> showPhoto(
  BuildContext context,
  List<String> urls,
  int initial,
) async {
  final controller = PageController(initialPage: initial);
  await showDialog<void>(
    context: context,
    builder: (ctx) => Dialog.fullscreen(
      backgroundColor: const Color(0xFF0D1421),
      child: Stack(
        children: [
          PageView(
            controller: controller,
            children: urls
                .map(
                  (u) => InteractiveViewer(
                    minScale: .7,
                    maxScale: 5,
                    child: Center(child: NetworkPhoto(u, fit: BoxFit.contain)),
                  ),
                )
                .toList(),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: IconButton(
              onPressed: () => Navigator.pop(ctx),
              icon: const Icon(Icons.close, color: Colors.white),
            ),
          ),
          if (urls.length > 1) ...[
            Positioned(
              left: 16,
              top: MediaQuery.sizeOf(ctx).height / 2,
              child: IconButton.filled(
                onPressed: () => controller.previousPage(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                ),
                icon: const Icon(Icons.chevron_left),
              ),
            ),
            Positioned(
              right: 16,
              top: MediaQuery.sizeOf(ctx).height / 2,
              child: IconButton.filled(
                onPressed: () => controller.nextPage(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                ),
                icon: const Icon(Icons.chevron_right),
              ),
            ),
          ],
        ],
      ),
    ),
  );
  controller.dispose();
}
