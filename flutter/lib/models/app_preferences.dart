import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum CalculationMethodId {
  qatar,
  muslimWorldLeague,
  egyptian,
  ummAlQura,
}

extension CalculationMethodLabel on CalculationMethodId {
  String get label => switch (this) {
        CalculationMethodId.qatar => 'Qatar',
        CalculationMethodId.muslimWorldLeague => 'Muslim World League',
        CalculationMethodId.egyptian => 'Egyptian',
        CalculationMethodId.ummAlQura => 'Umm al-Qura',
      };
}

class SavedLocation {
  const SavedLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
  });

  final double latitude;
  final double longitude;
  final String label;

  Map<String, Object?> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'label': label,
      };

  factory SavedLocation.fromJson(Map<String, dynamic> json) {
    return SavedLocation(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      label: json['label'] as String,
    );
  }
}

class ReadingPosition {
  const ReadingPosition({required this.surah, required this.ayah});

  final int surah;
  final int ayah;

  Map<String, Object?> toJson() => {'surah': surah, 'ayah': ayah};

  factory ReadingPosition.fromJson(Map<String, dynamic> json) {
    return ReadingPosition(
      surah: json['surah'] as int,
      ayah: json['ayah'] as int,
    );
  }
}

class SavedAyah extends ReadingPosition {
  const SavedAyah({
    required super.surah,
    required super.ayah,
    required this.savedAt,
  });

  final DateTime savedAt;

  @override
  Map<String, Object?> toJson() => {
        ...super.toJson(),
        'savedAt': savedAt.toIso8601String(),
      };

  factory SavedAyah.fromJson(Map<String, dynamic> json) {
    return SavedAyah(
      surah: json['surah'] as int,
      ayah: json['ayah'] as int,
      savedAt: DateTime.tryParse(json['savedAt'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}

class AppPreferences extends ChangeNotifier {
  static const _storageKey = 'quran-majeed.preferences.v1';

  SavedLocation? location;
  ReadingPosition progress = const ReadingPosition(surah: 1, ayah: 1);
  List<SavedAyah> bookmarks = const [];
  int fontSize = 30;
  CalculationMethodId calculationMethod = CalculationMethodId.qatar;
  bool remindersEnabled = false;
  String? storageError;

  Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final saved = preferences.getString(_storageKey);
    if (saved == null) return;
    try {
      final data = jsonDecode(saved) as Map<String, dynamic>;
      final locationData = data['location'];
      location = locationData is Map<String, dynamic>
          ? SavedLocation.fromJson(locationData)
          : null;
      final progressData = data['progress'];
      if (progressData is Map<String, dynamic>) {
        progress = ReadingPosition.fromJson(progressData);
      }
      final bookmarkData = data['bookmarks'];
      if (bookmarkData is List<dynamic>) {
        bookmarks = bookmarkData
            .cast<Map<String, dynamic>>()
            .map(SavedAyah.fromJson)
            .toList(growable: false);
      }
      final rawMethod = data['calculationMethod'] as String?;
      calculationMethod = CalculationMethodId.values.firstWhere(
        (method) => method.name == rawMethod,
        orElse: () => CalculationMethodId.qatar,
      );
      fontSize =
          ((data['fontSize'] as num?)?.round() ?? 30).clamp(24, 42).toInt();
      remindersEnabled = data['remindersEnabled'] as bool? ?? false;
    } catch (_) {
      storageError = 'Saved preferences could not be read. Defaults are in use.';
    }
  }

  Future<void> setLocation(SavedLocation value) async {
    location = value;
    await _changed();
  }

  Future<void> setCalculationMethod(CalculationMethodId value) async {
    calculationMethod = value;
    await _changed();
  }

  Future<void> setRemindersEnabled(bool value) async {
    remindersEnabled = value;
    await _changed();
  }

  Future<void> setFontSize(int value) async {
    fontSize = value.clamp(24, 42).toInt();
    await _changed();
  }

  Future<void> saveProgress(ReadingPosition value) async {
    progress = value;
    await _changed();
  }

  Future<void> toggleBookmark(ReadingPosition position) async {
    final exists = bookmarks.any(
      (item) => item.surah == position.surah && item.ayah == position.ayah,
    );
    if (exists) {
      bookmarks = bookmarks
          .where(
            (item) =>
                item.surah != position.surah || item.ayah != position.ayah,
          )
          .toList(growable: false);
    } else {
      bookmarks = [
        SavedAyah(
          surah: position.surah,
          ayah: position.ayah,
          savedAt: DateTime.now(),
        ),
        ...bookmarks,
      ];
    }
    await _changed();
  }

  bool isBookmarked(ReadingPosition position) => bookmarks.any(
        (item) => item.surah == position.surah && item.ayah == position.ayah,
      );

  Future<void> _changed() async {
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = await preferences.setString(
        _storageKey,
        jsonEncode({
          'location': location?.toJson(),
          'progress': progress.toJson(),
          'bookmarks': bookmarks.map((item) => item.toJson()).toList(),
          'fontSize': fontSize,
          'calculationMethod': calculationMethod.name,
          'remindersEnabled': remindersEnabled,
        }),
      );
      if (!saved) throw StateError('Local preferences could not be saved.');
      storageError = null;
    } catch (error) {
      storageError = 'A preference could not be saved on this device: $error';
      rethrow;
    } finally {
      notifyListeners();
    }
  }
}