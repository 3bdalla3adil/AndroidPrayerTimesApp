import 'package:battery_plus/battery_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:salawat_quran/services/charging_quran_mode.dart';

void main() {
  group('shouldEnableChargingQuranMode', () {
    test('enables immersive mode while charging', () {
      expect(shouldEnableChargingQuranMode(BatteryState.charging), isTrue);
    });

    test('keeps immersive mode active when the battery is full on external power', () {
      expect(shouldEnableChargingQuranMode(BatteryState.full), isTrue);
    });

    test('disables immersive mode when unplugged', () {
      expect(shouldEnableChargingQuranMode(BatteryState.discharging), isFalse);
      expect(shouldEnableChargingQuranMode(BatteryState.connected), isFalse);
    });
  });
}
