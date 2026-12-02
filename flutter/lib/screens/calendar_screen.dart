import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/app_preferences.dart';
import '../services/prayer_service.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({
    required this.preferences,
    super.key,
  });

  final AppPreferences preferences;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.preferences,
      builder: (context, _) {
        final location = widget.preferences.location;
        final dayCount = DateTime(_month.year, _month.month + 1, 0).day;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Prayer calendar'),
          ),
          body: location == null
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'Set your location on the Prayer tab to view calendar times.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted),
                    ),
                  ),
                )
              : Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
                      child: Row(
                        children: [
                          IconButton(
                            tooltip: 'Previous month',
                            onPressed: () => _changeMonth(-1),
                            icon: const Icon(Icons.chevron_left_rounded),
                          ),
                          Expanded(
                            child: Text(
                              DateFormat.yMMMM().format(_month),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ink,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Next month',
                            onPressed: () => _changeMonth(1),
                            icon: const Icon(Icons.chevron_right_rounded),
                          ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 17),
                      child: _CalendarHeader(),
                    ),
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(14, 8, 14, 24),
                        itemCount: dayCount,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 6),
                        itemBuilder: (context, index) {
                          final date = DateTime(
                            _month.year,
                            _month.month,
                            index + 1,
                          );
                          final prayers = calculatePrayerTimes(
                            location,
                            date,
                            widget.preferences.calculationMethod,
                          );
                          return Card(
                            margin: EdgeInsets.zero,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 11,
                              ),
                              child: Row(
                                children: [
                                  SizedBox(
                                    width: 54,
                                    child: Text(
                                      DateFormat('EEE d').format(date),
                                      style: const TextStyle(
                                        color: ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  for (final prayer in prayers)
                                    Expanded(
                                      child: Column(
                                        children: [
                                          Text(
                                            prayer.name.substring(0, 3),
                                            style: const TextStyle(
                                              color: muted,
                                              fontSize: 9,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            DateFormat.jm().format(
                                              prayer.time,
                                            ),
                                            style: const TextStyle(
                                              color: ink,
                                              fontSize: 10,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
        );
      },
    );
  }
}

class _CalendarHeader extends StatelessWidget {
  const _CalendarHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 54),
        for (final name in const ['Fajr', 'Dhuhr', 'Asr', 'Mag', 'Isha'])
          Expanded(
            child: Text(
              name,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: green,
                fontSize: 9,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
      ],
    );
  }
}
