import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as material;
import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../models/prayer_city.dart';
import '../models/prayer_entry.dart';
import '../services/athan_reminder_service.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../services/locale_controller.dart';
import '../services/next_prayer_widget_service.dart';
import '../services/notification_service.dart';
import '../theme/mushaf_theme.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({super.key});

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  final _service = PrayerService(StorageService());
  late final AthanReminderService _athan;
  List<PrayerEntry> _prayers = const [];
  DateTime _now = DateTime.now();
  String _location = 'Location not set';
  String? _message;
  bool _reminders = false;
  Set<String> _enabledPrayers = StorageService.prayerNames.toSet();
  int _preReminderMinutes = 0;
  String _athanSound = 'classic';
  String _athanMode = NotificationService.briefPlaybackMode;
  bool _widgetEnabled = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _athan = AthanReminderService(_service, StorageService());
    _load();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) async {
    try {
      final prayers = await _service.today(refreshLocation: refresh);
      final location = await StorageService().loadLocation();
      final reminders = await StorageService().loadAthanRemindersEnabled();
      final enabledPrayers = await StorageService().loadEnabledPrayerNames();
      final preReminder = await StorageService().loadPrePrayerReminderMinutes();
      final sound = await StorageService().loadAthanSound();
      final mode = await StorageService().loadAthanPlaybackMode();
      final widgetEnabled = await StorageService().loadNextPrayerWidgetEnabled();
      if (!mounted) return;
      setState(() {
        _prayers = prayers;
        _location = location.$3 ?? 'Current location';
        _reminders = reminders;
        _enabledPrayers = enabledPrayers;
        _preReminderMinutes = preReminder;
        _athanSound = NotificationService.soundLabels.containsKey(sound) ? sound : 'classic';
        _athanMode = mode;
        _widgetEnabled = widgetEnabled;
        _message = null;
      });
      await _athan.sync(refreshLocation: refresh);
      await NextPrayerWidgetService(_service, StorageService()).refresh();
    } catch (e) {
      if (mounted) {
        setState(() => _message = e.toString().replaceFirst('Bad state: ', ''));
      }
    }
  }

  PrayerEntry? get _next {
    for (final prayer in _prayers) {
      if (prayer.time.isAfter(_now)) return prayer;
    }
    if (_prayers.isEmpty) return null;
    // Anchor rollover to the loaded schedule date, not the current date.
    final fajr = _prayers.first;
    final scheduleDate = DateTime(fajr.time.year, fajr.time.month, fajr.time.day);
    final nextDate = DateTime(scheduleDate.year, scheduleDate.month, scheduleDate.day + 1);
    return PrayerEntry(
      name: fajr.name,
      arabicName: fajr.arabicName,
      time: DateTime(nextDate.year, nextDate.month, nextDate.day,
          fajr.time.hour, fajr.time.minute, fajr.time.second),
    );
  }

  String _prayerLabel(String name) {
    if (!LocaleController.isArabic) return name;
    return switch (name) {
      'Fajr' => 'الفجر',
      'Dhuhr' => 'الظهر',
      'Asr' => 'العصر',
      'Maghrib' => 'المغرب',
      'Isha' => 'العشاء',
      _ => name,
    };
  }

  Future<void> _adjustPrayerTime(String prayer) async {
    final storage = StorageService();
    final current = await storage.loadPrayerTimeAdjustments();
    final selected = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text('Adjust ' + prayer + ' time'),
        message: Text('Move this prayer time earlier or later in minutes.'),
        actions: [
          for (final minutes in const [-30, -15, -10, -5, 0, 5, 10, 15, 30])
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(popupContext, minutes),
              child: Text(minutes == 0 ? 'Reset' : (minutes > 0 ? '+$minutes min' : '$minutes min')),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: const Text('Cancel'),
        ),
      ),
    );
    if (selected == null) return;
    final updated = {...current};
    if (selected == 0) { updated.remove(prayer); } else { updated[prayer] = selected; }
    await storage.savePrayerTimeAdjustments(updated);
    await _load();
  }
  Future<void> _togglePrayer(String prayer, bool enabled) async {
    final next = {..._enabledPrayers};
    if (enabled) { next.add(prayer); } else { next.remove(prayer); }
    if (next.isEmpty) {
      setState(() => _message = LocaleController.isArabic
          ? 'يجب إبقاء صلاة واحدة على الأقل مفعّلة'
          : 'At least one prayer must remain enabled.');
      return;
    }
    await StorageService().saveEnabledPrayerNames(next);
    if (mounted) setState(() => _enabledPrayers = next);
    if (_reminders) await _athan.sync();
  }

  Future<void> _choosePreReminder() async {
    final selected = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text(LocaleController.isArabic ? 'تذكير قبل الصلاة' : 'Pre-prayer reminder'),
        actions: [
          for (final minutes in const [0, 5, 10, 15, 20, 30])
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(popupContext, minutes),
              child: Text(minutes == 0
                  ? (LocaleController.isArabic ? 'متوقف' : 'Off')
                  : (LocaleController.isArabic ? 'قبل الصلاة بـ $minutes دقيقة' : '$minutes minutes before')),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: Text(LocaleController.isArabic ? 'إلغاء' : 'Cancel'),
        ),
      ),
    );
    if (selected == null) return;
    await StorageService().savePrePrayerReminderMinutes(selected);
    if (mounted) setState(() => _preReminderMinutes = selected);
    if (_reminders) await _athan.sync();
  }

  Future<void> _chooseAthanSound() async {
    final selected = await showAdaptiveModalPopup<String>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text(LocaleController.isArabic ? 'صوت الأذان' : 'Athan voice'),
        actions: [
          for (final entry in NotificationService.soundLabels.entries)
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(popupContext, entry.key),
              child: Text(entry.value),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: Text(LocaleController.isArabic ? 'إلغاء' : 'Cancel'),
        ),
      ),
    );
    if (selected == null || selected == _athanSound) return;
    await StorageService().saveAthanSound(selected);
    if (mounted) setState(() => _athanSound = selected);
    if (_reminders) await _athan.sync();
  }

  Future<void> _chooseAthanMode() async {
    final selected = await showAdaptiveModalPopup<String>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text(LocaleController.isArabic ? 'طريقة تشغيل الأذان' : 'Athan playback'),
        message: Text(LocaleController.isArabic
            ? 'الكامل يستخدم التسجيل الكامل على Android. يستخدم تنبيه iOS عند قفل الهاتف مقطعًا قصيرًا، ويمكن تشغيل التسجيل الكامل داخل التطبيق.'
            : 'Full uses the complete recording on Android. Locked iOS alarms use a short system clip; full audio remains available in-app.'),
        actions: [
          for (final entry in NotificationService.playbackModeLabels.entries)
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(popupContext, entry.key),
              child: Text(entry.value),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: Text(LocaleController.isArabic ? 'إلغاء' : 'Cancel'),
        ),
      ),
    );
    if (selected == null || selected == _athanMode) return;
    if (selected == NotificationService.fullPlaybackMode) {
      try {
        final allowed = await NotificationService.requestFullAthanAlarmPermission();
        if (!allowed) {
          setState(() => _message = LocaleController.isArabic
              ? 'يتطلب تنبيه الأذان الكامل في الخلفية iOS 26 وسماح AlarmKit.'
              : 'Full background Athan alarms require iOS 26 and AlarmKit permission.');
          return;
        }
      } catch (error) {
        setState(() => _message = error.toString());
        return;
      }
    }
    await StorageService().saveAthanPlaybackMode(selected);
    if (mounted) setState(() => _athanMode = selected);
    if (_reminders) await _athan.sync();
  }

  Future<void> _testAthan() async {
    try {
      await NotificationService.playTestAthan(
        soundId: _athanSound,
        playbackMode: _athanMode,
      );
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    }
  }

  Future<void> _toggleWidget(bool enabled) async {
    try {
      await NextPrayerWidgetService(_service, StorageService()).setEnabled(enabled);
      if (mounted) setState(() => _widgetEnabled = enabled);
    } catch (error) {
      if (mounted) setState(() => _message = error.toString());
    }
  }

  Future<void> _useDeviceLocation() async {
    try {
      final resolved = await _service.determineDeviceLocation();
      final method = await StorageService().loadPrayerCalculationMethod() ??
          resolved.calculationMethod;
      await StorageService().savePrayerCity(
        country: resolved.country,
        city: resolved.city,
        lat: resolved.latitude,
        lon: resolved.longitude,
        method: method,
        isDeviceLocation: true,
      );
      await _load();
    } catch (e) {
      if (mounted) {
        setState(() => _message = e.toString().replaceFirst('Bad state: ', ''));
      }
    }
  }

  Future<void> _chooseCity() async {
    final storage = StorageService();
    final saved = await storage.loadPrayerCity();
    final savedMethod = await storage.loadPrayerCalculationMethod();
    final savedLocation = await storage.loadLocation();
    final countries = <String>{
      ...prayerCountries,
      if (saved.$1 != null && saved.$1!.isNotEmpty) saved.$1!,
    }.toList()
      ..sort();

    List<PrayerCity> optionsForCountry(String selectedCountry) {
      final options = citiesForCountry(selectedCountry);
      final savedCity = saved.$2;
      if (saved.$1 == selectedCountry &&
          savedCity != null &&
          !options.any((city) => city.city == savedCity) &&
          savedLocation.$1 != null &&
          savedLocation.$2 != null) {
        options.add(PrayerCity(
          country: selectedCountry,
          city: savedCity,
          latitude: savedLocation.$1!,
          longitude: savedLocation.$2!,
          calculationMethod: saved.$3 ?? savedMethod ?? 3,
        ));
      }
      return options;
    }

    var country = saved.$1 ?? prayerCountries.first;
    var cities = optionsForCountry(country);
    var cityIndex = saved.$2 == null
        ? 0
        : cities.indexWhere((city) => city.city == saved.$2);
    if (!mounted) return;
    if (cityIndex < 0) cityIndex = 0;

    final result = await showAdaptiveModalPopup<PrayerCity>(
      context: context,
      builder: (popupContext) {
        var selectedCountry = country;
        var selectedCities = cities;
        var selectedCityIndex = cityIndex;

        return StatefulBuilder(
          builder: (context, setModalState) => Container(
            height: 430,
            color: CupertinoColors.systemBackground.resolveFrom(context),
            child: SafeArea(
              top: false,
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AdaptiveButton(
                        child: const Text('Cancel'),
                        onPressed: () => Navigator.pop(popupContext),
                      ),
                      const Text(
                        'Prayer location',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      AdaptiveButton(
                        child: const Text('Done'),
                        onPressed: () => Navigator.pop(
                          popupContext,
                          selectedCities[selectedCityIndex],
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Expanded(
                          child: AdaptivePicker(
                            itemExtent: 44,
                            scrollController: FixedExtentScrollController(
                              initialItem: countries.indexOf(selectedCountry),
                            ),
                            onSelectedItemChanged: (index) {
                              final nextCountry = countries[index];
                              final nextCities = optionsForCountry(nextCountry);
                              setModalState(() {
                                selectedCountry = nextCountry;
                                selectedCities = nextCities;
                                selectedCityIndex = 0;
                              });
                            },
                            children: [
                              for (final item in countries) Center(
                                child: Text(item),
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: AdaptivePicker(
                            itemExtent: 44,
                            scrollController: FixedExtentScrollController(
                              initialItem: selectedCityIndex,
                            ),
                            onSelectedItemChanged: (index) {
                              setModalState(() => selectedCityIndex = index);
                            },
                            children: [
                              for (final city in selectedCities) Center(
                                child: Text(city.city),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    if (result == null) return;
    await StorageService().savePrayerCity(
      country: result.country,
      city: result.city,
      lat: result.latitude,
      lon: result.longitude,
      method: result.calculationMethod,
    );
    await _load();
  }

  Future<void> _toggleReminders(bool enabled) async {
    try {
      if (enabled) {
        await _athan.enable();
        if (mounted) setState(() => _reminders = true);
      } else {
        await _athan.disable();
        if (mounted) setState(() => _reminders = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _message = e.toString().replaceFirst('Bad state: ', ''));
      }
    }
  }

  Widget _materialReminderSettings(bool arabic) => material.Card(
    child: Column(
      children: [
        material.SwitchListTile(
          secondary: const Icon(material.Icons.notifications_active_outlined),
          title: Text(arabic ? 'تنبيهات الأذان' : 'Athan reminders'),
          subtitle: Text(arabic ? 'تشغيل الأذان عند دخول وقت الصلاة' : 'Play Athan at enabled prayer times'),
          value: _reminders,
          onChanged: _toggleReminders,
        ),
        const material.Divider(height: 1),
        for (final prayer in StorageService.prayerNames)
          material.ListTile(
            leading: const Icon(material.Icons.notifications_outlined),
            title: Text(_prayerLabel(prayer)),
            subtitle: Text(arabic ? 'اضغط لتعديل الوقت أو فعّل التنبيه' : 'Tap to adjust time; use switch for reminders'),
            onTap: () => _adjustPrayerTime(prayer),
            trailing: material.Switch(
              value: _enabledPrayers.contains(prayer),
              onChanged: (value) => _togglePrayer(prayer, value),
            ),
          ),
        const material.Divider(height: 1),
        material.ListTile(
          leading: const Icon(material.Icons.alarm_outlined),
          title: Text(arabic ? 'تذكير قبل الصلاة' : 'Pre-prayer reminder'),
          subtitle: Text(_preReminderMinutes == 0 ? (arabic ? 'متوقف' : 'Off') : (arabic ? 'قبل الصلاة بـ $_preReminderMinutes دقيقة' : '$_preReminderMinutes minutes before')),
          trailing: const Icon(material.Icons.chevron_right_rounded),
          onTap: _choosePreReminder,
        ),
        material.ListTile(
          leading: const Icon(material.Icons.music_note_outlined),
          title: Text(arabic ? 'صوت الأذان' : 'Athan voice'),
          subtitle: Text(NotificationService.soundLabels[_athanSound] ?? 'Classic'),
          trailing: const Icon(material.Icons.chevron_right_rounded),
          onTap: _chooseAthanSound,
        ),
        material.ListTile(
          leading: const Icon(material.Icons.graphic_eq_rounded),
          title: Text(arabic ? 'طريقة التشغيل' : 'Playback mode'),
          subtitle: Text(NotificationService.playbackModeLabels[_athanMode] ?? 'Brief'),
          trailing: const Icon(material.Icons.chevron_right_rounded),
          onTap: _chooseAthanMode,
        ),
        material.ListTile(
          leading: const Icon(material.Icons.play_circle_outline_rounded),
          title: Text(arabic ? 'تجربة صوت الأذان' : 'Test Athan'),
          onTap: _testAthan,
        ),
        const material.Divider(height: 1),
        material.SwitchListTile(
          secondary: const Icon(material.Icons.widgets_outlined),
          title: Text(arabic ? 'ويدجت الصلاة القادمة' : 'Next prayer widget'),
          subtitle: Text(arabic ? 'الصلاة القادمة والوقت المتبقي' : 'Next prayer and live countdown'),
          value: _widgetEnabled,
          onChanged: _toggleWidget,
        ),
      ],
    ),
  );

  Widget _cupertinoReminderSettings(bool arabic) => AdaptiveListSection.insetGrouped(
    header: Text(arabic ? 'تنبيهات الصلاة' : 'PRAYER REMINDERS'),
    footer: Text(arabic
        ? 'خصّص الصلوات وصوت الأذان والتذكير المسبق هنا. تعرض الويدجت الصلاة القادمة والعد التنازلي.'
        : 'Configure enabled prayers, Athan voice and advance reminders here. The widget shows the next prayer and countdown.'),
    children: [
      AdaptiveListTile(
        leading: const Icon(CupertinoIcons.bell_fill),
        title: Text(arabic ? 'تنبيهات الأذان' : 'Athan reminders'),
        trailing: AdaptiveSwitch(value: _reminders, onChanged: _toggleReminders),
      ),
      for (final prayer in StorageService.prayerNames)
        AdaptiveListTile(
          leading: const Icon(CupertinoIcons.bell),
          title: Text(_prayerLabel(prayer)),
          subtitle: Text(arabic ? 'اضغط لتعديل الوقت' : 'Tap to adjust time'),
          onTap: () => _adjustPrayerTime(prayer),
          trailing: AdaptiveSwitch(
            value: _enabledPrayers.contains(prayer),
            onChanged: (value) => _togglePrayer(prayer, value),
          ),
        ),
      AdaptiveListTile(
        leading: const Icon(CupertinoIcons.alarm),
        title: Text(arabic ? 'تذكير قبل الصلاة' : 'Pre-prayer reminder'),
        subtitle: Text(_preReminderMinutes == 0 ? (arabic ? 'متوقف' : 'Off') : (arabic ? 'قبل الصلاة بـ $_preReminderMinutes دقيقة' : '$_preReminderMinutes minutes before')),
        trailing: const AdaptiveListTileChevron(),
        onTap: _choosePreReminder,
      ),
      AdaptiveListTile(
        leading: const Icon(CupertinoIcons.music_note),
        title: Text(arabic ? 'صوت الأذان' : 'Athan voice'),
        subtitle: Text(NotificationService.soundLabels[_athanSound] ?? 'Classic'),
        trailing: const AdaptiveListTileChevron(),
        onTap: _chooseAthanSound,
      ),
      AdaptiveListTile(
        leading: const Icon(CupertinoIcons.waveform),
        title: Text(arabic ? 'طريقة التشغيل' : 'Playback mode'),
        subtitle: Text(NotificationService.playbackModeLabels[_athanMode] ?? 'Brief'),
        trailing: const AdaptiveListTileChevron(),
        onTap: _chooseAthanMode,
      ),
      AdaptiveListTile(
        leading: const Icon(CupertinoIcons.play_circle),
        title: Text(arabic ? 'تجربة صوت الأذان' : 'Test Athan'),
        onTap: _testAthan,
      ),
      AdaptiveListTile(
        leading: const Icon(CupertinoIcons.square_stack),
        title: Text(arabic ? 'ويدجت الصلاة القادمة' : 'Next prayer widget'),
        subtitle: Text(_widgetEnabled ? (arabic ? 'مفعّل' : 'Enabled') : (arabic ? 'متوقف' : 'Disabled')),
        trailing: AdaptiveSwitch(value: _widgetEnabled, onChanged: _toggleWidget),
      ),
    ],
  );

  Widget _buildMaterialPrayerTimes(BuildContext context) {
    final next = _next;
    final arabic = LocaleController.isArabic;
    return AdaptivePageScaffold(
      navigationBar: material.AppBar(
        title: Text(arabic ? 'مواقيت الصلاة' : 'Prayer times'),
        actions: [
          material.IconButton(
            tooltip: arabic ? 'تحديث' : 'Refresh',
            onPressed: () => _load(refresh: true),
            icon: const Icon(material.Icons.refresh_rounded),
          ),
        ],
      ),
      child: SafeArea(
        child: material.RefreshIndicator(
          onRefresh: () => _load(refresh: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
            children: [
              Text(DateFormat('EEEE, d MMMM y').format(_now),
                style: material.Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              material.Card(
                child: Column(
                  children: [
                    material.ListTile(
                      leading: const Icon(material.Icons.location_on_outlined),
                      title: Text(_location),
                      subtitle: Text(arabic ? 'يُستخدم لحساب المواقيت محلياً' : 'Used locally for prayer calculations'),
                      trailing: const Icon(material.Icons.chevron_right_rounded),
                      onTap: _chooseCity,
                    ),
                    const material.Divider(height: 1),
                    material.ListTile(
                      leading: const Icon(material.Icons.my_location_rounded),
                      title: Text(arabic ? 'استخدم موقعي الحالي' : 'Use my current location'),
                      onTap: _useDeviceLocation,
                    ),
                  ],
                ),
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                material.Card(
                  child: material.ListTile(
                    leading: const Icon(material.Icons.info_outline_rounded),
                    title: Text(_message!),
                  ),
                ),
              ],
              if (next != null) ...[
                const SizedBox(height: 16),
                _PrayerHighlightCard(prayer: next, now: _now),
              ],
              const SizedBox(height: 20),
              Text(arabic ? 'مواقيت اليوم' : 'Today’s schedule',
                style: material.Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              material.Card(
                child: Column(
                  children: [
                    if (_prayers.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Text(arabic ? 'لم يتم تحميل المواقيت بعد' : 'Prayer times have not loaded yet'),
                      )
                    else
                      for (var i = 0; i < _prayers.length; i++) ...[
                        if (i > 0) const material.Divider(height: 1),
                        material.ListTile(
                          leading: const Icon(material.Icons.access_time_rounded),
                          title: Text(_prayers[i].name),
                          subtitle: Text(_prayers[i].arabicName, textDirection: TextDirection.rtl),
                          trailing: Text(DateFormat('h:mm a').format(_prayers[i].time),
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        ),
                      ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const SizedBox(height: 20),
              Text(arabic ? 'التنبيهات' : 'Reminders',
                  style: material.Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              _materialReminderSettings(arabic),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return _buildMaterialPrayerTimes(context);
    }
    final next = _next;

    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: const Text('Prayer times'),
        trailing: AdaptiveButton(
          padding: EdgeInsets.zero,
          onPressed: () => _load(refresh: true),
          child: const Icon(CupertinoIcons.refresh),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 100),
          children: [
            Text(DateFormat('EEEE, d MMMM y').format(_now)),
            AdaptiveListSection.insetGrouped(
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.location),
                  title: Text(_location),
                  subtitle: const Text('Used locally for calculation'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseCity,
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.location_fill),
                  title: Text(LocaleController.isArabic ? 'استخدم موقعي الحالي' : 'Use my current location'),
                  onTap: _useDeviceLocation,
                ),
              ],
            ),
            if (_message != null)
              AdaptiveListSection.insetGrouped(
                children: [AdaptiveListTile(title: Text(_message!))],
              ),
            if (next != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 16),
                child: _PrayerHighlightCard(prayer: next, now: _now),
              ),
            AdaptiveListSection.insetGrouped(
              header: Text(LocaleController.isArabic ? 'اليوم' : 'TODAY'),
              children: [
                for (final prayer in _prayers)
                  AdaptiveListTile(
                    leading: const Icon(CupertinoIcons.time),
                    title: Text(prayer.name),
                    subtitle: Text(prayer.arabicName, textDirection: TextDirection.rtl),
                    trailing: Text(DateFormat('h:mm a').format(prayer.time)),
                  ),
              ],
            ),
            _cupertinoReminderSettings(LocaleController.isArabic),
          ],
        ),
      ),
    );
  }
}


/// One consistent next-prayer surface shared by Material and Cupertino screens.
class _PrayerHighlightCard extends StatelessWidget {
  const _PrayerHighlightCard({required this.prayer, required this.now});

  final PrayerEntry prayer;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final remaining = prayer.time.difference(now);
    final countdown = remaining.isNegative
        ? '00:00:00'
        : '${remaining.inHours.toString().padLeft(2, '0')}:'
          '${(remaining.inMinutes % 60).toString().padLeft(2, '0')}:'
          '${(remaining.inSeconds % 60).toString().padLeft(2, '0')}';

    return Container(
      key: const ValueKey('next-prayer-highlight'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      decoration: BoxDecoration(
        color: MushafTheme.paper,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: MushafTheme.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: MushafTheme.ink.withValues(alpha: .07),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            LocaleController.isArabic ? 'الصلاة القادمة' : 'NEXT PRAYER',
            style: const TextStyle(
              color: MushafTheme.olive,
              letterSpacing: 1.35,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            prayer.arabicName,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: MushafTheme.ink,
              fontSize: 29,
              height: 1.3,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            prayer.name,
            style: TextStyle(
              color: MushafTheme.ink.withValues(alpha: .72),
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            DateFormat('h:mm a').format(prayer.time),
            style: const TextStyle(
              color: MushafTheme.gold,
              fontSize: 25,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              color: MushafTheme.olive.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              LocaleController.isArabic ? 'متبقي $countdown' : '$countdown remaining',
              style: const TextStyle(
                color: MushafTheme.ink,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
