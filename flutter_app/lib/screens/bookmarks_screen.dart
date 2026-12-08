import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart' show TextField, InputDecoration, OutlineInputBorder, BorderSide, Material, InkWell, IconButton;
import 'package:quran/quran.dart' as quran;

import '../core/adaptive_controls.dart';
import '../core/adaptive_page_scaffold.dart';
import '../services/app_routes.dart';
import '../services/locale_controller.dart';
import '../services/storage_service.dart';
import '../theme/app_theme.dart';

class BookmarksScreen extends StatefulWidget {
  const BookmarksScreen({super.key});

  @override
  State<BookmarksScreen> createState() => _BookmarksScreenState();
}

class _BookmarksScreenState extends State<BookmarksScreen> {
  final _storage = StorageService();
  final _searchController = TextEditingController();
  List<(int, int)> _bookmarks = const [];
  bool _loading = true;
  String _query = '';

  bool get _arabic => LocaleController.isArabic;

  List<(int, int)> get _visibleBookmarks {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return _bookmarks;
    return _bookmarks.where((bookmark) {
      final surahName = quran.getSurahName(bookmark.$1).toLowerCase();
      final ayahNumber = bookmark.$2.toString();
      final verse = _safeVerse(bookmark.$1, bookmark.$2).toLowerCase();
      return surahName.contains(query) ||
          ayahNumber == query ||
          'ayah $ayahNumber'.contains(query) ||
          verse.contains(query);
    }).toList();
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final values = await _storage.loadBookmarks();
    if (!mounted) return;
    setState(() {
      _bookmarks = values.reversed.toList();
      _loading = false;
    });
  }

  String _safeVerse(int surah, int ayah) {
    try {
      return quran.getVerse(surah, ayah);
    } catch (_) {
      return _arabic ? 'نص الآية غير متاح' : 'Ayah text unavailable';
    }
  }

  Future<void> _remove((int, int) bookmark) async {
    final values = await _storage.loadBookmarks();
    values.removeWhere((value) =>
        value.$1 == bookmark.$1 && value.$2 == bookmark.$2);
    await _storage.saveBookmarks(values);
    await _load();
  }

  Future<void> _confirmRemove((int, int) bookmark) async {
    await showAdaptiveDialog<void>(
      context: context,
      builder: (dialogContext) => AdaptiveAlertDialog(
        title: Text(_arabic ? 'إزالة العلامة المرجعية؟' : 'Remove bookmark?'),
        content: Text(
          _arabic
              ? 'لن تُحذف الآية من القرآن، ستُزال العلامة فقط.'
              : 'This only removes the saved bookmark, not the ayah.',
        ),
        actions: [
          AdaptiveDialogAction(
            child: Text(_arabic ? 'إلغاء' : 'Cancel'),
            onPressed: () => Navigator.pop(dialogContext),
          ),
          AdaptiveDialogAction(
            isDestructiveAction: true,
            child: Text(_arabic ? 'إزالة' : 'Remove'),
            onPressed: () {
              Navigator.pop(dialogContext);
              _remove(bookmark);
            },
          ),
        ],
      ),
    );
  }

  void _open((int, int) bookmark) {
    Navigator.of(context).pushNamed(
      AppRoutes.quranReader,
      arguments: QuranReaderRouteArgs(
        surahNumber: bookmark.$1,
        startingAyah: bookmark.$2,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleBookmarks;
    return AdaptivePageScaffold(
      navigationBar: CupertinoNavigationBar(
        middle: Text(_arabic ? 'العلامات المرجعية' : 'Bookmarks'),
      ),
      child: SafeArea(
        child: _loading
            ? const Center(child: AdaptiveActivityIndicator())
            : _bookmarks.isEmpty
                ? _emptyState()
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 36),
                    children: [
                      _buildHero(),
                      const SizedBox(height: 18),
                      _buildSearch(),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _arabic ? 'آياتك المحفوظة' : 'YOUR SAVED AYAHS',
                              style: const TextStyle(
                                color: AppTheme.mutedText,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                          Text(
                            _arabic
                                ? 'الأحدث أولاً'
                                : 'Newest first',
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (visible.isEmpty)
                        _noResults()
                      else
                        for (final bookmark in visible) ...[
                          _bookmarkCard(bookmark),
                          const SizedBox(height: 10),
                        ],
                    ],
                  ),
      ),
    );
  }

  Widget _buildHero() {
    return Container(
      key: const ValueKey('bookmarks-progress-hero'),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.deepEmerald, AppTheme.midnightGreen],
        ),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppTheme.antiqueGold.withValues(alpha: .45)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _arabic ? 'مواضعك المميزة' : 'Your meaningful moments',
                  style: const TextStyle(
                    color: AppTheme.goldHighlight,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _arabic
                      ? 'ارجع إلى الآيات التي تود تدبرها في أي وقت'
                      : 'Return to the ayahs you want to revisit',
                  style: const TextStyle(
                    color: AppTheme.softMint,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: AppTheme.goldHighlight.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.antiqueGold.withValues(alpha: .5)),
            ),
            child: const Icon(
              CupertinoIcons.bookmark_fill,
              color: AppTheme.goldHighlight,
              size: 25,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearch() {
    return Container(
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(
          AppTheme.cardBackground,
          context,
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppTheme.antiqueGold.withValues(alpha: .38),
        ),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _query = value),
        textDirection: _arabic ? TextDirection.rtl : TextDirection.ltr,
        style: const TextStyle(fontSize: 14),
        decoration: InputDecoration(
          hintText: _arabic ? 'ابحث باسم السورة أو الآية' : 'Search surah, ayah, or text',
          hintStyle: const TextStyle(
            color: AppTheme.mutedText,
            fontSize: 13,
          ),
          prefixIcon: const Icon(CupertinoIcons.search, size: 19),
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: _arabic ? 'مسح البحث' : 'Clear search',
                  onPressed: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                  icon: const Icon(CupertinoIcons.clear_circled_solid, size: 18),
                ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppTheme.emerald, width: 1.2),
          ),
          filled: false,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _bookmarkCard((int, int) bookmark) {
    final surah = bookmark.$1;
    final ayah = bookmark.$2;
    return Container(
      key: ValueKey('bookmark-$surah-$ayah'),
      decoration: BoxDecoration(
        color: CupertinoDynamicColor.resolve(AppTheme.cardBackground, context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppTheme.antiqueGold.withValues(alpha: .3),
        ),
      ),
      child: Material(
        color: CupertinoColors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(bookmark),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 8, 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.subtleAccent.resolveFrom(context),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        CupertinoIcons.bookmark_fill,
                        color: AppTheme.emerald,
                        size: 18,
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            quran.getSurahName(surah),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _arabic ? 'السورة $surah' : 'Surah $surah',
                            style: const TextStyle(
                              color: AppTheme.mutedText,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.subtleAccent.resolveFrom(context),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: Text(
                        _arabic ? 'آية $ayah' : 'Ayah $ayah',
                        style: const TextStyle(
                          color: AppTheme.deepEmerald,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AdaptiveButton(
                      padding: EdgeInsets.zero,
                      onPressed: () => _confirmRemove(bookmark),
                      child: Icon(
                        CupertinoIcons.trash,
                        color: CupertinoColors.destructiveRed.resolveFrom(context),
                        size: 19,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppTheme.parchment.withValues(alpha: .42),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    _safeVerse(surah, ayah),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.8,
                      color: AppTheme.midnightGreen,
                      fontFamily: 'KFGQPC HAFS Uthmanic Script',
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Icon(
                      CupertinoIcons.arrow_up_right,
                      color: AppTheme.emerald,
                      size: 14,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _arabic ? 'فتح في المصحف' : 'Open in Mushaf',
                      style: const TextStyle(
                        color: AppTheme.emerald,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: AppTheme.subtleAccent.resolveFrom(context),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                CupertinoIcons.bookmark,
                color: AppTheme.emerald,
                size: 37,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _arabic ? 'لا توجد علامات مرجعية بعد' : 'No bookmarks yet',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(
              _arabic
                  ? 'احفظ آية أثناء القراءة لتجدها هنا وتعود إليها متى شئت.'
                  : 'Save an ayah while reading to find it here and return whenever you like.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.mutedText,
                fontSize: 13,
                height: 1.6,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noResults() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 42, horizontal: 24),
      child: Column(
        children: [
          const Icon(CupertinoIcons.search, color: AppTheme.mutedText, size: 30),
          const SizedBox(height: 12),
          Text(
            _arabic ? 'لا توجد نتائج' : 'No matching bookmarks',
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 5),
          Text(
            _arabic ? 'جرّب كلمة بحث أخرى.' : 'Try a different search.',
            style: const TextStyle(color: AppTheme.mutedText, fontSize: 12),
          ),
        ],
      ),
    );
  }
}
