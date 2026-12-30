import 'package:battery_plus/battery_plus.dart';

/// The immersive reader mode is active only while external power is connected.
bool shouldEnableChargingQuranMode(BatteryState state) =>
    state == BatteryState.charging || state == BatteryState.full;
