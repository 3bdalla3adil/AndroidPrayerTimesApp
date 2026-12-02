import 'package:flutter/material.dart';

import '../data/quran_catalog.dart';
import '../models/app_preferences.dart';
import '../services/location_service.dart';
import '../services/reminder_service.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({
    required this.catalog,
    required this.preferences,
    required this.onOpenMushaf,
    super.key,
  });

  final QuranCatalog catalog;
  final AppPreferences preferences;
  final ValueChanged<ReadingPosition> onOpenMushaf;

  Future<void> _updateLocation(BuildContext context) async {
    try {
      final location = await requestCurrentLocation();
      await preferences.setLocation(location);
      if (preferences.remindersEnabled) {
        await ReminderService.schedulePrayerReminders(
          location: location,
          method: preferences.calculationMethod,
        );
      }
      if (context.mounted) showMessage(context, 'Location updated.');
    } catch (error) {
      if (context.mounted) showMessage(context, error.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: preferences,
      builder: (context, _) {
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(
                eyebrow: 'Personalize your app',
                title: 'More',
                subtitle: 'Settings, bookmarks, and sources',
              ),
              const SectionHeading('Preferences'),
              Card(
                child: Column(
                  children: [
                    ListTile(
                      leading: const Icon(
                        Icons.location_on_outlined,
                        color: green,
                      ),
                      title: const Text(
                        'Prayer location',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(
                        preferences.location?.label ?? 'Not set',
                        style: const TextStyle(color: muted, fontSize: 11),
                      ),
                      trailing: const Icon(Icons.refresh_rounded),
                      onTap: () => _updateLocation(context),
                    ),
                    const Divider(height: 1, indent: 16, endIndent: 16),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                      child: Row(
                        children: [
                          const Icon(Icons.text_fields_rounded, color: green),
                          const SizedBox(width: 13),
                          const Expanded(
                            child: Text(
                              'Arabic text size',
                              style: TextStyle(
                                color: ink,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Text(
                            '${preferences.fontSize}',
                            style: const TextStyle(
                              color: green,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Slider(
                      value: preferences.fontSize.toDouble(),
                      min: 24,
                      max: 42,
                      divisions: 9,
                      activeColor: green,
                      onChanged: (value) =>
                          preferences.setFontSize(value.round()),
                    ),
                  ],
                ),
              ),
              SectionHeading(
                'Saved Mushaf pages',
                trailing: Text('${preferences.bookmarks.length}'),
              ),
              if (preferences.bookmarks.isEmpty)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'Bookmark a Mushaf page while reading to find it here.',
                      style: TextStyle(color: muted, fontSize: 13),
                    ),
                  ),
                )
              else
                Card(
                  child: Column(
                    children: [
                      for (final bookmark in preferences.bookmarks)
                        Builder(
                          builder: (context) {
                            final reference = catalog.ayah(
                              bookmark.surah,
                              bookmark.ayah,
                            );
                            return ListTile(
                              leading: const Icon(
                                Icons.bookmark_rounded,
                                color: gold,
                              ),
                              title: Text(
                                '${reference?.surah.name ?? 'Surah ${bookmark.surah}'} · Page ${catalog.pageForPosition(bookmark)?.number ?? '—'}',
                                style: const TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                'Verse ${bookmark.ayah}',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 11,
                                ),
                              ),
                              trailing: const Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 15,
                              ),
                              onTap: () => onOpenMushaf(bookmark),
                            );
                          },
                        ),
                    ],
                  ),
                ),
              const SectionHeading('Quran text and sources'),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(17),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Arabic text',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Tanzil Project · CC BY 3.0 · tanzil.net',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'English translation',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Saheeh International · attribution details in the included license',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'Mushaf page boundaries',
                        style: TextStyle(
                          color: ink,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Madani 604-page layout · AlQuran Cloud API metadata',
                        style: TextStyle(color: muted, fontSize: 12),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: () => showLicensePage(
                          context: context,
                          applicationName: 'Quran Majeed',
                          applicationIcon: Image.asset(
                            'assets/images/icon.png',
                            width: 42,
                            height: 42,
                          ),
                        ),
                        icon: const Icon(Icons.article_outlined),
                        label: const Text('Open license notices'),
                      ),
                    ],
                  ),
                ),
              ),
              if (preferences.storageError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    preferences.storageError!,
                    style: const TextStyle(color: Colors.red, fontSize: 12),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
