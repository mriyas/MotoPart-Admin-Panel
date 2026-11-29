import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import 'shared.dart';

class AdvertisementsScreen extends StatefulWidget {
  final AppState app;
  const AdvertisementsScreen(this.app, {super.key});
  @override
  State<AdvertisementsScreen> createState() => _AdvertisementsScreenState();
}

class _AdvertisementsScreenState extends State<AdvertisementsScreen> {
  final _search = TextEditingController();
  late Future<dynamic> _future;
  int _page = 0;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.app.api.request(
      'GET',
      'advertisements',
      query: {'page': _page, 'size': 9, 'search': _search.text.trim()},
    );
  }

  void _reload() => setState(_load);
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _edit([Json? r]) async {
    final saved = await showDialog<bool>(
      context: context,
      builder: (_) => AdvertisementEditor(widget.app, record: r),
    );
    if (saved == true && mounted) {
      _reload();
      toast(context, widget.app, 'Saved successfully.');
    }
  }

  Future<void> _action(Json r, {bool delete = false}) async {
    if (delete &&
        !await confirmAction(
          context,
          widget.app,
          'Delete this advertisement?',
          'The banner will no longer appear in the app.',
        )) {
      return;
    }
    setState(() => _busy = true);
    try {
      await widget.app.api.request(
        delete ? 'DELETE' : 'PATCH',
        'advertisements/${Uri.encodeComponent('${r['id']}')}',
        data: {
          'version': r['version'],
          if (!delete) 'active': r['active'] != true,
        },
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
        PageHeading(
          app,
          'Advertisement management',
          'Manage the banners your community sees.',
          action: FilledButton.icon(
            onPressed: () => _edit(),
            icon: const Icon(Icons.add, size: 18),
            label: Text(app.tr('New advertisement')),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: searchBox(app, _search, () {
                _page = 0;
                _reload();
              }, 'Search advertisements…'),
            ),
            const SizedBox(width: 12),
            IconButton(
              tooltip: app.tr('Refresh'),
              onPressed: _reload,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 24),
        if (_busy) const LinearProgressIndicator(),
        RemoteContent(
          app: app,
          future: _future,
          retry: _reload,
          builder: (data) {
            final rows = (data['items'] as List)
                .cast<Json>()
                .where((r) => r['deleted'] != true)
                .toList();
            return Column(
              children: [
                if (rows.isEmpty)
                  Panel(
                    child: EmptyState(
                      app,
                      'No advertisements yet',
                      'Create a banner for your marketplace.',
                    ),
                  )
                else
                  LayoutBuilder(
                    builder: (ctx, b) {
                      final count = b.maxWidth > 1100
                          ? 3
                          : b.maxWidth > 650
                          ? 2
                          : 1;
                      return Wrap(
                        spacing: 20,
                        runSpacing: 20,
                        children: rows
                            .map(
                              (r) => SizedBox(
                                width: (b.maxWidth - 20 * (count - 1)) / count,
                                child: Panel(
                                  padding: EdgeInsets.zero,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      ClipRRect(
                                        borderRadius:
                                            const BorderRadius.vertical(
                                              top: Radius.circular(16),
                                            ),
                                        child: AspectRatio(
                                          aspectRatio: 1.95,
                                          child:
                                              (r['imageUrl'] ?? '')
                                                  .toString()
                                                  .isEmpty
                                              ? Container(
                                                  decoration:
                                                      const BoxDecoration(
                                                        gradient:
                                                            LinearGradient(
                                                              colors: [
                                                                ink,
                                                                brand,
                                                              ],
                                                              begin: Alignment
                                                                  .topLeft,
                                                              end: Alignment
                                                                  .bottomRight,
                                                            ),
                                                      ),
                                                  padding: const EdgeInsets.all(
                                                    24,
                                                  ),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .center,
                                                    children: [
                                                      const Icon(
                                                        Icons
                                                            .settings_suggest_outlined,
                                                        color: Colors.white70,
                                                      ),
                                                      const SizedBox(
                                                        height: 12,
                                                      ),
                                                      Text(
                                                        app.name(r),
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 20,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                        ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ],
                                                  ),
                                                )
                                              : NetworkPhoto(
                                                  r['imageUrl'].toString(),
                                                ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(20),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                StatusBadge(
                                                  app,
                                                  r['active'] == true
                                                      ? 'Active'
                                                      : 'Inactive',
                                                ),
                                                const Spacer(),
                                                Text(
                                                  '#${r['sortOrder'] ?? 0}',
                                                  style: const TextStyle(
                                                    color: muted,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 16),
                                            Text(
                                              app.name(r),
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 16,
                                              ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              '${r['clickUrl'] ?? ''}',
                                              style: const TextStyle(
                                                color: muted,
                                                fontSize: 12,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 16),
                                            const Divider(),
                                            Row(
                                              children: [
                                                TextButton.icon(
                                                  onPressed: _busy
                                                      ? null
                                                      : () => _edit(r),
                                                  icon: const Icon(
                                                    Icons.edit_outlined,
                                                    size: 17,
                                                  ),
                                                  label: Text(app.tr('Edit')),
                                                ),
                                                const Spacer(),
                                                IconButton(
                                                  tooltip: app.tr(
                                                    r['active'] == true
                                                        ? 'Deactivate'
                                                        : 'Activate',
                                                  ),
                                                  onPressed: _busy
                                                      ? null
                                                      : () => _action(r),
                                                  icon: Icon(
                                                    r['active'] == true
                                                        ? Icons
                                                              .visibility_outlined
                                                        : Icons
                                                              .visibility_off_outlined,
                                                    size: 20,
                                                  ),
                                                ),
                                                IconButton(
                                                  tooltip: app.tr('Delete'),
                                                  onPressed: _busy
                                                      ? null
                                                      : () => _action(
                                                          r,
                                                          delete: true,
                                                        ),
                                                  icon: const Icon(
                                                    Icons.delete_outline,
                                                    size: 20,
                                                    color: Color(0xFFBF3F45),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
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
                Pager(
                  app,
                  page: _page,
                  total: data['total'] as int,
                  size: 9,
                  onPage: (v) {
                    _page = v;
                    _reload();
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

class AdvertisementEditor extends StatefulWidget {
  final AppState app;
  final Json? record;
  const AdvertisementEditor(this.app, {this.record, super.key});
  @override
  State<AdvertisementEditor> createState() => _AdvertisementEditorState();
}

class _AdvertisementEditorState extends State<AdvertisementEditor> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _en, _ar, _textEn, _textAr, _url, _order;
  String? _imageUrl, _objectKey, _error;
  Uint8List? _pendingImage;
  String? _pendingName, _pendingMime;
  bool _active = true, _busy = false, _uploading = false;
  @override
  void initState() {
    super.initState();
    final r = widget.record ?? {};
    _en = TextEditingController(text: r['nameEn']?.toString());
    _ar = TextEditingController(text: r['nameAr']?.toString());
    _textEn = TextEditingController(text: r['textEn']?.toString());
    _textAr = TextEditingController(text: r['textAr']?.toString());
    _url = TextEditingController(text: r['clickUrl']?.toString());
    _order = TextEditingController(text: '${r['sortOrder'] ?? 0}');
    _imageUrl = r['imageUrl']?.toString();
    _objectKey = r['objectKey']?.toString();
    _active = r['active'] != false;
  }

  @override
  void dispose() {
    for (final c in [_en, _ar, _textEn, _textAr, _url, _order]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _choose() async {
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          const XTypeGroup(
            label: 'Images',
            extensions: ['jpg', 'jpeg', 'png', 'webp'],
            mimeTypes: ['image/jpeg', 'image/png', 'image/webp'],
          ),
        ],
      );
      if (file == null) return;
      if (await file.length() > 10 * 1024 * 1024) {
        throw ApiException(
          400,
          widget.app.tr('Use a JPEG, PNG or WebP image up to 10 MB.'),
        );
      }
      final ext = file.name.split('.').last.toLowerCase();
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(ext)) {
        throw ApiException(
          400,
          widget.app.tr('Use a JPEG, PNG or WebP image up to 10 MB.'),
        );
      }
      if (!mounted) return;
      setState(() {
        _uploading = true;
        _error = null;
      });
      final bytes = await file.readAsBytes();
      if (mounted) {
        setState(() {
          _pendingImage = bytes;
          _pendingName = file.name;
          _pendingMime = ext == 'jpg' || ext == 'jpeg'
              ? 'image/jpeg'
              : 'image/$ext';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  String? _required(String? v) => v == null || v.trim().isEmpty
      ? widget.app.tr('Please complete this field.')
      : null;
  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_pendingImage == null && (_imageUrl ?? '').isEmpty) {
      setState(() => _error = 'Image required.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final image = _pendingImage;
      if (image != null) {
        final result = await widget.app.api.upload(
          _pendingName!,
          image,
          _pendingMime!,
        );
        if (result['objectKey'] is! String || result['url'] is! String) {
          throw ApiException(502, 'The upload response is incomplete.');
        }
        if (!mounted) return;
        _imageUrl = result['url'] as String;
        _objectKey = result['objectKey'] as String;
        _pendingImage = null;
      }
      await widget.app.api.request(
        widget.record == null ? 'POST' : 'PUT',
        'advertisements${widget.record == null ? '' : '/${Uri.encodeComponent('${widget.record!['id']}')}'}',
        data: {
          'nameEn': _en.text.trim(),
          'nameAr': _ar.text.trim(),
          'textEn': _textEn.text.trim(),
          'textAr': _textAr.text.trim(),
          'clickUrl': _url.text.trim(),
          'objectKey': _objectKey,
          'active': _active,
          'sortOrder': int.parse(_order.text),
          if (widget.app.api.isPreview) 'imageUrl': _imageUrl,
          if (widget.record != null) 'version': widget.record!['version'],
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    return AlertDialog(
      title: Text(
        app.tr(
          widget.record == null ? 'New advertisement' : 'Edit advertisement',
        ),
      ),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          primary: false,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      app.tr(_error!),
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: _pendingImage == null
                      ? NetworkPhoto(_imageUrl, height: 150)
                      : Image.memory(
                          _pendingImage!,
                          height: 150,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) =>
                              const NetworkPhoto(null, height: 150),
                        ),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _busy || _uploading ? null : _choose,
                  icon: const Icon(Icons.cloud_upload_outlined),
                  label: Text(
                    app.tr(
                      _pendingImage == null && (_imageUrl ?? '').isEmpty
                          ? 'Choose image'
                          : 'Replace image',
                    ),
                  ),
                ),
                if (_uploading) const LinearProgressIndicator(),
                const SizedBox(height: 8),
                Text(
                  app.tr('Use a JPEG, PNG or WebP image up to 10 MB.'),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
                const SizedBox(height: 20),
                for (final item in [
                  (_en, 'English name'),
                  (_ar, 'Arabic name'),
                  (_url, 'Click URL'),
                  (_textEn, 'Optional English text'),
                  (_textAr, 'Optional Arabic text'),
                  (_order, 'Display order'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: TextFormField(
                      controller: item.$1,
                      enabled: !_busy && !_uploading,
                      textDirection: item.$1 == _ar || item.$1 == _textAr
                          ? TextDirection.rtl
                          : null,
                      decoration: InputDecoration(labelText: app.tr(item.$2)),
                      maxLines: item.$1 == _textEn || item.$1 == _textAr
                          ? 2
                          : 1,
                      validator: (v) {
                        if (item.$1 == _textEn || item.$1 == _textAr) {
                          return null;
                        }
                        final err = _required(v);
                        if (err != null) return err;
                        if (item.$1 == _url) {
                          final u = Uri.tryParse(v!);
                          return u != null &&
                                  ['http', 'https'].contains(u.scheme) &&
                                  u.host.isNotEmpty
                              ? null
                              : app.tr('Enter a valid HTTP or HTTPS URL.');
                        }
                        if (item.$1 == _order) {
                          return int.tryParse(v!) != null && int.parse(v) >= 0
                              ? null
                              : app.tr('Enter a nonnegative whole number.');
                        }
                        return null;
                      },
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(app.tr('Active')),
                  value: _active,
                  onChanged: _busy || _uploading
                      ? null
                      : (v) => setState(() => _active = v),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy || _uploading ? null : () => Navigator.pop(context),
          child: Text(app.tr('Cancel')),
        ),
        FilledButton(
          onPressed: _busy || _uploading ? null : _save,
          child: Text(app.tr(_busy ? 'Updated' : 'Save changes')),
        ),
      ],
    );
  }
}
