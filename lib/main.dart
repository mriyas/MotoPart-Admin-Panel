import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/api.dart';
import 'core/app_state.dart';
import 'screens/advertisements.dart';
import 'screens/catalog.dart';
import 'screens/dashboard.dart';
import 'screens/login.dart';
import 'screens/posts.dart';
import 'screens/settings.dart';
import 'screens/shared.dart';

void main() => runApp(const MotoPartAdmin());

class MotoPartAdmin extends StatefulWidget {
  final AppState? state;
  const MotoPartAdmin({this.state, super.key});
  @override
  State<MotoPartAdmin> createState() => _MotoPartAdminState();
}

class _MotoPartAdminState extends State<MotoPartAdmin> {
  late final AppState app;
  late final GoRouter router;
  @override
  void initState() {
    super.initState();
    app = widget.state ?? AppState();
    router = GoRouter(
      refreshListenable: app,
      redirect: (context, state) {
        if (app.loading) {
          return state.matchedLocation == '/loading'
              ? null
              : '/loading?next=${Uri.encodeComponent(state.uri.toString())}';
        }
        if (state.matchedLocation == '/loading') {
          final next = state.uri.queryParameters['next'];
          return app.user == null
              ? '/login${next != null ? '?next=${Uri.encodeComponent(next)}' : ''}'
              : _safeNext(next);
        }
        if (app.user == null && state.matchedLocation != '/login') {
          return '/login?next=${Uri.encodeComponent(state.uri.toString())}';
        }
        if (app.user != null && state.matchedLocation == '/login') {
          return _safeNext(state.uri.queryParameters['next']);
        }
        if (app.user != null &&
            !app.isAdmin &&
            !state.matchedLocation.startsWith('/posts') &&
            state.matchedLocation != '/login') {
          return '/posts';
        }
        return null;
      },
      routes: [
        GoRoute(
          path: '/loading',
          builder: (_, s) =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
        ),
        GoRoute(
          path: '/login',
          builder: (_, s) => _reactive(() => LoginScreen(app)),
        ),
        ShellRoute(
          builder: (context, state, child) =>
              _reactive(() => AdminShell(app, state.uri.path, child)),
          routes: [
            GoRoute(path: '/', redirect: (_, s) => '/dashboard'),
            GoRoute(
              path: '/dashboard',
              builder: (_, s) => _page(() => DashboardScreen(app)),
            ),
            GoRoute(
              path: '/catalog',
              redirect: (_, s) => '/catalog/vehicle-types',
            ),
            GoRoute(
              path: '/catalog/:resource',
              redirect: (_, s) => catalogParentRedirect(
                s.pathParameters['resource']!,
                s.uri.queryParameters,
              ),
              builder: (_, s) {
                final resource = s.pathParameters['resource']!;
                return _page(
                  () => catalogResources.contains(resource)
                      ? CatalogScreen(
                          app,
                          resource: resource,
                          parents: s.uri.queryParameters,
                        )
                      : const Text('Page not found'),
                );
              },
            ),
            GoRoute(
              path: '/advertisements',
              builder: (_, s) => _page(() => AdvertisementsScreen(app)),
            ),
            GoRoute(
              path: '/posts',
              builder: (_, s) => _page(() => PostsScreen(app)),
            ),
            GoRoute(
              path: '/posts/:id',
              builder: (_, s) =>
                  _page(() => PostDetailScreen(app, s.pathParameters['id']!)),
            ),
            GoRoute(
              path: '/settings',
              builder: (_, s) => _page(() => SettingsScreen(app)),
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        body: Center(
          child: FilledButton(
            onPressed: () => context.go('/dashboard'),
            child: Text(app.tr('Dashboard')),
          ),
        ),
      ),
    );
    app.restore();
  }

  Widget _reactive(Widget Function() builder) =>
      ListenableBuilder(listenable: app, builder: (context, _) => builder());
  Widget _page(Widget Function() builder) =>
      _reactive(() => WorkspacePage(child: builder()));

  String _safeNext(String? next) {
    if (next == null) return '/dashboard';
    final uri = Uri.tryParse(next);
    if (uri == null ||
        uri.hasScheme ||
        uri.hasAuthority ||
        !next.startsWith('/') ||
        next.startsWith('//') ||
        next.startsWith('/login') ||
        next.startsWith('/loading')) {
      return '/dashboard';
    }
    return next;
  }

  @override
  void dispose() {
    router.dispose();
    if (widget.state == null) app.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) => MaterialApp.router(
      title: 'Moto Part Admin',
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: Locale(app.arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: canvas,
        colorScheme: ColorScheme.fromSeed(
          seedColor: brand,
          primary: brand,
          surface: Colors.white,
        ),
        fontFamily: 'Arial',
        textTheme: ThemeData.light().textTheme.apply(
          bodyColor: ink,
          displayColor: ink,
        ),
        dividerColor: line,
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 17,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: const BorderSide(color: line),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(9),
            borderSide: const BorderSide(color: line),
          ),
          labelStyle: const TextStyle(color: muted, fontSize: 14),
          hintStyle: const TextStyle(color: muted, fontSize: 13),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            minimumSize: const Size(0, 46),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 44),
            side: const BorderSide(color: line),
            backgroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(9),
            ),
            textStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        dataTableTheme: const DataTableThemeData(
          headingTextStyle: TextStyle(
            color: muted,
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
          dividerThickness: .6,
        ),
        chipTheme: ChipThemeData(
          side: const BorderSide(color: line),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          selectedColor: brand.withValues(alpha: .1),
          showCheckmark: false,
        ),
        dialogTheme: DialogThemeData(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
    ),
  );
}

class AdminShell extends StatelessWidget {
  final AppState app;
  final String path;
  final Widget child;
  const AdminShell(this.app, this.path, this.child, {super.key});
  Future<void> _logout(BuildContext context) async {
    try {
      await app.logout();
    } catch (e) {
      if (context.mounted) toast(context, app, errorText(e));
    }
  }

  Widget _sidebar(BuildContext context) {
    final destinations = [
      ('Dashboard', '/dashboard', Icons.grid_view_outlined),
      ('Catalog', '/catalog/vehicle-types', Icons.account_tree_outlined),
      ('Advertisements', '/advertisements', Icons.campaign_outlined),
      ('Posts', '/posts', Icons.article_outlined),
      ('Settings', '/settings', Icons.tune),
    ];
    return Container(
      width: 248,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: BorderDirectional(end: BorderSide(color: line)),
      ),
      child: Material(
        color: Colors.white,
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(28, 30, 24, 28),
                child: BrandMark(),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Text(
                  app.tr('ADMIN WORKSPACE'),
                  style: const TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.3,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              for (final item in destinations)
                if (app.isAdmin || item.$2 == '/posts')
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    child: Material(
                      color:
                          path.startsWith(item.$2.split('/').take(2).join('/'))
                          ? const Color(0xFFEDF1FB)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                      child: ListTile(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(9),
                        ),
                        leading: Icon(
                          item.$3,
                          size: 21,
                          color:
                              path.startsWith(
                                item.$2.split('/').take(2).join('/'),
                              )
                              ? brand
                              : muted,
                        ),
                        title: Text(
                          app.tr(item.$1),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight:
                                path.startsWith(
                                  item.$2.split('/').take(2).join('/'),
                                )
                                ? FontWeight.w700
                                : FontWeight.w500,
                            color:
                                path.startsWith(
                                  item.$2.split('/').take(2).join('/'),
                                )
                                ? brand
                                : muted,
                          ),
                        ),
                        onTap: () {
                          if (Scaffold.of(context).isDrawerOpen) {
                            Navigator.pop(context);
                          }
                          context.go(item.$2);
                        },
                      ),
                    ),
                  ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: canvas,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.language_outlined,
                        color: brand,
                        size: 22,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        app.tr('Bilingual catalog'),
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        app.tr('English & Arabic'),
                        style: const TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(12),
                child: ListTile(
                  leading: const Icon(Icons.logout, size: 20, color: muted),
                  title: Text(
                    app.tr('Sign out'),
                    style: const TextStyle(fontSize: 13, color: muted),
                  ),
                  onTap: () => _logout(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, b) {
      final wide = b.maxWidth >= 1100;
      return Scaffold(
        drawer: wide ? null : Drawer(child: Builder(builder: _sidebar)),
        body: Row(
          children: [
            if (wide) Builder(builder: _sidebar),
            Expanded(
              child: Column(
                children: [
                  Container(
                    height: 80,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      border: Border(bottom: BorderSide(color: line)),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: wide ? 36 : 18),
                    child: Row(
                      children: [
                        if (!wide)
                          Builder(
                            builder: (ctx) => IconButton(
                              tooltip: app.tr('Management'),
                              onPressed: () => Scaffold.of(ctx).openDrawer(),
                              icon: const Icon(Icons.menu),
                            ),
                          ),
                        if (b.maxWidth > 550) ...[
                          Text(
                            app.tr('Workspace'),
                            style: const TextStyle(color: muted, fontSize: 12),
                          ),
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Icon(
                              Icons.chevron_right,
                              size: 15,
                              color: muted,
                            ),
                          ),
                          Text(
                            app.tr(
                              path.startsWith('/catalog')
                                  ? 'Catalog'
                                  : path.startsWith('/posts')
                                  ? 'Posts'
                                  : path.startsWith('/advertisements')
                                  ? 'Advertisements'
                                  : path.startsWith('/settings')
                                  ? 'Settings'
                                  : 'Dashboard',
                            ),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        const Spacer(),
                        TextButton.icon(
                          onPressed: app.toggleLanguage,
                          icon: const Icon(Icons.translate, size: 17),
                          label: Text(app.arabic ? 'English' : 'العربية'),
                        ),
                        const SizedBox(width: 16),
                        const SizedBox(height: 28, child: VerticalDivider()),
                        const SizedBox(width: 16),
                        if (b.maxWidth > 650) ...[
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${app.user?['username'] ?? ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                app.tr(
                                  app.isAdmin ? 'Administrator' : 'Moderator',
                                ),
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: muted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 12),
                        ],
                        CircleAvatar(
                          radius: 18,
                          backgroundColor: const Color(0xFFECF0FA),
                          child: Text(
                            (app.user?['username'] ?? 'A')
                                .toString()
                                .characters
                                .first
                                .toUpperCase(),
                            style: const TextStyle(
                              color: brand,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (app.api.isPreview)
                    Container(
                      width: double.infinity,
                      color: const Color(0xFFFFF7E5),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 10,
                      ),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            app.tr('LOCAL PREVIEW'),
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF966719),
                              letterSpacing: 1,
                            ),
                          ),
                          Text(
                            app.tr(
                              'You are viewing sample data. Changes are not saved to the server.',
                            ),
                            style: const TextStyle(
                              fontSize: 11,
                              color: Color(0xFF966719),
                            ),
                          ),
                        ],
                      ),
                    ),
                  Expanded(child: child),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class WorkspacePage extends StatelessWidget {
  final Widget child;
  const WorkspacePage({required this.child, super.key});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => SingleChildScrollView(
      primary: false,
      padding: EdgeInsets.all(bounds.maxWidth < 700 ? 18 : 36),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1600),
          child: child,
        ),
      ),
    ),
  );
}
