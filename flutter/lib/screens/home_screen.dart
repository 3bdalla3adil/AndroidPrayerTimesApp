import 'dart:async';
import 'dart:ui' show FontFeature;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../data/quran_catalog.dart';
import '../models/app_preferences.dart';
import '../services/location_service.dart';
import '../services/prayer_service.dart';
import '../services/reminder_service.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.catalog,
    required this.preferences,
    required this.onOpenMushaf,
    required this.onOpenTab,
    required this.onOpenCalendar,
    super.key,
  });

  final QuranCatalog catalog;
  final AppPreferences preferences;
  final ValueChanged<ReadingPosition> onOpenMushaf;
  final ValueChanged<int> onOpenTab;
  final VoidCallback onOpenCalendar;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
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
      if (mounted) showMessage(context, 'Prayer times updated for your area.');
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
        final prayers = location == null
            ? <PrayerTimeEntry>[]
            : calculatePrayerTimes(
                location,
                _now,
                widget.preferences.calculationMethod,
              );
        final next = location == null
            ? null
            : nextPrayer(
                location,
                prayers,
                _now,
                widget.preferences.calculationMethod,
              );
        final daily = widget.catalog.dailyAyah(_now);
        final lastSurah = widget.catalog.surah(
          widget.preferences.progress.surah,
        );

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 10, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: PageHeader(
                      eyebrow: 'Quran • Prayer • Reflection',
                      title: 'السلام عليكم',
                      subtitle: DateFormat.yMMMMEEEEd().format(_now),
                    ),
                  ),
                  IconButton(
                    tooltip: 'More settings',
                    onPressed: () => widget.onOpenTab(4),
                    icon: const Icon(Icons.tune_rounded, color: green),
                  ),
                ],
              ),
              if (location != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on_outlined,
                          size: 16, color: green),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          location.label,
                          style: const TextStyle(color: muted, fontSize: 12),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh location',
                        onPressed: _locationBusy ? null : _setLocation,
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ),
              if (next != null)
                _NextPrayerCard(prayer: next, now: _now)
              else
                _LocationCard(
                  busy: _locationBusy,
                  onSetLocation: _setLocation,
                ),
              if (location != null && prayers.isNotEmpty) ...[
                SectionHeading(
                  'Today’s prayers',
                  trailing: TextButton(
                    onPressed: () => widget.onOpenTab(2),
                    child: const Text('All times'),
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
                            isNext: prayer.name == next?.name,
                          ),
                      ],
                    ),
                  ),
                ),
              ],
              SectionHeading('Continue reading'),
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.all(12),
                  leading: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: sage,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(Icons.menu_book_rounded, color: green),
                  ),
                  title: const Text(
                    'Mushaf Uthmani',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${lastSurah?.name ?? 'Al Fatiha'} · Page ${widget.catalog.pageForPosition(widget.preferences.progress)?.number ?? 1}',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => widget.onOpenMushaf(widget.preferences.progress),
                ),
              ),
              SectionHeading('A verse for today'),
              if (daily != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          daily.ayah.arabic,
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            color: ink,
                            fontFamily: 'serif',
                            fontSize: 25,
                            height: 1.9,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          daily.ayah.english,
                          style: const TextStyle(
                            color: muted,
                            fontSize: 14,
                            height: 1.6,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton.icon(
                            onPressed: () => widget.onOpenMushaf(
                              ReadingPosition(
                                surah: daily.surah.number,
                                ayah: daily.ayah.number,
                              ),
                            ),
                            icon: const Icon(Icons.open_in_new_rounded, size: 15),
                            label: Text(
                              '${daily.surah.name} · ${daily.ayah.number}',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.menu_book_rounded,
                      title: 'Read Quran',
                      onTap: () => widget.onOpenTab(1),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.explore_rounded,
                      title: 'Find Qibla',
                      onTap: () => widget.onOpenTab(3),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: _QuickAction(
                      icon: Icons.calendar_month_rounded,
                      title: 'Calendar',
                      onTap: widget.onOpenCalendar,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NextPrayerCard extends StatelessWidget {
  const _NextPrayerCard({required this.prayer, required this.now});

  final PrayerTimeEntry prayer;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [deepGreen, green],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NEXT PRAYER',
                      style: TextStyle(
                        color: Color(0xBFFFFFFF),
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      prayer.arabicName,
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                      ),
                    ),
                    Text(
                      prayer.name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    formatPrayerTime(prayer.time),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'local time',
                    style: TextStyle(color: Color(0xBFFFFFFF), fontSize: 11),
                  ),
                ],
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(color: Color(0x55FFFFFF), height: 1),
          ),
          Row(
            children: [
              const Icon(Icons.schedule_rounded, color: Colors.white, size: 18),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Begins in',
                  style: TextStyle(color: Color(0xDFFFFFFF), fontSize: 13),
                ),
              ),
              Text(
                formatCountdown(prayer.time.difference(now)),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LocationCard extends StatelessWidget {
  const _LocationCard({required this.busy, required this.onSetLocation});

  final bool busy;
  final VoidCallback onSetLocation;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: deepGreen,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            backgroundColor: Color(0x2FFFFFFF),
            foregroundColor: Colors.white,
            child: Icon(Icons.location_on_outlined),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Prayer times for your area',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Set your location to calculate prayer times and Qibla.',
                  style: TextStyle(
                    color: Color(0xBFFFFFFF),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 9),
          IconButton.filled(
            onPressed: busy ? null : onSetLocation,
            tooltip: 'Set location',
            icon: busy
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
          ),
        ],
      ),
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: sage,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 6),
          child: Column(
            children: [
              Icon(icon, color: green, size: 19),
              const SizedBox(height: 7),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: ink,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
