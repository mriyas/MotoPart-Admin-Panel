import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../core/app_state.dart';
import 'shared.dart';

class LoginScreen extends StatefulWidget {
  final AppState app;
  const LoginScreen(this.app, {super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _username = TextEditingController(),
      _password = TextEditingController();
  bool _busy = false, _obscure = true;
  String? _error;
  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.app.login(_username.text.trim(), _password.text);
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.app;
    const previewEnabled = bool.fromEnvironment(
      'ENABLE_PREVIEW',
      defaultValue: !kReleaseMode,
    );
    final form = Center(
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(32),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Flexible(child: BrandMark()),
                    const Spacer(),
                    TextButton(
                      onPressed: app.toggleLanguage,
                      child: Text(app.arabic ? 'English' : 'العربية'),
                    ),
                  ],
                ),
                const SizedBox(height: 64),
                Text(
                  app.tr('Welcome back'),
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  app.tr('Sign in to your admin workspace.'),
                  style: const TextStyle(color: muted),
                ),
                const SizedBox(height: 32),
                if (_error ?? app.sessionNotice case final String message)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 20),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF2EF),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        app.tr(message),
                        style: const TextStyle(color: Color(0xFFAB3939)),
                      ),
                    ),
                  ),
                TextFormField(
                  controller: _username,
                  enabled: !_busy,
                  autofillHints: const [AutofillHints.username],
                  decoration: InputDecoration(
                    labelText: app.tr('Username'),
                    prefixIcon: const Icon(Icons.person_outline),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? app.tr('Please complete this field.')
                      : null,
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _password,
                  enabled: !_busy,
                  obscureText: _obscure,
                  autofillHints: const [AutofillHints.password],
                  onFieldSubmitted: (_) => _busy ? null : _login(),
                  decoration: InputDecoration(
                    labelText: app.tr('Password'),
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: app.tr('Password'),
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (v) => v == null || v.isEmpty
                      ? app.tr('Please complete this field.')
                      : null,
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _busy ? null : _login,
                    child: _busy
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(app.tr('Sign in')),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.shield_outlined, size: 15, color: muted),
                    const SizedBox(width: 6),
                    Text(
                      app.tr('Secure backend sign in'),
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ),
                if (previewEnabled) ...[
                  const SizedBox(height: 36),
                  const Divider(),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : app.preview,
                      icon: const Icon(Icons.science_outlined, size: 18),
                      label: Text(app.tr('Open local preview')),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    app.tr(
                      'Preview uses sample data. Changes reset when you reload.',
                    ),
                    style: const TextStyle(
                      color: muted,
                      fontSize: 12,
                      height: 1.6,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) => Row(
          children: [
            if (box.maxWidth > 950)
              Expanded(
                child: Container(
                  color: ink,
                  padding: const EdgeInsets.all(64),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.tr('MOTO PART'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.white24),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: const Icon(
                          Icons.settings_suggest_outlined,
                          color: Color(0xFFA7BCF1),
                          size: 70,
                        ),
                      ),
                      const SizedBox(height: 36),
                      Text(
                        app.tr('Manage the details.\nMove the marketplace.'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 43,
                          fontWeight: FontWeight.w700,
                          height: 1.2,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        app.tr(
                          'Your vehicles, parts and community. One workspace to keep everything running.',
                        ),
                        style: const TextStyle(
                          color: Color(0xFFB5C1D5),
                          fontSize: 16,
                          height: 1.8,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        app.tr('Marketplace operations'),
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            Expanded(child: form),
          ],
        ),
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  final bool dark;
  const BrandMark({this.dark = false, super.key});
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: brand,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Image.asset(
          'assets/images/motopart_logo.png',
          fit: BoxFit.contain,
          semanticLabel: 'Moto Part logo',
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'moto part',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -.8,
              color: dark ? Colors.white : ink,
            ),
          ),
        ),
      ),
    ],
  );
}
