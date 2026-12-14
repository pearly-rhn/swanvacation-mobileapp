import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sandalbarunofb/controllers/app_controller.dart';
import 'package:sandalbarunofb/views/customer/home_view.dart';

void main() {
  setUp(() {
    app.resetPersonal();
  });

  group('Home Catalog visual & responsiveness', () {
    for (final (label, size) in const [
      ('narrow phone 360x780', Size(360, 780)),
      ('standard phone 412x915', Size(412, 915)),
      ('desktop web 1280x800', Size(1280, 800)),
    ]) {
      testWidgets('renders catalog without overflow on $label', (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(const MaterialApp(home: Home()));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Cloud Marshmallow Slide'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();

        expect(find.text('Pilihan Terlaris'), findsOneWidget);
        expect(find.text('Cloud Marshmallow Slide'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Home Catalog interactive features', () {
    testWidgets('search filters products live and reset restores all', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: Home()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Daisy');
      await tester.pumpAndSettle();

      expect(find.text('Daisy Jibbitz Charm Set'), findsOneWidget);
      expect(find.text('Cloud Marshmallow Slide'), findsNothing);

      await tester.tap(find.text('Reset Filter'));
      await tester.pumpAndSettle();

      expect(find.text('Cloud Marshmallow Slide'), findsOneWidget);
    });

    testWidgets('segment pill Wanita filters out Pria-only product', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MaterialApp(home: Home()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Wanita').first);
      await tester.pumpAndSettle();

      expect(find.text('Cloud Marshmallow Slide'), findsOneWidget);
      expect(find.text('Marshmallow Strap Slide'), findsNothing);
    });
  });
}
