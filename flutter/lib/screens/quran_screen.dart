import 'package:flutter/material.dart';

import '../data/quran_catalog.dart';
import '../models/app_preferences.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';

class QuranScreen extends StatefulWidget {
  const QuranScreen({
    required this.catalog,
    required this.preferences,
    required this.onOpenMushaf,
    super.key,
  });

  final QuranCatalog catalog;
  final AppPreferences preferences;
  final ValueChanged<ReadingPosition> onOpenMushaf;

  @override
  State<QuranScreen> createState() => _QuranScreenState();
}

class _QuranScreenState extends State<QuranScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final visibleSurahs = widget.catalog.surahs.where((surah) {
      return query.isEmpty ||
          surah.name.toLowerCase().contains(query) ||
          surah.englishName.toLowerCase().contains(query) ||
          surah.arabicName.contains(_query.trim()) ||
          surah.number.toString() == query;
    }).toList(growable: false);

    return AnimatedBuilder(
      animation: widget.preferences,
      builder: (context, _) {
        final progress = widget.preferences.progress;
        final page = widget.catalog.pageForPosition(progress);
        final surah = widget.catalog.surah(progress.surah);

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                eyebrow: 'The Noble Quran',
                title: 'Read Quran',
                subtitle:
                    '${widget.catalog.surahs.length} surahs · ${widget.catalog.mushafPages.length} Uthmani pages',
              ),
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: sage,
                    child: Icon(Icons.bookmark_added_rounded, color: green),
                  ),
                  title: const Text(
                    'Continue reading',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${surah?.name ?? 'Al Fatiha'} · Page ${page?.number ?? 1}',
                  ),
                  trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                  onTap: () => widget.onOpenMushaf(progress),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                onChanged: (value) => setState(() => _query = value),
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  hintText: 'Search surah or number',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 13),
              Expanded(
                child: visibleSurahs.isEmpty
                    ? const Center(
                        child: Text(
                          'No surahs match your search.',
                          style: TextStyle(color: muted),
                        ),
                      )
                    : ListView.separated(
                        itemCount: visibleSurahs.length,
                        separatorBuilder: (_, __) =>
                            const SizedBox(height: 7),
                        itemBuilder: (context, index) {
                          final surah = visibleSurahs[index];
                          return Card(
                            margin: EdgeInsets.zero,
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              leading: _SurahNumber(number: surah.number),
                              title: Text(
                                surah.name,
                                style: const TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              subtitle: Text(
                                '${surah.englishName} · ${surah.revelation} · ${surah.ayahCount} verses',
                                style: const TextStyle(
                                  color: muted,
                                  fontSize: 11,
                                ),
                              ),
                              trailing: Text(
                                surah.arabicName,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(
                                  color: green,
                                  fontSize: 19,
                                ),
                              ),
                              onTap: () => widget.onOpenMushaf(
                                ReadingPosition(surah: surah.number, ayah: 1),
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

class _SurahNumber extends StatelessWidget {
  const _SurahNumber({required this.number});

  final int number;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Transform.rotate(
            angle: 0.785398,
            child: Container(
              width: 29,
              height: 29,
              decoration: BoxDecoration(
                color: sage,
                border: Border.all(color: const Color(0xFFD4DECE)),
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          ),
          Text(
            number.toString(),
            style: const TextStyle(
              color: green,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
