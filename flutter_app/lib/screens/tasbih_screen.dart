import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';

import '../services/storage_service.dart';
import '../services/locale_controller.dart';
import '../theme/app_theme.dart';

class TasbihScreen extends StatefulWidget {
  const TasbihScreen({super.key});

  @override
  State<TasbihScreen> createState() => _TasbihScreenState();
}

class _TasbihScreenState extends State<TasbihScreen> {
  final _storage = StorageService();
  int _count = 0;
  int _target = 33;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final saved = await _storage.loadTasbih();
    if (!mounted) return;
    setState(() {
      _count = saved.$1;
      _target = saved.$2;
      _loading = false;
    });
  }

  Future<void> _increment() async {
    if (_count >= _target) return;
    final next = _count + 1;
    // Update immediately; haptic feedback must not delay the visible counter.
    setState(() => _count = next);
    await HapticFeedback.selectionClick();
    await _storage.saveTasbih(next, _target);
    if (next == _target && mounted) {
      await showAdaptiveDialog<void>(
        context: context,
        builder: (dialogContext) => AdaptiveAlertDialog(
          title: Text(LocaleController.isArabic ? 'تم الوصول إلى الهدف' : 'Goal completed'),
          content: Text(LocaleController.isArabic
              ? 'ما شاء الله، أكملت $_target تسبيحة.\n\nلقد وصلت إلى الهدف المحدد.'
              : 'MashaAllah, you completed $_target repetitions.'),
          actions: [
            AdaptiveDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(LocaleController.isArabic ? 'تم' : 'Done'),
            ),
          ],
        ),
      );
    }
  }

  Future<void> _chooseCustomTarget() async {
    final controller = TextEditingController(text: '33');
    final selected = await showAdaptiveDialog<int>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(LocaleController.isArabic ? 'هدف مخصص' : 'Custom target'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: AdaptiveTextField(
            controller: controller,
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
            placeholder: '1 - 10000',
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
              if (value != null && value >= 1 && value <= 10000) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: Text(LocaleController.isArabic ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (selected != null) await _setTarget(selected);
  }

  Future<void> _reset() async {
    setState(() => _count = 0);
    await _storage.saveTasbih(0, _target);
  }

  Future<void> _setTarget(int target) async {
    setState(() {
      _target = target;
      _count = 0;
    });
    await _storage.saveTasbih(0, target);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const AdaptivePageScaffold(
        navigationBar: CupertinoNavigationBar(middle: Text('Tasbih')),
        child: Center(child: AdaptiveActivityIndicator()),
      );
    }

    final progress = _target == 0 ? 0.0 : (_count / _target).clamp(0.0, 1.0);
    final arabic = LocaleController.isArabic;

    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(arabic ? 'التسبيح' : 'Tasbih'),
        trailing: AdaptiveButton(
          padding: EdgeInsets.zero,
          onPressed: _reset,
          child: Text(arabic ? 'إعادة' : 'Reset'),
        ),
      ),
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 100),
          children: [
            const Text(
              'سبحان الله',
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 34, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              arabic
                  ? 'عداد يعمل دون اتصال • يُحفظ تقدمك على هذا الجهاز'
                  : 'Offline counter • progress is saved on this device',
              textAlign: TextAlign.center,
              style: TextStyle(color: CupertinoColors.secondaryLabel.resolveFrom(context)),
            ),
            const SizedBox(height: 28),
            Semantics(
              key: const ValueKey('tasbih-counter'),
              button: true,
              label: arabic
                  ? 'اضغط لزيادة التسبيح. $_count من $_target'
                  : 'Tap to count. $_count of $_target',
              child: GestureDetector(
                onTap: _increment,
                child: Container(
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [AppTheme.emerald, AppTheme.deepEmerald],
                    ),
                    border: Border.all(color: AppTheme.antiqueGold, width: 2),
                    boxShadow: [
                      BoxShadow(
                        color: AppTheme.deepEmerald.withValues(alpha: .20),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$_count',
                        style: const TextStyle(
                          color: AppTheme.goldHighlight,
                          fontSize: 64,
                          fontWeight: FontWeight.w800,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        arabic ? 'من $_target' : 'of $_target',
                        style: const TextStyle(
                          color: AppTheme.warmIvory,
                          fontSize: 17,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        arabic ? 'اضغط للتسبيح' : 'Tap to count',
                        style: TextStyle(
                          color: AppTheme.warmIvory.withValues(alpha: .9),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Container(
                height: 8,
                alignment: Alignment.centerLeft,
                decoration: BoxDecoration(
                  color: CupertinoColors.systemGrey5.resolveFrom(context),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: FractionallySizedBox(
                  widthFactor: progress,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.antiqueGold,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ),
            AdaptiveListSection.insetGrouped(
              header: Text(arabic ? 'الهدف' : 'TARGET'),
              children: [
                for (final target in const [33, 99, 100])
                  AdaptiveListTile(
                    title: Text(arabic ? '$target تكرارًا' : '$target repetitions'),
                    trailing: _target == target
                        ? const Icon(CupertinoIcons.check_mark)
                        : null,
                    onTap: () => _setTarget(target),
                  ),
                AdaptiveListTile(
                  title: Text(arabic ? 'هدف مخصص' : 'Custom target'),
                  subtitle: Text(arabic ? '$_target تكرارًا محددًا' : '$_target repetitions selected'),
                  trailing: const AdaptiveListTileChevron(),
                  onTap: _chooseCustomTarget,
                ),
              ],
            ),
            AdaptiveListSection.insetGrouped(
              children: [
                AdaptiveListTile(
                  key: const ValueKey('tasbih-reset-action'),
                  leading: const Icon(CupertinoIcons.arrow_counterclockwise),
                  title: Text(arabic ? 'إعادة ضبط العداد' : 'Reset counter'),
                  onTap: _reset,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
