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

  static const _defaultSoundId = 'classic';
  static const briefPlaybackMode = 'brief';
  static const fullPlaybackMode = 'full';
  static const salawatNotificationAsset = 'audio/salawat_notification.mp3';
  // Android notification channels are immutable after creation, including their
  // sound. Use a versioned channel namespace so older installs receive fresh
  // sound-enabled channels after upgrading the app.
  static const _channelVersion = 'v6';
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
    'classic': 'Athan — Classic (CC0)',
    'traditional': 'Athan — Traditional (CC0)',
    'calm': 'Athan — Calm (CC BY-SA 4.0)',
  };

  static const soundResources = <String, String>{
    'classic': 'azan_classic',
    'traditional': 'azan_traditional',
    'calm': 'azan_calm',
  };

  static const playbackModeLabels = <String, String>{
    briefPlaybackMode: 'Brief Athan (notification sound)',
    fullPlaybackMode: 'Full Athan on Android / iOS alarm clip',
  };

  // The selected recitation is used consistently for all prayers. Fajr is no
  // longer silently forced to a different recording behind the user's choice.
  static String soundForPrayer(String prayerName, String selectedSoundId) =>
      soundResources.containsKey(selectedSoundId) ? selectedSoundId : _defaultSoundId;

  static String _soundResource(String soundId, {bool brief = false}) {
    final resource = soundResources[soundId] ?? soundResources[_defaultSoundId]!;
    return brief ? '${resource}_brief' : resource;
  }

  static String _channelIdForSound(String soundId, String playbackMode) =>
      'athan_prayer_${_channelVersion}_${playbackMode}_$soundId';

  /// Requests Apple's AlarmKit permission for full-mode prayer alarms.
  /// iOS still limits the custom alarm clip to a short recording.
  static Future<bool> requestFullAthanAlarmPermission() async {
    await initialize();
    if (defaultTargetPlatform != TargetPlatform.iOS) return true;
    return await _iosPrayerChannel.invokeMethod<bool>(
          'requestFullAthanAlarmPermission',
        ) ??
        false;
  }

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

  static Future<void> requestPermissions({
    bool requireNotifications = true,
    bool requireSound = true,
  }) async {
    await initialize();

    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      final notificationsGranted = await androidPlugin.requestNotificationsPermission();
      if (notificationsGranted == false) {
        throw StateError('Allow notifications for Salawat in Android Settings to hear Athan at prayer time.');
      }
      final exact = await androidPlugin.canScheduleExactNotifications();
      if (exact != true) {
        await androidPlugin.requestExactAlarmsPermission();
      }
      _exactAlarmReady =
          await androidPlugin.canScheduleExactNotifications() ?? false;
      if (!_exactAlarmReady) {
        throw StateError(
          'Enable Alarms & reminders for Salawat in Android Settings so prayer-time Athan can play on schedule.',
        );
      }
    }

    if (defaultTargetPlatform == TargetPlatform.iOS) {
      if (requireNotifications) {
        final granted = await _iosPrayerChannel.invokeMethod<bool>('requestPermissions') ?? false;
        if (!granted) {
          throw StateError('Allow notifications for Salawat in iPhone Settings to receive prayer-time alerts.');
        }
      }
      if (requireSound) {
        final soundEnabled = await _iosPrayerChannel.invokeMethod<bool>('notificationSoundEnabled') ?? false;
        if (!soundEnabled) {
          throw StateError('Enable Sounds for Salawat in iPhone Settings to hear the brief Athan.');
        }
      }
    }
  }

  static Future<void> _createSoundChannels(
    AndroidFlutterLocalNotificationsPlugin androidPlugin,
  ) async {
    for (final entry in soundResources.entries) {
      for (final mode in const [briefPlaybackMode, fullPlaybackMode]) {
        final resource = _soundResource(entry.key, brief: mode == briefPlaybackMode);
        await androidPlugin.createNotificationChannel(
          AndroidNotificationChannel(
            _channelIdForSound(entry.key, mode),
            'Prayer Times — ${soundLabels[entry.key] ?? entry.key} — ${mode == briefPlaybackMode ? 'Brief' : 'Full'}',
            description: 'Prayer notifications with ${mode == briefPlaybackMode ? 'a short' : 'the full'} Athan recording',
            importance: Importance.max,
            playSound: true,
            sound: RawResourceAndroidNotificationSound(resource),
            enableVibration: true,
            audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
          ),
        );
      }
    }
  }

  static AndroidNotificationDetails _androidDetails(
    String soundId, {
    required String playbackMode,
  }) {
    final brief = playbackMode != fullPlaybackMode;
    final resource = _soundResource(soundId, brief: brief);
    final channelId = _channelIdForSound(soundId, brief ? briefPlaybackMode : fullPlaybackMode);
    return AndroidNotificationDetails(
      channelId,
      'Prayer Times — ${brief ? 'Brief Athan' : 'Full Athan'}',
      channelDescription: 'Offline prayer and Athan reminders',
      importance: Importance.max,
      priority: Priority.max,
      playSound: true,
      sound: RawResourceAndroidNotificationSound(resource),
      audioAttributesUsage: AudioAttributesUsage.notificationRingtone,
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
      sound: '${_soundResource(soundId, brief: true)}.caf',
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

  static NotificationDetails _details(
    String soundId, {
    bool withSound = true,
    String playbackMode = briefPlaybackMode,
  }) {
    if (!withSound) return _silentDetails();
    return NotificationDetails(
      android: _androidDetails(soundId, playbackMode: playbackMode),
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
    String playbackMode = briefPlaybackMode,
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
          'soundName': withSound ? '${_soundResource(soundId, brief: true)}.caf' : '',
          'alarmSoundName': withSound ? '${_soundResource(soundId, brief: true)}.caf' : '',
          'playbackMode': playbackMode,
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
      notificationDetails: _details(
        soundId,
        withSound: withSound,
        playbackMode: playbackMode,
      ),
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
    String playbackMode = briefPlaybackMode,
  }) => schedulePrayer(
        id: id,
        prayerName: prayerName,
        time: time,
        soundId: soundId,
        withSound: true,
        playbackMode: playbackMode,
      );

  /// Schedules the exact same notification/sound path used by prayer alarms,
  /// five seconds from now. This is the Settings > Test Athan action.
  /// Plays the selected Athan immediately for the Settings test button.
  /// This bypasses the OS notification scheduler, so the test validates the
  /// actual bundled recording even while the app is in the foreground.
  static Future<void> playTestAthan({
    String soundId = _defaultSoundId,
    String playbackMode = fullPlaybackMode,
  }) async {
    // Use the same bundled asset selected for scheduled notifications, but play
    // it through the foreground audio player so users can test it immediately.
    // Explicitly restore full volume and stop any previous test before replaying.
    final resource = _soundResource(
      soundId,
      brief: playbackMode == briefPlaybackMode,
    );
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
    await _testAudioPlayer.play(AssetSource(salawatNotificationAsset));
  }

  static Future<void> scheduleTestAthan({
    String soundId = _defaultSoundId,
    String playbackMode = briefPlaybackMode,
  }) async {
    await initialize();
    final testTime =
        tz.TZDateTime.now(tz.local).add(const Duration(seconds: 5));
    await _plugin.zonedSchedule(
      id: 2999,
      title: 'اختبار الأذان',
      body: 'سيتم تشغيل صوت الأذان الآن',
      scheduledDate: testTime,
      notificationDetails: _details(soundId, playbackMode: playbackMode),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: 'athan_test:$soundId',
    );
  }

  static Future<void> scheduleTestFajrAthan() => scheduleTestAthan();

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
