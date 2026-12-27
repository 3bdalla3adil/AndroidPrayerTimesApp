import 'package:flutter/cupertino.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salawat_quran/services/app_routes.dart';

void main() {
  group('AppRoutes', () {
    test('every screen has one unique canonical route name', () {
      expect(AppRoutes.allRoutes.toSet().length, AppRoutes.allRoutes.length);
      expect(AppRoutes.allRoutes, containsAll([
        AppRoutes.home,
        AppRoutes.quran,
        AppRoutes.prayer,
        AppRoutes.qibla,
        AppRoutes.more,
        AppRoutes.quranReader,
        AppRoutes.quranMemorization,
        AppRoutes.dailyWird,
        AppRoutes.bookmarks,
        AppRoutes.adhkar,
        AppRoutes.tasbih,
        AppRoutes.fasting,
        AppRoutes.calendar,
        AppRoutes.settings,
        AppRoutes.dedication,
      ]));
      expect(AppRoutes.allRoutes, hasLength(15));
    });

    test('every canonical route resolves to a named page route', () {
      for (final name in AppRoutes.allRoutes) {
        final route = AppRoutes.onGenerateRoute(RouteSettings(name: name));
        expect(route, isA<PageRoute<dynamic>>(), reason: 'Route $name');
        expect(route.settings.name, name);
      }
    });

    test('Quran reader route accepts typed navigation arguments', () {
      const args = QuranReaderRouteArgs(
        surahNumber: 18,
        startingAyah: 10,
        startingPage: 293,
      );
      final route = AppRoutes.onGenerateRoute(
        const RouteSettings(
          name: AppRoutes.quranReader,
          arguments: args,
        ),
      );

      expect(route.settings.name, AppRoutes.quranReader);
      expect(route.settings.arguments, args);
    });
  });
}
