import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';

import 'locale_controller.dart';
import 'prayer_service.dart';
import 'storage_service.dart';

/// Synchronizes a rolling 30-day prayer schedule with the native widgets.
/// iOS renders a true Lock Screen Widget (WidgetKit); Android exposes the
/// equivalent as a home-screen App Widget because Android no longer supports
/// third-party lock-screen widgets on current Android versions.
class NextPrayerWidgetService {
  NextPrayerWidgetService(this._prayerService, this._storage);

  final PrayerService _prayerService;
  final StorageService _storage;

  static const appGroupId = 'group.com.salawat_quran';
  static const iosWidgetKind = 'NextPrayerLockScreenWidget';
  static const androidWidgetProvider = 'NextPrayerWidgetProvider';

  static Future<void> initialize() async {
    if (kIsWeb) return;
    if (Platform.isIOS) {
      await HomeWidget.setAppGroupId(appGroupId);
    }
  }

  Future<void> setEnabled(bool enabled) async {
    // Settings can be opened before the fire-and-forget startup sequence has
    // initialized HomeWidget's App Group. Always select the shared suite before
    // writing so the Runner and WidgetKit extension see the same values.
    await initialize();
    await _storage.saveNextPrayerWidgetEnabled(enabled);
    await HomeWidget.saveWidgetData<bool>('widget_enabled', enabled);
    if (enabled) {
      await refresh();
    } else {
      // Clear the shared schedule as well as the flag. Otherwise old prayer
      // records can survive a disable/enable cycle and appear in a stale widget.
      await HomeWidget.saveWidgetData<String>('prayer_schedule', '[]');
      await HomeWidget.saveWidgetData<String>(
        'widget_locale', LocaleController.isArabic ? 'ar' : 'en',
      );
      if (Platform.isIOS) {
        await _syncWatch(enabled: false, schedule: '[]');
      }
      await HomeWidget.updateWidget(
        name: androidWidgetProvider,
        androidName: androidWidgetProvider,
        iOSName: iosWidgetKind,
      );
    }
  }

  static const _watchSyncChannel = MethodChannel('com.salawat_quran/watch_sync');

  Future<void> _syncWatch({
    required bool enabled,
    required String schedule,
    String locale = 'ar',
  }) async {
    try {
      await _watchSyncChannel.invokeMethod<void>('syncNextPrayer', {
        'enabled': enabled,
        'schedule': schedule,
        'locale': locale,
      });
    } on MissingPluginException {
      // The native watch companion is added by the iOS project setup script.
    } catch (error) {
      debugPrint('Apple Watch prayer sync failed: $error');
    }
  }

  Future<void> refresh() async {
    if (kIsWeb || !await _storage.loadNextPrayerWidgetEnabled()) return;
    try {
      // Ensure writes always target group.com.salawat_quran, even when refresh
      // is triggered before the background startup initializer has completed.
      await initialize();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final entries = <Map<String, Object>>[];
      // Keep a generous offline horizon so native widgets continue showing
      // accurate upcoming prayers even when the user does not open the app
      // for several days. OS background refresh is opportunistic, so the
      // schedule must not depend on a daily Flutter launch.
      for (var day = 0; day < 30; day++) {
        final prayers = await _prayerService.forDate(today.add(Duration(days: day)));
        for (final prayer in prayers) {
          entries.add({
            'name': prayer.name,
            'arabicName': prayer.arabicName,
            'timestamp': prayer.time.toUtc().toIso8601String(),
          });
        }
      }
      await HomeWidget.saveWidgetData<bool>('widget_enabled', true);
      await HomeWidget.saveWidgetData<String>('prayer_schedule', jsonEncode(entries));
      final locale = LocaleController.isArabic ? 'ar' : 'en';
      await HomeWidget.saveWidgetData<String>('widget_locale', locale);
      if (Platform.isIOS) {
        await _syncWatch(
          enabled: true,
          schedule: jsonEncode(entries),
          locale: locale,
        );
      }
      await HomeWidget.updateWidget(
        name: androidWidgetProvider,
        androidName: androidWidgetProvider,
        iOSName: iosWidgetKind,
      );
    } catch (error, stackTrace) {
      debugPrint('Next prayer widget refresh failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }
}
