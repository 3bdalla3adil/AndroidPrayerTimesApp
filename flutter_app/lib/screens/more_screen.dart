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
        key: ValueKey('more-destination-$route'),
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
            _MoreIntroCard(arabic: arabic),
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

class _MoreIntroCard extends StatelessWidget {
  const _MoreIntroCard({required this.arabic});

  final bool arabic;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const ValueKey('more-intro-card'),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(
        color: AppTheme.deepEmerald,
        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
        border: Border.all(
          color: AppTheme.antiqueGold.withValues(alpha: .55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.square_grid_2x2_fill,
                color: AppTheme.goldHighlight,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                arabic ? 'مساحتك في صلوات' : 'YOUR SALAWAT SPACE',
                style: const TextStyle(
                  color: AppTheme.goldHighlight,
                  fontSize: 11,
                  letterSpacing: 1.15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            arabic ? 'كل أدواتك الإيمانية في مكان واحد' : 'Everything you need, in one place',
            textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(
              color: AppTheme.warmIvory,
              fontSize: 19,
              height: 1.35,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            children: [
              const Icon(
                CupertinoIcons.checkmark_circle_fill,
                color: AppTheme.antiqueGold,
                size: 15,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  arabic ? 'مصمم ليعمل دون اتصال بالإنترنت' : 'Designed to work offline',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppTheme.warmIvory.withValues(alpha: .86),
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
