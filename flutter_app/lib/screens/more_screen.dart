import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as material;
import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';

import '../services/app_routes.dart';
import '../services/locale_controller.dart';
import '../theme/app_theme.dart';


class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      final arabic = LocaleController.isArabic;
      final groups = <(String, List<(IconData, String, String, String)>)>[
        (arabic ? 'مساحتك' : 'Your space', [
          (material.Icons.bookmark_outline, arabic ? 'العلامات المرجعية' : 'Bookmarks', arabic ? 'الآيات المحفوظة' : 'Saved Quran ayahs', AppRoutes.bookmarks),
          (material.Icons.explore_outlined, arabic ? 'القبلة' : 'Qibla', arabic ? 'اتجاه مكة' : 'Direction to Makkah', AppRoutes.qibla),
          (material.Icons.menu_book_rounded, arabic ? 'الورد اليومي' : 'Daily Quran wird', arabic ? 'هدف قراءة متتابع وختمة منظمة' : 'A continuous daily Quran reading plan', AppRoutes.dailyWird),
          (material.Icons.school_outlined, arabic ? 'حفظ القرآن' : 'Quran memorization', arabic ? 'حفظ الآيات وتتبع المراجعة دون إنترنت' : 'Practice ayahs and track revision offline', AppRoutes.quranMemorization),
          (material.Icons.auto_awesome, arabic ? 'التسبيح' : 'Tasbih', arabic ? 'عداد ذكر يعمل دون إنترنت' : 'Offline dhikr counter', AppRoutes.tasbih),
          (material.Icons.favorite_outline, arabic ? 'أذكار يومية' : 'Daily Adhkar', arabic ? 'مجموعة أذكار دون إنترنت' : 'Offline remembrance collection', AppRoutes.adhkar),
          (material.Icons.nights_stay_outlined, arabic ? 'الصيام' : 'Fasting', arabic ? 'رمضان ومواقيت الصيام دون إنترنت' : 'Offline Ramadan and fasting times', AppRoutes.fasting),
          (material.Icons.calendar_month_outlined, arabic ? 'التقويم' : 'Calendar', arabic ? 'التاريخ الميلادي والهجري التقريبي' : 'Gregorian and approximate Hijri date', AppRoutes.calendar),
        ]),
        (arabic ? 'الأدوات' : 'Tools', [
          (material.Icons.schedule_outlined, arabic ? 'مواقيت الصلاة' : 'Prayer times', arabic ? 'المواقيت والإعدادات' : 'Prayer schedule and settings', AppRoutes.prayer),
          (material.Icons.settings_outlined, arabic ? 'الإعدادات' : 'Settings', arabic ? 'اللغة والتنبيهات والمظهر' : 'Language, reminders and appearance', AppRoutes.settings),
        ]),
      ];
      return AdaptivePageScaffold(
        navigationBar: material.AppBar(title: Text(arabic ? 'المزيد' : 'More')),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              _MoreIntroCard(arabic: arabic),
              const SizedBox(height: 8),
              for (final group in groups) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
                  child: Text(group.$1.toUpperCase(),
                    style: material.Theme.of(context).textTheme.labelLarge?.copyWith(
                      letterSpacing: 1.1, fontWeight: FontWeight.w700)),
                ),
                material.Card(
                  child: Column(
                    children: [
                      for (var i = 0; i < group.$2.length; i++) ...[
                        if (i > 0) const material.Divider(height: 1),
                        material.ListTile(
                          leading: Icon(group.$2[i].$1),
                          title: Text(group.$2[i].$2),
                          subtitle: Text(group.$2[i].$3),
                          trailing: const Icon(material.Icons.chevron_right_rounded),
                          onTap: () => Navigator.of(context).pushNamed(group.$2[i].$4),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }
    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(middle: Text(LocaleController.isArabic ? 'المزيد' : 'More')),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 16, 12, 28),
          children: [
            _MoreIntroCard(arabic: LocaleController.isArabic),
            const SizedBox(height: 8),
            AdaptiveListSection.insetGrouped(
              header: Text(LocaleController.isArabic ? 'مساحتك' : 'YOUR SPACE'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.bookmark),
                  title: Text(LocaleController.isArabic ? 'العلامات المرجعية' : 'Bookmarks'),
                  subtitle: Text(LocaleController.isArabic ? 'الآيات المحفوظة' : 'Saved Quran ayahs'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.bookmarks),
                ),

                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.book),
                  title: Text(LocaleController.isArabic ? 'الورد اليومي' : 'Daily Quran wird'),
                  subtitle: Text(LocaleController.isArabic ? 'هدف قراءة متتابع وختمة منظمة' : 'A continuous daily Quran reading plan'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.dailyWird),
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.book_fill),
                  title: Text(LocaleController.isArabic ? 'حفظ القرآن' : 'Quran memorization'),
                  subtitle: Text(LocaleController.isArabic ? 'حفظ الآيات وتتبع المراجعة دون إنترنت' : 'Practice ayahs and track revision offline'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.quranMemorization),
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.circle_grid_3x3),
                  title: Text(LocaleController.isArabic ? 'التسبيح' : 'Tasbih'),
                  subtitle: Text(LocaleController.isArabic ? 'عداد ذكر يعمل دون إنترنت' : 'Offline dhikr counter'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.tasbih),
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.bookmark),
                  title: Text(LocaleController.isArabic ? 'أذكار يومية' : 'Daily Adhkar'),
                  subtitle: Text(LocaleController.isArabic ? 'مجموعة أذكار دون إنترنت' : 'Offline remembrance collection'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.adhkar),
                ),

                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.moon_fill),
                  title: Text(LocaleController.isArabic ? 'الصيام' : 'Fasting'),
                  subtitle: Text(LocaleController.isArabic ? 'رمضان ومواقيت الصيام دون إنترنت' : 'Offline Ramadan and fasting times'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.fasting),
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.calendar),
                  title: Text(LocaleController.isArabic ? 'التقويم' : 'Calendar'),
                  subtitle: Text(LocaleController.isArabic ? 'التاريخ الميلادي والهجري التقريبي' : 'Gregorian and approximate Hijri date'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.calendar),
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(LocaleController.isArabic ? 'الأدوات' : 'TOOLS'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.compass),
                  title: Text(LocaleController.isArabic ? 'القبلة' : 'Qibla'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.qibla),
                ),
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.gear),
                  title: Text(LocaleController.isArabic ? 'الإعدادات' : 'Settings'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.settings),
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(LocaleController.isArabic ? 'كلمة امتنان' : 'A NOTE OF GRATITUDE'),
              children: [
                AdaptiveListTile(
                  leading: const Icon(CupertinoIcons.gift, color: AppTheme.antiqueGold),
                  title: Text(LocaleController.isArabic ? 'إهداء وتقدير' : 'A Gift of Gratitude'),
                  subtitle: Text(LocaleController.isArabic ? 'كلمات تقدير واحترام لوالد زوجتي العزيز' : 'A heartfelt dedication to my dear father-in-law'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: () => Navigator.of(context).pushNamed(AppRoutes.dedication),
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              children: [
                AdaptiveListTile(
                  leading: Icon(CupertinoIcons.lock_shield),
                  title: Text(LocaleController.isArabic ? 'يعمل دون اتصال' : 'Offline-first'),
                  subtitle: Text('Prayer calculations, Quran and Qibla work on-device.'),
                ),
              ],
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
              Text(
                arabic ? 'مصمم ليعمل دون اتصال بالإنترنت' : 'Designed to work offline',
                style: TextStyle(
                  color: AppTheme.warmIvory.withValues(alpha: .86),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
