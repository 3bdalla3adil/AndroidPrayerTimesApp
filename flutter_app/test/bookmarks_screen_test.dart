import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:salawat_quran/core/adaptive_controls.dart';
import 'package:salawat_quran/screens/bookmarks_screen.dart';
import 'package:salawat_quran/services/locale_controller.dart';
import 'package:salawat_quran/services/storage_service.dart';
import 'package:salawat_quran/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    LocaleController.locale.value = const Locale('en');
  });

  testWidgets('bookmarks show saved ayahs, search, and remove persistently', (tester) async {
    LocaleController.locale.value = const Locale('en');
    final storage = StorageService();
    await storage.saveBookmarks([(1, 1), (2, 255)]);

    await tester.pumpWidget(const MaterialApp(home: BookmarksScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Your meaningful moments'), findsOneWidget);
    expect(find.byKey(const ValueKey('bookmark-1-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('bookmark-2-255')), findsOneWidget);

    await tester.enterText(find.byType(EditableText), '255');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bookmark-2-255')), findsOneWidget);
    expect(find.byKey(const ValueKey('bookmark-1-1')), findsNothing);

    await tester.enterText(find.byType(EditableText), '');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('bookmark-1-1')), findsOneWidget);

    final removeButton = find.descendant(
      of: find.byKey(const ValueKey('bookmark-1-1')),
      matching: find.byType(AdaptiveButton),
    );
    await tester.ensureVisible(removeButton);
    await tester.pumpAndSettle();
    await tester.tap(removeButton);
    await tester.pumpAndSettle();
    expect(find.text('Remove bookmark?'), findsOneWidget);
    expect(find.text('Remove'), findsOneWidget);
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('bookmark-1-1')), findsNothing);
    expect(await storage.loadBookmarks(), [(2, 255)]);
  });

  testWidgets('empty bookmarks state is localized in Arabic', (tester) async {
    LocaleController.locale.value = const Locale('ar');
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: BookmarksScreen()));
    await tester.pumpAndSettle();

    expect(find.text('العلامات المرجعية'), findsOneWidget);
    expect(find.text('لا توجد علامات مرجعية بعد'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic bookmark cards fit a compact phone width', (tester) async {
    LocaleController.locale.value = const Locale('ar');
    await StorageService().saveBookmarks([(1, 1), (2, 255)]);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const MaterialApp(home: BookmarksScreen()));
    await tester.pumpAndSettle();

    expect(find.text('مواضعك المميزة'), findsOneWidget);
    expect(find.byKey(const ValueKey('bookmark-1-1')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('bookmark ayah label remains readable in dark mode', (tester) async {
    LocaleController.locale.value = const Locale('en');
    await StorageService().saveBookmarks([(1, 1)]);
    await tester.pumpWidget(
      MaterialApp(
        home: CupertinoTheme(
          data: const CupertinoThemeData(brightness: Brightness.dark),
          child: const BookmarksScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final labelFinder = find.text('Ayah 1');
    final label = tester.widget<Text>(labelFinder);
    final resolvedColor = AppTheme.iconTint.resolveFrom(tester.element(labelFinder));
    expect(label.style?.color, resolvedColor);
    expect(label.style?.color, isNot(AppTheme.deepEmerald));
  });
}
