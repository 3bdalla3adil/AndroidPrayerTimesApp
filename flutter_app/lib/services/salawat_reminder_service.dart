import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'storage_service.dart';
import 'notification_service.dart';

/// OS-managed repeating Salawat reminders; no Dart timer or network is needed.
class SalawatReminderService {
  SalawatReminderService(this._storage);
  final StorageService _storage;

  static const intervalOptions = <int>[60, 120, 180, 240, 360, 480, 720, 1440];
  static const _androidChannel = MethodChannel('com.salawat_quran/salawat_reminders');
  static const _iosChannel = MethodChannel('com.salawat_quran/ios_prayer_notifications');

  Future<void> setEnabled(bool enabled) async {
    final previous = await _storage.loadSalawatRemindersEnabled();
    if (previous == enabled) {
      await sync();
      return;
    }

    // Persist optimistically so sync() reads the requested state, but roll
    // back if the native scheduler rejects the request. The Settings switch
    // must never claim a reminder is enabled when no OS reminder was created.
    await _storage.saveSalawatRemindersEnabled(enabled);
    try {
      await sync();
    } catch (_) {
      await _storage.saveSalawatRemindersEnabled(previous);
      try {
        await sync();
      } catch (_) {
        // Preserve the original scheduling error for the UI.
      }
      rethrow;
    }
  }

  Future<void> setIntervalMinutes(int minutes) async {
    if (!intervalOptions.contains(minutes)) {
      throw ArgumentError.value(minutes, 'minutes', 'Unsupported interval');
    }
    await _storage.saveSalawatReminderIntervalMinutes(minutes);
    if (await _storage.loadSalawatRemindersEnabled()) await sync();
  }

  Future<void> sync() async {
    final enabled = await _storage.loadSalawatRemindersEnabled();
    if (!enabled) {
      await _cancel();
      return;
    }
    await NotificationService.initialize();
    final minutes = await _storage.loadSalawatReminderIntervalMinutes();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _iosChannel.invokeMethod<bool>('enableSalawatReminder', {'intervalSeconds': minutes * 60});
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      await _androidChannel.invokeMethod<bool>('enable', {'intervalMinutes': minutes});
    }
  }

  Future<void> _cancel() async {
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _iosChannel.invokeMethod<bool>('disableSalawatReminder');
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      await _androidChannel.invokeMethod<bool>('disable');
    }
  }
}
