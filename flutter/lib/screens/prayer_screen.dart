import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_preferences.dart';
import '../services/location_service.dart';
import '../services/prayer_service.dart';
import '../services/reminder_service.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';

class PrayerScreen extends StatefulWidget {
  const PrayerScreen({
    required this.preferences,
    required this.onOpenCalendar,
    super.key,
  });

  final AppPreferences preferences;
  final VoidCallback onOpenCalendar;

  @override
  State<PrayerScreen> createState() => _PrayerScreenState();
}

class _PrayerScreenState extends State<PrayerScreen> {
  DateTime _now = DateTime.now();
  Timer? _clock;
  bool _locationBusy = false;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  Future<void> _updateLocation() async {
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
      if (mounted) showMessage(context, 'Location updated: ${location.label}.');
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    } finally {
      if (mounted) setState(() => _locationBusy = false);
    }
  }

  Future<void> _changeMethod(CalculationMethodId? method) async {
    if (method == null || method == widget.preferences.calculationMethod) {
      return;
    }
    await widget.preferences.setCalculationMethod(method);
    if (widget.preferences.remindersEnabled &&
        widget.preferences.location != null) {
      try {
        final count = await ReminderService.schedulePrayerReminders(
          location: widget.preferences.location!,
          method: method,
        );
        if (mounted) {
          showMessage(context, '${method.label} selected · $count alerts set.');
        }
      } catch (error) {
        if (mounted) showMessage(context, error.toString());
      }
    }
  }

  Future<void> _toggleReminders(bool enabled) async {
    try {
      if (enabled) {
        final location = widget.preferences.location;
        if (location == null) {
          showMessage(context, 'Set your location before enabling alerts.');
          return;
        }
        final count = await ReminderService.schedulePrayerReminders(
          location: location,
          method: widget.preferences.calculationMethod,
        );
        await widget.preferences.setRemindersEnabled(true);
        if (mounted) showMessage(context, '$count prayer alerts are scheduled.');
      } else {
        await ReminderService.cancelPrayerReminders();
        await widget.preferences.setRemindersEnabled(false);
        if (mounted) showMessage(context, 'Prayer alerts are off.');
      }
    } catch (error) {
      if (mounted) showMessage(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.preferences,
      builder: (context, _) {
        final location = widget.preferences.location;
        final prayers = location == null
            ? <PrayerTimeEntry>[]
            : calculatePrayerTimes(
                location,
                _now,
                widget.preferences.calculationMethod,
              );
        final upcoming = location == null
            ? null
            : nextPrayer(
                location,
                prayers,
                _now,
                widget.preferences.calculationMethod,
              );

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                eyebrow: 'Athan & daily worship',
                title: 'Prayer times',
                subtitle: DateFormat.yMMMMEEEEd().format(_now),
              ),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined, color: green),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          location?.label ?? 'Location not set',
                          style: const TextStyle(
                            color: ink,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Use device location',
                        onPressed: _locationBusy ? null : _updateLocation,
                        icon: _locationBusy
                            ? const SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.my_location_rounded),
                      ),
                    ],
                  ),
                ),
              ),
              if (location == null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Card(
                    color: sage,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Calculate your local Athan times',
                            style: TextStyle(
                              color: ink,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Your coordinates stay on this device and are used only for prayer times and Qibla.',
                            style: TextStyle(
                              color: muted,
                              fontSize: 13,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 13),
                          PrimaryAction(
                            label: 'Set device location',
                            icon: Icons.my_location_rounded,
                            busy: _locationBusy,
                            onPressed: _updateLocation,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (upcoming != null) ...[
                const SectionHeading('Next prayer'),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: deepGreen,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.notifications_active_outlined,
                        color: gold,
                        size: 27,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              upcoming.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              upcoming.arabicName,
                              textDirection: ui.TextDirection.rtl,
                              style: const TextStyle(
                                color: Color(0xDFFFFFFF),
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            formatPrayerTime(upcoming.time),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 17,
                            ),
                          ),
                          Text(
                            formatCountdown(upcoming.time.difference(_now)),
                            style: const TextStyle(
                              color: Color(0xDFFFFFFF),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SectionHeading(
                  'Today’s Athan times',
                  trailing: TextButton.icon(
                    onPressed: widget.onOpenCalendar,
                    icon: const Icon(Icons.calendar_month_rounded, size: 17),
                    label: const Text('Calendar'),
                  ),
                ),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      children: [
                        for (final prayer in prayers)
                          PrayerTimeRow(
                            name: prayer.name,
                            arabicName: prayer.arabicName,
                            time: formatPrayerTime(prayer.time),
                            isNext: prayer.name == upcoming.name,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              const SectionHeading('Calculation method'),
              DropdownButtonFormField<CalculationMethodId>(
                initialValue: widget.preferences.calculationMethod,
                decoration: const InputDecoration(
                  labelText: 'Prayer time convention',
                  prefixIcon: Icon(Icons.tune_rounded),
                ),
                items: CalculationMethodId.values
                    .map(
                      (method) => DropdownMenuItem(
                        value: method,
                        child: Text(method.label),
                      ),
                    )
                    .toList(growable: false),
                onChanged: _changeMethod,
              ),
              const SizedBox(height: 6),
              const Text(
                'Times are calculated offline with the Shafi’i Asr setting.',
                style: TextStyle(color: muted, fontSize: 11),
              ),
              const SectionHeading('Prayer reminders'),
              Card(
                child: SwitchListTile(
                  value: widget.preferences.remindersEnabled,
                  onChanged: _toggleReminders,
                  activeTrackColor: green,
                  secondary: const Icon(
                    Icons.notifications_active_outlined,
                    color: green,
                  ),
                  title: const Text(
                    'Sound-enabled prayer alerts',
                    style: TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: const Text(
                    'Local reminders for the next seven days. Uses your device notification sound.',
                    style: TextStyle(color: muted, fontSize: 11, height: 1.45),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: widget.onOpenCalendar,
                icon: const Icon(Icons.calendar_month_rounded),
                label: const Text('View monthly prayer calendar'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: green,
                  minimumSize: const Size(double.infinity, 48),
                  side: const BorderSide(color: line),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
