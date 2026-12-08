import 'dart:ui' show Size;
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart' as material;
import 'package:flutter_test/flutter_test.dart';

import 'package:salawat_quran/screens/more_screen.dart';
import 'package:salawat_quran/services/app_routes.dart';
import 'package:salawat_quran/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Material feature library shows the premium intro on narrow screens',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      material.MaterialApp(
        theme: AppTheme.materialData,
        home: const MoreScreen(),
      ),
    );

    expect(find.byKey(const ValueKey('more-intro-card')), findsOneWidget);
    expect(find.text('كل أدواتك الإيمانية في مكان واحد'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cupertino feature library keeps the intro and existing sections',
      (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await tester.pumpWidget(
      CupertinoApp(
        theme: AppTheme.data,
        home: const MoreScreen(),
      ),
    );

    expect(find.byKey(const ValueKey('more-intro-card')), findsOneWidget);
    expect(find.text('العلامات المرجعية'), findsOneWidget);
    final settingsDestination = find.byKey(
      ValueKey('more-destination-${AppRoutes.settings}'),
    );
    await tester.dragUntilVisible(
      settingsDestination,
      find.byType(ListView).first,
      const Offset(0, -250),
    );
    expect(settingsDestination, findsOneWidget);
    expect(find.text('الإعدادات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });
}
