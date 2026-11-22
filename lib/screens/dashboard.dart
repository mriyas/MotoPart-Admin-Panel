import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import 'posts.dart';
import 'shared.dart';

class DashboardScreen extends StatefulWidget {
  final AppState app;
  const DashboardScreen(this.app, {super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<dynamic> _future;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.app.api.request('GET', 'dashboard');
  }

  void _reload() => setState(_load);
  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          app,
          'Overview',
          'Manage your marketplace, all in one place.',
          action: OutlinedButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(app.tr('Refresh')),
          ),
        ),
        RemoteContent(
          app: app,
          future: _future,
          retry: _reload,
          builder: (data) {
            final r = Map<String, dynamic>.from(data as Map);
            final recent = (r['recentPosts'] as List? ?? []).cast<Json>();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LayoutBuilder(
                  builder: (ctx, b) {
                    final count = b.maxWidth > 1000
                        ? 4
                        : b.maxWidth > 550
                        ? 2
                        : 1;
                    final metrics = [
                      (
                        'Total posts',
                        'totalPosts',
                        Icons.article_outlined,
                        brand,
                      ),
                      (
                        'Awaiting review',
                        'pendingPosts',
                        Icons.hourglass_top_rounded,
                        const Color(0xFFB77C24),
                      ),
                      (
                        'Approved posts',
                        'approvedPosts',
                        Icons.check_circle_outline,
                        const Color(0xFF17815E),
                      ),
                      (
                        'Active advertisements',
                        'activeAds',
                        Icons.campaign_outlined,
                        const Color(0xFF8056B8),
                      ),
                    ];
                    return Wrap(
                      spacing: 18,
                      runSpacing: 18,
                      children: metrics
                          .map(
                            (m) => SizedBox(
                              width: (b.maxWidth - (count - 1) * 18) / count,
                              child: Panel(
                                padding: const EdgeInsets.all(22),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: m.$4.withValues(alpha: .08),
                                            borderRadius: BorderRadius.circular(
                                              10,
                                            ),
                                          ),
                                          child: Icon(
                                            m.$3,
                                            color: m.$4,
                                            size: 21,
                                          ),
                                        ),
                                        const Spacer(),
                                        const Icon(
                                          Icons.north_east,
                                          size: 15,
                                          color: muted,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 22),
                                    Text(
                                      '${r[m.$2] ?? 0}',
                                      style: const TextStyle(
                                        fontSize: 32,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -1,
                                      ),
                                    ),
                                    const SizedBox(height: 5),
                                    Text(
                                      app.tr(m.$1),
                                      style: const TextStyle(
                                        color: muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
                const SizedBox(height: 24),
                Container(
                  padding: const EdgeInsets.all(26),
                  decoration: BoxDecoration(
                    color: ink,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 20,
                    runSpacing: 20,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.fact_check_outlined,
                            color: Color(0xFFA7BCF1),
                            size: 32,
                          ),
                          const SizedBox(width: 18),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app.tr('Needs your attention'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 18,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  '${r['pendingPosts'] ?? 0} ${app.tr('Awaiting review')}',
                                  style: const TextStyle(
                                    color: Color(0xFFB5C1D5),
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: ink,
                        ),
                        onPressed: () => context.go('/posts'),
                        child: Text(app.tr('Review pending posts')),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),
                Panel(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(22),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 16,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app.tr('Recent posts'),
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  app.tr(
                                    'Latest submissions from your community',
                                  ),
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: () => context.go('/posts'),
                              child: Text(app.tr('View all posts')),
                            ),
                          ],
                        ),
                      ),
                      if (recent.isEmpty)
                        EmptyState(app, 'No posts found', '')
                      else
                        PostTable(
                          app,
                          recent,
                          onOpen: (p) => context.go(
                            '/posts/${Uri.encodeComponent('${p['id']}')}',
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                LayoutBuilder(
                  builder: (ctx, b) {
                    final catalog = Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.account_tree_outlined,
                                color: brand,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  app.tr('Catalog at a glance'),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 17,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            app.tr('Structured for every vehicle.'),
                            style: const TextStyle(color: muted, fontSize: 13),
                          ),
                          const SizedBox(height: 26),
                          Row(
                            children: [
                              Text(
                                '${r['catalogRecords'] ?? 0}',
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Text(
                                app.tr('Catalog records'),
                                style: const TextStyle(color: muted),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          const Divider(),
                          const SizedBox(height: 8),
                          TextButton.icon(
                            onPressed: () =>
                                context.go('/catalog/vehicle-types'),
                            icon: const Icon(Icons.arrow_forward, size: 18),
                            label: Text(app.tr('Manage catalog')),
                          ),
                        ],
                      ),
                    );
                    final events = (r['recentActivity'] as List? ?? [])
                        .cast<Json>();
                    final activity = Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.tr('Recent activity'),
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            app.tr('Changes made in this workspace'),
                            style: const TextStyle(color: muted, fontSize: 13),
                          ),
                          if (events.isEmpty)
                            EmptyState(
                              app,
                              'No activity yet',
                              'Actions will appear here after your first change.',
                              icon: Icons.history,
                            )
                          else
                            ...events.map(
                              (e) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: const CircleAvatar(
                                  backgroundColor: canvas,
                                  child: Icon(
                                    Icons.check,
                                    size: 18,
                                    color: brand,
                                  ),
                                ),
                                title: Text(
                                  '${e['action']}',
                                  style: const TextStyle(fontSize: 13),
                                ),
                                subtitle: Text(
                                  '${e['actor'] ?? ''}',
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                    if (b.maxWidth < 800) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          catalog,
                          const SizedBox(height: 20),
                          activity,
                        ],
                      );
                    }
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: catalog),
                          const SizedBox(width: 24),
                          Expanded(child: activity),
                        ],
                      ),
                    );
                  },
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}
