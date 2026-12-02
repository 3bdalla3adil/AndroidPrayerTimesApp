import 'dart:io';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/app_preferences.dart';
import 'prayer_service.dart';

class ReminderService {
  ReminderService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    tzdata.initializeTimeZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(settings: settings);
  }

  static Future<bool> _requestPermission() async {
    if (Platform.isAndroid) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      return await android?.requestNotificationsPermission() ?? false;
    }
    if (Platform.isIOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return await ios?.requestPermissions(
            alert: true,
            badge: false,
            sound: true,
          ) ??
          false;
    }
    return false;
  }

  static Future<int> schedulePrayerReminders({
    required SavedLocation location,
    required CalculationMethodId method,
  }) async {
    await _plugin.cancelAll();
    if (!await _requestPermission()) {
      throw StateError(
        'Notification permission was not granted. Enable it in device settings to receive prayer alerts.',
      );
    }

    final now = DateTime.now();
    var notificationId = 1;

    for (var day = 0; day < 7; day += 1) {
      final date = addCalendarDays(now, day);
      final prayers = calculatePrayerTimes(location, date, method);
      for (final prayer in prayers) {
        if (!prayer.time.isAfter(now)) continue;
        await _plugin.zonedSchedule(
          id: notificationId++,
          title: '${prayer.name} Athan',
          body: 'The ${prayer.name} prayer time has begun.',
          scheduledDate: tz.TZDateTime.from(prayer.time.toUtc(), tz.UTC),
          notificationDetails: const NotificationDetails(
            android: AndroidNotificationDetails(
              'prayer_alerts',
              'Prayer alerts',
              channelDescription: 'Local prayer-time reminders.',
              importance: Importance.high,
              priority: Priority.high,
              playSound: true,
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: false,
              presentSound: true,
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
    return notificationId - 1;
  }

  static Future<void> cancelPrayerReminders() => _plugin.cancelAll();
}
