import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motopart_admin/core/api.dart';
import 'package:motopart_admin/core/app_state.dart';
import 'package:motopart_admin/main.dart';

class SignedOutApi extends AdminApi {
  @override
  bool get isPreview => false;
  @override
  Future<dynamic> request(
    String method,
    String path, {
    Json? data,
    Json? query,
  }) async => throw ApiException(401, 'Sign in required');
  @override
  Future<Json> upload(String name, dynamic bytes, String mime) async =>
      throw UnimplementedError();
}

void main() {
  testWidgets(
    'requires sign in and only opens sample data through explicit preview',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final app = AppState(api: SignedOutApi());
      await tester.pumpWidget(MotoPartAdmin(state: app));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back'), findsOneWidget);
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Please complete this field.'), findsNWidgets(2));
      await tester.tap(find.text('Open local preview'));
      await tester.pumpAndSettle();
      expect(find.text('LOCAL PREVIEW'), findsOneWidget);
      expect(find.text('Overview'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      await tester.tap(find.text('Catalog').first);
      await tester.pumpAndSettle();
      expect(find.text('Catalog management'), findsOneWidget);
      for (final label in ['Makes', 'Models', 'Years', 'Series', 'Subparts']) {
        expect(find.widgetWithText(ChoiceChip, label), findsNothing);
      }
      await tester.tap(find.text('Add record'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Motorcycle');
      await tester.enterText(fields.at(1), 'دراجة نارية');
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Motorcycle'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Makes').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, 'Car'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Models').first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, 'Toyota'), findsOneWidget);
      expect(find.text('Land Cruiser'), findsOneWidget);
      expect(find.text('Patrol'), findsNothing);
      await tester.tap(find.widgetWithText(TextButton, 'Toyota'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(TextButton, 'Car'), findsOneWidget);
      expect(find.text('Land Cruiser'), findsNothing);
      await tester.tap(find.widgetWithText(TextButton, 'Car'));
      await tester.pumpAndSettle();
      expect(find.text('Car'), findsOneWidget);
      expect(find.text('Toyota'), findsNothing);
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.text('إدارة الكتالوج'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('إدارة الكتالوج'))),
        TextDirection.rtl,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
  testWidgets('mobile layout shows drawer and login without overflow', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final app = AppState(api: SignedOutApi());
    await tester.pumpWidget(MotoPartAdmin(state: app));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Open local preview'));
    await tester.tap(find.text('Open local preview'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    expect(find.text('Advertisements'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
  testWidgets(
    'moderates a post and persists settings without optimistic success',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = PreviewApi();
      final app = AppState(api: api);
      await tester.pumpWidget(MotoPartAdmin(state: app));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Posts').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Land Cruiser original alloy wheels'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('APPROVED'));
      await tester.tap(find.text('APPROVED'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byType(TextFormField),
        'Reviewed for marketplace quality',
      );
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(api.records['posts']!.first['status'], 'APPROVED');
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.text('الوصف'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings').first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(api.autoApproval, false);
      await tester.tap(find.text('Advertisements').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('New advertisement'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save changes'));
      await tester.pumpAndSettle();
      expect(find.text('Please complete this field.'), findsWidgets);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );
}
