import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:salawat_quran/screens/quran_memorization_screen.dart';
import 'package:salawat_quran/services/locale_controller.dart';
import 'package:salawat_quran/services/storage_service.dart';
import 'package:salawat_quran/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    LocaleController.locale.value = const Locale('ar');
  });

  testWidgets('memorization screen reveals ayah and saves mastered progress', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: QuranMemorizationScreen()));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('حفظ القرآن'), findsOneWidget);
    final passageCard = find.byKey(
      const ValueKey('memorization-current-passage-card'),
    );
    await tester.dragUntilVisible(
      passageCard,
      find.byType(ListView).first,
      const Offset(0, -250),
    );
    final revealLabel = find.byKey(
      const ValueKey('memorization-reveal-ayah-label'),
    );
    await tester.scrollUntilVisible(
      revealLabel,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(revealLabel).dy, lessThan(tester.view.physicalSize.height / tester.view.devicePixelRatio));
    await tester.tap(revealLabel);
    await tester.pumpAndSettle();
    final hideLabel = find.byKey(
      const ValueKey('memorization-hide-ayah-label'),
    );
    await tester.scrollUntilVisible(
      hideLabel,
      180,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(hideLabel, findsOneWidget);

    await tester.ensureVisible(find.text('حفظت الآية'));
    await tester.pump();
    await tester.tap(find.text('حفظت الآية'));
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final storage = StorageService();
    expect((await storage.loadMemorizedAyahs()).contains('1:1'), isTrue);
    expect((await storage.loadMemorizationSession())['current'], 2);
  });

  testWidgets('English memorization layout fits a compact phone width', (tester) async {
    LocaleController.locale.value = const Locale('en');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: QuranMemorizationScreen()));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Quran memorization'), findsOneWidget);
    expect(find.text('Your memorization journey'), findsOneWidget);
    expect(find.text('CURRENT PASSAGE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic memorization layout fits a compact phone width', (tester) async {
    LocaleController.locale.value = const Locale('ar');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: QuranMemorizationScreen()));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('حفظ القرآن'), findsOneWidget);
    expect(find.text('رحلتك مع الحفظ'), findsOneWidget);
    expect(find.text('المقطع الحالي'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('ayah badge and hidden-ayah icon remain readable in dark mode', (tester) async {
    LocaleController.locale.value = const Locale('ar');
    await tester.pumpWidget(
      MaterialApp(
        home: CupertinoTheme(
          data: const CupertinoThemeData(brightness: Brightness.dark),
          child: const QuranMemorizationScreen(),
        ),
      ),
    );
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    final passageCard = find.byKey(
      const ValueKey('memorization-current-passage-card'),
    );
    await tester.dragUntilVisible(
      passageCard,
      find.byType(ListView).first,
      const Offset(0, -250),
    );
    final badgeFinder = find.text('الآية 1 / 7');
    final badge = tester.widget<Text>(badgeFinder);
    final resolvedColor = CupertinoDynamicColor.resolve(
      AppTheme.iconTint,
      tester.element(badgeFinder),
    );
    expect(badge.style?.color, resolvedColor);

    final eyeFinder = find.byIcon(CupertinoIcons.eye_slash);
    final eye = tester.widget<Icon>(eyeFinder);
    expect(eye.color, resolvedColor);
  });
}
