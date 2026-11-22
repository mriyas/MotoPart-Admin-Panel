import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/app_state.dart';
import 'shared.dart';

class SettingsScreen extends StatefulWidget {
  final AppState app;
  const SettingsScreen(this.app, {super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late Future<dynamic> _future;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _future = widget.app.api.request('GET', 'settings');
  }

  void _reload() => setState(_load);
  Future<void> _save(Json settings, bool value) async {
    setState(() => _busy = true);
    try {
      final result = await widget.app.api.request(
        'PUT',
        'settings',
        data: {'autoApproval': value, 'version': settings['version']},
      );
      if (mounted) {
        setState(() => _future = Future.value(result));
        toast(context, widget.app, 'Saved successfully.');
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
          'Marketplace settings',
          'Control how new posts reach your community.',
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 900),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              RemoteContent(
                app: app,
                future: _future,
                retry: _reload,
                builder: (data) {
                  final r = Map<String, dynamic>.from(data as Map);
                  return Panel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.rule_outlined, color: brand, size: 27),
                        const SizedBox(height: 18),
                        Text(
                          app.tr('Automatic approval'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          app.tr(
                            'When off, new posts wait for an administrator to review them.',
                          ),
                          style: const TextStyle(color: muted, height: 1.6),
                        ),
                        const SizedBox(height: 24),
                        const Divider(),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(
                            app.tr('Automatically enable new posts'),
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                          value: r['autoApproval'] == true,
                          onChanged: _busy ? null : (v) => _save(r, v),
                        ),
                        if (_busy) const LinearProgressIndicator(),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: canvas,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline,
                                color: muted,
                                size: 19,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  app.tr(
                                    'Applies to future submissions only. Existing posts are unchanged.',
                                  ),
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 13,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.tr('Account security'),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${app.tr('Username')}: ${app.user?['username'] ?? ''}',
                      style: const TextStyle(color: muted),
                    ),
                    const SizedBox(height: 20),
                    OutlinedButton.icon(
                      onPressed: () {
                        if (app.api.isPreview) {
                          toast(
                            context,
                            app,
                            'Preview cannot change a real password.',
                          );
                        } else {
                          showDialog<void>(
                            context: context,
                            builder: (_) => PasswordDialog(app),
                          );
                        }
                      },
                      icon: const Icon(Icons.lock_outline, size: 18),
                      label: Text(app.tr('Change password')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class PasswordDialog extends StatefulWidget {
  final AppState app;
  const PasswordDialog(this.app, {super.key});
  @override
  State<PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<PasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController(),
      _next = TextEditingController(),
      _confirm = TextEditingController();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _current.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.api.request(
        'POST',
        'auth/change-password',
        data: {'currentPassword': _current.text, 'newPassword': _next.text},
      );
      if (mounted) {
        Navigator.pop(context);
        widget.app.passwordChanged();
      }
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
      title: Text(app.tr('Change password')),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            primary: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_error != null)
                  Text(
                    app.tr(_error!),
                    style: const TextStyle(color: Colors.red),
                  ),
                for (final field in [
                  (_current, 'Current password'),
                  (_next, 'New password'),
                  (_confirm, 'Confirm password'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: TextFormField(
                      controller: field.$1,
                      enabled: !_busy,
                      obscureText: true,
                      decoration: InputDecoration(labelText: app.tr(field.$2)),
                      validator: (v) {
                        if (v == null || v.isEmpty) {
                          return app.tr('Please complete this field.');
                        }
                        if (field.$1 == _next && v.length < 12) {
                          return app.tr('Use at least 12 characters.');
                        }
                        if (field.$1 == _confirm && v != _next.text) {
                          return app.tr('Passwords do not match.');
                        }
                        return null;
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(app.tr('Cancel')),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(app.tr('Save changes')),
        ),
      ],
    );
  }
}
