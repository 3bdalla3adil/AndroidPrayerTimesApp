import 'package:flutter/cupertino.dart';
import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import 'package:intl/intl.dart' hide TextDirection;

import '../models/prayer_entry.dart';
import '../services/prayer_service.dart';
import '../services/storage_service.dart';
import '../services/locale_controller.dart';

class FastingScreen extends StatefulWidget {
  const FastingScreen({super.key});

  @override
  State<FastingScreen> createState() => _FastingScreenState();
}

class _FastingScreenState extends State<FastingScreen> {
  final _prayerService = PrayerService(StorageService());
  List<PrayerEntry> _prayers = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prayers = await _prayerService.today();
      if (!mounted) return;
      setState(() {
        _prayers = prayers;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst('Bad state: ', '');
      });
    }
  }

  (int year, int month, int day) _hijri(DateTime date) {
    const epoch = 1948439.5;
    var y = date.year;
    var m = date.month;
    if (m <= 2) {
      y--;
      m += 12;
    }
    final a = y ~/ 100;
    final b = 2 - a + a ~/ 4;
    final jd = (365.25 * (y + 4716)).floorToDouble() +
        (30.6001 * (m + 1)).floorToDouble() +
        date.day +
        b -
        1524.5;
    final days = (jd - epoch).floor();
    final hy = ((30 * days + 10646) ~/ 10631);
    final hm = ((days - _hijriToJulian(hy, 1, 1) + 1) / 29.5).floor() + 1;
    final safeMonth = hm.clamp(1, 12).toInt();
    final hd = days - _hijriToJulian(hy, safeMonth, 1) + 1;
    return (hy, safeMonth, hd);
  }

  int _hijriToJulian(int year, int month, int day) =>
      (day + (29.5 * (month - 1)).ceil() +
              (year - 1) * 354 +
              ((3 + 11 * year) / 30).floor() +
              1948439.5 -
              1)
          .floor();

  String _monthName(int month, bool arabic) {
    const english = [
      'Muharram', 'Safar', 'Rabi al-Awwal', 'Rabi al-Thani',
      'Jumada al-Awwal', 'Jumada al-Thani', 'Rajab', 'Sha’ban',
      'Ramadan', 'Shawwal', 'Dhu al-Qadah', 'Dhu al-Hijjah',
    ];
    const arabicNames = [
      'محرم', 'صفر', 'ربيع الأول', 'ربيع الآخر', 'جمادى الأولى',
      'جمادى الآخرة', 'رجب', 'شعبان', 'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة',
    ];
    return (arabic ? arabicNames : english)[month - 1];
  }

  @override
  Widget build(BuildContext context) {
    final arabic = LocaleController.isArabic;
    final h = _hijri(DateTime.now());
    final isRamadan = h.$2 == 9;
    PrayerEntry? findPrayer(String name) {
      for (final prayer in _prayers) {
        if (prayer.name == name) return prayer;
      }
      return null;
    }
    final fajr = findPrayer('Fajr');
    final maghrib = findPrayer('Maghrib');
    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(arabic ? 'الصيام' : 'Fasting'),
        trailing: AdaptiveButton(
          padding: EdgeInsets.zero,
          onPressed: _load,
          child: const Icon(CupertinoIcons.refresh),
        ),
      ),
      child: SafeArea(
        child: _loading
            ? const Center(child: AdaptiveActivityIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 40),
                children: [
                  if (_error != null)
                    AdaptiveListSection.insetGrouped(
                      children: [AdaptiveListTile(title: Text(_error!))],
                    ),
                  AdaptiveListSection.insetGrouped(
                    header: Text(arabic ? 'اليوم' : 'TODAY'),
                    children: [
                      AdaptiveListTile(
                        leading: const Icon(CupertinoIcons.moon_fill),
                        title: Text('${h.$3} ${_monthName(h.$2, arabic)} ${h.$1}', textDirection: arabic ? TextDirection.rtl : TextDirection.ltr),
                        subtitle: Text(isRamadan
                            ? (arabic ? 'رمضان' : 'Ramadan')
                            : (arabic ? 'ليس شهر رمضان' : 'Not Ramadan')),
                      ),
                      AdaptiveListTile(
                        leading: const Icon(CupertinoIcons.sunrise),
                        title: Text(arabic ? 'نهاية السحور' : 'Suhoor ends'),
                        subtitle: Text(arabic ? 'دخول وقت الفجر' : 'Fajr begins'),
                        trailing: Text(fajr == null ? '--' : DateFormat('h:mm a').format(fajr.time)),
                      ),
                      AdaptiveListTile(
                        leading: const Icon(CupertinoIcons.sunset),
                        title: Text(arabic ? 'الإفطار' : 'Iftar'),
                        subtitle: Text(arabic ? 'دخول وقت المغرب' : 'Maghrib begins'),
                        trailing: Text(maghrib == null ? '--' : DateFormat('h:mm a').format(maghrib.time)),
                      ),
                    ],
                  ),
                  AdaptiveListSection.insetGrouped(
                    children: [
                      AdaptiveListTile(
                        leading: const Icon(CupertinoIcons.info_circle),
                        title: Text(isRamadan
                            ? (arabic ? 'إرشادات صيام رمضان' : 'Ramadan fasting guidance')
                            : (arabic ? 'معلومات الصيام' : 'Fasting information')),
                        subtitle: Text(arabic
                            ? 'تُحسب الأوقات دون اتصال بالإنترنت وفق موقع الصلاة المحدد. يُرجى التحقق من التقويم الشرعي المحلي عند الحاجة.'
                            : 'Times are calculated offline from your selected prayer location. Confirm local religious calendars when needed.'),
                      ),
                    ],
                  ),
                ],
              ),
      ),
    );
  }
}
