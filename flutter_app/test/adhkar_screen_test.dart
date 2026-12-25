import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:salawat_quran/core/adaptive_controls.dart';
import 'package:salawat_quran/screens/adhkar_screen.dart';
import 'package:salawat_quran/services/storage_service.dart';
import 'package:salawat_quran/services/locale_controller.dart';
import 'package:salawat_quran/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    LocaleController.locale.value = const Locale('en');
  });

  tearDown(() {
    LocaleController.locale.value = const Locale('ar');
  });

  test('daily adhkar counters increment, decrement, and persist', () async {
    final storage = StorageService();
    await storage.saveAdhkarProgress({'0': 2});

    expect(await storage.loadAdhkarProgress(), {'0': 2});

    await storage.saveAdhkarProgress({'0': 1, '1': 4});
    expect(await storage.loadAdhkarProgress(), {'0': 1, '1': 4});
  });

  test('daily progress is isolated by local calendar date', () async {
    final storage = StorageService();
    final dayOne = DateTime(2026, 11, 7);
    final dayTwo = DateTime(2026, 11, 8);

    await storage.saveAdhkarProgress({'0': 3}, date: dayOne);

    expect(await storage.loadAdhkarProgress(date: dayOne), {'0': 3});
    expect(await storage.loadAdhkarProgress(date: dayTwo), isEmpty);
  });

  test('malformed adhkar progress entries are ignored', () async {
    final storage = StorageService();
    await storage.prefs.setStringList(
      'daily_adhkar_progress_2026-11-07',
      const ['0:2', 'bad-entry', '1:nope', ':4', '2:-1'],
    );

    expect(
      await storage.loadAdhkarProgress(date: DateTime(2026, 11, 7)),
      {'0': 2},
    );
  });

  testWidgets('adhkar screen shows counters and saves a repetition', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AdhkarScreen()));
    await tester.pumpAndSettle();

    expect(find.text('TODAY’S JOURNEY'), findsOneWidget);
    expect(find.byKey(const ValueKey('adhkar-progress-hero')), findsOneWidget);
    expect(find.text('0 / 110'), findsOneWidget);
    expect(find.text('repetitions'), findsOneWidget);
    expect(find.text('Astaghfirullah'), findsOneWidget);
    expect(find.text('20 adhkar'), findsOneWidget);

    await tester.tap(
      find.ancestor(
        of: find.text('Count'),
        matching: find.byType(AdaptiveButton),
      ).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('1 / 110'), findsOneWidget);
    expect(find.text('1 / 3'), findsOneWidget);
    expect(await StorageService().loadAdhkarProgress(), {'0': 1});
  });

  testWidgets('Arabic Adhkar layout fits a compact phone width', (tester) async {
    LocaleController.locale.value = const Locale('ar');
    tester.view.physicalSize = const Size(320, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: AdhkarScreen()));
    await tester.pumpAndSettle();

    expect(find.text('الأذكار اليومية'), findsOneWidget);
    expect(find.text('رحلتك اليوم'), findsOneWidget);
    expect(find.text('وردك اليومي'), findsOneWidget);
    expect(find.text('تسبيح'), findsWidgets);
    await tester.dragUntilVisible(
      find.byKey(const ValueKey('adhkar-card-5')),
      find.byType(ListView).first,
      const Offset(0, -250),
    );
    expect(find.byKey(const ValueKey('adhkar-card-5')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('first count after local midnight starts a fresh day', (tester) async {
    var now = DateTime(2026, 11, 7, 23, 59);
    final storage = StorageService();
    await storage.saveAdhkarProgress({'0': 2}, date: DateTime(2026, 11, 7));

    await tester.pumpWidget(
      MaterialApp(home: AdhkarScreen(now: () => now)),
    );
    await tester.pumpAndSettle();
    expect(find.text('2 / 110'), findsOneWidget);
    expect(find.text('repetitions'), findsOneWidget);

    now = DateTime(2026, 11, 8, 0, 1);
    await tester.tap(
      find.ancestor(
        of: find.text('Count'),
        matching: find.byType(AdaptiveButton),
      ).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('1 / 110'), findsOneWidget);
    expect(find.text('repetitions'), findsOneWidget);
    expect(
      await storage.loadAdhkarProgress(date: DateTime(2026, 11, 7)),
      {'0': 2},
    );
    expect(
      await storage.loadAdhkarProgress(date: DateTime(2026, 11, 8)),
      {'0': 1},
    );
  });

  testWidgets('completed count remains readable in dark mode', (tester) async {
    await StorageService().saveAdhkarProgress({'0': 3});
    await tester.pumpWidget(
      MaterialApp(
        home: CupertinoTheme(
          data: const CupertinoThemeData(brightness: Brightness.dark),
          child: const AdhkarScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final countFinder = find.text('3 / 3');
    final count = tester.widget<Text>(countFinder);
    final resolvedColor = AppTheme.iconTint.resolveFrom(tester.element(countFinder));
    expect(count.style?.color, resolvedColor);
    expect(count.style?.color, isNot(AppTheme.deepEmerald));
  });
}
