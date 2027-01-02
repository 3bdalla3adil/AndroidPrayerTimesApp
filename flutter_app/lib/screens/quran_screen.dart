import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' as material;
import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import '../core/widgets/app_card.dart';
import '../core/widgets/islamic_app_bar.dart';
import '../core/widgets/section_header.dart';
import 'package:quran/quran.dart' as quran;

import '../services/app_routes.dart';
import '../services/locale_controller.dart';
import '../theme/app_theme.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({super.key});

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

String _revelationLabel(int surah, bool arabic) {
  final place = quran.getPlaceOfRevelation(surah).toLowerCase();
  final isMakkah = place.startsWith('makkah') || place.startsWith('mecca');
  if (arabic) return isMakkah ? 'مكيّة' : 'مدنيّة';
  return isMakkah ? 'Meccan' : 'Medinan';
}

class _QuranScreenState extends State<QuranScreen> {
  String _query = '';

  List<int> get _items {
    final query = _query.trim().toLowerCase();
    final all = List.generate(quran.totalSurahCount, (i) => i + 1);
    if (query.isEmpty) return all;
    return all.where((number) {
      final text = '${quran.getSurahName(number)} ${quran.getSurahNameArabic(number)}';
      return text.toLowerCase().contains(query) || number.toString() == query;
    }).toList();
  }

  void _openReader(int surah, {int ayah = 1, int? page}) {
    Navigator.of(context).pushNamed(
      AppRoutes.quranReader,
      arguments: QuranReaderRouteArgs(
        surahNumber: surah,
        startingAyah: ayah,
        startingPage: page,
      ),
    );
  }

  Future<int?> _numberDialog({
    required String title,
    required String placeholder,
    required int min,
    required int max,
  }) async {
    final controller = TextEditingController();
    final value = await showAdaptiveDialog<int>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: AdaptiveTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            placeholder: placeholder,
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
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed >= min && parsed <= max) {
                Navigator.pop(dialogContext, parsed);
              }
            },
            child: Text(LocaleController.isArabic ? 'انتقال' : 'Go'),
          ),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _navigateByPage() async {
    final page = await _numberDialog(
      title: 'الانتقال حسب الصفحة',
      placeholder: '1 - 604',
      min: 1,
      max: 604,
    );
    if (page == null) return;
    final data = quran.getPageData(page);
    if (data.isEmpty) return;
    final first = data.first;
    final surah = (first['surah'] as num?)?.toInt() ?? 1;
    final ayah = (first['start'] as num?)?.toInt() ?? 1;
    _openReader(surah, ayah: ayah, page: page);
  }

  Future<void> _navigateByJuz() async {
    final juz = await _numberDialog(
      title: 'الانتقال حسب الجزء',
      placeholder: '1 - 30',
      min: 1,
      max: 30,
    );
    if (juz == null) return;
    final verses = quran.getSurahAndVersesFromJuz(juz);
    if (verses.isEmpty) return;
    final surahs = verses.keys.toList()..sort();
    final firstSurah = surahs.first;
    final firstAyah = verses[firstSurah]?.first ?? 1;
    _openReader(
      firstSurah,
      ayah: firstAyah,
      page: quran.getPageNumber(firstSurah, firstAyah),
    );
  }

  Future<void> _navigateByAyah() async {
    final surah = await _numberDialog(
      title: 'رقم السورة',
      placeholder: '1 - 114',
      min: 1,
      max: 114,
    );
    if (surah == null) return;
    final ayah = await _numberDialog(
      title: 'رقم الآية — ${quran.getSurahNameArabic(surah)}',
      placeholder: '1 - ${quran.getVerseCount(surah)}',
      min: 1,
      max: quran.getVerseCount(surah),
    );
    if (ayah == null) return;
    _openReader(
      surah,
      ayah: ayah,
      page: quran.getPageNumber(surah, ayah),
    );
  }

  Future<void> _openNavigator() async {
    await showAdaptiveModalPopup<void>(
      context: context,
      builder: (popupContext) => AdaptiveActionSheet(
        title: const Text('تنقّل في القرآن'),
        message: const Text('السورة والآية والصفحة والجزء'),
        actions: [
          AdaptiveActionSheetAction(
            onPressed: () {
              Navigator.pop(popupContext);
              _navigateByJuz();
            },
            child: const Text('حسب الجزء (30 جزءًا)'),
          ),
          AdaptiveActionSheetAction(
            onPressed: () {
              Navigator.pop(popupContext);
              _navigateByPage();
            },
            child: const Text('حسب الصفحة (604 صفحات)'),
          ),
          AdaptiveActionSheetAction(
            onPressed: () {
              Navigator.pop(popupContext);
              _navigateByAyah();
            },
            child: const Text('حسب السورة والآية'),
          ),
        ],
        cancelButton: AdaptiveActionSheetAction(
          onPressed: () => Navigator.pop(popupContext),
          child: const Text('إلغاء'),
        ),
      ),
    );
  }

  Widget _buildMaterialQuran(BuildContext context) {
    final items = _items;
    final arabic = LocaleController.isArabic;
    return AdaptivePageScaffold(
      navigationBar: IslamicAppBar(
        title: Text(arabic ? 'القرآن الكريم' : 'The Holy Quran'),
        actions: [
          material.IconButton(
            tooltip: arabic ? 'تنقّل' : 'Navigate',
            onPressed: _openNavigator,
            icon: const Icon(material.Icons.tune_rounded),
          ),
        ],
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            material.FilledButton.icon(
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.quranMemorization),
              icon: const Icon(material.Icons.school_outlined),
              label: Text(arabic ? 'حفظ القرآن ومراجعة الآيات' : 'Memorize and review Quran'),
            ),
            const SizedBox(height: 12),
            material.TextField(
              decoration: material.InputDecoration(
                hintText: arabic ? 'ابحث عن سورة' : 'Search surah',
                prefixIcon: const Icon(material.Icons.search_rounded),
                suffixIcon: _query.isEmpty
                    ? null
                    : material.IconButton(
                        tooltip: arabic ? 'مسح' : 'Clear',
                        onPressed: () => setState(() => _query = ''),
                        icon: const Icon(material.Icons.close_rounded),
                      ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 10),
            material.OutlinedButton.icon(
              onPressed: _openNavigator,
              icon: const Icon(material.Icons.swap_horiz_rounded),
              label: Text(arabic ? 'تنقّل: سورة • آية • صفحة • جزء' : 'Navigate by surah, ayah, page or juz'),
            ),
            const SizedBox(height: 16),
            SectionHeader(title: arabic ? 'السور' : 'Surahs'),
            if (items.isEmpty)
              AppCard(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Text(arabic ? 'لا توجد سورة مطابقة للبحث' : 'No matching surahs found'),
                  ),
                ),
              )
            else
              AppCard(
              child: Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const material.Divider(height: 1),
                    material.ListTile(
                      leading: _NumberBadge(number: items[i]),
                      title: Text(quran.getSurahName(items[i])),
                      subtitle: Text(
                        '${quran.getVerseCount(items[i])} ${arabic ? 'آية' : 'verses'}',
                      ),
                      trailing: Directionality(
                        textDirection: TextDirection.rtl,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              quran.getSurahNameArabic(items[i]),
                              style: const TextStyle(fontFamily: 'serif', fontSize: 17),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                              decoration: BoxDecoration(
                                color: material.Theme.of(context).colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Text(
                                _revelationLabel(items[i], arabic),
                                style: material.Theme.of(context).textTheme.labelSmall,
                              ),
                            ),
                          ],
                        ),
                      ),
                      onTap: () => _openReader(items[i]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (defaultTargetPlatform != TargetPlatform.iOS) {
      return _buildMaterialQuran(context);
    }
    final items = _items;
    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(LocaleController.isArabic ? 'القرآن الكريم' : 'The Holy Quran'),
        trailing: AdaptiveButton(
          padding: EdgeInsets.zero,
          onPressed: _openNavigator,
          child: const Icon(CupertinoIcons.arrow_right_arrow_left),
        ),
      ),
      child: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 110),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  AdaptiveButton.filled(
                    onPressed: () => Navigator.of(context).pushNamed(AppRoutes.quranMemorization),
                    child: Text(LocaleController.isArabic ? 'حفظ القرآن ومراجعة الآيات' : 'Memorize and review Quran'),
                  ),
                  const SizedBox(height: 8),
                  AdaptiveSearchField(
                    placeholder: LocaleController.isArabic ? 'ابحث عن سورة' : 'Search surah',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                  const SizedBox(height: 8),
                  AdaptiveButton.filled(
                    onPressed: _openNavigator,
                    child: const Text('تنقّل: سورة • آية • صفحة • جزء'),
                  ),
                  const SizedBox(height: 12),
                  AdaptiveListSection.insetGrouped(
                    children: [
                      for (final number in items)
                        AdaptiveListTile(
                          leading: _NumberBadge(number: number),
                          title: Text(quran.getSurahName(number)),
                          subtitle: Text(
                            '${_revelationLabel(number, LocaleController.isArabic)} • ${quran.getVerseCount(number)} ${LocaleController.isArabic ? 'آية' : 'verses'}',
                          ),
                          trailing: Text(
                            quran.getSurahNameArabic(number),
                            textDirection: TextDirection.rtl,
                            style: const TextStyle(fontFamily: 'serif', fontSize: 17),
                          ),
                          onTap: () => _openReader(number),
                        ),
                    ],
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NumberBadge extends StatelessWidget {
  const _NumberBadge({required this.number});
  final int number;

  @override
  Widget build(BuildContext context) => Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTheme.emerald,
        ),
        alignment: Alignment.center,
        child: Text(
          number.toString(),
          style: const TextStyle(color: CupertinoColors.white, fontWeight: FontWeight.w700),
        ),
      );
}
