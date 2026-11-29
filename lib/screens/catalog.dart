import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import 'shared.dart';

// Vehicle fitments and the reusable parts catalog have separate parents.
Iterable<int> catalogAncestors(int level) => switch (level) {
  >= 1 && <= 4 => Iterable<int>.generate(level),
  6 => const [5],
  _ => const [],
};

String? catalogParentRedirect(String resource, Map<String, String> parents) {
  final selected = <String, String>{};
  for (final level in catalogAncestors(catalogResources.indexOf(resource))) {
    final field = parentFields[level];
    final id = parents[field];
    if (id == null || id.isEmpty) {
      return Uri(
        path: '/catalog/${catalogResources[level]}',
        queryParameters: selected.isEmpty ? null : selected,
      ).toString();
    }
    selected[field] = id;
  }
  return null;
}

class CatalogScreen extends StatefulWidget {
  final AppState app;
  final String resource;
  final Map<String, String> parents;
  const CatalogScreen(
    this.app, {
    this.resource = 'vehicle-types',
    this.parents = const {},
    super.key,
  });
  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _search = TextEditingController();
  late Future<dynamic> _future;
  final _parentNames = <int, Future<dynamic>>{};
  int _page = 0;
  bool _mutating = false;
  int get _level => catalogResources
      .indexOf(widget.resource)
      .clamp(0, catalogResources.length - 1);

  Map<String, String> _filters(int level, Map<String, dynamic> source) => {
    for (final i in catalogAncestors(level))
      if (source[parentFields[i]] case final String id when id.isNotEmpty)
        parentFields[i]: id,
  };

  void _loadParents() {
    _parentNames.clear();
    for (final i in catalogAncestors(_level)) {
      final id = widget.parents[parentFields[i]];
      if (id == null || id.isEmpty) continue;
      _parentNames[i] = widget.app.api
          .request('GET', '${catalogResources[i]}/${Uri.encodeComponent(id)}')
          .then<dynamic>((value) => value, onError: (Object _) => null);
    }
  }

  void _browse(int level, Map<String, dynamic> source) {
    final filters = _filters(level, source);
    context.go(
      Uri(
        path: '/catalog/${catalogResources[level]}',
        queryParameters: filters.isEmpty ? null : filters,
      ).toString(),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadParents();
    _load();
  }

  @override
  void didUpdateWidget(CatalogScreen old) {
    super.didUpdateWidget(old);
    if (old.resource != widget.resource ||
        !mapEquals(old.parents, widget.parents)) {
      _page = 0;
      _search.clear();
      _loadParents();
      _load();
    }
  }

  void _load() {
    _future = widget.app.api.request(
      'GET',
      catalogResources[_level],
      query: {
        ..._filters(_level, widget.parents),
        'search': _search.text.trim(),
        'page': _page,
        'size': 10,
      },
    );
  }

  void _reload() {
    setState(_load);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _edit([Json? record]) async {
    final changed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => CatalogEditor(
        widget.app,
        _level,
        record: record,
        parents: _filters(_level, widget.parents),
      ),
    );
    if (mounted && (changed == true || record == null)) {
      _reload();
      if (changed == true) toast(context, widget.app, 'Saved successfully.');
    }
  }

  Future<void> _toggle(Json record) async {
    setState(() => _mutating = true);
    try {
      if (record['active'] == true) {
        final dependencies = await widget.app.api.request(
          'GET',
          '${catalogResources[_level]}/${Uri.encodeComponent('${record['id']}')}/dependencies',
        );
        if (!mounted) return;
        final app = widget.app;
        final accepted = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(app.tr('Deactivate this record?')),
            content: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.tr(
                        'Existing posts keep their references. Dependent records are checked by the server.',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      '${app.tr('Dependent records')}: ${dependencies['items'].length}',
                    ),
                    Text(
                      '${app.tr('Referenced posts')}: ${dependencies['posts']}',
                    ),
                    const SizedBox(height: 12),
                    for (final item in dependencies['items'])
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Text(
                          '${item['nameEn'] ?? item['name_en']} · ${item['resource'] ?? ''}',
                        ),
                      ),
                  ],
                ),
              ),
            ),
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
        );
        if (accepted != true) return;
      }
      await widget.app.api.request(
        'PATCH',
        '${catalogResources[_level]}/${Uri.encodeComponent('${record['id']}')}',
        data: {
          'active': record['active'] != true,
          'version': record['version'],
        },
      );
      if (mounted) {
        _reload();
        toast(context, widget.app, 'Updated successfully.');
      }
    } catch (e) {
      if (mounted) toast(context, widget.app, errorText(e));
    } finally {
      if (mounted) setState(() => _mutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeading(
          app,
          'Catalog management',
          'Build a consistent catalog in English and Arabic.',
          action: FilledButton.icon(
            onPressed: () => _edit(),
            icon: const Icon(Icons.add, size: 18),
            label: Text(app.tr('Add record')),
          ),
        ),
        if (_parentNames.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFEBEFF9),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Icon(Icons.account_tree_outlined, color: brand, size: 20),
                for (final entry in _parentNames.entries) ...[
                  FutureBuilder<dynamic>(
                    future: entry.value,
                    builder: (context, snapshot) {
                      final parent = snapshot.data;
                      return TextButton(
                        onPressed: () => _browse(entry.key, widget.parents),
                        child: Text(
                          parent is Json
                              ? app.name(parent)
                              : app.tr(catalogLabels[entry.key]),
                        ),
                      );
                    },
                  ),
                  const Icon(Icons.navigate_next, size: 18),
                ],
                Text(
                  app.tr(catalogLabels[_level]),
                  style: const TextStyle(
                    color: brand,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 24),
        SingleChildScrollView(
          primary: false,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var i = 0; i < catalogResources.length; i++)
                if (catalogAncestors(i).isEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: ChoiceChip(
                      label: Text(app.tr(catalogLabels[i])),
                      selected:
                          i == _level || catalogAncestors(_level).contains(i),
                      onSelected: (_) => _browse(i, const {}),
                    ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.all(20),
                child: Wrap(
                  spacing: 20,
                  runSpacing: 12,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      app.tr(catalogLabels[_level]),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    searchBox(app, _search, () {
                      _page = 0;
                      _reload();
                    }, 'Search records…'),
                    IconButton(
                      tooltip: app.tr('Refresh'),
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh, size: 20),
                    ),
                  ],
                ),
              ),
              if (_mutating) const LinearProgressIndicator(minHeight: 2),
              RemoteContent(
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
                          'No records found',
                          'Try another search or add your first record.',
                        )
                      else
                        LayoutBuilder(
                          builder: (ctx, b) => SingleChildScrollView(
                            primary: false,
                            scrollDirection: Axis.horizontal,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(minWidth: b.maxWidth),
                              child: DataTable(
                                headingRowColor: WidgetStateProperty.all(
                                  canvas,
                                ),
                                horizontalMargin: 24,
                                columnSpacing: 28,
                                columns: [
                                  for (final label in [
                                    'English name',
                                    'Arabic name',
                                    if (widget.resource == 'cities')
                                      'Currency code',
                                    'Order',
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
                                            Row(
                                              children: [
                                                Container(
                                                  width: 34,
                                                  height: 34,
                                                  decoration: BoxDecoration(
                                                    color: brand.withValues(
                                                      alpha: .06,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          8,
                                                        ),
                                                  ),
                                                  child: Icon(
                                                    _level == 0
                                                        ? Icons
                                                              .directions_car_outlined
                                                        : Icons
                                                              .category_outlined,
                                                    size: 18,
                                                    color: brand,
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Text(
                                                  '${r['nameEn']}',
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          DataCell(
                                            Text(
                                              '${r['nameAr']}',
                                              textDirection: TextDirection.rtl,
                                            ),
                                          ),
                                          if (widget.resource == 'cities')
                                            DataCell(
                                              Text(
                                                '${r['currencyCode'] ?? ''}',
                                              ),
                                            ),
                                          DataCell(
                                            Text('${r['sortOrder'] ?? 0}'),
                                          ),
                                          DataCell(
                                            StatusBadge(
                                              app,
                                              r['active'] == true
                                                  ? 'Active'
                                                  : 'Inactive',
                                            ),
                                          ),
                                          DataCell(
                                            Row(
                                              children: [
                                                if (_level < 4 || _level == 5)
                                                  TextButton(
                                                    onPressed: () => _browse(
                                                      _level + 1,
                                                      {
                                                        ...widget.parents,
                                                        parentFields[_level]:
                                                            r['id'].toString(),
                                                      },
                                                    ),
                                                    child: Text(
                                                      app.tr(
                                                        catalogLabels[_level +
                                                            1],
                                                      ),
                                                    ),
                                                  ),
                                                IconButton(
                                                  tooltip: app.tr('Edit'),
                                                  onPressed: _mutating
                                                      ? null
                                                      : () => _edit(r),
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                    size: 19,
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: app.tr(
                                                    r['active'] == true
                                                        ? 'Deactivate'
                                                        : 'Activate',
                                                  ),
                                                  onPressed: _mutating
                                                      ? null
                                                      : () => _toggle(r),
                                                  icon: Icon(
                                                    r['active'] == true
                                                        ? Icons
                                                              .toggle_on_outlined
                                                        : Icons
                                                              .toggle_off_outlined,
                                                    color: r['active'] == true
                                                        ? brand
                                                        : muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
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
            ],
          ),
        ),
      ],
    );
  }
}

class CatalogEditor extends StatefulWidget {
  final AppState app;
  final int level;
  final Json? record;
  final Map<String, String> parents;
  const CatalogEditor(
    this.app,
    this.level, {
    this.record,
    this.parents = const {},
    super.key,
  });
  @override
  State<CatalogEditor> createState() => _CatalogEditorState();
}

class _CatalogEntry {
  final key = GlobalKey();
  final en = TextEditingController();
  final ar = TextEditingController();
  final order = TextEditingController();
  final icon = TextEditingController();
  final currency = TextEditingController();
  bool active = true;
  _CatalogEntry({Json? record, int sortOrder = 0}) {
    final r = record ?? <String, dynamic>{};
    en.text = r['nameEn']?.toString() ?? '';
    ar.text = r['nameAr']?.toString() ?? '';
    order.text = '${r['sortOrder'] ?? sortOrder}';
    icon.text = r['imageUrl']?.toString() ?? '';
    currency.text = r['currencyCode']?.toString() ?? 'AED';
    active = r['active'] != false;
  }
  void dispose() {
    en.dispose();
    ar.dispose();
    order.dispose();
    icon.dispose();
    currency.dispose();
  }
}

class _CatalogEditorState extends State<CatalogEditor> {
  final _form = GlobalKey<FormState>();
  final _entries = <_CatalogEntry>[];
  final _scroll = ScrollController();
  int _savedCount = 0;
  _CatalogEntry? _failedEntry;
  final Map<String, String?> _parents = {};
  final Map<int, List<Json>> _options = {};
  bool _busy = false, _loading = true;
  String? _error;
  int _generation = 0;
  int get _parentCount =>
      catalogResources[widget.level] == 'cities' ? 0 : widget.level;
  bool get _standalone => _parentCount == 0;
  @override
  void initState() {
    super.initState();
    final r = widget.record ?? widget.parents;
    _entries.add(_CatalogEntry(record: widget.record));
    for (final f in parentFields) {
      _parents[f] = r[f]?.toString();
    }
    _loadOptions();
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  Future<void> _loadOptions() async {
    final gen = ++_generation;
    setState(() => _loading = true);
    try {
      for (var i = 0; i < _parentCount; i++) {
        if (i > 0 && i != 5 && _parents[parentFields[i - 1]] == null) {
          _options[i] = [];
          continue;
        }
        final result = await widget.app.api.options(
          catalogResources[i],
          query: {
            'size': 200,
            'page': 0,
            'active': true,
            for (var p = 0; p < i; p++)
              if (_parents[parentFields[p]] != null)
                parentFields[p]: _parents[parentFields[p]],
          },
        );
        if (!mounted || gen != _generation) return;
        _options[i] = result;
      }
      if (mounted && gen == _generation) setState(() => _error = null);
    } catch (e) {
      if (mounted && gen == _generation) setState(() => _error = errorText(e));
    } finally {
      if (mounted && gen == _generation) setState(() => _loading = false);
    }
  }

  String? _required(String? v) => v == null || v.trim().isEmpty
      ? widget.app.tr('Please complete this field.')
      : null;
  Future<void> _save() async {
    if (_busy || _entries.isEmpty || _entries.length + _savedCount > 20) return;
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
      _failedEntry = null;
    });
    try {
      for (final row in List<_CatalogEntry>.of(_entries)) {
        _failedEntry = row;
        final data = <String, dynamic>{
          'nameEn': row.en.text.trim(),
          'nameAr': widget.level == 3 ? row.en.text.trim() : row.ar.text.trim(),
          'active': row.active,
          'sortOrder': int.parse(row.order.text),
          'imageUrl': row.icon.text.trim(),
          if (catalogResources[widget.level] == 'cities')
            'currencyCode': row.currency.text.trim().toUpperCase(),
          for (var p = 0; p < _parentCount; p++)
            parentFields[p]: _parents[parentFields[p]],
          if (widget.record != null) 'version': widget.record!['version'],
        };
        await widget.app.api.request(
          widget.record == null ? 'POST' : 'PUT',
          '${catalogResources[widget.level]}${widget.record == null ? '' : '/${Uri.encodeComponent('${widget.record!['id']}')}'}',
          data: data,
        );
        if (!mounted) return;
        if (widget.record == null) {
          setState(() {
            _entries.remove(row);
            _savedCount++;
          });
          // Release controllers after their fields have left the widget tree.
          WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
        }
      }
      _failedEntry = null;
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _error = errorText(e));
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final target = _failedEntry?.key.currentContext;
          if (mounted && target != null) {
            Scrollable.ensureVisible(
              target,
              duration: const Duration(milliseconds: 200),
            );
          }
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _addRow() {
    if (_busy || _entries.length + _savedCount >= 20) return;
    setState(
      () =>
          _entries.add(_CatalogEntry(sortOrder: _entries.length + _savedCount)),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String? _nameError(String? value, _CatalogEntry row, bool arabic) {
    final required = _required(value);
    if (required != null) return required;
    if (widget.level == 3) {
      final year = int.tryParse(value!);
      if (year == null || year < 1900 || year > 2100) {
        return widget.app.tr('Enter a year between 1900 and 2100.');
      }
    }
    final normalized = value!.trim().toLowerCase();
    if (_entries.any(
      (other) =>
          other != row &&
          (arabic ? other.ar : other.en).text.trim().toLowerCase() ==
              normalized,
    )) {
      return widget.app.tr('Duplicate entry in this add.');
    }
    return null;
  }

  Widget _entryFields(_CatalogEntry row, int index) {
    final app = widget.app;
    return Container(
      key: row.key,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: _failedEntry == row ? Colors.red : line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.record == null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${app.tr('Row')} ${index + 1}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                IconButton(
                  tooltip: app.tr('Remove row'),
                  onPressed: _busy || _entries.length == 1
                      ? null
                      : () {
                          setState(() {
                            _entries.remove(row);
                            if (_failedEntry == row) _failedEntry = null;
                          });
                          WidgetsBinding.instance.addPostFrameCallback(
                            (_) => row.dispose(),
                          );
                        },
                  icon: const Icon(Icons.remove_circle_outline, size: 20),
                ),
              ],
            ),
          if (_failedEntry == row && _error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                app.tr(_error!),
                style: const TextStyle(color: Colors.red),
              ),
            ),
          TextFormField(
            controller: row.en,
            enabled: !_busy,
            decoration: InputDecoration(
              labelText: app.tr(widget.level == 3 ? 'Year' : 'English name'),
            ),
            validator: (v) => _nameError(v, row, false),
          ),
          const SizedBox(height: 16),
          if (widget.level != 3) ...[
            TextFormField(
              controller: row.ar,
              enabled: !_busy,
              textDirection: TextDirection.rtl,
              decoration: InputDecoration(labelText: app.tr('Arabic name')),
              validator: (v) => _nameError(v, row, true),
            ),
            const SizedBox(height: 16),
          ],
          if (catalogResources[widget.level] == 'cities') ...[
            TextFormField(
              controller: row.currency,
              enabled: !_busy,
              textCapitalization: TextCapitalization.characters,
              maxLength: 3,
              decoration: InputDecoration(labelText: app.tr('Currency code')),
              validator: (v) =>
                  RegExp(r'^[A-Z]{3}$').hasMatch((v ?? '').trim().toUpperCase())
                  ? null
                  : app.tr('Enter a three-letter currency code.'),
            ),
            const SizedBox(height: 16),
          ],
          if (_standalone) ...[
            TextFormField(
              controller: row.icon,
              enabled: !_busy,
              decoration: InputDecoration(
                labelText: app.tr('Image or icon URL'),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return null;
                final uri = Uri.tryParse(v);
                return uri != null &&
                        ['http', 'https'].contains(uri.scheme) &&
                        uri.host.isNotEmpty
                    ? null
                    : app.tr('Enter a valid HTTP or HTTPS URL.');
              },
            ),
            const SizedBox(height: 16),
          ],
          TextFormField(
            controller: row.order,
            enabled: !_busy,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(labelText: app.tr('Display order')),
            validator: (v) =>
                int.tryParse(v ?? '') != null && int.parse(v!) >= 0
                ? null
                : app.tr('Enter a nonnegative whole number.'),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(app.tr('Active')),
            value: row.active,
            onChanged: _busy ? null : (v) => setState(() => row.active = v),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        title: Text(
          app.tr(widget.record == null ? 'Add record' : 'Edit record'),
        ),
        content: SizedBox(
          width: 620,
          height: MediaQuery.sizeOf(context).height * .62,
          child: Scrollbar(
            controller: _scroll,
            thumbVisibility: true,
            child: SingleChildScrollView(
              controller: _scroll,
              primary: false,
              child: Form(
                key: _form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      app.tr(catalogLabels[widget.level]),
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 20),
                    if (_loading) const LinearProgressIndicator(),
                    if (_savedCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          '${app.tr("Saved rows")}: $_savedCount. ${app.tr("Only remaining rows will be submitted.")}',
                        ),
                      ),
                    if (_error != null && _failedEntry == null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Text(
                          app.tr(_error!),
                          style: const TextStyle(color: Colors.red),
                        ),
                      ),
                    for (var i = 0; i < _parentCount; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(
                            '$i-${_parents[parentFields[i]]}-${_options[i]?.length}',
                          ),
                          initialValue:
                              _options[i]?.any(
                                    (r) =>
                                        '${r['id']}' ==
                                        _parents[parentFields[i]],
                                  ) ==
                                  true
                              ? _parents[parentFields[i]]
                              : null,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: app.tr(catalogLabels[i]),
                          ),
                          items: [
                            if (i == 4)
                              DropdownMenuItem(
                                value: '',
                                child: Text(app.tr('None')),
                              ),
                            ...?_options[i]?.map(
                              (r) => DropdownMenuItem(
                                value: '${r['id']}',
                                child: Text(app.name(r)),
                              ),
                            ),
                          ],
                          onChanged: _loading || _busy || _savedCount > 0
                              ? null
                              : (v) {
                                  setState(() {
                                    _parents[parentFields[i]] = v == ''
                                        ? null
                                        : v;
                                    for (var j = i + 1; j < _parentCount; j++) {
                                      _parents[parentFields[j]] = null;
                                      _options[j] = [];
                                    }
                                  });
                                  _loadOptions();
                                },
                          validator: (v) => i == 4 ? null : _required(v),
                        ),
                      ),
                    for (var i = 0; i < _entries.length; i++)
                      _entryFields(_entries[i], i),
                  ],
                ),
              ),
            ),
          ),
        ),
        actions: [
          if (widget.record == null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${_entries.length + _savedCount} / 20 ${app.tr('entries')}',
                    style: const TextStyle(color: muted),
                  ),
                ),
                TextButton.icon(
                  onPressed: _busy || _entries.length + _savedCount >= 20
                      ? null
                      : _addRow,
                  icon: const Icon(Icons.add),
                  label: Text(app.tr('Add row')),
                ),
              ],
            ),
          TextButton(
            onPressed: _busy
                ? null
                : () => Navigator.pop(context, _savedCount > 0),
            child: Text(app.tr('Cancel')),
          ),
          FilledButton(
            onPressed: _busy || _loading ? null : _save,
            child: _busy
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    app.tr(widget.record == null ? 'Create' : 'Save changes'),
                  ),
          ),
        ],
      ),
    );
  }
}
