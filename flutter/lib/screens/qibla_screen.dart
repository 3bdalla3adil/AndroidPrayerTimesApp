import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';

import '../models/app_preferences.dart';
import '../services/location_service.dart';
import '../services/prayer_service.dart';
import '../services/reminder_service.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';

class QiblaScreen extends StatefulWidget {
  const QiblaScreen({required this.preferences, super.key});

  final AppPreferences preferences;

  @override
  State<QiblaScreen> createState() => _QiblaScreenState();
}

class _QiblaScreenState extends State<QiblaScreen> {
  StreamSubscription<CompassEvent>? _compassSubscription;
  double? _heading;
  bool _locationBusy = false;

  @override
  void initState() {
    super.initState();
    _compassSubscription = FlutterCompass.events?.listen((event) {
      if (mounted && event.heading != null) {
        setState(() => _heading = event.heading);
      }
    });
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    super.dispose();
  }

  Future<void> _setLocation() async {
    setState(() => _locationBusy = true);
    try {
      final location = await requestCurrentLocation();
      await widget.preferences.setLocation(location);
      if (widget.preferences.remindersEnabled) {
        await ReminderService.schedulePrayerReminders(
          location: location,
          method: widget.preferences.calculationMethod,
        );
      }
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => _locationBusy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.preferences,
      builder: (context, _) {
        final location = widget.preferences.location;
        final bearing = location == null ? null : qiblaBearing(location);
        final arrowRotation = bearing == null || _heading == null
            ? 0.0
            : (bearing - _heading!) * math.pi / 180;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(
                eyebrow: 'Direction of prayer',
                title: 'Find Qibla',
                subtitle: 'Face the Kaaba in Makkah',
              ),
              if (location == null)
                Card(
                  color: sage,
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Set your location to find Qibla',
                          style: TextStyle(
                            color: ink,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        PrimaryAction(
                          label: 'Use device location',
                          icon: Icons.my_location_rounded,
                          busy: _locationBusy,
                          onPressed: _setLocation,
                        ),
                      ],
                    ),
                  ),
                )
              else ...[
                Center(
                  child: Container(
                    width: 278,
                    height: 278,
                    margin: const EdgeInsets.only(top: 12, bottom: 24),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF7),
                      shape: BoxShape.circle,
                      border: Border.all(color: line, width: 2),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x12000000),
                          blurRadius: 16,
                          offset: Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        const Positioned(
                          top: 18,
                          child: Text(
                            'N',
                            style: TextStyle(
                              color: muted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Transform.rotate(
                          angle: arrowRotation,
                          child: const Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.navigation_rounded,
                                color: green,
                                size: 94,
                              ),
                              SizedBox(height: 5),
                              Icon(
                                Icons.circle,
                                color: gold,
                                size: 12,
                              ),
                            ],
                          ),
                        ),
                        const Positioned(
                          bottom: 19,
                          child: Text(
                            'QIBLA',
                            style: TextStyle(
                              color: green,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Center(
                  child: Text(
                    '${bearing!.round()}°',
                    style: const TextStyle(
                      color: ink,
                      fontSize: 36,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Center(
                  child: Text(
                    'clockwise from true north',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.explore_rounded, color: green),
                    title: Text(
                      _heading == null
                          ? 'Compass unavailable'
                          : 'Compass calibrated',
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      _heading == null
                          ? 'Use the numeric Qibla bearing to orient yourself.'
                          : '${location.label} · Heading ${_heading!.round()}°',
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                    trailing: IconButton(
                      tooltip: 'Refresh location',
                      onPressed: _locationBusy ? null : _setLocation,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
