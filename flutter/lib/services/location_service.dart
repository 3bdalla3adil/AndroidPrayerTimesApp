import 'package:geolocator/geolocator.dart';

import '../models/app_preferences.dart';

Future<SavedLocation> requestCurrentLocation() async {
  if (!await Geolocator.isLocationServiceEnabled()) {
    throw StateError(
      'Location services are off. Turn them on and try again.',
    );
  }

  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied) {
    throw StateError('Location permission was denied.');
  }
  if (permission == LocationPermission.deniedForever) {
    throw StateError(
      'Location permission is blocked. Enable it in device settings.',
    );
  }

  final position = await Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(
      accuracy: LocationAccuracy.medium,
      timeLimit: Duration(seconds: 20),
    ),
  );
  final lat = position.latitude;
  final lon = position.longitude;
  return SavedLocation(
    latitude: lat,
    longitude: lon,
    label: 'Current location · ${lat.toStringAsFixed(2)}, ${lon.toStringAsFixed(2)}',
  );
}
