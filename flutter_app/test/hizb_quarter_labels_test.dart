import 'package:flutter_test/flutter_test.dart';
import 'package:salawat_quran/services/hizb_quarter_labels.dart';

void main() {
  group('HizbQuarterLabels', () {
    test('labels the first, second and third quarters of a hizb', () {
      expect(HizbQuarterLabels.forAyah(1, 1, arabic: true), '۞ ربع الحزب');
      expect(HizbQuarterLabels.forAyah(2, 26, arabic: true), '۞ نصف الحزب');
      expect(HizbQuarterLabels.forAyah(2, 44, arabic: true), '۞ ثلاثة أرباع الحزب');
    });

    test('does not label the fourth quarter boundary as a quarter marker', () {
      expect(HizbQuarterLabels.forAyah(2, 60, arabic: true), isNull);
    });

    test('keeps the final hizb-quarter boundaries in the dataset', () {
      expect(HizbQuarterLabels.forAyah(87, 1, arabic: false), '۞ 1/4 Hizb');
      expect(HizbQuarterLabels.forAyah(90, 1, arabic: false), '۞ 1/2 Hizb');
      expect(HizbQuarterLabels.forAyah(94, 1, arabic: false), '۞ 3/4 Hizb');
    });

    test('returns no marker for invalid or ordinary ayah positions', () {
      expect(HizbQuarterLabels.forAyah(0, 0, arabic: false), isNull);
      expect(HizbQuarterLabels.forAyah(2, 27, arabic: false), isNull);
    });

    test('provides English labels when the app language is English', () {
      expect(HizbQuarterLabels.forAyah(2, 26, arabic: false), '۞ 1/2 Hizb');
    });
  });
}
