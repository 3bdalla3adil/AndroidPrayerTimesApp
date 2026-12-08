import 'package:flutter/cupertino.dart';

import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import '../services/app_routes.dart';
import '../services/locale_controller.dart';
import '../theme/app_theme.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final arabic = LocaleController.isArabic;

    void open(String route) => Navigator.of(context).pushNamed(route);

    Widget section(String title, List<Widget> children) {
      return AdaptiveListSection.insetGrouped(
        header: Text(title),
        children: children,
      );
    }

    Widget destination({
      required IconData icon,
      required String title,
      required String subtitle,
      required String route,
    }) {
      return AdaptiveListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const AdaptiveListTileChevron(),
        onTap: () => open(route),
      );
    }

    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(arabic ? 'المزيد' : 'More'),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.deepEmerald, AppTheme.midnightGreen],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusCard),
                border: Border.all(
                  color: AppTheme.antiqueGold.withValues(alpha: .45),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    CupertinoIcons.ellipsis_circle,
                    color: AppTheme.goldHighlight,
                    size: 28,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      arabic
                          ? 'كل أدواتك وميزاتك في مكان واحد'
                          : 'All your tools and features in one place',
                      style: const TextStyle(
                        color: AppTheme.warmIvory,
                        fontWeight: FontWeight.w600,
                        height: 1.45,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            section(arabic ? 'القرآن والعبادة' : 'QURAN & WORSHIP', [
              destination(
                icon: CupertinoIcons.bookmark,
                title: arabic ? 'العلامات المرجعية' : 'Bookmarks',
                subtitle: arabic ? 'الآيات المحفوظة' : 'Saved Quran ayahs',
                route: AppRoutes.bookmarks,
              ),
              destination(
                icon: CupertinoIcons.book,
                title: arabic ? 'الورد اليومي' : 'Daily Quran wird',
                subtitle: arabic ? 'هدف قراءة وخطة ختمة' : 'Daily reading goal and plan',
                route: AppRoutes.dailyWird,
              ),
              destination(
                icon: CupertinoIcons.book_fill,
                title: arabic ? 'حفظ القرآن' : 'Quran memorization',
                subtitle: arabic ? 'الحفظ وتتبع المراجعة' : 'Memorization and revision tracking',
                route: AppRoutes.quranMemorization,
              ),
              destination(
                icon: CupertinoIcons.circle_grid_3x3,
                title: arabic ? 'التسبيح' : 'Tasbih',
                subtitle: arabic ? 'عداد الذكر اليومي' : 'Daily dhikr counter',
                route: AppRoutes.tasbih,
              ),
              destination(
                icon: CupertinoIcons.heart,
                title: arabic ? 'الأذكار اليومية' : 'Daily Adhkar',
                subtitle: arabic ? 'أذكار وأدعية دون اتصال' : 'Offline remembrance and duas',
                route: AppRoutes.adhkar,
              ),
            ]),
            section(arabic ? 'المواقيت والأدوات' : 'PRAYER & TOOLS', [
              destination(
                icon: CupertinoIcons.time,
                title: arabic ? 'مواقيت الصلاة' : 'Prayer times',
                subtitle: arabic ? 'الموقع ومواقيت اليوم' : 'Location and daily schedule',
                route: AppRoutes.prayer,
              ),
              destination(
                icon: CupertinoIcons.compass,
                title: arabic ? 'اتجاه القبلة' : 'Qibla',
                subtitle: arabic ? 'الاتجاه إلى مكة المكرمة' : 'Direction to Makkah',
                route: AppRoutes.qibla,
              ),
              destination(
                icon: CupertinoIcons.moon_fill,
                title: arabic ? 'الصيام' : 'Fasting',
                subtitle: arabic ? 'مواقيت الصيام ورمضان' : 'Fasting times and Ramadan',
                route: AppRoutes.fasting,
              ),
              destination(
                icon: CupertinoIcons.calendar,
                title: arabic ? 'التقويم' : 'Calendar',
                subtitle: arabic ? 'التاريخ الميلادي والهجري' : 'Gregorian and Hijri dates',
                route: AppRoutes.calendar,
              ),
            ]),
            section(arabic ? 'التطبيق' : 'APP', [
              destination(
                icon: CupertinoIcons.gear,
                title: arabic ? 'الإعدادات' : 'Settings',
                subtitle: arabic ? 'اللغة والتنبيهات وإعدادات القراءة' : 'Language, reminders and reading preferences',
                route: AppRoutes.settings,
              ),
              destination(
                icon: CupertinoIcons.gift,
                title: arabic ? 'إهداء وتقدير' : 'A Gift of Gratitude',
                subtitle: arabic ? 'كلمة تقدير وامتنان' : 'A note of gratitude',
                route: AppRoutes.dedication,
              ),
            ]),
            const SizedBox(height: 8),
            Center(
              child: Text(
                arabic ? 'صلوات • يعمل دون اتصال حيثما أمكن' : 'Salawat • Offline wherever possible',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppTheme.mutedText,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
