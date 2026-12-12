import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:salawat_quran/services/daily_wird_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('one juz starts at Al-Fatiha and ends at the canonical juz boundary', () async {
    final service = DailyWirdService();
    final plan = await service.loadToday();

    expect(plan.start.surah, 1);
    expect(plan.start.ayah, 1);
    expect(plan.end.surah, 2);
    expect(plan.end.ayah, 141);
    expect(plan.totalAyahs, greaterThan(140));
    expect(plan.completedAyahs, 0);
    expect(plan.fraction, 0);
  });

  test('the first ayah read is counted as progress', () async {
    final service = DailyWirdService();
    final before = await service.loadToday();
    expect(before.completedAyahs, 0);

    await service.recordReadThrough(1, 1);
    final after = await service.loadToday();
    expect(after.completedAyahs, 1);
    expect(after.fraction, greaterThan(0));
  });

  test('one hizb uses the canonical boundary and continues at the next hizb', () async {
    final service = DailyWirdService();
    await service.saveSettings(WirdUnit.hizb, 1);

    final plan = await service.loadToday();

    expect(plan.start.surah, 1);
    expect(plan.start.ayah, 1);
    expect(plan.end.surah, 2);
    expect(plan.end.ayah, 74);
  });

  test('ayah target spans surah boundaries without skipping verses', () async {
    final service = DailyWirdService();
    await service.saveSettings(WirdUnit.ayah, 10);

    final plan = await service.loadToday();

    expect(plan.start.surah, 1);
    expect(plan.start.ayah, 1);
    expect(plan.end.surah, 2);
    expect(plan.end.ayah, 3);
  });

  test('reading progress is recorded and completion requires confirmation', () async {
    final service = DailyWirdService();
    await service.saveSettings(WirdUnit.ayah, 10);
    var plan = await service.loadToday();

    expect(plan.completed, isFalse);
    await service.recordReadThrough(2, 2);
    plan = await service.loadToday();
    // Marking one verse counts one verse, not every verse before it.
    expect(plan.completedAyahs, 1);
    expect(plan.fraction, closeTo(0.1, 0.0001));
    expect(plan.completed, isFalse);

    await service.confirmCompletion();
    plan = await service.loadToday();
    expect(plan.completed, isTrue);
  });


  test('each distinct ayah counts once and skipped ayahs are not inferred', () async {
    final service = DailyWirdService();
    await service.saveSettings(WirdUnit.ayah, 10);

    await service.recordReadThrough(1, 1);
    await service.recordReadThrough(1, 1); // duplicate tap
    await service.recordReadThrough(1, 3); // skipped ayah 2 is not counted

    final plan = await service.loadToday();
    expect(plan.totalAyahs, 10);
    expect(plan.completedAyahs, 2);
    expect(plan.fraction, closeTo(0.2, 0.0001));
  });

  test('individual ayah progress works across surah boundaries', () async {
    final service = DailyWirdService();
    await service.saveSettings(WirdUnit.ayah, 10);

    await service.recordReadThrough(1, 7);
    await service.recordReadThrough(2, 1);
    final plan = await service.loadToday();

    expect(plan.completedAyahs, 2);
    expect(plan.fraction, closeTo(0.2, 0.0001));
  });

  test('an older saved position beyond the one-juz target is not 100%', () async {
    final service = DailyWirdService();
    final initialPlan = await service.loadToday();
    final preferences = SharedPreferencesAsync();

    await preferences.setInt('daily_wird_progress_surah', 2);
    await preferences.setInt('daily_wird_progress_ayah', 286);
    await preferences.setBool('daily_wird_has_progress', true);

    final plan = await service.loadToday();

    expect(plan.amount, 1);
    expect(plan.unit, WirdUnit.juz);
    expect(plan.start.surah, initialPlan.start.surah);
    expect(plan.start.ayah, initialPlan.start.ayah);
    expect(plan.hasProgress, isFalse);
    expect(plan.completedAyahs, 0);
    expect(plan.fraction, 0);
    expect(plan.completed, isFalse);
  });

  test('reading beyond the configured target does not clamp to 100%', () async {
    final service = DailyWirdService();
    final plan = await service.loadToday();
    expect(plan.end.surah, 2);
    expect(plan.end.ayah, 141);

    await service.recordReadThrough(2, 286);
    final updated = await service.loadToday();

    expect(updated.hasProgress, isFalse);
    expect(updated.fraction, 0);
    expect(updated.completed, isFalse);
  });

  test('reading within the configured target still advances progress', () async {
    final service = DailyWirdService();
    final plan = await service.loadToday();

    await service.recordReadThrough(plan.end.surah, 1);
    final updated = await service.loadToday();

    expect(updated.hasProgress, isTrue);
    expect(updated.fraction, greaterThan(0));
    expect(updated.fraction, lessThan(1));
  });
}
