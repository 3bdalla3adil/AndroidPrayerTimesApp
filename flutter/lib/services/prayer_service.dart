import 'package:adhan_dart/adhan_dart.dart' as adhan;
import 'package:intl/intl.dart';

import '../models/app_preferences.dart';

class PrayerTimeEntry {
  const PrayerTimeEntry({
    required this.name,
    required this.arabicName,
    required this.time,
  });

  final String name;
  final String arabicName;
  final DateTime time;
}

adhan.CalculationParameters _parametersFor(CalculationMethodId method) {
  final parameters = switch (method) {
    CalculationMethodId.qatar => adhan.CalculationMethodParameters.qatar(),
    CalculationMethodId.muslimWorldLeague =>
      adhan.CalculationMethodParameters.muslimWorldLeague(),
    CalculationMethodId.egyptian =>
      adhan.CalculationMethodParameters.egyptian(),
    CalculationMethodId.ummAlQura =>
      adhan.CalculationMethodParameters.ummAlQura(),
  };
  parameters.madhab = adhan.Madhab.shafi;
  return parameters;
}

List<PrayerTimeEntry> calculatePrayerTimes(
  SavedLocation location,
  DateTime date,
  CalculationMethodId method,
) {
  final coordinates = adhan.Coordinates(
    location.latitude,
    location.longitude,
  );
  final prayerTimes = adhan.PrayerTimes(
    coordinates: coordinates,
    date: DateTime(date.year, date.month, date.day),
    calculationParameters: _parametersFor(method),
  );

  return [
    PrayerTimeEntry(name: 'Fajr', arabicName: 'الفجر', time: prayerTimes.fajr),
    PrayerTimeEntry(
      name: 'Dhuhr',
      arabicName: 'الظهر',
      time: prayerTimes.dhuhr,
    ),
    PrayerTimeEntry(name: 'Asr', arabicName: 'العصر', time: prayerTimes.asr),
    PrayerTimeEntry(
      name: 'Maghrib',
      arabicName: 'المغرب',
      time: prayerTimes.maghrib,
    ),
    PrayerTimeEntry(name: 'Isha', arabicName: 'العشاء', time: prayerTimes.isha),
  ];
}

PrayerTimeEntry? nextPrayer(
  SavedLocation location,
  List<PrayerTimeEntry> today,
  DateTime now,
  CalculationMethodId method,
) {
  for (final prayer in today) {
    if (prayer.time.isAfter(now)) return prayer;
  }
  final tomorrow = calculatePrayerTimes(
    location,
    addCalendarDays(now, 1),
    method,
  );
  return tomorrow.isEmpty ? null : tomorrow.first;
}

double qiblaBearing(SavedLocation location) {
  return adhan.Qibla.qibla(
    adhan.Coordinates(location.latitude, location.longitude),
  );
}

DateTime addCalendarDays(DateTime date, int days) {
  return DateTime(date.year, date.month, date.day + days);
}

String formatPrayerTime(DateTime date) => DateFormat.jm().format(date);

String formatCountdown(Duration duration) {
  final safe = duration.isNegative ? Duration.zero : duration;
  final hours = safe.inHours.toString().padLeft(2, '0');
  final minutes = (safe.inMinutes % 60).toString().padLeft(2, '0');
  final seconds = (safe.inSeconds % 60).toString().padLeft(2, '0');
  return '$hours:$minutes:$seconds';
}
