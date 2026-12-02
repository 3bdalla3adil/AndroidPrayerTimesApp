import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/app_preferences.dart';

class QuranAyah {
  const QuranAyah({
    required this.number,
    required this.globalNumber,
    required this.arabic,
    required this.english,
  });

  final int number;
  final int globalNumber;
  final String arabic;
  final String english;

  factory QuranAyah.fromJson(Map<String, dynamic> json) {
    return QuranAyah(
      number: json['number'] as int,
      globalNumber: json['globalNumber'] as int,
      arabic: json['arabic'] as String,
      english: json['english'] as String,
    );
  }
}

class QuranSurah {
  const QuranSurah({
    required this.number,
    required this.name,
    required this.englishName,
    required this.arabicName,
    required this.revelation,
    required this.ayahCount,
    required this.globalOffset,
    required this.ayahs,
  });

  final int number;
  final String name;
  final String englishName;
  final String arabicName;
  final String revelation;
  final int ayahCount;
  final int globalOffset;
  final List<QuranAyah> ayahs;

  factory QuranSurah.fromJson(Map<String, dynamic> json) {
    final ayahData = (json['ayahs'] as List<dynamic>)
        .cast<Map<String, dynamic>>();
    return QuranSurah(
      number: json['number'] as int,
      name: json['name'] as String,
      englishName: json['englishName'] as String,
      arabicName: json['arabicName'] as String,
      revelation: json['revelation'] as String,
      ayahCount: json['ayahCount'] as int,
      globalOffset: json['globalOffset'] as int,
      ayahs: ayahData.map(QuranAyah.fromJson).toList(growable: false),
    );
  }
}

class AyahReference {
  const AyahReference({required this.surah, required this.ayah});

  final QuranSurah surah;
  final QuranAyah ayah;
}

class MushafPage {
  const MushafPage({
    required this.number,
    required this.startGlobalNumber,
    required this.endGlobalNumber,
    required this.juzNumber,
  });

  final int number;
  final int startGlobalNumber;
  final int endGlobalNumber;
  final int juzNumber;

  factory MushafPage.fromJson(Map<String, dynamic> json) {
    return MushafPage(
      number: json['number'] as int,
      startGlobalNumber: json['startGlobalNumber'] as int,
      endGlobalNumber: json['endGlobalNumber'] as int,
      juzNumber: json['juzNumber'] as int,
    );
  }
}

class QuranCatalog {
  QuranCatalog({
    required this.attribution,
    required this.surahs,
    required this.totalAyahs,
    required this.mushafPages,
  }) : _allAyahs = [
          for (final surah in surahs)
            for (final ayah in surah.ayahs)
              AyahReference(surah: surah, ayah: ayah),
        ];

  final Map<String, String> attribution;
  final List<QuranSurah> surahs;
  final int totalAyahs;
  final List<MushafPage> mushafPages;
  final List<AyahReference> _allAyahs;

  static Future<QuranCatalog> load() async {
    final sources = await Future.wait([
      rootBundle.loadString('assets/quran.json'),
      rootBundle.loadString('assets/mushaf_pages.json'),
    ]);
    return QuranCatalog.fromJson(sources[0], sources[1]);
  }

  factory QuranCatalog.fromJson(String source, String pageSource) {
    final decoded = jsonDecode(source) as Map<String, dynamic>;
    final data = (decoded['surahs'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(QuranSurah.fromJson)
        .toList(growable: false);
    final pageData = jsonDecode(pageSource) as Map<String, dynamic>;
    final pages = (pageData['pages'] as List<dynamic>)
        .cast<Map<String, dynamic>>()
        .map(MushafPage.fromJson)
        .toList(growable: false);
    final attributionData =
        (decoded['attribution'] as Map<String, dynamic>).map(
      (key, value) => MapEntry(key, value as String),
    );
    return QuranCatalog(
      attribution: attributionData,
      surahs: data,
      totalAyahs: data.fold<int>(0, (sum, surah) => sum + surah.ayahCount),
      mushafPages: pages,
    );
  }

  QuranSurah? surah(int number) {
    if (number < 1 || number > surahs.length) return null;
    return surahs[number - 1];
  }

  AyahReference? ayah(int surahNumber, int ayahNumber) {
    final selectedSurah = surah(surahNumber);
    if (selectedSurah == null ||
        ayahNumber < 1 ||
        ayahNumber > selectedSurah.ayahs.length) {
      return null;
    }
    return AyahReference(
      surah: selectedSurah,
      ayah: selectedSurah.ayahs[ayahNumber - 1],
    );
  }

  AyahReference? dailyAyah(DateTime date) {
    if (totalAyahs == 0) return null;
    final day = DateTime.utc(date.year, date.month, date.day)
        .difference(DateTime.utc(date.year))
        .inDays;
    final target = day % totalAyahs;
    return _allAyahs[target];
  }

  AyahReference? globalAyah(int globalNumber) {
    if (globalNumber < 1 || globalNumber > _allAyahs.length) return null;
    return _allAyahs[globalNumber - 1];
  }

  List<AyahReference> ayahsOnPage(MushafPage page) {
    return _allAyahs.sublist(
      page.startGlobalNumber - 1,
      page.endGlobalNumber,
    );
  }

  MushafPage? pageForPosition(ReadingPosition position) {
    final reference = ayah(position.surah, position.ayah);
    if (reference == null) return null;
    final globalNumber = reference.ayah.globalNumber;
    for (final page in mushafPages) {
      if (globalNumber >= page.startGlobalNumber &&
          globalNumber <= page.endGlobalNumber) {
        return page;
      }
    }
    return null;
  }
}