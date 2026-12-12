import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:salawat_quran/theme/mushaf_theme.dart';

void main() {
  group('Traditional Mushaf visual system', () {
    test('defines a warm paper palette and a readable maximum page width', () {
      expect(MushafTheme.paper, const Color(0xFFF7F1E5));
      expect(MushafTheme.ink, const Color(0xFF28251F));
      expect(MushafTheme.maxPageWidth, 620);
      expect(MushafTheme.darkPaper, isNot(MushafTheme.paper));
    });

    testWidgets('frames the page and keeps it centered on wide screens',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 700));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MushafPageFrame(
              dark: false,
              child: Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'),
            ),
          ),
        ),
      );

      expect(find.text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ'), findsOneWidget);
      final pageConstraint = find.byKey(
        const ValueKey('mushaf-page-width-constraint'),
      );
      expect(pageConstraint, findsOneWidget);
      expect(tester.getSize(pageConstraint).width, MushafTheme.maxPageWidth);
    });

    testWidgets('fits the Mushaf frame on a narrow phone viewport',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: MushafPageFrame(
              dark: true,
              child: Text('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'),
            ),
          ),
        ),
      );

      expect(find.text('الْحَمْدُ لِلَّهِ رَبِّ الْعَالَمِينَ'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
