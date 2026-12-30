import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as material;

import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import 'locale_controller.dart';
import '../screens/adhkar_screen.dart';
import '../screens/bookmarks_screen.dart';
import '../screens/calendar_screen.dart';
import '../screens/dedication_screen.dart';
import '../screens/fasting_screen.dart';
import '../screens/home_screen.dart';
import '../screens/more_screen.dart';
import '../screens/prayer_screen.dart';
import '../screens/qibla_screen.dart';
import '../screens/quran_reader_screen.dart';
import '../screens/quran_memorization_screen.dart';
import '../screens/daily_wird_screen.dart';
import '../screens/quran_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/tasbih_screen.dart';

/// Canonical route names and the single route-to-screen mapping.
abstract final class AppRoutes {
  static const home = '/home';
  static const quran = '/quran';
  static const prayer = '/prayer';
  static const qibla = '/qibla';
  static const more = '/more';
  static const quranReader = '/quran/reader';
  static const quranMemorization = '/quran/memorization';
  static const dailyWird = '/quran/daily-wird';
  static const bookmarks = '/quran/bookmarks';
  static const adhkar = '/adhkar';
  static const tasbih = '/tasbih';
  static const fasting = '/fasting';
  static const calendar = '/calendar';
  static const settings = '/settings';
  static const dedication = '/dedication';

  /// One canonical route name and screen factory for every app screen.
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  static final Map<String, Widget Function(Object?)> _screenBuilders = {
    // Flutter may request '/' before the configured '/home' initial route.
    // Treat the root as the same home screen so Back never reveals a fallback.
    '/': (_) => const HomeScreen(),
    home: (_) => const HomeScreen(),
    quran: (_) => const QuranScreen(),
    prayer: (_) => const PrayerScreen(),
    qibla: (_) => const QiblaScreen(),
    more: (_) => const MoreScreen(),
    quranReader: (arguments) {
      final reader = arguments is QuranReaderRouteArgs
          ? arguments
          : const QuranReaderRouteArgs(surahNumber: 1);
      return QuranReaderScreen(
        surahNumber: reader.surahNumber,
        startingAyah: reader.startingAyah,
        startingPage: reader.startingPage,
      );
    },
    quranMemorization: (_) => const QuranMemorizationScreen(),
    dailyWird: (_) => const DailyWirdScreen(),
    bookmarks: (_) => const BookmarksScreen(),
    adhkar: (_) => const AdhkarScreen(),
    tasbih: (_) => const TasbihScreen(),
    fasting: (_) => const FastingScreen(),
    calendar: (_) => const CalendarScreen(),
    settings: (_) => const SettingsScreen(),
    dedication: (_) => const DedicationScreen(),
  };

  static List<String> get allRoutes =>
      List<String>.unmodifiable(_screenBuilders.keys);

  static Widget screenForRoute(String route, {Object? arguments}) {
    final screenBuilder = _screenBuilders[route];
    return screenBuilder == null
        ? _UnknownRouteScreen(route: route)
        : screenBuilder(arguments);
  }

  /// Converts native widget URLs and Flutter route names into one of the
  /// canonical screen routes. Supports both salawatquran://prayer and
  /// salawatquran:///prayer, as well as the plain /prayer route.
  static String canonicalRouteName(String requestedName) {
    if (requestedName == '/') return home;

    final uri = Uri.tryParse(requestedName);
    if (uri != null && uri.scheme.toLowerCase() == 'salawatquran') {
      final host = uri.host.toLowerCase();
      final path = uri.path;
      if (host == 'prayer' || path == prayer || path == 'prayer') {
        return prayer;
      }
    }

    return requestedName;
  }

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final requestedName = settings.name ?? home;
    final routeName = canonicalRouteName(requestedName);
    final builder = (_) => screenForRoute(
          routeName,
          arguments: settings.arguments,
        );
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return CupertinoPageRoute<dynamic>(
        settings: settings,
        builder: builder,
      );
    }
    return material.MaterialPageRoute<dynamic>(
      settings: settings,
      builder: builder,
    );
  }
}

/// Typed arguments for opening a Quran passage through its canonical route.
class QuranReaderRouteArgs {
  const QuranReaderRouteArgs({
    required this.surahNumber,
    this.startingAyah = 1,
    this.startingPage,
  });

  final int surahNumber;
  final int startingAyah;
  final int? startingPage;
}


/// A deliberate fallback prevents misspelled or stale route names from
/// silently opening the home screen and hiding navigation defects.
class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen({required this.route});

  final String route;

  @override
  Widget build(BuildContext context) {
    final arabic = LocaleController.isArabic;
    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(arabic ? 'الصفحة غير متاحة' : 'Page unavailable'),
      ),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(CupertinoIcons.exclamationmark_triangle, size: 42),
                const SizedBox(height: 14),
                Text(
                  arabic ? 'تعذّر فتح هذه الصفحة' : 'This page could not be opened',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Text(
                  route,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: CupertinoColors.secondaryLabel),
                ),
                const SizedBox(height: 18),
                AdaptiveButton.filled(
                  onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil(
                    AppRoutes.home,
                    (_) => false,
                  ),
                  child: Text(arabic ? 'العودة إلى الرئيسية' : 'Go to home'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
