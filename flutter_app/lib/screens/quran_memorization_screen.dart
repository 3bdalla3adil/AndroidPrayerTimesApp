import 'package:flutter/cupertino.dart';
import '../theme/app_theme.dart';
import 'package:quran/quran.dart' as quran;

import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import '../services/locale_controller.dart';
import '../services/storage_service.dart';

/// Offline, Arabic-only Hifz practice. Progress is saved locally on the device.
class QuranMemorizationScreen extends StatefulWidget {
  const QuranMemorizationScreen({super.key});

  @override
  State<QuranMemorizationScreen> createState() => _QuranMemorizationScreenState();
}

class _QuranMemorizationScreenState extends State<QuranMemorizationScreen> {
  final _storage = StorageService();
  int _surah = 1;
  int _startAyah = 1;
  int _endAyah = 7;
  int _currentAyah = 1;
  bool _showAyah = false;
  bool _loading = true;
  Set<String> _memorized = <String>{};
  Set<String> _review = <String>{};

  bool get _arabic => LocaleController.isArabic;
  int get _verseCount => quran.getVerseCount(_surah);
  String _key(int surah, int ayah) => '$surah:$ayah';
  bool get _isMemorized => _memorized.contains(_key(_surah, _currentAyah));
  bool get _needsReview => _review.contains(_key(_surah, _currentAyah));

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final memorized = await _storage.loadMemorizedAyahs();
    final review = await _storage.loadMemorizationReviewAyahs();
    final session = await _storage.loadMemorizationSession();
    final surah = (session['surah'] ?? 1).clamp(1, 114).toInt();
    final count = quran.getVerseCount(surah);
    final start = (session['start'] ?? 1).clamp(1, count).toInt();
    final end = (session['end'] ?? (start + 6).clamp(1, count)).clamp(start, count).toInt();
    final current = (session['current'] ?? start).clamp(start, end).toInt();
    if (!mounted) return;
    setState(() {
      _memorized = memorized;
      _review = review;
      _surah = surah;
      _startAyah = start;
      _endAyah = end;
      _currentAyah = current;
      _loading = false;
    });
  }

  Future<void> _saveSession() => _storage.saveMemorizationSession(
        surah: _surah,
        startAyah: _startAyah,
        endAyah: _endAyah,
        currentAyah: _currentAyah,
      );

  Future<void> _chooseSurah() async {
    var selected = _surah;
    final result = await showAdaptiveModalPopup<int>(
      context: context,
      builder: (context) => Container(
        height: 320,
        color: CupertinoColors.systemBackground.resolveFrom(context),
        child: SafeArea(
          top: false,
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AdaptiveButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(_arabic ? 'إلغاء' : 'Cancel'),
                  ),
                  AdaptiveButton(
                    onPressed: () => Navigator.pop(context, selected),
                    child: Text(_arabic ? 'اختيار' : 'Select'),
                  ),
                ],
              ),
              Expanded(
                child: AdaptivePicker(
                  scrollController: FixedExtentScrollController(initialItem: _surah - 1),
                  itemExtent: 42,
                  onSelectedItemChanged: (index) => selected = index + 1,
                  children: [
                    for (var number = 1; number <= 114; number++)
                      Center(
                        child: Text(
                          '${number.toString().padLeft(3, '0')}  ${quran.getSurahNameArabic(number)}  •  ${quran.getSurahName(number)}',
                          textDirection: _arabic ? TextDirection.rtl : TextDirection.ltr,
                          style: const TextStyle(fontSize: 16),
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
    if (result == null || !mounted) return;
    final count = quran.getVerseCount(result);
    setState(() {
      _surah = result;
      _startAyah = 1;
      _endAyah = count < 7 ? count : 7;
      _currentAyah = 1;
      _showAyah = false;
    });
    await _saveSession();
  }

  Future<int?> _askAyah(String title, int initial) async {
    final controller = TextEditingController(text: initial.toString());
    final value = await showAdaptiveDialog<int>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: AdaptiveTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            placeholder: '1 - $_verseCount',
          ),
        ),
        actions: [
          AdaptiveDialogAction(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_arabic ? 'إلغاء' : 'Cancel'),
          ),
          AdaptiveDialogAction(
            isDefaultAction: true,
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value >= 1 && value <= _verseCount) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: Text(_arabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    return value;
  }

  Future<void> _chooseRange() async {
    final start = await _askAyah(_arabic ? 'أول آية' : 'First ayah', _startAyah);
    if (start == null || !mounted) return;
    final end = await _askAyah(_arabic ? 'آخر آية' : 'Last ayah', _endAyah);
    if (end == null || !mounted || end < start) {
      if (mounted && end != null && end < start) {
        _message(_arabic ? 'آخر آية يجب أن تكون بعد أول آية' : 'Last ayah must not be before first ayah');
      }
      return;
    }
    setState(() {
      _startAyah = start;
      _endAyah = end;
      _currentAyah = start;
      _showAyah = false;
    });
    await _saveSession();
  }

  Future<void> _moveTo(int ayah) async {
    if (ayah < _startAyah || ayah > _endAyah) return;
    setState(() {
      _currentAyah = ayah;
      _showAyah = false;
    });
    await _saveSession();
  }

  Future<void> _markMemorized() async {
    final key = _key(_surah, _currentAyah);
    setState(() {
      _memorized.add(key);
      _review.remove(key);
      _showAyah = false;
    });
    await _storage.saveMemorizedAyahs(_memorized);
    await _storage.saveMemorizationReviewAyahs(_review);
    if (_currentAyah < _endAyah) {
      await _moveTo(_currentAyah + 1);
    } else {
      await _saveSession();
      if (mounted) _message(_arabic ? 'أحسنت! انتهيت من هذا المقطع.' : 'Well done! You finished this passage.');
    }
  }

  Future<void> _markForReview() async {
    final key = _key(_surah, _currentAyah);
    setState(() {
      _review.add(key);
      _memorized.remove(key);
      _showAyah = false;
    });
    await _storage.saveMemorizationReviewAyahs(_review);
    await _storage.saveMemorizedAyahs(_memorized);
    await _saveSession();
    if (_currentAyah < _endAyah) await _moveTo(_currentAyah + 1);
  }

  void _message(String message) {
    showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        content: Text(message),
        actions: [
          AdaptiveDialogAction(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(_arabic ? 'حسنًا' : 'OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final completedInRange = List<int>.generate(
      _endAyah - _startAyah + 1,
      (index) => _startAyah + index,
    ).where((ayah) => _memorized.contains(_key(_surah, ayah))).length;
    final rangeCount = _endAyah - _startAyah + 1;
    final verseText = quran.getVerse(_surah, _currentAyah);
    final statusColor = _isMemorized
        ? AppTheme.emerald
        : _needsReview
            ? AppTheme.antiqueGold
            : CupertinoColors.secondaryLabel.resolveFrom(context);

    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(_arabic ? 'حفظ القرآن' : 'Quran memorization'),
      ),
      child: SafeArea(
        child: _loading
            ? const Center(child: AdaptiveActivityIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppTheme.deepEmerald, AppTheme.midnightGreen],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _arabic ? 'رحلتك مع الحفظ' : 'Your memorization journey',
                                    style: const TextStyle(
                                      color: AppTheme.goldHighlight,
                                      fontSize: 21,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    _arabic
                                        ? 'آية بعد آية، بثبات وطمأنينة'
                                        : 'One ayah at a time, with consistency',
                                    style: const TextStyle(
                                      color: AppTheme.softMint,
                                      fontSize: 13,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: AppTheme.goldHighlight.withValues(alpha: .13),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: AppTheme.antiqueGold.withValues(alpha: .5)),
                              ),
                              child: const Icon(
                                CupertinoIcons.book,
                                color: AppTheme.goldHighlight,
                                size: 24,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: _MemorizationMetric(
                                value: _memorized.length.toString(),
                                label: _arabic ? 'آية محفوظة' : 'Memorized',
                                icon: CupertinoIcons.checkmark_seal_fill,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MemorizationMetric(
                                value: _review.length.toString(),
                                label: _arabic ? 'للمراجعة' : 'To review',
                                icon: CupertinoIcons.refresh_circled,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _arabic ? 'إجمالي الحفظ' : 'Overall progress',
                                style: const TextStyle(color: AppTheme.softMint, fontSize: 12),
                              ),
                            ),
                            Text(
                              '${((_memorized.length / 6236) * 100).toStringAsFixed(1)}%',
                              style: const TextStyle(
                                color: AppTheme.goldHighlight,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: AdaptiveLinearProgressIndicator(
                            value: (_memorized.length / 6236).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: AppTheme.mutedText.withValues(alpha: .35),
                            valueColor: AppTheme.goldHighlight,
                          ),
                        ),
                        const SizedBox(height: 7),
                        Text(
                          _arabic ? 'من مجموع ٦٢٣٦ آية' : 'Out of 6,236 Quran ayahs',
                          style: const TextStyle(color: AppTheme.softMint, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _arabic ? 'المقطع الحالي' : 'CURRENT PASSAGE',
                          style: const TextStyle(
                            fontSize: 12,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ),
                      Text(
                        _arabic ? 'قابل للتعديل' : 'CUSTOMIZABLE',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.emerald,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  AdaptiveListSection.insetGrouped(
                    header: Text(_arabic ? 'خطة الحفظ' : 'MEMORIZATION PLAN'),
                    children: [
                      AdaptiveListTile(
                        leading: const Icon(CupertinoIcons.book_fill),
                        title: Text(_arabic ? quran.getSurahNameArabic(_surah) : quran.getSurahName(_surah)),
                        subtitle: Text('${quran.getSurahName(_surah)} • ${_arabic ? 'السورة' : 'Surah'} $_surah'),
                        trailing: const AdaptiveListTileChevron(),
                        onTap: _chooseSurah,
                      ),
                      AdaptiveListTile(
                        leading: const Icon(CupertinoIcons.list_number),
                        title: Text(_arabic ? 'نطاق الآيات' : 'Ayah range'),
                        subtitle: Text('$_startAyah – $_endAyah  •  $rangeCount ${_arabic ? 'آيات' : 'ayahs'}'),
                        trailing: const AdaptiveListTileChevron(),
                        onTap: _chooseRange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: Text(_arabic ? 'تقدّم المقطع' : 'Passage progress', style: const TextStyle(fontWeight: FontWeight.w600))),
                      Text('$completedInRange / $rangeCount'),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: AdaptiveLinearProgressIndicator(value: completedInRange / rangeCount, minHeight: 6),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    key: const ValueKey('memorization-current-passage-card'),
                    padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
                    decoration: BoxDecoration(
                      color: CupertinoColors.secondarySystemGroupedBackground.resolveFrom(context),
                      borderRadius: BorderRadius.circular(26),
                      border: Border.all(
                        color: AppTheme.antiqueGold.withValues(alpha: .55),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.midnightGreen.withValues(alpha: .045),
                          blurRadius: 18,
                          offset: const Offset(0, 7),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                          decoration: BoxDecoration(
                            color: AppTheme.subtleAccent.resolveFrom(context),
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: Text(
                            '${_arabic ? 'الآية' : 'AYAH'} $_currentAyah / $_endAyah',
                            style: TextStyle(
                              color: AppTheme.iconTint.resolveFrom(context),
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              letterSpacing: .5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (_showAyah)
                          Text(
                            verseText,
                            textDirection: TextDirection.rtl,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontFamily: 'KFGQPC HAFS Uthmanic Script', fontSize: 28, height: 2, color: AppTheme.emerald),
                          )
                        else
                          Column(
                            children: [
                              Container(
                                width: 58,
                                height: 58,
                                decoration: BoxDecoration(
                                  color: AppTheme.subtleAccent.resolveFrom(context),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  CupertinoIcons.eye_slash,
                                  size: 25,
                                  color: AppTheme.iconTint.resolveFrom(context),
                                ),
                              ),
                              const SizedBox(height: 13),
                              Text(
                                _arabic ? 'حاول تذكّر الآية قبل إظهارها' : 'Recall the ayah before revealing it',
                                textAlign: TextAlign.center,
                                style: const TextStyle(height: 1.5),
                              ),
                            ],
                          ),
                        const SizedBox(height: 16),
                        Text(
                          _isMemorized
                              ? (_arabic ? 'محفوظة بإتقان' : 'Marked memorized')
                              : _needsReview
                                  ? (_arabic ? 'تحتاج إلى مراجعة' : 'Needs review')
                                  : (_arabic ? 'لم تُقيّم بعد' : 'Not reviewed yet'),
                          style: TextStyle(color: statusColor, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: AdaptiveButton.filled(
                            key: const ValueKey('memorization-ayah-toggle'),
                            onPressed: () => setState(() => _showAyah = !_showAyah),
                            child: Text(
                              _showAyah ? (_arabic ? 'إخفاء الآية' : 'Hide ayah') : (_arabic ? 'إظهار الآية' : 'Reveal ayah'),
                              key: ValueKey(_showAyah ? 'memorization-hide-ayah-label' : 'memorization-reveal-ayah-label'),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: AdaptiveButton(
                          onPressed: _currentAyah > _startAyah ? () => _moveTo(_currentAyah - 1) : null,
                          child: Text(_arabic ? 'السابقة' : 'Previous'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AdaptiveButton(
                          onPressed: _currentAyah < _endAyah ? () => _moveTo(_currentAyah + 1) : null,
                          child: Text(_arabic ? 'التالية' : 'Next'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 9),
                  Row(
                    children: [
                      Expanded(
                        child: AdaptiveButton(
                          onPressed: _markForReview,
                          child: Text(_arabic ? 'تحتاج مراجعة' : 'Needs review'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: AdaptiveButton.filled(
                          onPressed: _markMemorized,
                          child: Text(_arabic ? 'حفظت الآية' : 'Memorized'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AdaptiveButton(
                    onPressed: () => _moveTo(_startAyah),
                    child: Text(_arabic ? 'البدء من أول المقطع' : 'Restart passage'),
                  ),
                ],
              ),
      ),
    );
  }
}


class _MemorizationMetric extends StatelessWidget {
  const _MemorizationMetric({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: AppTheme.warmIvory.withValues(alpha: .09),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppTheme.warmIvory.withValues(alpha: .12)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppTheme.goldHighlight, size: 19),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: CupertinoColors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppTheme.softMint, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
