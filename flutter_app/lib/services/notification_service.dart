import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static final AudioPlayer _testAudioPlayer = AudioPlayer();
  static const MethodChannel _iosPrayerChannel = MethodChannel(
    'com.salawat_quran/ios_prayer_notifications',
  );

  static const _defaultSoundId = 'default';
  static const _fajrSoundId = 'fajr_makkah';
  // Android notification channels are immutable after creation, including their
  // sound. Use a versioned channel namespace so older installs receive fresh
  // sound-enabled channels after upgrading the app.
  static const _channelVersion = 'v3';
  static const int prayerIdBase = 1000;
  static const int prePrayerIdBase = 2000;
  static const int maxScheduledPrayerIds = 120;
  static bool _initialized = false;
  static bool _exactAlarmReady = true;
  static final ValueNotifier<String?> lastPayload = ValueNotifier<String?>(null);

  // Only sounds whose files are actually bundled are exposed here.
  // Add another entry only after its audio file is added to assets/audio,
  // Android res/raw and the iOS Runner resources.
  static const soundLabels = <String, String>{
    'default': 'Athan — Default',
    'madinah': 'Athan — Madinah',
    'dubai': 'Athan — Dubai',
    'fajr_madinah': 'Fajr Athan — Madinah',
    'fajr_makkah': 'Fajr Athan — Makkah (Masjid al-Haram)',
  };

  static const soundResources = <String, String>{
    'default': 'azan',
    'madinah': 'azan_madinah',
    'dubai': 'azan_dubai',
    'fajr_madinah': 'azan_fajr_madinah',
    'fajr_makkah': 'azan_fajr_makkah',
  };

  static String soundForPrayer(String prayerName, String normalSoundId) =>
      prayerName.toLowerCase() == 'fajr' ? _fajrSoundId : normalSoundId;

  static String _soundResource(String soundId) =>
      soundResources[soundId] ?? soundResources[_defaultSoundId]!;

  static Future<void> initialize() async {
    if (_initialized) return;
    tz_data.initializeTimeZones();
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));

    const ios = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');

    await _plugin.initialize(
      settings: const InitializationSettings(android: android, iOS: ios),
      onDidReceiveNotificationResponse: (response) {
        lastPayload.value = response.payload;
      },
    );

    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      lastPayload.value = launch?.notificationResponse?.payload;
    }

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    // Permission prompts are user-initiated via requestPermissions(), not startup.
    if (androidPlugin != null) {
      await _createSoundChannels(androidPlugin);
      // Checking exact-alarm access is safe during startup; requesting it is
      // deferred until the user explicitly enables prayer reminders.
      _exactAlarmReady =
          await androidPlugin.canScheduleExactNotifications() ?? false;
    }

    // iOS prayer permissions are requested explicitly when the user enables Athan.

    // Do not trigger an Android permission dialog during cold start. Ask only after
    // the user opts in to Athan or Tahajjud reminders.
    _initialized = true;
  }

  /// Requests notification permission without requesting exact-alarm access.
  /// Salawat reminders are periodic convenience notifications, not alarms.
  static Future<bool> requestSalawatPermissions() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return await _iosPrayerChannel.invokeMethod<bool>('requestPermissions') ?? false;
    }
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    return await androidPlugin?.requestNotificationsPermission() ?? true;
  }

  static Future<void> requestPermissions() async {
    await initialize();

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
      final exact = await androidPlugin.canScheduleExactNotifications();
      if (exact != true) {
        await androidPlugin.requestExactAlarmsPermission();
      }
      _exactAlarmReady =
          await androidPlugin.canScheduleExactNotifications() ?? false;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _iosPrayerChannel.invokeMethod<bool>('requestPermissions');
    }
  }

  static String _channelIdForSound(String soundId) =>
      'athan_prayer_${_channelVersion}_$soundId';

  static Future<void> _createSoundChannels(
    AndroidFlutterLocalNotificationsPlugin androidPlugin,
  ) async {
    for (final entry in soundResources.entries) {
      await androidPlugin.createNotificationChannel(
        AndroidNotificationChannel(
          _channelIdForSound(entry.key),
          'Prayer Times — ${soundLabels[entry.key] ?? entry.key}',
          description: 'Prayer notifications with Athan audio',
          importance: Importance.max,
          playSound: true,
          sound: RawResourceAndroidNotificationSound(entry.value),
          enableVibration: true,
          audioAttributesUsage: AudioAttributesUsage.alarm,
        ),
      );
    }
  }

  static AndroidNotificationDetails _androidDetails(String soundId) {
    final resource = _soundResource(soundId);
    final channelId = _channelIdForSound(soundId);
    return AndroidNotificationDetails(
      channelId,
      'Prayer Times',
      channelDescription: 'Offline prayer and Athan reminders',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(resource),
      audioAttributesUsage: AudioAttributesUsage.alarm,
      enableVibration: true,
      visibility: NotificationVisibility.public,
      category: AndroidNotificationCategory.alarm,
    );
  }

  static DarwinNotificationDetails _iosDetails(String soundId) {
    return DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      interruptionLevel: InterruptionLevel.timeSensitive,
      // iOS notification sounds are generated as under 30 seconds WAV clips because
      // Apple falls back to the default sound for custom sounds >= 30s.
      sound: '${_soundResource(soundId)}.wav',
    );
  }

  static NotificationDetails _silentDetails() {
    return const NotificationDetails(
      android: AndroidNotificationDetails(
        'prayer_reminder_silent_v1',
        'Prayer reminders',
        channelDescription: 'Silent pre-prayer reminders',
        importance: Importance.high,
        priority: Priority.high,
        playSound: false,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: false,
        interruptionLevel: InterruptionLevel.active,
      ),
    );
  }

  static NotificationDetails _details(String soundId, {bool withSound = true}) {
    if (!withSound) return _silentDetails();
    return NotificationDetails(
      android: _androidDetails(soundId),
      iOS: _iosDetails(soundId),
    );
  }

  /// Returns whether Android can currently deliver exact scheduled alarms.
  /// On iOS this remains true; iOS handles the scheduled notification itself.
  static bool get exactAlarmReady => _exactAlarmReady;

  static Future<bool> refreshExactAlarmPermission() async {
    await initialize();
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return true;
    _exactAlarmReady =
        await androidPlugin.canScheduleExactNotifications() ?? false;
    return _exactAlarmReady;
  }

  /// Returns true only when a future notification was actually scheduled.
  static Future<bool> schedulePrayer({
    required int id,
    required String prayerName,
    required DateTime time,
    String soundId = _defaultSoundId,
    bool withSound = true,
    String title = 'حان وقت الصلاة',
  }) async {
    await initialize();
    if (!_exactAlarmReady) {
      throw StateError(
        'Exact alarms are not enabled. Please allow Alarms & reminders for this app in Android Settings.',
      );
    }
    final scheduled = tz.TZDateTime.from(time, tz.local);
    final now = tz.TZDateTime.now(tz.local);

    if (!scheduled.isAfter(now.add(const Duration(seconds: 2)))) {
      return false;
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final scheduledBySystem = await _iosPrayerChannel.invokeMethod<bool>(
        'schedulePrayer',
        <String, Object?>{
          'id': id,
          'prayerName': prayerName,
          'title': title,
          'timestampMilliseconds': time.toUtc().millisecondsSinceEpoch.toDouble(),
          'withSound': withSound,
          'soundName': withSound ? '${_soundResource(soundId)}.wav' : '',
          'isPreReminder': id >= prePrayerIdBase,
        },
      );
      return scheduledBySystem ?? false;
    }

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: prayerName,
      scheduledDate: scheduled,
      notificationDetails: _details(soundId, withSound: withSound),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'prayer:$prayerName',
    );
    return true;
  }

  /// Schedules a prayer notification with Athan audio explicitly enabled.
  /// The Athan-alert switch uses this path so prayer alerts cannot accidentally
  /// be converted into silent notifications by a future scheduling change.
  static Future<bool> scheduleAthanPrayer({
    required int id,
    required String prayerName,
    required DateTime time,
    required String soundId,
  }) => schedulePrayer(
        id: id,
        prayerName: prayerName,
        time: time,
        soundId: soundId,
        withSound: true,
      );

  /// Schedules the exact same notification/sound path used by prayer alarms,
  /// five seconds from now. This is the Settings > Test Athan action.
  /// Plays the selected Athan immediately for the Settings test button.
  /// This bypasses the OS notification scheduler, so the test validates the
  /// actual bundled recording even while the app is in the foreground.
  static Future<void> playTestAthan({String soundId = _defaultSoundId}) async {
    // Use the same bundled asset selected for scheduled notifications, but play
    // it through the foreground audio player so users can test it immediately.
    // Explicitly restore full volume and stop any previous test before replaying.
    final resource = _soundResource(soundId);
    await _testAudioPlayer.stop();
    await _testAudioPlayer.setReleaseMode(ReleaseMode.stop);
    await _testAudioPlayer.setVolume(1.0);
    await _testAudioPlayer.play(AssetSource('audio/$resource.mp3'));
  }

  /// Plays the bundled Salawat recording immediately from Settings.
  static Future<void> playTestSalawat() async {
    await _testAudioPlayer.stop();
    await _testAudioPlayer.setReleaseMode(ReleaseMode.stop);
    await _testAudioPlayer.setVolume(1.0);
    await _testAudioPlayer.play(AssetSource('audio/salawat.mp3'));
  }

  static Future<void> scheduleTestAthan({
    String soundId = _defaultSoundId,
  }) async {
    await initialize();
    final testTime =
        tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _plugin.zonedSchedule(
      id: 2999,
      title: 'اختبار الأذان',
      body: 'سيتم تشغيل صوت الأذان الآن',
      scheduledDate: testTime,
      notificationDetails: _details(soundId),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'athan_test:$soundId',
    );
  }

  static Future<void> scheduleTestFajrAthan() =>
      scheduleTestAthan(soundId: _fajrSoundId);

  static Future<void> cancelTahajjudReminders() async {
    await initialize();
    for (var day = 0; day < 4; day++) {
      await _plugin.cancel(id: 3000 + day);
    }
  }

  static Future<void> cancelPrayerReminders() async {
    await initialize();
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      await _iosPrayerChannel.invokeMethod<void>('cancelPrayerReminders');
    }
    // Also remove IDs created by older releases that used the Flutter plugin
    // directly on iOS, so users do not receive duplicate legacy reminders.
    for (var i = 0; i < maxScheduledPrayerIds; i++) {
      await _plugin.cancel(id: prayerIdBase + i);
      await _plugin.cancel(id: prePrayerIdBase + i);
    }
    await _plugin.cancel(id: 2999);
  }

  static Future<int> pendingCount() async {
    await initialize();
    return (await _plugin.pendingNotificationRequests()).length;
  }

  static void clearLastPayload() => lastPayload.value = null;

  static Future<void> cancelAll() async {
    await initialize();
    await _plugin.cancelAll();
  }
}
