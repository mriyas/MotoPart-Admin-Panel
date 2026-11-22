import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motopart_admin/core/api.dart';
import 'package:motopart_admin/core/app_state.dart';
import 'package:motopart_admin/screens/catalog.dart';

class FailSecondCreate extends PreviewApi {
  final submitted = <String>[];
  bool fail = true;
  @override
  Future<dynamic> request(
    String method,
    String path, {
    Json? data,
    Json? query,
  }) {
    if (method == 'POST' && path == 'vehicle-types') {
      submitted.add(data!['nameEn'] as String);
      if (data['nameEn'] == 'Second' && fail) {
        fail = false;
        return Future.error(ApiException(503, 'Temporary save failure'));
      }
    }
    return super.request(method, path, data: data, query: query);
  }
}

Future<void> openEditor(
  WidgetTester tester,
  AppState app, {
  int level = 0,
}) async {
  tester.view.physicalSize = const Size(1100, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => showDialog<bool>(
              context: context,
              builder: (_) => CatalogEditor(app, level),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('city saves without hierarchy and has no parent selectors', (
    tester,
  ) async {
    final api = PreviewApi();
    final app = AppState(api: api);
    await openEditor(tester, app, level: catalogResources.indexOf('cities'));
    expect(find.text('Cities'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<String>), findsNothing);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Oman');
    await tester.enterText(fields.at(1), 'عمان');
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsNothing);
    final city = api.records['cities']!.singleWhere(
      (r) => r['nameEn'] == 'Oman',
    );
    expect(parentFields.any(city.containsKey), isFalse);
    expect(city['currencyCode'], 'AED');
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets('caps adds at 20, scrolls fields and allows removing rows', (
    tester,
  ) async {
    final app = AppState(api: PreviewApi());
    await openEditor(tester, app);
    for (var i = 1; i < 20; i++) {
      await tester.tap(find.text('Add row'));
      await tester.pumpAndSettle();
    }
    expect(find.text('20 / 20 entries'), findsOneWidget);
    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Add row'),
    );
    expect(button.onPressed, isNull);
    expect(find.text('Row 20').hitTestable(), findsOneWidget);
    expect(
      tester.widget<Scrollbar>(find.byType(Scrollbar)).thumbVisibility,
      true,
    );
    await tester.ensureVisible(find.byTooltip('Remove row').last);
    await tester.tap(find.byTooltip('Remove row').last);
    await tester.pumpAndSettle();
    expect(find.text('19 / 20 entries'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });

  testWidgets(
    'keeps unsaved rows and does not resend completed rows on retry',
    (tester) async {
      final api = FailSecondCreate();
      final app = AppState(api: api);
      await openEditor(tester, app);
      var fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'First');
      await tester.enterText(fields.at(1), 'الأول');
      await tester.tap(find.text('Add row'));
      await tester.pumpAndSettle();
      fields = find.byType(TextFormField);
      await tester.ensureVisible(fields.at(4));
      await tester.enterText(fields.at(4), 'Second');
      await tester.ensureVisible(fields.at(5));
      await tester.enterText(fields.at(5), 'الثاني');
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(find.text('Temporary save failure'), findsOneWidget);
      expect(api.submitted, ['First', 'Second']);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();
      expect(api.submitted, ['First', 'Second', 'Second']);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        api.records['vehicle-types']!
            .where((r) => r['nameEn'] == 'First')
            .length,
        1,
      );
      expect(
        api.records['vehicle-types']!
            .where((r) => r['nameEn'] == 'Second')
            .length,
        1,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      app.dispose();
    },
  );

  testWidgets('rejects duplicate rows before sending creates', (tester) async {
    final api = FailSecondCreate();
    final app = AppState(api: api);
    await openEditor(tester, app);
    await tester.tap(find.text('Add row'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    for (final pair in [
      (0, 'Duplicate'),
      (1, 'واحد'),
      (4, ' duplicate '),
      (5, 'اثنان'),
    ]) {
      await tester.ensureVisible(fields.at(pair.$1));
      await tester.enterText(fields.at(pair.$1), pair.$2);
    }
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Duplicate entry in this add.'), findsNWidgets(2));
    expect(api.submitted, isEmpty);
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
