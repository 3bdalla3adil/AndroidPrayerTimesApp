import 'package:adhan_dart/adhan_dart.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:geolocator/geolocator.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/prayer_entry.dart';
import 'storage_service.dart';
import 'location_service.dart';

class PrayerService {
  PrayerService(this.storage);

  final StorageService storage;

  static Future<void>? _timezoneInitialization;

  /// Initializes the timezone before any code reads [tz.local].
  ///
  /// The cached future also prevents concurrent cold-start requests from
  /// racing each other while the platform timezone plugin is responding.
  static Future<void> initialize() {
    return _timezoneInitialization ??= _initializeTimezone();
  }

  static Future<void> _initializeTimezone() async {
    tz_data.initializeTimeZones();
    final info = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(info.identifier));
  }

  Future<Position> determinePosition() =>
      const LocationService().currentPosition();

  Future<ResolvedLocation> determineDeviceLocation() async {
    final position = await determinePosition();
    return const LocationService().resolve(position);
  }

  CalculationParameters _parameters(int method, Coordinates coordinates) {
    final params = switch (method) {
      1 => CalculationMethodParameters.karachi(),
      2 => CalculationMethodParameters.northAmerica(),
      3 => CalculationMethodParameters.muslimWorldLeague(),
      4 => CalculationMethodParameters.ummAlQura(),
      5 => CalculationMethodParameters.egyptian(),
      7 => CalculationMethodParameters.tehran(),
      8 => CalculationMethodParameters.gulfRegion(),
      9 => CalculationMethodParameters.kuwait(),
      10 => CalculationMethodParameters.qatar(),
      11 => CalculationMethodParameters.singapore(),
      12 => CalculationMethodParameters.france(),
      13 => CalculationMethodParameters.turkiye(),
      16 => CalculationMethodParameters.dubai(),
      17 => CalculationMethodParameters.singapore(),
      18 => CalculationMethodParameters.tunisia(),
      20 => CalculationMethodParameters.indonesian(),
      21 => CalculationMethodParameters.morocco(),
      23 => CalculationMethodParameters.muslimWorldLeague(),
      _ => CalculationMethodParameters.muslimWorldLeague(),
    };
    return params
      ..madhab = Madhab.shafi
      ..highLatitudeRule = HighLatitudeRule.recommended(coordinates);
  }

  Future<(double, double, int)> _locationAndMethod({
    bool refreshLocation = false,
  }) async {
    var (lat, lon, _) = await storage.loadLocation();
    final selected = await storage.loadPrayerCity();
    final isDeviceLocation = await storage.loadLocationIsDevice();
    final method = await storage.loadPrayerCalculationMethod() ?? selected.$3 ?? 3;

    if (lat == null ||
        lon == null ||
        (refreshLocation && (isDeviceLocation || selected.$1 == null))) {
      final resolved = await determineDeviceLocation();
      lat = resolved.latitude;
      lon = resolved.longitude;
      final effectiveMethod =
          await storage.loadPrayerCalculationMethod() ??
          selected.$3 ??
          resolved.calculationMethod;
      await storage.savePrayerCity(
        country: resolved.country,
        city: resolved.city,
        lat: lat,
        lon: lon,
        method: effectiveMethod,
        isDeviceLocation: true,
      );
      return (lat, lon, effectiveMethod);
    }

    return (lat, lon, method);
  }

  Future<List<PrayerEntry>> forDate(
    DateTime date, {
    bool refreshLocation = false,
  }) async {
    await initialize();
    final (lat, lon, method) =
        await _locationAndMethod(refreshLocation: refreshLocation);

    final coordinates = Coordinates(lat, lon);
    final params = _parameters(method, coordinates);
    params.madhab = (await storage.loadPrayerMadhab()) == 1 ? Madhab.hanafi : Madhab.shafi;
    final localDate = tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
    );

    final calculated = PrayerTimes(
      coordinates: coordinates,
      date: localDate,
      calculationParameters: params,
      precision: false,
    );

    DateTime local(DateTime value) => tz.TZDateTime.from(value, tz.local);

    final raw = <PrayerEntry>[
      PrayerEntry(name: 'Fajr', arabicName: 'الفجر', time: local(calculated.fajr)),
      PrayerEntry(name: 'Dhuhr', arabicName: 'الظهر', time: local(calculated.dhuhr)),
      PrayerEntry(name: 'Asr', arabicName: 'العصر', time: local(calculated.asr)),
      PrayerEntry(name: 'Maghrib', arabicName: 'المغرب', time: local(calculated.maghrib)),
      PrayerEntry(name: 'Isha', arabicName: 'العشاء', time: local(calculated.isha)),
    ];
    final adjustments = await storage.loadPrayerTimeAdjustments();
    return [
      for (final prayer in raw)
        PrayerEntry(
          name: prayer.name,
          arabicName: prayer.arabicName,
          time: prayer.time.add(Duration(minutes: adjustments[prayer.name] ?? 0)),
        ),
    ];
  }

  Future<List<PrayerEntry>> today({bool refreshLocation = false}) async {
    // Await timezone setup before touching tz.local. Startup initialization
    // runs in the background, so the first screen can otherwise win this race.
    await initialize();
    return forDate(
      tz.TZDateTime.now(tz.local),
      refreshLocation: refreshLocation,
    );
  }
}
