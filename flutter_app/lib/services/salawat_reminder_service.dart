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
    await _storage.saveSalawatRemindersEnabled(enabled);
    await sync();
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
