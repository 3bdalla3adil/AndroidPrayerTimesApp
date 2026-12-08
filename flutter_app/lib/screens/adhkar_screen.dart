import 'package:flutter/cupertino.dart';

import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import '../services/storage_service.dart';
import '../services/locale_controller.dart';
import '../theme/app_theme.dart';

class AdhkarScreen extends StatefulWidget {
  const AdhkarScreen({super.key, this.now});

  /// Injectable local clock for deterministic date-boundary tests.
  final DateTime Function()? now;

  @override
  State<AdhkarScreen> createState() => _AdhkarScreenState();
}

class _AdhkarScreenState extends State<AdhkarScreen> {
  static const _items = <(String, String, int)>[
    ('أستغفر الله', 'Astaghfirullah', 3),
    ('سبحان الله وبحمده', 'SubhanAllahi wa bihamdihi', 10),
    ('لا إله إلا الله وحده لا شريك له', 'La ilaha illallahu wahdahu la sharika lah', 10),
    ('اللهم صل وسلم على نبينا محمد', 'Allahumma salli wa sallim ala nabiyyina Muhammad', 10),
    ('حسبي الله لا إله إلا هو عليه توكلت', 'Hasbiyallahu la ilaha illa Huwa, alayhi tawakkaltu', 7),
    ('سبحان الله والحمد لله والله أكبر', 'SubhanAllah, Alhamdulillah, Allahu Akbar', 33),
  ];

  final _storage = StorageService();
  Map<String, int> _progress = {};
  bool _loading = true;
  bool _saving = false;
  DateTime? _progressDate;

  DateTime get _today {
    final now = widget.now?.call() ?? DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  bool _isSameDay(DateTime? first, DateTime second) =>
      first != null && first.year == second.year &&
      first.month == second.month && first.day == second.day;

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final date = _today;
    final progress = await _storage.loadAdhkarProgress(date: date);
    if (!mounted) return;
    setState(() {
      _progress = progress;
      _progressDate = date;
      _loading = false;
    });
  }

  Future<void> _changeCount(int index, int delta) async {
    if (_saving) return;
    final today = _today;
    if (!_isSameDay(_progressDate, today)) {
      final freshProgress = await _storage.loadAdhkarProgress(date: today);
      if (!mounted) return;
      setState(() {
        _progress = freshProgress;
        _progressDate = today;
      });
    }
    final id = index.toString();
    final current = _progress[id] ?? 0;
    final next = (current + delta).clamp(0, _items[index].$3).toInt();
    if (next == current) return;

    final updated = Map<String, int>.from(_progress);
    if (next == 0) {
      updated.remove(id);
    } else {
      updated[id] = next;
    }
    setState(() {
      _progress = updated;
      _saving = true;
    });
    try {
      await _storage.saveAdhkarProgress(updated, date: _progressDate ?? today);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _resetToday() async {
    if (_saving) return;
    final today = _today;
    if (!_isSameDay(_progressDate, today)) {
      final freshProgress = await _storage.loadAdhkarProgress(date: today);
      if (!mounted) return;
      setState(() {
        _progress = freshProgress;
        _progressDate = today;
      });
    }
    if (_progress.isEmpty) return;
    final confirmed = await showAdaptiveDialog<bool>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(LocaleController.isArabic ? 'إعادة ضبط تقدم اليوم؟' : 'Reset today’s progress?'),
        content: Text(LocaleController.isArabic
            ? 'سيتم مسح جميع التكرارات المكتملة لهذا اليوم.'
            : 'All completed repetitions for today will be cleared.'),
        actions: [
          AdaptiveDialogAction(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(LocaleController.isArabic ? 'إلغاء' : 'Cancel'),
          ),
          AdaptiveDialogAction(
            isDestructiveAction: true,
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(LocaleController.isArabic ? 'إعادة ضبط' : 'Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _progress = {};
      _saving = true;
    });
    try {
      await _storage.saveAdhkarProgress(const {}, date: today);
      if (mounted) setState(() => _progressDate = today);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final arabic = LocaleController.isArabic;
    final completed = _items.asMap().entries.fold<int>(
      0,
      (total, entry) => total +
          ((_progress[entry.key.toString()] ?? 0)
              .clamp(0, entry.value.$3)
              .toInt()),
    );
    final target = _items.fold<int>(0, (total, item) => total + item.$3);
    final finished = _items.where((item) {
      final index = _items.indexOf(item);
      return (_progress[index.toString()] ?? 0) >= item.$3;
    }).length;
    final fraction = target == 0 ? 0.0 : completed / target;

    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(arabic ? 'الأذكار اليومية' : 'Daily Adhkar'),
        trailing: AdaptiveButton(
          padding: EdgeInsets.zero,
          onPressed: _loading || _saving || _progress.isEmpty ? null : _resetToday,
          child: Text(arabic ? 'إعادة ضبط' : 'Reset'),
        ),
      ),
      child: SafeArea(
        child: _loading
            ? const Center(child: AdaptiveActivityIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                children: [
                  _AdhkarProgressCard(
                    completed: completed,
                    target: target,
                    finished: finished,
                    total: _items.length,
                    fraction: fraction,
                    arabic: arabic,
                  ),
                  const SizedBox(height: 22),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(4, 0, 4, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            arabic ? 'وردك اليومي' : 'YOUR DAILY REMEMBRANCE',
                            textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
                            style: TextStyle(
                              color: AppTheme.mutedText.resolveFrom(context),
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: arabic ? 0 : 1.15,
                            ),
                          ),
                        ),
                        Text(
                          arabic ? '${_items.length} أذكار' : '${_items.length} adhkar',
                          style: TextStyle(
                            color: AppTheme.mutedText.resolveFrom(context),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (var index = 0; index < _items.length; index++)
                    _AdhkarCard(
                      key: ValueKey('adhkar-card-$index'),
                      arabic: _items[index].$1,
                      transliteration: _items[index].$2,
                      target: _items[index].$3,
                      count: (_progress[index.toString()] ?? 0)
                          .clamp(0, _items[index].$3)
                          .toInt(),
                      isArabic: arabic,
                      onIncrement: () => _changeCount(index, 1),
                      onDecrement: () => _changeCount(index, -1),
                    ),
                ],
              ),
      ),
    );
  }
}

class _AdhkarProgressCard extends StatelessWidget {
  const _AdhkarProgressCard({
    required this.completed,
    required this.target,
    required this.finished,
    required this.total,
    required this.fraction,
    required this.arabic,
  });

  final int completed;
  final int target;
  final int finished;
  final int total;
  final double fraction;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final percent = (fraction * 100).round();
    return Container(
      key: const ValueKey('adhkar-progress-hero'),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.emerald, AppTheme.deepEmerald],
        ),
        borderRadius: BorderRadius.circular(AppTheme.radiusHero),
        border: Border.all(color: AppTheme.antiqueGold.withValues(alpha: .62)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.deepEmerald.withValues(alpha: .14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.sparkles,
                color: AppTheme.goldHighlight,
                size: 18,
              ),
              const SizedBox(width: 8),
              Text(
                arabic ? 'رحلتك اليوم' : 'TODAY’S JOURNEY',
                style: const TextStyle(
                  color: AppTheme.goldHighlight,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.15,
                ),
              ),
              const Spacer(),
              Text(
                '$percent%',
                style: const TextStyle(
                  color: AppTheme.goldHighlight,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            arabic ? 'أذكارك، لحظةً بلحظة' : 'A little remembrance, every day',
            textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
            style: const TextStyle(
              color: AppTheme.warmIvory,
              fontSize: 21,
              height: 1.35,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            arabic
                ? 'تقدمك محفوظ على هذا الجهاز ويبدأ من جديد كل يوم'
                : 'Your progress is saved on this device and starts fresh each day.',
            textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
            style: TextStyle(
              color: AppTheme.warmIvory.withValues(alpha: .84),
              fontSize: 12,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 18),
          _ProgressBar(
            value: fraction,
            color: AppTheme.goldHighlight,
            height: 8,
            backgroundColor: AppTheme.midnightGreen.withValues(alpha: .45),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ProgressMetric(
                  value: '$completed / $target',
                  label: arabic ? 'تكرارًا' : 'repetitions',
                ),
              ),
              Container(
                width: 1,
                height: 30,
                color: AppTheme.warmIvory.withValues(alpha: .25),
              ),
              Expanded(
                child: _ProgressMetric(
                  value: '$finished / $total',
                  label: arabic ? 'مكتمل' : 'completed',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressMetric extends StatelessWidget {
  const _ProgressMetric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 12, end: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              color: AppTheme.warmIvory,
              fontSize: 17,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: AppTheme.warmIvory.withValues(alpha: .76),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _AdhkarCard extends StatelessWidget {
  const _AdhkarCard({
    super.key,
    required this.arabic,
    required this.transliteration,
    required this.target,
    required this.count,
    required this.isArabic,
    required this.onIncrement,
    required this.onDecrement,
  });

  final String arabic;
  final String transliteration;
  final int target;
  final int count;
  final bool isArabic;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;

  @override
  Widget build(BuildContext context) {
    final complete = count >= target;
    final muted = AppTheme.mutedText.resolveFrom(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 17, 16, 15),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground.resolveFrom(context),
        borderRadius: BorderRadius.circular(AppTheme.radiusCard),
        border: Border.all(
          color: complete
              ? AppTheme.antiqueGold.withValues(alpha: .72)
              : AppTheme.emerald.withValues(alpha: .13),
        ),
        boxShadow: [
          BoxShadow(
            color: AppTheme.midnightGreen.withValues(alpha: .035),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isArabic ? 'ذكر' : 'REMEMBRANCE',
                  style: TextStyle(
                    color: muted,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: isArabic ? 0 : 1,
                  ),
                ),
              ),
              if (complete)
                const Icon(
                  CupertinoIcons.checkmark_seal_fill,
                  color: AppTheme.antiqueGold,
                  size: 19,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            arabic,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: CupertinoDynamicColor.resolve(
                CupertinoColors.label,
                context,
              ),
              fontSize: 23,
              height: 1.75,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            transliteration,
            textAlign: TextAlign.center,
            style: TextStyle(color: muted, fontSize: 12, height: 1.4),
          ),
          const SizedBox(height: 15),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$count / $target',
                  style: TextStyle(
                    color: complete ? AppTheme.iconTint.resolveFrom(context) : muted,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              AdaptiveButton(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                onPressed: count == 0 ? null : onDecrement,
                child: const Icon(CupertinoIcons.minus_circle),
              ),
              const SizedBox(width: 5),
              AdaptiveButton.filled(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                onPressed: complete ? null : onIncrement,
                child: Text(
                  complete
                      ? (isArabic ? 'مكتمل' : 'Done')
                      : (isArabic ? 'تسبيح' : 'Count'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _ProgressBar(
            value: count / target,
            color: complete ? AppTheme.antiqueGold : AppTheme.emerald,
            height: 5,
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({
    required this.value,
    required this.color,
    required this.height,
    this.backgroundColor,
  });

  final double value;
  final Color color;
  final double height;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        width: double.infinity,
        color: backgroundColor ?? CupertinoColors.systemGrey5.resolveFrom(context),
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: value.clamp(0.0, 1.0).toDouble(),
          child: ColoredBox(color: color),
        ),
      ),
    );
  }
}
