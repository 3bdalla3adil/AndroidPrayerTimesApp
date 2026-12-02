import 'package:flutter_test/flutter_test.dart';
import 'package:quranmajeedflutter/data/quran_catalog.dart';
import 'package:quranmajeedflutter/models/app_preferences.dart';
import 'package:quranmajeedflutter/services/prayer_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late QuranCatalog catalog;

  setUpAll(() async {
    catalog = await QuranCatalog.load();
  });

  test('bundled Quran data has all surahs and verses', () {
    expect(catalog.surahs, hasLength(114));
    expect(catalog.totalAyahs, 6236);
    expect(catalog.globalAyah(1)?.surah.number, 1);
    expect(catalog.globalAyah(6236)?.surah.number, 114);
  });

  test('Madani Mushaf pages cover every verse in order', () {
    expect(catalog.mushafPages, hasLength(604));
    expect(catalog.mushafPages.first.startGlobalNumber, 1);
    expect(catalog.mushafPages.last.endGlobalNumber, 6236);

    for (var index = 0; index < catalog.mushafPages.length - 1; index += 1) {
      final current = catalog.mushafPages[index];
      final next = catalog.mushafPages[index + 1];
      expect(next.number, current.number + 1);
      expect(next.startGlobalNumber, current.endGlobalNumber + 1);
    }
  });

  test('reading position resolves to the matching Mushaf page', () {
    final firstPage = catalog.pageForPosition(
      const ReadingPosition(surah: 1, ayah: 1),
    );
    final lastPage = catalog.pageForPosition(
      const ReadingPosition(surah: 114, ayah: 6),
    );
    expect(firstPage?.number, 1);
    expect(lastPage?.number, 604);
  });

  test('prayer calculation returns five ordered local prayer times', () {
    final times = calculatePrayerTimes(
      const SavedLocation(
        latitude: 15.5007,
        longitude: 32.5599,
        label: 'Test coordinates',
      ),
      DateTime(2026, 1, 1),
      CalculationMethodId.qatar,
    );
    expect(times.map((time) => time.name), [
      'Fajr',
      'Dhuhr',
      'Asr',
      'Maghrib',
      'Isha',
    ]);
    for (var index = 1; index < times.length; index += 1) {
      expect(times[index].time.isAfter(times[index - 1].time), isTrue);
    }
  });
}
