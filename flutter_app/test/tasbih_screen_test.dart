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

    final counterFinder = find.byKey(const ValueKey('tasbih-counter'));
    expect(counterFinder, findsOneWidget);
    expect(
      tester.widget<Semantics>(counterFinder).properties.label,
      'Tap to count. 0 of 33',
    );

    await tester.tap(find.byKey(const ValueKey('tasbih-counter')));
    await tester.pump();

    expect(
      tester.widget<Semantics>(counterFinder).properties.label,
      'Tap to count. 1 of 33',
    );
    expect(find.text('Custom target'), findsOneWidget);
    final target99 = find.text('99 repetitions');
    await tester.ensureVisible(target99);
    await tester.pumpAndSettle();
    expect(tester.getRect(target99).overlaps(tester.getRect(find.byType(Scrollable).first)), isTrue);
    await tester.tap(target99);
    await tester.pump();
    expect(
      tester.widget<Semantics>(counterFinder).properties.label,
      'Tap to count. 0 of 99',
    );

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
