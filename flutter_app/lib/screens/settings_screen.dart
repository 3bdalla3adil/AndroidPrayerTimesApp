import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';

import '../services/athan_reminder_service.dart';
import '../services/salawat_reminder_service.dart';
import '../services/notification_service.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../services/locale_controller.dart';
import '../services/next_prayer_widget_service.dart';
import '../services/daily_wird_service.dart';
import '../theme/app_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override State<SettingsScreen> createState() => _SettingsScreenState();
}
class _SettingsScreenState extends State<SettingsScreen> {
  final _storage = StorageService();
  late final AthanReminderService _athan;
  bool _reminders = false;
  bool _nextPrayerWidgetEnabled = false;
  bool _salawatRemindersEnabled = false;
  int _salawatReminderIntervalMinutes = 60;
  late final SalawatReminderService _salawatReminder;
  late final NextPrayerWidgetService _nextPrayerWidget;
  bool _loading = true;
  int _scheduled = 0;
  int _method = 3;
  int _madhab = 0;
  Set<String> _enabledPrayers = StorageService.prayerNames.toSet();
  Map<String, int> _adjustments = {};
  int _preReminderMinutes = 0;
  String _athanSound = 'classic';
  String _athanPlaybackMode = NotificationService.briefPlaybackMode;
  double _quranFontSize = 28;
  bool _quranTranslation = false;
  bool _quranAyahToolbarEnabled = true;
  int _tasbihTarget = 33;
  WirdUnit _wirdUnit = WirdUnit.juz;
  int _wirdAmount = 1;
  final _wirdService = DailyWirdService();

  String _text(String english, String arabic) =>
      LocaleController.isArabic ? arabic : english;

  static const _methods = <int, String>{
    1: 'Karachi', 2: 'North America (ISNA)', 3: 'Muslim World League',
    4: 'Umm Al-Qura', 5: 'Egyptian', 7: 'Tehran', 8: 'Gulf Region',
    9: 'Kuwait', 10: 'Qatar', 11: 'Singapore', 12: 'France',
    13: 'Türkiye', 16: 'Dubai', 17: 'Singapore (alternate)',
    18: 'Tunisia', 20: 'Indonesia', 21: 'Morocco',
    23: 'Muslim World League (custom)',
  };

  @override void initState() {
    super.initState();
    _athan = AthanReminderService(PrayerService(_storage), _storage);
    _nextPrayerWidget = NextPrayerWidgetService(PrayerService(_storage), _storage);
    _salawatReminder = SalawatReminderService(_storage);
    _load();
  }

  Future<void> _load() async {
    final enabled = await _storage.loadAthanRemindersEnabled();
    final nextPrayerWidgetEnabled = await _storage.loadNextPrayerWidgetEnabled();
    final salawatEnabled = await _storage.loadSalawatRemindersEnabled();
    final salawatInterval = await _storage.loadSalawatReminderIntervalMinutes();
    var count = 0;
    try {
      count = await NotificationService.pendingCount();
    } catch (error) {
      // Settings remain usable even when the notification plugin is unavailable.
      debugPrint('Could not read pending notification count: $error');
    }
    final city = await _storage.loadPrayerCity();
    final savedMethod = await _storage.loadPrayerCalculationMethod();
    final madhab = await _storage.loadPrayerMadhab();
    final enabledPrayers = await _storage.loadEnabledPrayerNames();
    final adjustments = await _storage.loadPrayerTimeAdjustments();
    final preReminderMinutes = await _storage.loadPrePrayerReminderMinutes();
    final athanSound = await _storage.loadAthanSound();
    final athanPlaybackMode = await _storage.loadAthanPlaybackMode();
    final quranFontSize = await _storage.loadQuranFontSize();
    final quranTranslation = await _storage.loadQuranShowTranslation();
    final quranAyahToolbarEnabled = await _storage.loadQuranAyahToolbarEnabled();
    final tasbih = await _storage.loadTasbih();
    final wirdUnit = await _wirdService.loadUnit();
    final wirdAmount = await _wirdService.loadAmount();
    if (!mounted) return;
    setState(() {
      _reminders = enabled;
      _nextPrayerWidgetEnabled = nextPrayerWidgetEnabled;
      _salawatRemindersEnabled = salawatEnabled;
      _salawatReminderIntervalMinutes = salawatInterval;
      _scheduled = count;
      _method = savedMethod ?? city.$3 ?? 3;
      _madhab = madhab;
      _enabledPrayers = enabledPrayers;
      _adjustments = adjustments;
      _preReminderMinutes = preReminderMinutes;
      _athanSound = NotificationService.soundLabels.containsKey(athanSound) ? athanSound : 'classic';
      _athanPlaybackMode = athanPlaybackMode;
      _quranFontSize = quranFontSize.clamp(20, 38).toDouble();
      _quranTranslation = quranTranslation;
      _quranAyahToolbarEnabled = quranAyahToolbarEnabled;
      _tasbihTarget = tasbih.$2;
      _wirdUnit = wirdUnit;
      _wirdAmount = wirdAmount;
      _loading = false;
    });
  }


  Future<void> _toggleSalawatReminders(bool enabled) async {
    try {
      if (enabled && !await NotificationService.requestSalawatPermissions()) {
        await _showError(_text('Notification permission is required', 'يلزم السماح بالإشعارات لتفعيل الصلاة على النبي'), null);
        return;
      }
      await _salawatReminder.setEnabled(enabled);
      if (mounted) setState(() => _salawatRemindersEnabled = enabled);
    } catch (error) {
      await _showError(_text('Salawat reminder update failed', 'تعذّر تحديث تذكير الصلاة على النبي'), error);
    }
  }

  Future<void> _chooseSalawatReminderInterval() async {
    final selected = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text(_text('Salawat reminder interval', 'تكرار الصلاة على النبي')),
        message: Text(_text('Choose how often the reminder repeats.', 'اختر المدة بين التذكيرات.')),
        actions: [
          for (final minutes in SalawatReminderService.intervalOptions)
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(popupContext, minutes),
              child: Text(_salawatIntervalLabel(minutes)),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(onPressed: () => Navigator.pop(popupContext), child: Text(_text('Cancel', 'إلغاء'))),
      ),
    );
    if (selected == null) return;
    try {
      await _salawatReminder.setIntervalMinutes(selected);
      if (mounted) setState(() => _salawatReminderIntervalMinutes = selected);
    } catch (error) {
      await _showError(_text('Salawat reminder update failed', 'تعذّر تحديث تذكير الصلاة على النبي'), error);
    }
  }

  String _salawatIntervalLabel(int minutes) {
    if (minutes == 1440) return _text('Every 24 hours', 'كل ٢٤ ساعة');
    final hours = minutes ~/ 60;
    return LocaleController.isArabic ? 'كل $hours ${hours == 1 ? 'ساعة' : 'ساعات'}' : 'Every $hours ${hours == 1 ? 'hour' : 'hours'}';
  }

  Future<void> _toggleNextPrayerWidget(bool enabled) async {
    try {
      await _nextPrayerWidget.setEnabled(enabled);
      if (mounted) setState(() => _nextPrayerWidgetEnabled = enabled);
    } catch (error) {
      await _showError('Widget update failed', error);
    }
  }

  Future<void> _refreshSchedules() async {
    try {
      if (_reminders) {
        // Use the count returned by our scheduler. Querying the Flutter
        // notification plugin's pending requests on iOS can decode a native
        // request with a null identifier as int and throw:
        // "type 'Null' is not a subtype of type 'int'".
        final count = await _athan.sync();
        if (mounted) setState(() => _scheduled = count);
      }
      // This refresh only changes prayer reminders. The next-prayer widget
      // data is independent of Athan sound and playback preferences; updating
      // it here needlessly invokes a second native channel and can surface a
      // null platform result as an int-cast error on iOS.
    } catch (e, stackTrace) {
      debugPrint('Athan reminder refresh failed: $e');
      debugPrintStack(stackTrace: stackTrace);
      if (mounted) await _showError('Reminder update failed', e);
    }
  }

  Future<void> _togglePrayer(String prayer, bool enabled) async {
    final next = {..._enabledPrayers};
    if (enabled) {
      next.add(prayer);
    } else {
      next.remove(prayer);
    }
    if (next.isEmpty) {
      await _showError(_text('At least one prayer must remain enabled', 'يجب إبقاء صلاة واحدة على الأقل مفعّلة'), null);
      return;
    }
    await _storage.saveEnabledPrayerNames(next);
    if (mounted) setState(() => _enabledPrayers = next);
    await _refreshSchedules();
  }

  Future<void> _chooseAdjustment(String prayer) async {
    final current = _adjustments[prayer] ?? 0;
    final selected = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (context) => AdaptiveActionSheet(
        title: Text(_text('$prayer time adjustment', 'تعديل وقت صلاة ${_prayerLabel(prayer, true)}')),
        message: Text(_text('Current: ${current >= 0 ? '+' : ''}$current minutes', 'التعديل الحالي: ${current >= 0 ? '+' : ''}$current دقيقة')),
        actions: [
          for (var value = -60; value <= 60; value += 5)
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(context, value),
              child: Text(_text('${value >= 0 ? '+' : ''}$value minutes', '${value >= 0 ? '+' : ''}$value دقيقة')),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(_text('Cancel', 'إلغاء')),
        ),
      ),
    );
    if (selected == null) return;
    final next = {..._adjustments};
    if (selected == 0) {
      next.remove(prayer);
    } else {
      next[prayer] = selected;
    }
    await _storage.savePrayerTimeAdjustments(next);
    if (mounted) setState(() => _adjustments = next);
    await _refreshSchedules();
  }

  Future<void> _chooseQuranFontSize() async {
    final selected = await showAdaptiveModalPopup<double>(
      context: context,
      builder: (context) => AdaptiveActionSheet(
        title: Text(_text('Mushaf font size', 'حجم خط المصحف')),
        message: Text(_text('Choose a comfortable size for the Quran text.', 'اختر حجمًا واضحًا للنص العربي العثماني.')),
        actions: [
          for (final value in const [20.0, 22.0, 24.0, 26.0, 28.0, 30.0, 32.0, 34.0, 36.0, 38.0])
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(context, value),
              child: Text(value.round().toString()),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(_text('Cancel', 'إلغاء')),
        ),
      ),
    );
    if (selected == null) return;
    await _storage.saveQuranFontSize(selected);
    if (mounted) setState(() => _quranFontSize = selected);
  }

  Future<void> _chooseDailyWird() async {
    final selectedUnit = await showAdaptiveModalPopup<WirdUnit>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text(LocaleController.isArabic ? 'نوع الورد اليومي' : 'Daily wird unit'),
        actions: [
          AdaptiveActionSheetAction(
            onPressed: () => Navigator.pop(popupContext, WirdUnit.juz),
            child: Text(_text('Juz', 'جزء')),
          ),
          AdaptiveActionSheetAction(
            onPressed: () => Navigator.pop(popupContext, WirdUnit.hizb),
            child: Text(_text('Hizb', 'حزب')),
          ),
          AdaptiveActionSheetAction(
            onPressed: () => Navigator.pop(popupContext, WirdUnit.ayah),
            child: Text(_text('Ayah count', 'عدد الآيات')),
          ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: Text(LocaleController.isArabic ? 'إلغاء' : 'Cancel'),
        ),
      ),
    );
    if (selectedUnit == null) return;
    final maximum = selectedUnit == WirdUnit.juz
        ? 30
        : selectedUnit == WirdUnit.hizb
            ? 60
            : 6236;
    final controller = TextEditingController(
      text: selectedUnit == _wirdUnit ? _wirdAmount.toString() : '1',
    );
    final amount = await showAdaptiveDialog<int>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(LocaleController.isArabic ? 'كم تريد أن تقرأ يومياً؟' : 'Daily reading target'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: AdaptiveTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            placeholder: '1 - $maximum',
          ),
        ),
        actions: [
          AdaptiveDialogAction(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(LocaleController.isArabic ? 'إلغاء' : 'Cancel'),
          ),
          AdaptiveDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value >= 1 && value <= maximum) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: Text(LocaleController.isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (amount == null) return;
    await _wirdService.saveSettings(selectedUnit, amount);
    if (mounted) setState(() {
      _wirdUnit = selectedUnit;
      _wirdAmount = amount;
    });
  }

  Future<void> _chooseTasbihTarget() async {
    final controller = TextEditingController(text: _tasbihTarget.toString());
    final selected = await showAdaptiveDialog<int>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(_text('Tasbih target', 'هدف التسبيح')),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: AdaptiveTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            placeholder: _text('33, 99, or any number up to 10000', '33 أو 99 أو أي رقم حتى 10000'),
          ),
        ),
        actions: [
          AdaptiveDialogAction(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_text('Cancel', 'إلغاء')),
          ),
          AdaptiveDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value >= 1 && value <= 10000) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: Text(_text('Save', 'حفظ')),
          ),
        ],
      ),
    );
    controller.dispose();
    if (selected == null) return;
    await _storage.saveTasbih(0, selected);
    if (mounted) setState(() => _tasbihTarget = selected);
  }

  Future<void> _chooseAthanSound() async {
    final selected = await showAdaptiveModalPopup<String>(
      context: context,
      builder: (context) => AdaptiveActionSheet(
        title: Text(_text('Athan sound', 'صوت الأذان')),
        message: Text(_text('Choose the recording used at prayer times.', 'اختر التسجيل المستخدم عند دخول وقت الصلاة.')),
        actions: [
          for (final entry in NotificationService.soundLabels.entries)
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(context, entry.key),
              child: Text(entry.value),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(_text('Cancel', 'إلغاء')),
        ),
      ),
    );
    if (selected == null) return;
    await _storage.saveAthanSound(selected);
    if (mounted) setState(() => _athanSound = selected);
    await _refreshSchedules();
  }

  Future<void> _chooseAthanPlaybackMode() async {
    final selected = await showAdaptiveModalPopup<String>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text(_text('Athan playback', 'طريقة تشغيل الأذان')),
        message: Text(_text(
          'Brief uses a short notification sound. Full plays the full recording on Android; iOS 26 uses an AlarmKit alert with a short clip while locked. The full recording can be previewed in the app.',
          'المختصر يستخدم صوت إشعار قصيرًا. الكامل يشغّل التسجيل كاملًا في Android، بينما يستخدم iOS 26 مقطعًا قصيرًا في منبّه النظام عند قفل الهاتف. يمكن تجربة التسجيل الكامل داخل التطبيق.',
        )),
        actions: [
          for (final entry in NotificationService.playbackModeLabels.entries)
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(popupContext, entry.key),
              child: Text(entry.value),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: Text(_text('Cancel', 'إلغاء')),
        ),
      ),
    );
    if (selected == null || selected == _athanPlaybackMode) return;
    if (selected == NotificationService.fullPlaybackMode) {
      try {
        final authorized = await NotificationService.requestFullAthanAlarmPermission();
        if (!authorized) {
          await _showError(
            _text('Full Athan alarm unavailable', 'المنبّه الكامل غير متاح'),
            _text(
              'System-level prayer alarms require iOS 26 and AlarmKit permission. Older iOS versions can use brief notification sounds; full-length audio is available for in-app playback.',
              'يتطلب الأذان الكامل في الخلفية iOS 26 والسماح باستخدام AlarmKit. تظل أصوات الإشعارات المختصرة متاحة في إصدارات iOS الأقدم.',
            ),
          );
          return;
        }
      } catch (error) {
        await _showError(_text('Could not enable full Athan', 'تعذّر تفعيل الأذان الكامل'), error);
        return;
      }
    }
    await _storage.saveAthanPlaybackMode(selected);
    if (mounted) setState(() => _athanPlaybackMode = selected);
    await _refreshSchedules();
  }

  Future<void> _testAthan() async {
    try {
      final soundId = _athanSound;
      await NotificationService.playTestAthan(
        soundId: soundId,
        playbackMode: _athanPlaybackMode,
      );
      if (!mounted) return;
      await showAdaptiveDialog<void>(
        context: context,
        builder: (dialogContext) => AdaptiveAlertDialog(
          title: Text(_text('Athan playing', 'يُشغّل الأذان')),
          content: Text(_text('The selected Athan should play immediately. Check device volume and Silent Mode / Do Not Disturb if you cannot hear it.', 'من المفترض تشغيل الأذان الآن. تحقق من مستوى الصوت ووضع الصامت أو عدم الإزعاج إذا لم تسمعه.')),
          actions: [
            AdaptiveDialogAction(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(_text('OK', 'حسنًا')),
            ),
          ],
        ),
      );
    } catch (e) {
      await _showError('Athan test failed', e);
    }
  }

  Future<void> _choosePreReminder() async {
    final selected = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (context) => AdaptiveActionSheet(
        title: Text(_text('Pre-prayer reminder', 'تذكير قبل الصلاة')),
        message: Text(_text('The schedule is limited to 6 days to stay within iOS pending-notification limits.', 'تُجدول التنبيهات لمدة 6 أيام للالتزام بحد الإشعارات المعلّقة في iOS.')),
        actions: [
          for (final value in const [0, 5, 10, 15, 20, 30])
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(context, value),
              child: Text(value == 0 ? _text('Off', 'متوقف') : _text('$value minutes before', 'قبل الصلاة بـ $value دقيقة')),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(_text('Cancel', 'إلغاء')),
        ),
      ),
    );
    if (selected == null) return;
    await _storage.savePrePrayerReminderMinutes(selected);
    if (mounted) setState(() => _preReminderMinutes = selected);
    await _refreshSchedules();
  }

  Future<void> _showError(String title, Object? error) async {
    if (!mounted) return;
    await showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(title),
        content: error == null ? null : Text(error.toString()),
        actions: [AdaptiveDialogAction(child: Text(_text('OK', 'حسنًا')), onPressed: () => Navigator.pop(dialogContext))],
      ),
    );
  }

  Future<void> _chooseMethod() async {
    final selected = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (context) => AdaptiveActionSheet(
        title: Text(_text('Calculation method', 'طريقة الحساب')),
        actions: [
          for (final entry in _methods.entries)
            AdaptiveActionSheetAction(
              onPressed: () => Navigator.pop(context, entry.key),
              child: Text(entry.value),
            ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(_text('Cancel', 'إلغاء')),
        ),
      ),
    );
    if (selected == null) return;
    await _storage.savePrayerCalculationMethod(selected);
    if (mounted) setState(() => _method = selected);
    await _nextPrayerWidget.refresh();
    if (_reminders) {
      await _athan.sync();
      final count = await NotificationService.pendingCount();
      if (mounted) setState(() => _scheduled = count);
    }
  }

  Future<void> _chooseMadhab() async {
    final selected = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (context) => AdaptiveActionSheet(
        title: Text(_text('Asr calculation', 'طريقة حساب العصر')),
        actions: [
          AdaptiveActionSheetAction(
            onPressed: () => Navigator.pop(context, 0),
            child: Text(_text('Shafi / Standard', 'الشافعي / القياسي')),
          ),
          AdaptiveActionSheetAction(
            onPressed: () => Navigator.pop(context, 1),
            child: Text(_text('Hanafi', 'الحنفي')),
          ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(_text('Cancel', 'إلغاء')),
        ),
      ),
    );
    if (selected == null) return;
    await _storage.savePrayerMadhab(selected);
    if (mounted) setState(() => _madhab = selected);
    await _nextPrayerWidget.refresh();
    if (_reminders) {
      await _athan.sync();
      final count = await NotificationService.pendingCount();
      if (mounted) setState(() => _scheduled = count);
    }
  }

  Future<void> _toggle(bool enabled) async {
    setState(() => _loading = true);
    try {
      if (enabled) {
        final count = await _athan.enable();
        if (mounted) setState(() { _reminders = true; _scheduled = count; _loading = false; });
      } else {
        await _athan.disable();
        if (mounted) setState(() { _reminders = false; _scheduled = 0; _loading = false; });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showAdaptiveDialog<void>(
        context: context,
        builder: (dialogContext) => AdaptiveAlertDialog(
          title: Text(_text('Athan setup failed', 'تعذّر إعداد الأذان')),
          content: Text(e.toString()),
          actions: [AdaptiveDialogAction(child: Text(_text('OK', 'حسنًا')), onPressed: () => Navigator.pop(dialogContext))],
        ),
      );
    }
  }


  Future<void> _chooseLanguage() async {
    final selected = await showAdaptiveModalPopup<String>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: Text(LocaleController.isArabic ? 'اختر لغة التطبيق' : 'Choose app language'),
        actions: [
          AdaptiveActionSheetAction(onPressed: () => Navigator.pop(popupContext, 'ar'), child: const Text('العربية')),
          AdaptiveActionSheetAction(onPressed: () => Navigator.pop(popupContext, 'en'), child: const Text('English')),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: Text(LocaleController.isArabic ? 'إلغاء' : 'Cancel'),
        ),
      ),
    );
    if (selected == null) return;
    await LocaleController.setLanguage(selected);
    await _nextPrayerWidget.refresh();
    if (mounted) setState(() {});
  }

  Future<void> _saveQuranTranslation(bool value) async {
    await _storage.saveQuranShowTranslation(value);
    if (mounted) setState(() => _quranTranslation = value);
  }

  Future<void> _saveAyahToolbar(bool value) async {
    await _storage.saveQuranAyahToolbarEnabled(value);
    if (mounted) setState(() => _quranAyahToolbarEnabled = value);
  }

  String _prayerLabel(String prayer, bool arabic) {
    if (!arabic) return prayer;
    return switch (prayer) {
      'Fajr' => 'الفجر',
      'Dhuhr' => 'الظهر',
      'Asr' => 'العصر',
      'Maghrib' => 'المغرب',
      'Isha' => 'العشاء',
      _ => prayer,
    };
  }

  String _wirdUnitLabel(bool arabic) => switch (_wirdUnit) {
    WirdUnit.juz => arabic ? 'جزء' : 'juz',
    WirdUnit.hizb => arabic ? 'حزب' : 'hizb',
    WirdUnit.ayah => arabic ? 'آية' : 'ayah',
  };

  @override
  Widget build(BuildContext context) {
    final arabic = LocaleController.isArabic;
    final languageName = arabic ? 'العربية' : 'English';
    final reminderSummary = _reminders
        ? (arabic ? 'تمت جدولة $_scheduled إشعارًا للصلاة' : '$_scheduled prayer notifications scheduled')
        : (arabic ? 'تنبيهات الصلاة متوقفة' : 'Prayer notifications are off');

    if (_loading) {
      return AdaptivePageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text(arabic ? 'الإعدادات' : 'Settings')),
        child: const SafeArea(child: Center(child: AdaptiveActivityIndicator())),
      );
    }

    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(arabic ? 'الإعدادات' : 'Settings'),
        trailing: CupertinoButton(
          padding: EdgeInsets.zero,
          onPressed: _refreshSchedules,
          child: const Icon(CupertinoIcons.refresh),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 36),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.deepEmerald, AppTheme.midnightGreen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusHero),
                border: Border.all(color: AppTheme.antiqueGold.withValues(alpha: .55)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: AppTheme.goldHighlight.withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Icon(CupertinoIcons.gear, color: AppTheme.goldHighlight, size: 25),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          arabic ? 'تجربتك في صلوات' : 'Your Salawat experience',
                          style: const TextStyle(color: AppTheme.goldHighlight, fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          arabic ? 'خصّص اللغة والصلاة والقرآن وطريقة القراءة' : 'Personalize language, prayer, Quran and reading',
                          style: const TextStyle(color: AppTheme.warmIvory, height: 1.45),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          arabic ? 'اللغة: $languageName' : 'Language: $languageName',
                          style: const TextStyle(color: AppTheme.softMint, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'عام' : 'GENERAL'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.globe),
                  title: Text(arabic ? 'لغة التطبيق' : 'App language'),
                  subtitle: Text(languageName),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseLanguage,
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'تنبيهات الصلاة' : 'PRAYER REMINDERS'),
              footer: Text(arabic
                  ? 'يجب إبقاء صلاة واحدة على الأقل مفعّلة. اضغط على اسم الصلاة لضبط فرق الوقت.'
                  : 'Keep at least one prayer enabled. Tap a prayer to adjust its scheduled time.'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.bell_fill),
                  title: Text(arabic ? 'تنبيهات الأذان' : 'Athan reminders'),
                  subtitle: Text(reminderSummary),
                  trailing: AdaptiveSwitch(value: _reminders, onChanged: _toggle),
                ),
                for (final prayer in StorageService.prayerNames)
                  AdaptiveListTile(
                    leading: Icon(_enabledPrayers.contains(prayer) ? CupertinoIcons.bell : CupertinoIcons.bell_slash),
                    title: Text(_prayerLabel(prayer, arabic)),
                    subtitle: Text(
                      _adjustments[prayer] == null
                          ? (arabic ? 'دون تعديل للوقت' : 'No time adjustment')
                          : (arabic
                              ? 'تعديل ${_adjustments[prayer]! >= 0 ? '+' : ''}${_adjustments[prayer]} دقيقة'
                              : 'Adjusted by ${_adjustments[prayer]! >= 0 ? '+' : ''}${_adjustments[prayer]} min'),
                    ),
                    trailing: AdaptiveSwitch(
                      value: _enabledPrayers.contains(prayer),
                      onChanged: (value) => _togglePrayer(prayer, value),
                    ),
                    onTap: () => _chooseAdjustment(prayer),
                  ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.alarm),
                  title: Text(arabic ? 'تذكير قبل الصلاة' : 'Pre-prayer reminder'),
                  subtitle: Text(_preReminderMinutes == 0
                      ? (arabic ? 'متوقف' : 'Off')
                      : (arabic ? 'قبل الصلاة بـ $_preReminderMinutes دقيقة' : '$_preReminderMinutes minutes before each enabled prayer')),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _choosePreReminder,
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'ويدجت الصلاة القادمة' : 'NEXT PRAYER WIDGET'),
              footer: Text(arabic
                  ? 'يعرض التاريخ الهجري والصلاة القادمة والعد التنازلي. على iPhone أضفه من تخصيص شاشة القفل، وعلى Android أضفه إلى الشاشة الرئيسية.'
                  : 'Shows the Hijri date, next prayer and countdown. Add it from Lock Screen customization on iPhone or to the Home screen on Android.'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.time),
                  title: Text(arabic ? 'ويدجت الصلاة القادمة' : 'Next Prayer Widget'),
                  subtitle: Text(_nextPrayerWidgetEnabled ? (arabic ? 'مفعّل' : 'Enabled') : (arabic ? 'غير مفعّل' : 'Disabled')),
                  trailing: AdaptiveSwitch(value: _nextPrayerWidgetEnabled, onChanged: _toggleNextPrayerWidget),
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'حساب المواقيت' : 'PRAYER CALCULATION'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.time),
                  title: Text(arabic ? 'طريقة الحساب' : 'Calculation method'),
                  subtitle: Text(_methods[_method] ?? 'Muslim World League'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseMethod,
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.sun_max),
                  title: Text(arabic ? 'طريقة حساب العصر' : 'Asr calculation'),
                  subtitle: Text(_madhab == 1 ? 'Hanafi' : 'Shafi / Standard'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseMadhab,
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'صوت الأذان' : 'ATHAN AUDIO'),
              footer: Text(arabic
                  ? 'قد يحد iOS الأقدم من مدة صوت الإشعار إلى 30 ثانية. يتطلب الأذان الكامل في الخلفية iOS 26 وسماح المنبّه.'
                  : 'iOS notification and AlarmKit custom sounds use short clips. iOS 26 AlarmKit can alert through Silent Mode and Focus, but iOS cannot guarantee automatic full-length Athan playback while the app is locked.'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.music_note),
                  title: Text(arabic ? 'صوت الأذان' : 'Athan sound'),
                  subtitle: Text(NotificationService.soundLabels[_athanSound] ?? 'Athan — Classic (CC0)'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseAthanSound,
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.waveform),
                  title: Text(arabic ? 'طريقة التشغيل' : 'Playback mode'),
                  subtitle: Text(NotificationService.playbackModeLabels[_athanPlaybackMode] ?? 'Brief Athan'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseAthanPlaybackMode,
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.play_circle),
                  title: Text(arabic ? 'تجربة صوت الأذان' : 'Test Athan'),
                  subtitle: Text(arabic ? 'تشغيل الصوت المختار' : 'Preview the selected recording'),
                  onTap: _testAthan,
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'الصلاة على النبي ﷺ' : 'SALAWAT REMINDERS'),
              footer: Text(arabic ? 'سيصلك إشعار للتذكير بالصلاة على النبي وفق المدة التي تختارها، حتى عند إغلاق التطبيق. يعتمد صوت الإشعار على إعدادات جهازك.' : 'Receive a notification reminder to send blessings upon Prophet Muhammad at your chosen interval, including when the app is closed. Its sound follows your device notification settings.'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.waveform),
                  title: Text(arabic ? 'تذكير الصلاة على النبي' : 'Salawat reminder'),
                  subtitle: Text(_salawatRemindersEnabled ? _text('On • ${_salawatIntervalLabel(_salawatReminderIntervalMinutes)}', 'مفعّل • ${_salawatIntervalLabel(_salawatReminderIntervalMinutes)}') : _text('Off', 'متوقف')),
                  trailing: AdaptiveSwitch(value: _salawatRemindersEnabled, onChanged: _toggleSalawatReminders),
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.timer),
                  title: Text(arabic ? 'مدة التكرار' : 'Repeat interval'),
                  subtitle: Text(_salawatIntervalLabel(_salawatReminderIntervalMinutes)),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseSalawatReminderInterval,
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'الورد اليومي' : 'DAILY QURAN WIRD'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.book),
                  title: Text(arabic ? 'هدف القراءة اليومي' : 'Daily reading goal'),
                  subtitle: Text('$_wirdAmount ${_wirdUnitLabel(arabic)}'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseDailyWird,
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'إعدادات المصحف' : 'QURAN READER'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.textformat_size),
                  title: Text(arabic ? 'حجم خط المصحف' : 'Mushaf font size'),
                  subtitle: Text('${_quranFontSize.round()} pt'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseQuranFontSize,
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.globe),
                  title: Text(arabic ? 'إظهار الترجمة الإنجليزية' : 'English translation'),
                  subtitle: Text(arabic ? 'عرض الترجمة أسفل الآيات' : 'Show translation below each ayah'),
                  trailing: AdaptiveSwitch(value: _quranTranslation, onChanged: _saveQuranTranslation),
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.hand_draw),
                  title: Text(arabic ? 'أدوات الآية بالضغط المطوّل' : 'Ayah toolbar on long press'),
                  subtitle: Text(arabic ? 'إظهار أدوات الآية عند الضغط المستمر فقط' : 'Show ayah actions only after a long press'),
                  trailing: AdaptiveSwitch(value: _quranAyahToolbarEnabled, onChanged: _saveAyahToolbar),
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'التسبيح' : 'TASBIH'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.circle),
                  title: Text(arabic ? 'هدف التسبيح' : 'Tasbih target'),
                  subtitle: Text(arabic ? '$_tasbihTarget تكرار' : '$_tasbihTarget repetitions'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseTasbihTarget,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                arabic ? 'صلوات • رفيقك اليومي للعبادة' : 'Salawat • Your daily companion for worship',
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppTheme.mutedText, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
