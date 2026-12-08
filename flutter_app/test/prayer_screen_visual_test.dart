import 'dart:ui' show Locale, Size;
import 'package:flutter/material.dart' as material;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:salawat_quran/screens/prayer_screen.dart';
import 'package:salawat_quran/theme/app_theme.dart';
import 'package:salawat_quran/services/locale_controller.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    LocaleController.locale.value = const Locale('en');
  });

  testWidgets('prayer screen keeps its schedule and location actions on compact screens',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      material.MaterialApp(
        theme: AppTheme.materialData,
        home: const PrayerScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('Prayer times'), findsOneWidget);
    expect(find.text('Use my current location'), findsOneWidget);
    expect(find.text('Today’s schedule'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
