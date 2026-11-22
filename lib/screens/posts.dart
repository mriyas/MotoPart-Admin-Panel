import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import 'shared.dart';

class PostsScreen extends StatefulWidget {
  final AppState app;
  const PostsScreen(this.app, {super.key});
  @override
  State<PostsScreen> createState() => _PostsScreenState();
}

class _PostsScreenState extends State<PostsScreen> {
  final _search = TextEditingController(), _city = TextEditingController();
  String _status = '', _type = '', _vehicle = '';
  DateTime? _from, _to;
  int _page = 0;
  late Future<dynamic> _future, _vehicles;
  @override
  void initState() {
    super.initState();
    _vehicles = widget.app.api.request(
      'GET',
      'vehicle-types',
      query: {'size': 200, 'page': 0},
    );
    _load();
  }

  void _load() {
    _future = widget.app.api.request(
      'GET',
      'posts',
      query: {
        'search': _search.text.trim(),
        'page': _page,
        'size': 10,
        if (_status.isNotEmpty) 'status': _status,
        if (_type.isNotEmpty) 'sellBuy': _type,
        if (_vehicle.isNotEmpty) 'vehicleTypeId': _vehicle,
        if (_city.text.trim().isNotEmpty) 'city': _city.text.trim(),
        if (_from != null)
          'dateFrom': _from!.toIso8601String().substring(0, 10),
        if (_to != null) 'dateTo': _to!.toIso8601String().substring(0, 10),
      },
    );
  }

  void _reload() => setState(_load);
  void _filter() {
    _page = 0;
    _reload();
  }

  @override
  void dispose() {
    _search.dispose();
    _city.dispose();
    super.dispose();
  }

  Future<void> _date(bool from) async {
    final date = await showDatePicker(
      context: context,
      initialDate: (from ? _from : _to) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (date == null || !mounted) return;
    setState(() {
      if (from) {
        _from = date;
        if (_to != null && date.isAfter(_to!)) _to = null;
      } else {
        _to = date;
        if (_from != null && date.isBefore(_from!)) _from = null;
      }
    });
    _filter();
  }

  Widget _select(
    String label,
    String value,
    List<String> values,
    ValueChanged<String> changed,
  ) => SizedBox(
    width: 170,
    child: DropdownButtonFormField<String>(
      key: ValueKey('$label-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(
        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      ),
      items: [
        DropdownMenuItem(value: '', child: Text(widget.app.tr(label))),
        ...values.map(
          (s) => DropdownMenuItem(value: s, child: Text(widget.app.tr(s))),
        ),
      ],
      onChanged: (v) => changed(v ?? ''),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          app,
          'Post moderation',
          'Review listings and keep the marketplace trusted.',
          action: OutlinedButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh, size: 18),
            label: Text(app.tr('Refresh')),
          ),
        ),
        Panel(
          padding: const EdgeInsets.all(18),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              searchBox(app, _search, _filter, 'Search posts…'),
              _select(
                'All statuses',
                _status,
                ['PENDING', 'APPROVED', 'VERIFIED', 'SUSPENDED'],
                (v) {
                  _status = v;
                  _filter();
                },
              ),
              _select('All types', _type, ['BUY', 'SELL'], (v) {
                _type = v;
                _filter();
              }),
              FutureBuilder<dynamic>(
                future: _vehicles,
                builder: (context, s) {
                  final values =
                      ((s.data is Map ? s.data['items'] : null) as List? ?? [])
                          .cast<Json>();
                  return SizedBox(
                    width: 180,
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('vehicle-$_vehicle-${values.length}'),
                      initialValue: _vehicle,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: '',
                          child: Text(app.tr('All vehicle types')),
                        ),
                        ...values.map(
                          (r) => DropdownMenuItem(
                            value: '${r['id']}',
                            child: Text(app.name(r)),
                          ),
                        ),
                      ],
                      onChanged: (v) {
                        _vehicle = v ?? '';
                        _filter();
                      },
                    ),
                  );
                },
              ),
              SizedBox(
                width: 170,
                child: TextField(
                  controller: _city,
                  onSubmitted: (_) => _filter(),
                  decoration: InputDecoration(
                    hintText: app.tr('City'),
                    prefixIcon: const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                    ),
                  ),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _date(true),
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(
                  _from?.toIso8601String().substring(0, 10) ??
                      app.tr('From date'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => _date(false),
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(
                  _to?.toIso8601String().substring(0, 10) ?? app.tr('To date'),
                ),
              ),
              TextButton(
                onPressed: () {
                  _status = '';
                  _type = '';
                  _vehicle = '';
                  _city.clear();
                  _search.clear();
                  _from = null;
                  _to = null;
                  _filter();
                },
                child: Text(app.tr('Clear filters')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Panel(
          padding: EdgeInsets.zero,
          child: RemoteContent(
            app: app,
            future: _future,
            retry: _reload,
            builder: (data) {
              final rows = (data['items'] as List).cast<Json>();
              return Column(
                children: [
                  if (rows.isEmpty)
                    EmptyState(
                      app,
                      'No posts found',
                      'Try adjusting your filters.',
                    )
                  else
                    PostTable(
                      app,
                      rows,
                      onOpen: (r) => context.go(
                        '/posts/${Uri.encodeComponent('${r['id']}')}',
                      ),
                    ),
                  Pager(
                    app,
                    page: _page,
                    total: data['total'] as int,
                    onPage: (p) {
                      _page = p;
                      _reload();
                    },
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class PostTable extends StatelessWidget {
  final AppState app;
  final List<Json> rows;
  final ValueChanged<Json> onOpen;
  const PostTable(this.app, this.rows, {required this.onOpen, super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (ctx, b) => SingleChildScrollView(
      primary: false,
      scrollDirection: Axis.horizontal,
      child: ConstrainedBox(
        constraints: BoxConstraints(minWidth: b.maxWidth),
        child: DataTable(
          horizontalMargin: 22,
          columnSpacing: 24,
          dataRowMinHeight: 82,
          dataRowMaxHeight: 82,
          headingRowColor: WidgetStateProperty.all(canvas),
          columns: [
            for (final label in [
              'Title',
              'Seller',
              'City',
              'Price',
              'Status',
              'Actions',
            ])
              DataColumn(label: Text(app.tr(label))),
          ],
          rows: rows
              .map(
                (r) => DataRow(
                  cells: [
                    DataCell(
                      SizedBox(
                        width: 260,
                        child: Row(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: NetworkPhoto(
                                (r['images'] as List? ?? []).firstOrNull
                                    ?.toString(),
                                width: 48,
                                height: 48,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${r['title']}',
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    '${app.tr('${r['sellBuy']}')} · ${r['id']}',
                                    style: const TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      onTap: () => onOpen(r),
                    ),
                    DataCell(
                      Text(
                        '${r['seller'] ?? ''}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    DataCell(
                      Text(
                        '${r['city'] ?? ''}',
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    DataCell(
                      Text(
                        '${r['currency'] ?? ''} ${r['price'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    DataCell(
                      StatusBadge(
                        app,
                        r['archivedAt'] != null ? 'Archived' : '${r['status']}',
                      ),
                    ),
                    DataCell(
                      IconButton(
                        tooltip: app.tr('View details'),
                        onPressed: () => onOpen(r),
                        icon: const Icon(Icons.arrow_outward, size: 19),
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
        ),
      ),
    ),
  );
}

class PostDetailScreen extends StatefulWidget {
  final AppState app;
  final String id;
  const PostDetailScreen(this.app, this.id, {super.key});
  @override
  State<PostDetailScreen> createState() => _PostDetailScreenState();
}

class _PostDetailScreenState extends State<PostDetailScreen> {
  late Future<dynamic> _future;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(PostDetailScreen old) {
    super.didUpdateWidget(old);
    if (old.id != widget.id) _load();
  }

  void _load() {
    _future = widget.app.api.request(
      'GET',
      'posts/${Uri.encodeComponent(widget.id)}',
    );
  }

  void _reload() => setState(_load);
  Future<void> _moderate(Json post, String status) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => ModerationDialog(widget.app, status),
    );
    if (reason == null || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.app.api.request(
        status == 'DELETED' ? 'DELETE' : 'PATCH',
        'posts/${Uri.encodeComponent(widget.id)}${status == 'DELETED' ? '' : '/status'}',
        data: {'status': status, 'reason': reason, 'version': post['version']},
      );
      if (mounted) {
        _reload();
        toast(context, widget.app, 'Updated successfully.');
      }
    } catch (e) {
      if (mounted) toast(context, widget.app, errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextButton.icon(
          onPressed: () => context.go('/posts'),
          icon: const Icon(Icons.arrow_back, size: 18),
          label: Text(app.tr('Posts')),
        ),
        const SizedBox(height: 16),
        RemoteContent(
          app: app,
          future: _future,
          retry: _reload,
          builder: (data) {
            final r = Map<String, dynamic>.from(data as Map);
            final images = (r['images'] as List? ?? [])
                .map((i) => i.toString())
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PageHeading(
                  app,
                  '${r['title']}',
                  '${r['id']} · ${r['city'] ?? ''}',
                  action: StatusBadge(
                    app,
                    r['archivedAt'] != null ? 'Archived' : '${r['status']}',
                  ),
                ),
                if (_busy) const LinearProgressIndicator(),
                LayoutBuilder(
                  builder: (context, b) {
                    final content = Panel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (images.isEmpty)
                            EmptyState(
                              app,
                              'No images attached',
                              '',
                              icon: Icons.photo_library_outlined,
                            )
                          else ...[
                            InkWell(
                              onTap: () => showPhoto(context, images, 0),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: NetworkPhoto(
                                  images.first,
                                  height: 300,
                                  width: double.infinity,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: List.generate(
                                images.length,
                                (i) => InkWell(
                                  onTap: () => showPhoto(context, images, i),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: NetworkPhoto(
                                      images[i],
                                      width: 80,
                                      height: 65,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                          const SizedBox(height: 24),
                          Text(
                            '${r['currency'] ?? ''} ${r['price'] ?? ''}',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: brand,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            app.tr('${r['sellBuy']}'),
                            style: const TextStyle(
                              color: muted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 26),
                          Text(
                            app.tr('Description'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SelectableText(
                            '${r['description'] ?? ''}',
                            style: const TextStyle(color: muted, height: 1.8),
                          ),
                          const SizedBox(height: 28),
                          Text(
                            app.tr('Vehicle details'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 30,
                            runSpacing: 20,
                            children: [
                              for (final field in [
                                ('Vehicle type', 'vehicleType'),
                                ('Make', 'make'),
                                ('Model', 'model'),
                                ('Year', 'year'),
                                ('Series', 'series'),
                                ('Part', 'part'),
                                ('Subpart', 'subpart'),
                              ])
                                SizedBox(
                                  width: 150,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        app.tr(field.$1),
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        '${r[field.$2] ?? '—'}',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                    final side = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.tr('Seller'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 18),
                              Row(
                                children: [
                                  CircleAvatar(
                                    backgroundColor: brand.withValues(
                                      alpha: .08,
                                    ),
                                    child: const Icon(
                                      Icons.person_outline,
                                      color: brand,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      '${r['seller'] ?? ''}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
                              Text(
                                '${app.tr('City')}: ${r['city'] ?? ''}',
                                style: const TextStyle(color: muted),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${app.tr('Published')}: ${(r['createdAt'] ?? '').toString().split('T').first}',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Panel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                app.tr('Moderation'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 20),
                              if (r['archivedAt'] == null) ...[
                                for (final status in [
                                  'PENDING',
                                  'APPROVED',
                                  'VERIFIED',
                                  'SUSPENDED',
                                ])
                                  if (r['status'] != status)
                                    OutlinedButton(
                                      onPressed: _busy
                                          ? null
                                          : () => _moderate(r, status),
                                      child: Text(app.tr(status)),
                                    ),
                                const SizedBox(height: 12),
                                TextButton.icon(
                                  onPressed: _busy
                                      ? null
                                      : () => _moderate(r, 'DELETED'),
                                  icon: const Icon(Icons.archive_outlined),
                                  label: Text(app.tr('Archive')),
                                ),
                              ] else
                                StatusBadge(app, 'Archived'),
                            ],
                          ),
                        ),
                      ],
                    );
                    if (b.maxWidth < 900) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [content, const SizedBox(height: 20), side],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: content),
                        const SizedBox(width: 24),
                        SizedBox(width: 280, child: side),
                      ],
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

class ModerationDialog extends StatefulWidget {
  final AppState app;
  final String status;
  const ModerationDialog(this.app, this.status, {super.key});
  @override
  State<ModerationDialog> createState() => _ModerationDialogState();
}

class _ModerationDialogState extends State<ModerationDialog> {
  final _reason = TextEditingController();
  final _form = GlobalKey<FormState>();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return AlertDialog(
      title: Text(
        app.tr(
          widget.status == 'DELETED' ? 'Archive this post?' : 'Moderation',
        ),
      ),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.status == 'DELETED') ...[
                Text(
                  app.tr(
                    'This post will be archived for 3 months, then permanently deleted.',
                  ),
                ),
                const SizedBox(height: 20),
              ],
              TextFormField(
                controller: _reason,
                maxLines: 3,
                maxLength: 500,
                decoration: InputDecoration(
                  labelText: app.tr('Reason'),
                  hintText: app.tr('Explain this moderation decision'),
                ),
                validator: (v) => v == null || v.trim().isEmpty
                    ? app.tr('Please complete this field.')
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(app.tr('Cancel')),
        ),
        FilledButton(
          onPressed: () {
            if (_form.currentState!.validate()) {
              Navigator.pop(context, _reason.text.trim());
            }
          },
          child: Text(app.tr('Confirm')),
        ),
      ],
    );
  }
}
