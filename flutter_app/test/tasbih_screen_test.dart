import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' as material;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:salawat_quran/screens/tasbih_screen.dart';
import 'package:salawat_quran/services/locale_controller.dart';
import 'package:salawat_quran/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    LocaleController.locale.value = const Locale('ar');
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    LocaleController.locale.value = const Locale('en');
  });

  testWidgets('Tasbih counter increments and keeps the target controls visible',
      (tester) async {
    await tester.pumpWidget(
      material.MaterialApp(
        theme: AppTheme.materialData,
        home: const TasbihScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byKey(const ValueKey('tasbih-counter')), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('tasbih-counter')));
    await tester.pump();

    expect(find.text('1'), findsOneWidget);
    expect(find.text('Custom target'), findsOneWidget);
    await tester.tap(find.text('99 repetitions'));
    await tester.pump();
    expect(find.text('0'), findsOneWidget);
    expect(find.text('of 99'), findsOneWidget);

    final resetAction = find.byKey(const ValueKey('tasbih-reset-action'));
    await tester.dragUntilVisible(
      resetAction,
      find.byType(ListView).first,
      const Offset(0, -250),
    );
    expect(resetAction, findsOneWidget);
    expect(find.text('Reset counter'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
