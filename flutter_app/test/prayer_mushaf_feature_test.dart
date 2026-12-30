import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:salawat_quran/services/storage_service.dart';
import 'package:salawat_quran/services/app_routes.dart';
import 'package:salawat_quran/theme/mushaf_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Mushaf theme and prayer screen requirements', () {
    setUp(() {
      SharedPreferencesAsyncPlatform.instance = InMemorySharedPreferencesAsync.empty();
    });
    test('uses the shared parchment, ink, olive and gold palette', () {
      expect(MushafTheme.paper.value, 0xFFF7F1E5);
      expect(MushafTheme.ink.value, 0xFF28251F);
      expect(MushafTheme.olive.value, 0xFF65704F);
      expect(MushafTheme.gold.value, 0xFFB99A58);
    });

    test('prayer screen remains the single canonical prayer route', () {
      expect(AppRoutes.allRoutes.where((route) => route == AppRoutes.prayer), hasLength(1));
      expect(AppRoutes.allRoutes.toSet(), hasLength(AppRoutes.allRoutes.length));
    });

    test('prayer reminder master switch and per-prayer choices persist', () async {
      final storage = StorageService();
      await storage.saveAthanRemindersEnabled(true);
      await storage.saveEnabledPrayerNames({'Fajr', 'Isha'});
      expect(await storage.loadAthanRemindersEnabled(), isTrue);
      expect(await storage.loadEnabledPrayerNames(), {'Fajr', 'Isha'});
    });

    test('Athan voice, playback mode and advance reminder persist', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.saveAthanSound('traditional');
      await storage.saveAthanPlaybackMode('full');
      await storage.savePrePrayerReminderMinutes(15);
      expect(await storage.loadAthanSound(), 'traditional');
      expect(await storage.loadAthanPlaybackMode(), 'full');
      expect(await storage.loadPrePrayerReminderMinutes(), 15);
    });

    test('per-prayer time adjustments can be saved and reset', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.savePrayerTimeAdjustments({'Fajr': -10, 'Isha': 15});
      expect(await storage.loadPrayerTimeAdjustments(), {'Fajr': -10, 'Isha': 15});
      await storage.savePrayerTimeAdjustments({'Isha': 15});
      expect(await storage.loadPrayerTimeAdjustments(), {'Isha': 15});
    });

    test('next-prayer widget enablement persists', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = StorageService();
      await storage.saveNextPrayerWidgetEnabled(true);
      expect(await storage.loadNextPrayerWidgetEnabled(), isTrue);
      await storage.saveNextPrayerWidgetEnabled(false);
      expect(await storage.loadNextPrayerWidgetEnabled(), isFalse);
    });
  });
}
