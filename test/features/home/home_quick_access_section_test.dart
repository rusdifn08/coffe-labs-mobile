import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coffee_hub_mobile/features/home/widgets/home_quick_access_section.dart';

void main() {
  testWidgets(
    'HomeQuickAccessSection shows Social, Live, Radar in portrait smartphone layout',
    (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: HomeQuickAccessSection(isEn: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final socialFinder = find.text('Social');
      final liveFinder = find.text('Live');
      final radarFinder = find.text('Radar');

      expect(socialFinder, findsOneWidget);
      expect(liveFinder, findsOneWidget);
      expect(radarFinder, findsOneWidget);
      expect(find.text('Marketplace'), findsNothing);

      final socialDx = tester.getCenter(socialFinder).dx;
      final liveDx = tester.getCenter(liveFinder).dx;
      final radarDx = tester.getCenter(radarFinder).dx;
      expect(socialDx, lessThan(liveDx));
      expect(liveDx, lessThan(radarDx));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeQuickAccessSection shows Social Coffee, Beans Radar, Live Brewing in landscape smartphone layout',
    (tester) async {
      tester.view.physicalSize = const Size(780, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: HomeQuickAccessSection(isEn: false),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final socialFinder = find.text('Social Coffee');
      final radarFinder = find.text('Beans Radar');
      final liveFinder = find.text('Live Brewing');

      expect(socialFinder, findsOneWidget);
      expect(radarFinder, findsOneWidget);
      expect(liveFinder, findsOneWidget);
      expect(find.text('Marketplace'), findsNothing);

      final socialDx = tester.getCenter(socialFinder).dx;
      final radarDx = tester.getCenter(radarFinder).dx;
      final liveDx = tester.getCenter(liveFinder).dx;
      expect(socialDx, lessThan(radarDx));
      expect(radarDx, lessThan(liveDx));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'HomeQuickAccessSection shows Social Coffee, Beans Radar, Live Brewing in large tablet layout',
    (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: HomeQuickAccessSection(isEn: true),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final socialFinder = find.text('Social Coffee');
      final radarFinder = find.text('Beans Radar');
      final liveFinder = find.text('Live Brewing');

      expect(socialFinder, findsOneWidget);
      expect(radarFinder, findsOneWidget);
      expect(liveFinder, findsOneWidget);

      final socialDx = tester.getCenter(socialFinder).dx;
      final radarDx = tester.getCenter(radarFinder).dx;
      final liveDx = tester.getCenter(liveFinder).dx;
      expect(socialDx, lessThan(radarDx));
      expect(radarDx, lessThan(liveDx));
      expect(tester.takeException(), isNull);
    },
  );
}
