import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:salawat_quran/theme/app_theme.dart';
import 'package:salawat_quran/core/adaptive_page_scaffold.dart';
import 'package:salawat_quran/theme/islamic_page_background.dart';

void main() {
  group('Islamic visual system', () {
    test('uses the shared emerald and antique-gold palette', () {
      final theme = AppTheme.materialData;
      expect(theme.colorScheme.primary, AppTheme.deepEmerald);
      expect(theme.colorScheme.secondary, AppTheme.antiqueGold);
      expect(theme.iconTheme.color, AppTheme.deepEmerald);
    });

    test('shares layout, typography, and dark-mode tokens', () {
      expect(AppTheme.screenPadding, const EdgeInsets.all(16));
      expect(AppTheme.radiusCard, 20);
      expect(AppTheme.radiusControl, 14);
      expect(AppTheme.data.primaryColor, AppTheme.emerald);
      expect(AppTheme.materialDarkData.colorScheme.surface, AppTheme.darkSurface);
      expect(AppTheme.materialData.filledButtonTheme.style, isNotNull);
      expect(AppTheme.materialData.inputDecorationTheme.filled, isTrue);
    });


    testWidgets('uses a matching dark surface when the system is dark',
        (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.dark),
          home: const AdaptivePageScaffold(child: Text('Dark page')),
        ),
      );

      final scaffold = tester.widget<CupertinoPageScaffold>(
        find.byType(CupertinoPageScaffold),
      );
      expect(scaffold.backgroundColor, AppTheme.midnightGreen);
    });

    testWidgets('keeps the warm parchment surface in light mode',
        (tester) async {
      await tester.pumpWidget(
        CupertinoApp(
          theme: const CupertinoThemeData(brightness: Brightness.light),
          home: const AdaptivePageScaffold(child: Text('Light page')),
        ),
      );

      final scaffold = tester.widget<CupertinoPageScaffold>(
        find.byType(CupertinoPageScaffold),
      );
      expect(scaffold.backgroundColor, const Color(0xFFF5F2E9));
    });

    testWidgets('page background paints a decorative layer behind content',
        (tester) async {
      await tester.pumpWidget(
        const CupertinoApp(
          home: IslamicPageBackground(
            child: Center(child: Text('Salawat')),
          ),
        ),
      );

      expect(find.text('Salawat'), findsOneWidget);
      expect(find.byType(CustomPaint), findsAtLeastNWidgets(1));
    });
  });
}
