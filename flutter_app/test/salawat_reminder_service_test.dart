import 'package:flutter_test/flutter_test.dart';
import 'package:salawat_quran/services/salawat_reminder_service.dart';

void main() {
  test('Salawat intervals are supported and platform-safe', () {
    expect(SalawatReminderService.intervalOptions, [60, 120, 180, 240, 360, 480, 720, 1440]);
  });
}
