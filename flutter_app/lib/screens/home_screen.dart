import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as material;
import 'package:flutter/material.dart' show LinearProgressIndicator;
import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:quran/quran.dart' as quran;
import '../models/prayer_entry.dart';
import '../services/athan_reminder_service.dart';
import '../services/tahajjud_reminder_service.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../services/app_routes.dart';
import '../theme/app_theme.dart';
import '../services/locale_controller.dart';
import '../services/daily_wird_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}
class _HomeScreenState extends State<HomeScreen> {
  final _service = PrayerService(StorageService());
  late final AthanReminderService _athan;
  late final TahajjudReminderService _tahajjud;
  List<PrayerEntry> _prayers = const [];
  DateTime _now = DateTime.now();
  final ValueNotifier<DateTime> _clock = ValueNotifier(DateTime.now());
  String _location = LocaleController.isArabic ? 'الموقع الحالي' : 'Current location';
  String? _error;
  bool _reminders = false;
  bool _tahajjudReminders = false;
  bool _tahajjudLoading = false;
  DailyWirdPlan? _wirdPlan;
  Timer? _timer;

  @override void initState() {
    super.initState();
    _athan = AthanReminderService(_service, StorageService());
    _tahajjud = TahajjudReminderService(_service, StorageService());
    _load();
    _loadWirdPlan();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final now = DateTime.now();
      _clock.value = now;
      // Rebuild the page only when its calendar date changes; the countdown
      // itself updates through the isolated ValueListenableBuilder above.
      if (now.year != _now.year || now.month != _now.month || now.day != _now.day) {
        setState(() => _now = now);
      }
    });
  }
  @override void dispose() {
    _timer?.cancel();
    _clock.dispose();
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) async {
    try {
      final prayers = await _service.today(refreshLocation: refresh);
      final location = await StorageService().loadLocation();
      final reminders = await StorageService().loadAthanRemindersEnabled();
      final tahajjudReminders = await StorageService().loadTahajjudRemindersEnabled();
      if (!mounted) return;
      setState(() {
        _prayers = prayers; _location = location.$3 ?? (LocaleController.isArabic ? 'الموقع الحالي' : 'Current location');
        _reminders = reminders; _tahajjudReminders = tahajjudReminders; _error = null;
      });
      await _athan.sync(refreshLocation: refresh);
      await _tahajjud.sync();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Bad state: ', ''));
    }
  }

  Future<void> _loadWirdPlan() async {
    final plan = await DailyWirdService().loadToday();
    if (mounted) setState(() => _wirdPlan = plan);
  }

  Future<void> _confirmWirdCompletion() async {
    await DailyWirdService().confirmCompletion();
    await _loadWirdPlan();
  }

  PrayerEntry? _nextAt(DateTime now) {
    for (final prayer in _prayers) {
      if (prayer.time.isAfter(now)) return prayer;
    }
    // Today's schedule has finished: the next prayer is tomorrow's Fajr,
    // not an empty home-screen card until the schedule is refreshed.
    if (_prayers.isEmpty) return null;
    final fajr = _prayers.first;
    final tomorrowFajr = DateTime(
      now.year,
      now.month,
      now.day + 1,
      fajr.time.hour,
      fajr.time.minute,
      fajr.time.second,
      fajr.time.millisecond,
      fajr.time.microsecond,
    );
    return PrayerEntry(
      name: fajr.name,
      arabicName: fajr.arabicName,
      time: tomorrowFajr,
    );
  }

  Future<void> _toggle(bool enabled) async {
    try {
      if (enabled) {
        final count = await _athan.enable();
        if (mounted) { setState(() => _reminders = true); _dialog(LocaleController.isArabic ? 'تم تفعيل الأذان' : 'Athan enabled', LocaleController.isArabic ? 'تمت جدولة $count من تنبيهات الصلاة.' : '$count prayer notifications scheduled.'); }
      } else {
        await _athan.disable();
        if (mounted) setState(() => _reminders = false);
      }
    } catch (e) { if (mounted) _dialog(LocaleController.isArabic ? 'تعذّر إعداد الأذان' : 'Athan setup failed', e.toString()); }
  }

  Future<void> _toggleTahajjud(bool enabled) async {
    if (_tahajjudLoading) return;
    setState(() => _tahajjudLoading = true);
    try {
      if (enabled) {
        final count = await _tahajjud.enable();
        if (mounted) {
          setState(() => _tahajjudReminders = true);
          _dialog(LocaleController.isArabic ? 'تم تفعيل تذكير التهجّد' : 'Tahajjud reminder enabled', LocaleController.isArabic ? 'تمت جدولة $count من التذكيرات لبداية الثلث الأخير من الليل.' : '$count reminders were scheduled for the start of the last third of the night.');
        }
      } else {
        await _tahajjud.disable();
        if (mounted) setState(() => _tahajjudReminders = false);
      }
    } catch (e) {
      if (mounted) _dialog(LocaleController.isArabic ? 'تعذّر إعداد تذكير التهجّد' : 'Could not set up Tahajjud reminder', e.toString());
    } finally {
      if (mounted) setState(() => _tahajjudLoading = false);
    }
  }

  Future<void> _continueQuran() async {
    final storage = StorageService();
    final lastPage = await storage.loadLastQuranPage();
    final lastRead = await storage.loadLastReadAyah();
    final markedAyah = await storage.loadLastMarkedAyah();
    if (!mounted) return;
    final surah = lastRead.$1 ?? markedAyah.$1 ?? 1;
    final ayah = lastRead.$2 ?? markedAyah.$2 ?? 1;
    final page = lastRead.$3 ?? markedAyah.$3 ?? lastPage;
    await Navigator.of(context).pushNamed(
      AppRoutes.quranReader,
      arguments: QuranReaderRouteArgs(
        surahNumber: surah,
        startingAyah: ayah,
        startingPage: page,
      ),
    );
    await _loadWirdPlan();
  }

  void _dialog(String title, String message) => showAdaptiveDialog<void>(
    context: context,
    builder: (dialogContext) => AdaptiveAlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(LocaleController.isArabic ? 'حسنًا' : 'OK'),
        ),
      ],
    ),
  );

  Widget _buildMaterialHome(BuildContext context) {
    final arabic = LocaleController.isArabic;
    final colorScheme = material.Theme.of(context).colorScheme;

    Widget feature({
      required IconData icon,
      required String title,
      required String subtitle,
      required VoidCallback onTap,
    }) {
      return material.Card(
        clipBehavior: Clip.antiAlias,
        child: material.InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.softMint,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: AppTheme.deepEmerald, size: 24),
                ),
                const Spacer(),
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: material.Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 3),
                Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: material.Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
        ),
      );
    }

    return AdaptivePageScaffold(
      navigationBar: material.AppBar(
        title: const Text('Salawat'),
        actions: [
          material.IconButton(
            key: const ValueKey('open-more'),
            tooltip: arabic ? 'المزيد' : 'More',
            onPressed: () => Navigator.of(context).pushNamed(AppRoutes.more),
            icon: const Icon(material.Icons.more_horiz),
          ),
          material.IconButton(
            key: const ValueKey('refresh-home'),
            tooltip: arabic ? 'تحديث' : 'Refresh',
            onPressed: () => _load(refresh: true),
            icon: const Icon(material.Icons.refresh),
          ),
        ],
      ),
      child: SafeArea(
        child: material.RefreshIndicator(
          onRefresh: () => _load(refresh: true),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 28),
            children: [
              _PremiumWelcomeBanner(
                date: DateFormat('EEEE, d MMMM y').format(_now),
                location: _location,
                arabic: arabic,
              ),
              const SizedBox(height: 18),
              if (_error != null)
                material.Card(
                  child: material.ListTile(
                    leading: const Icon(material.Icons.warning_amber_rounded),
                    title: Text(arabic ? 'مواقيت الصلاة غير متاحة' : 'Prayer times unavailable'),
                    subtitle: Text(_error!),
                  ),
                ),
              ValueListenableBuilder<DateTime>(
                valueListenable: _clock,
                builder: (context, now, _) {
                  final next = _nextAt(now);
                  return next == null
                      ? const SizedBox.shrink()
                      : _NextPrayer(prayer: next, now: now);
                },
              ),
              if (_wirdPlan != null) ...[
                const SizedBox(height: 16),
                _DailyWirdCard(plan: _wirdPlan!, onConfirm: _confirmWirdCompletion),
              ],
              const SizedBox(height: 24),
              Text(arabic ? 'استكشف التطبيق' : 'Explore',
                style: material.Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.0,
                children: [
                  feature(icon: material.Icons.menu_book_rounded, title: arabic ? 'القرآن الكريم' : 'Quran',
                    subtitle: arabic ? 'قراءة المصحف' : 'Read Quran', onTap: _continueQuran),
                  feature(icon: material.Icons.access_time_rounded, title: arabic ? 'مواقيت الصلاة' : 'Prayer times',
                    subtitle: arabic ? 'مواعيد اليوم' : 'Today’s schedule',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.prayer)),
                  feature(icon: material.Icons.explore_rounded, title: arabic ? 'اتجاه القبلة' : 'Qibla',
                    subtitle: arabic ? 'اتجاه مكة' : 'Direction to Makkah',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.qibla)),
                  feature(icon: material.Icons.calendar_month_rounded, title: arabic ? 'التقويم الهجري' : 'Hijri calendar',
                    subtitle: arabic ? 'التاريخ والمناسبات' : 'Dates & occasions',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.calendar)),
                  feature(icon: material.Icons.auto_awesome_rounded, title: arabic ? 'التسبيح' : 'Tasbih',
                    subtitle: arabic ? 'الذكر اليومي' : 'Daily dhikr',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.tasbih)),
                  feature(icon: material.Icons.favorite_rounded, title: arabic ? 'الأذكار والأدعية' : 'Duas & Adhkar',
                    subtitle: arabic ? 'أذكار يومية' : 'Daily remembrance',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.adhkar)),
                ],
              ),
              const SizedBox(height: 24),
              Text(arabic ? 'مواقيت الصلاة' : 'Prayer schedule',
                style: material.Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              material.Card(
                child: Column(
                  children: [
                    if (_prayers.isEmpty)
                      material.ListTile(
                        leading: const Icon(material.Icons.schedule_rounded),
                        title: Text(arabic ? 'مواقيت الصلاة' : 'Prayer times'),
                        subtitle: Text(arabic ? 'يرجى تحميل موقعك لحساب المواقيت' : 'Load your location to calculate today’s prayers.'),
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
              const SizedBox(height: 16),
              material.Card(
                child: Column(
                  children: [
                    material.ListTile(
                      leading: const Icon(material.Icons.menu_book_rounded),
                      title: Text(arabic ? 'متابعة القراءة' : 'Continue Quran'),
                      subtitle: Text(arabic ? 'المصحف دون إنترنت' : 'Offline Mushaf'),
                      trailing: const Icon(material.Icons.chevron_right_rounded),
                      onTap: _continueQuran,
                    ),
                    const material.Divider(height: 1),
                    material.SwitchListTile(
                      secondary: const Icon(material.Icons.notifications_active_outlined),
                      title: Text(arabic ? 'تنبيهات الأذان' : 'Athan reminders'),
                      subtitle: Text(arabic ? 'تشغيل الأذان عند دخول وقت الصلاة' : 'Play Athan at each prayer time'),
                      value: _reminders,
                      onChanged: _toggle,
                    ),
                    const material.Divider(height: 1),
                    material.SwitchListTile(
                      secondary: const Icon(material.Icons.nights_stay_outlined),
                      title: Text(arabic ? 'تذكير التهجّد' : 'Tahajjud reminder'),
                      subtitle: Text(arabic ? 'تنبيه عند بداية الثلث الأخير من الليل' : 'A quiet alert at the last third of the night'),
                      value: _tahajjudReminders,
                      onChanged: _tahajjudLoading ? null : _toggleTahajjud,
                    ),
                    if (_tahajjudLoading)
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: material.LinearProgressIndicator(),
                      ),
                    material.ListTile(
                      leading: const Icon(material.Icons.headphones_rounded),
                      title: Text(arabic ? 'القرّاء المتاحون' : 'Available Quran reciters'),
                      subtitle: const Text('Mishary Alafasy • Abdul Basit • Mahmoud Khalil Al-Husary'),
                      trailing: const Icon(material.Icons.chevron_right_rounded),
                      onTap: _continueQuran,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return _buildMaterialHome(context);
    }

    final arabic = LocaleController.isArabic;
    final grouped = CupertinoColors.secondarySystemGroupedBackground;
    final accent = CupertinoColors.activeGreen;

    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(arabic ? 'صلوات' : 'Salawat'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CupertinoButton(
              key: const ValueKey('open-more'),
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.more),
              child: const Icon(CupertinoIcons.ellipsis_circle),
            ),
            CupertinoButton(
              key: const ValueKey('refresh-home'),
              padding: EdgeInsets.zero,
              onPressed: () => _load(refresh: true),
              child: const Icon(CupertinoIcons.refresh),
            ),
          ],
        ),
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            CupertinoSliverRefreshControl(onRefresh: () => _load(refresh: true)),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Text(
                    arabic ? 'السلام عليكم' : 'Assalamu Alaikum',
                    style: const TextStyle(
                      fontSize: 27,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    DateFormat('EEEE, d MMMM y').format(_now),
                    style: const TextStyle(
                      color: CupertinoColors.secondaryLabel,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(CupertinoIcons.location, size: 15,
                          color: CupertinoColors.secondaryLabel),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          _location,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: CupertinoColors.secondaryLabel,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      CupertinoButton(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(32, 32),
                        onPressed: () => _load(refresh: true),
                        child: Text(arabic ? 'تحديث' : 'Update',
                            style: const TextStyle(fontSize: 13)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  if (_error != null)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CupertinoColors.systemRed.withOpacity(.08),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(CupertinoIcons.exclamationmark_triangle,
                              color: CupertinoColors.systemRed),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  arabic ? 'تعذّر حساب مواقيت الصلاة' : 'Prayer times unavailable',
                                  style: const TextStyle(fontWeight: FontWeight.w600),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _error!,
                                  maxLines: 3,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: CupertinoColors.secondaryLabel,
                                    fontSize: 12,
                                  ),
                                ),
                                CupertinoButton(
                                  padding: const EdgeInsets.only(top: 5),
                                  minimumSize: Size.zero,
                                  onPressed: () => _load(refresh: true),
                                  child: Text(arabic ? 'إعادة المحاولة' : 'Try again'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ValueListenableBuilder<DateTime>(
                      valueListenable: _clock,
                      builder: (context, now, _) {
                        final next = _nextAt(now);
                        if (next != null) {
                          return _NextPrayer(prayer: next, now: now);
                        }
                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: grouped,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              const CupertinoActivityIndicator(),
                              const SizedBox(width: 10),
                              Text(arabic ? 'جارٍ حساب مواقيت الصلاة…' : 'Calculating prayer times…'),
                            ],
                          ),
                        );
                      },
                    ),
                  if (_wirdPlan != null) ...[
                    const SizedBox(height: 14),
                    _DailyWirdCard(plan: _wirdPlan!, onConfirm: _confirmWirdCompletion),
                  ],
                  const SizedBox(height: 24),
                  _HomeSectionLabel(arabic ? 'العبادة والقرآن' : 'Worship & Quran'),
                  CupertinoListSection.insetGrouped(
                    backgroundColor: CupertinoColors.systemGroupedBackground,
                    children: [
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.book, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'القرآن الكريم' : 'Quran'),
                        subtitle: Text(arabic ? 'متابعة القراءة' : 'Continue reading'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: _continueQuran,
                      ),
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.circle_grid_3x3, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'التسبيح' : 'Tasbih'),
                        subtitle: Text(arabic ? 'الذكر اليومي' : 'Daily dhikr'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.tasbih),
                      ),
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.heart, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'الأذكار والأدعية' : 'Duas & Adhkar'),
                        subtitle: Text(arabic ? 'أذكار يومية' : 'Daily remembrance'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.adhkar),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _HomeSectionLabel(arabic ? 'الصلاة والتقويم' : 'Prayer & Calendar'),
                  CupertinoListSection.insetGrouped(
                    backgroundColor: CupertinoColors.systemGroupedBackground,
                    children: [
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.time, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'مواقيت الصلاة' : 'Prayer times'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.prayer),
                      ),
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.location_north, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'اتجاه القبلة' : 'Qibla'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.qibla),
                      ),
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.calendar, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'التقويم الهجري' : 'Hijri calendar'),
                        trailing: const CupertinoListTileChevron(),
                        onTap: () => Navigator.of(context).pushNamed(AppRoutes.calendar),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CupertinoListSection.insetGrouped(
                    backgroundColor: CupertinoColors.systemGroupedBackground,
                    children: [
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.bell, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'تنبيهات الأذان' : 'Athan reminders'),
                        subtitle: Text(arabic ? 'التنبيه عند دخول وقت الصلاة' : 'Notify me when prayer time begins'),
                        trailing: CupertinoSwitch(
                          value: _reminders,
                          onChanged: _toggle,
                        ),
                      ),
                      CupertinoListTile(
                        leading: const Icon(CupertinoIcons.moon_stars, color: CupertinoColors.activeGreen),
                        title: Text(arabic ? 'تذكير التهجّد' : 'Tahajjud reminder'),
                        subtitle: Text(arabic ? 'بداية الثلث الأخير من الليل' : 'Start of the last third of the night'),
                        trailing: _tahajjudLoading
                            ? const CupertinoActivityIndicator()
                            : CupertinoSwitch(
                                value: _tahajjudReminders,
                                onChanged: _toggleTahajjud,
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

}

class _HomeSectionLabel extends StatelessWidget {
  const _HomeSectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsetsDirectional.only(start: 4, bottom: 8),
        child: Text(
          label,
          style: const TextStyle(
            color: CupertinoColors.secondaryLabel,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
}

class _NextPrayer extends StatelessWidget {
  const _NextPrayer({required this.prayer, required this.now});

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
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: CupertinoColors.secondarySystemGroupedBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            LocaleController.isArabic ? 'الصلاة القادمة' : 'NEXT PRAYER',
            style: const TextStyle(
              color: CupertinoColors.secondaryLabel,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      LocaleController.isArabic ? prayer.arabicName : prayer.name,
                      style: const TextStyle(
                        color: CupertinoColors.label,
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (LocaleController.isArabic)
                      Text(prayer.name,
                          style: const TextStyle(color: CupertinoColors.secondaryLabel)),
                  ],
                ),
              ),
              Text(
                DateFormat('h:mm a').format(prayer.time),
                style: const TextStyle(
                  color: CupertinoColors.activeGreen,
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(CupertinoIcons.clock, size: 14,
                  color: CupertinoColors.secondaryLabel),
              const SizedBox(width: 6),
              Text(
                LocaleController.isArabic ? 'متبقي $countdown' : '$countdown remaining',
                style: const TextStyle(
                  color: CupertinoColors.secondaryLabel,
                  fontSize: 13,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeFeatureGrid extends StatelessWidget {
  const _HomeFeatureGrid({
    required this.onQuran,
    required this.onPrayer,
    required this.onTasbih,
    required this.onDuaa,
    required this.onQibla,
    required this.onCalendar,
    required this.onAthan,
    required this.remindersEnabled,
  });

  final VoidCallback onQuran;
  final VoidCallback onPrayer;
  final VoidCallback onTasbih;
  final VoidCallback onDuaa;
  final VoidCallback onQibla;
  final VoidCallback onCalendar;
  final VoidCallback onAthan;
  final bool remindersEnabled;

  @override
  Widget build(BuildContext context) {
    final arabic = LocaleController.isArabic;
    final reading = <(String, String, IconData, VoidCallback)>[
      (arabic ? 'القرآن الكريم' : 'Quran', arabic ? 'قراءة المصحف' : 'Read Quran', CupertinoIcons.book_fill, onQuran),
      (arabic ? 'التسبيح' : 'Tasbih', arabic ? 'الذكر اليومي' : 'Daily dhikr', CupertinoIcons.circle_grid_3x3_fill, onTasbih),
      (arabic ? 'الأذكار والأدعية' : 'Duas & Adhkar', arabic ? 'أذكار يومية' : 'Daily remembrance', CupertinoIcons.heart_fill, onDuaa),
    ];
    final prayer = <(String, String, IconData, VoidCallback)>[
      (arabic ? 'مواقيت الصلاة' : 'Prayer times', arabic ? 'مواعيد اليوم' : 'Today’s schedule', CupertinoIcons.time, onPrayer),
      (arabic ? 'اتجاه القبلة' : 'Qibla', arabic ? 'اتجاه مكة' : 'Direction to Makkah', CupertinoIcons.compass_fill, onQibla),
      (arabic ? 'التقويم الهجري' : 'Hijri calendar', arabic ? 'التاريخ والمناسبات' : 'Dates & occasions', CupertinoIcons.calendar, onCalendar),
    ];
    final tools = <(String, String, IconData, VoidCallback)>[
      (arabic ? 'تنبيهات الأذان' : 'Athan alerts', remindersEnabled ? (arabic ? 'مفعّلة' : 'Enabled') : (arabic ? 'غير مفعّلة' : 'Disabled'), remindersEnabled ? CupertinoIcons.bell_fill : CupertinoIcons.bell, onAthan),
    ];

    Widget row(String title, List<(String, String, IconData, VoidCallback)> items) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: CupertinoColors.secondaryLabel)),
            ),
            SizedBox(
              height: 126,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(vertical: 2),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = items[index];
                  return SizedBox(
                    width: 148,
                    child: CupertinoButton(
                      padding: EdgeInsets.zero,
                      onPressed: item.$4,
                      child: Container(
                        width: double.infinity,
                        height: 122,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
                        decoration: BoxDecoration(
                          color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: CupertinoColors.separator.resolveFrom(context).withValues(alpha: .45)),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(item.$3, size: 25, color: CupertinoTheme.brightnessOf(context) == Brightness.dark ? const Color(0xFF82D6B2) : AppTheme.emerald),
                            const Spacer(),
                            Text(
                              item.$1,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: CupertinoColors.secondaryLabel),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        row(arabic ? 'القرآن والذكر' : 'Quran & remembrance', reading),
        row(arabic ? 'الصلاة والقبلة' : 'Prayer & direction', prayer),
        row(arabic ? 'التنبيهات والتخصيص' : 'Alerts & preferences', tools),
      ],
    );
  }
}


class _DailyWirdCard extends StatelessWidget {
  const _DailyWirdCard({required this.plan, required this.onConfirm});
  final DailyWirdPlan plan;
  final VoidCallback onConfirm;
  @override
  Widget build(BuildContext context) {
    final arabic = LocaleController.isArabic;
    final percent = (plan.fraction * 100).round();
    final unit = switch (plan.unit) {
      WirdUnit.juz => arabic ? 'جزء' : 'Juz',
      WirdUnit.hizb => arabic ? 'حزب' : 'Hizb',
      WirdUnit.ayah => arabic ? 'آية' : 'Ayahs',
    };
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: AppTheme.deepEmerald, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppTheme.antiqueGold.withValues(alpha: .55))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [const Icon(CupertinoIcons.book_fill, color: AppTheme.antiqueGold), const SizedBox(width: 9),
          Expanded(child: Text(arabic ? 'وِردك اليومي' : 'Your daily Quran goal', style: const TextStyle(color: CupertinoColors.white, fontSize: 17, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 4),
        Text(
          plan.completed
              ? (arabic ? 'مكتمل' : 'Completed')
              : '${percent}%  •  ${plan.completedAyahs}/${plan.totalAyahs} ${arabic ? 'آية' : 'ayahs'}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: AppTheme.antiqueGold, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        ClipRRect(borderRadius: BorderRadius.circular(8), child: LinearProgressIndicator(value: plan.fraction.clamp(0.0, 1.0), minHeight: 8, backgroundColor: CupertinoColors.white.withValues(alpha: .18), valueColor: const AlwaysStoppedAnimation<Color>(AppTheme.antiqueGold))),
        const SizedBox(height: 9),
        Text('$unit ${plan.amount}  •  ${plan.start.surah}:${plan.start.ayah} – ${plan.end.surah}:${plan.end.ayah}', style: const TextStyle(color: CupertinoColors.white, fontSize: 12)),
        const SizedBox(height: 5),
        Text(!plan.hasProgress
          ? (arabic ? 'اضغط على كل آية تقرؤها لاحتساب تقدمك' : 'Tap each ayah you read to track your progress')
          : (arabic ? 'آخر موضع محفوظ: ${quran.getSurahNameArabic(plan.progress.surah)} • ${plan.progress.surah}:${plan.progress.ayah}' : 'Saved at ${quran.getSurahName(plan.progress.surah)} ${plan.progress.surah}:${plan.progress.ayah}'),
          style: TextStyle(color: CupertinoColors.white.withValues(alpha: .8), fontSize: 12)),
        if (!plan.completed && plan.fraction >= 1) ...[
          const SizedBox(height: 8),
          Align(alignment: AlignmentDirectional.centerEnd, child: AdaptiveButton(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            minimumSize: Size.zero,
            onPressed: onConfirm,
            child: Text(arabic ? 'تأكيد إكمال الورد' : 'Complete today’s goal',
              style: const TextStyle(color: AppTheme.antiqueGold, fontWeight: FontWeight.w700)),
          )),
        ],
      ]),
    );
  }
}


/// A restrained welcome surface that establishes the app's emerald-and-ivory
/// identity without competing with prayer times or Quran reading.
class _PremiumWelcomeBanner extends StatelessWidget {
  const _PremiumWelcomeBanner({
    required this.date,
    required this.location,
    required this.arabic,
  });

  final String date;
  final String location;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('premium-home-welcome'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        color: AppTheme.deepEmerald,
        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
        border: Border.all(
          color: AppTheme.antiqueGold.withValues(alpha: .55),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.midnightGreen.withValues(alpha: .10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -8,
            top: -18,
            child: Icon(
              material.Icons.auto_awesome,
              size: 104,
              color: AppTheme.antiqueGold.withValues(alpha: .10),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                arabic ? 'السلام عليكم' : 'Assalamu Alaikum',
                textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                style: const TextStyle(
                  color: AppTheme.goldHighlight,
                  fontSize: 25,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                date,
                style: TextStyle(
                  color: AppTheme.warmIvory.withValues(alpha: .88),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  const Icon(
                    material.Icons.location_on_outlined,
                    size: 16,
                    color: AppTheme.goldHighlight,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      location,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.warmIvory,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
