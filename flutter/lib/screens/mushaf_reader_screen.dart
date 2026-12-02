import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../data/quran_catalog.dart';
import '../models/app_preferences.dart';
import '../theme.dart';
import '../widgets/shared_widgets.dart';

class MushafReaderScreen extends StatefulWidget {
  const MushafReaderScreen({
    required this.catalog,
    required this.preferences,
    required this.initialPosition,
    super.key,
  });

  final QuranCatalog catalog;
  final AppPreferences preferences;
  final ReadingPosition initialPosition;

  @override
  State<MushafReaderScreen> createState() => _MushafReaderScreenState();
}

class _MushafReaderScreenState extends State<MushafReaderScreen> {
  late final PageController _pageController;
  late final TextEditingController _pageNumberController;
  final AudioPlayer _audioPlayer = AudioPlayer();
  late int _pageIndex;
  bool _showTranslation = false;
  bool _playing = false;
  bool _stopRequested = false;

  @override
  void initState() {
    super.initState();
    final startPage = widget.catalog.pageForPosition(widget.initialPosition);
    _pageIndex = (startPage?.number ?? 1) - 1;
    _pageController = PageController(initialPage: _pageIndex);
    _pageNumberController = TextEditingController(
      text: (_pageIndex + 1).toString(),
    );
    unawaited(widget.preferences.saveProgress(widget.initialPosition));
  }

  @override
  void dispose() {
    _pageController.dispose();
    _pageNumberController.dispose();
    unawaited(_audioPlayer.dispose());
    super.dispose();
  }

  Future<void> _saveCurrentPage(MushafPage page) async {
    final firstAyah = widget.catalog.globalAyah(page.startGlobalNumber);
    if (firstAyah == null) return;
    await widget.preferences.saveProgress(
      ReadingPosition(
        surah: firstAyah.surah.number,
        ayah: firstAyah.ayah.number,
      ),
    );
  }

  Future<void> _toggleBookmark(MushafPage page) async {
    final firstAyah = widget.catalog.globalAyah(page.startGlobalNumber);
    if (firstAyah == null) return;
    await widget.preferences.toggleBookmark(
      ReadingPosition(
        surah: firstAyah.surah.number,
        ayah: firstAyah.ayah.number,
      ),
    );
    if (mounted) showMessage(context, 'Page bookmark updated.');
  }

  Future<void> _togglePageAudio(MushafPage page) async {
    if (_playing) {
      _stopRequested = true;
      await _audioPlayer.stop();
      if (mounted) setState(() => _playing = false);
      return;
    }

    setState(() {
      _playing = true;
      _stopRequested = false;
    });
    try {
      final references = widget.catalog.ayahsOnPage(page);
      final sources = references
          .map(
            (reference) => AudioSource.uri(
              Uri.parse(
                'https://cdn.islamic.network/quran/audio/128/ar.alafasy/${reference.ayah.globalNumber}.mp3',
              ),
            ),
          )
          .toList(growable: false);
      await _audioPlayer.setAudioSources(sources);
      if (!_stopRequested) await _audioPlayer.play();
    } catch (error) {
      if (mounted && !_stopRequested) {
        showMessage(context, 'Audio could not be loaded: $error');
      }
    } finally {
      if (mounted) setState(() => _playing = false);
    }
  }

  String _arabicDigits(int value) {
    const digits = '٠١٢٣٤٥٦٧٨٩';
    return value
        .toString()
        .split('')
        .map((digit) => digits[int.parse(digit)])
        .join();
  }

  void _goToPage() {
    final page = int.tryParse(_pageNumberController.text.trim());
    if (page == null || page < 1 || page > widget.catalog.mushafPages.length) {
      showMessage(
        context,
        'Enter a page from 1 to ${widget.catalog.mushafPages.length}.',
      );
      _pageNumberController.text = (_pageIndex + 1).toString();
      return;
    }
    _pageController.animateToPage(
      page - 1,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  List<InlineSpan> _pageSpans(List<AyahReference> references, int fontSize) {
    final spans = <InlineSpan>[];
    for (final reference in references) {
      final ayah = reference.ayah;
      if (ayah.number == 1 &&
          reference.surah.number != 1 &&
          reference.surah.number != 9) {
        spans.add(
          TextSpan(
            text: '\n\n${reference.surah.arabicName}\n',
            style: TextStyle(
              color: green,
              fontSize: fontSize * 0.72,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
        spans.add(
          TextSpan(
            text: 'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ\n',
            style: TextStyle(
              color: ink,
              fontSize: fontSize * 0.78,
              fontWeight: FontWeight.w500,
            ),
          ),
        );
      }
      spans.add(
        TextSpan(
          text: '${ayah.arabic} ﴿${_arabicDigits(ayah.number)}﴾ ',
          style: TextStyle(
            color: ink,
            fontSize: fontSize.toDouble(),
            height: 2.05,
          ),
        ),
      );
    }
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.preferences,
      builder: (context, _) {
        final page = widget.catalog.mushafPages[_pageIndex];
        final references = widget.catalog.ayahsOnPage(page);
        final start = references.first;
        final isBookmarked = widget.preferences.isBookmarked(
          ReadingPosition(
            surah: start.surah.number,
            ayah: start.ayah.number,
          ),
        );

        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Mushaf Uthmani'),
                Text(
                  'Page ${page.number} · Juz ${page.juzNumber}',
                  style: const TextStyle(color: muted, fontSize: 11),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: _showTranslation ? 'Hide translation' : 'Show translation',
                onPressed: () => setState(
                  () => _showTranslation = !_showTranslation,
                ),
                icon: Icon(
                  _showTranslation
                      ? Icons.translate_rounded
                      : Icons.g_translate_rounded,
                ),
              ),
              IconButton(
                tooltip: 'Smaller Arabic text',
                onPressed: () => widget.preferences
                    .setFontSize(widget.preferences.fontSize - 2),
                icon: const Icon(Icons.text_decrease_rounded),
              ),
              IconButton(
                tooltip: 'Larger Arabic text',
                onPressed: () => widget.preferences
                    .setFontSize(widget.preferences.fontSize + 2),
                icon: const Icon(Icons.text_increase_rounded),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'bookmark') unawaited(_toggleBookmark(page));
                  if (value == 'audio') unawaited(_togglePageAudio(page));
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'bookmark',
                    child: Text(isBookmarked ? 'Remove bookmark' : 'Bookmark page'),
                  ),
                  PopupMenuItem(
                    value: 'audio',
                    child: Text(_playing ? 'Stop recitation' : 'Play page recitation'),
                  ),
                ],
              ),
            ],
          ),
          body: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  reverse: true,
                  itemCount: widget.catalog.mushafPages.length,
                  onPageChanged: (index) {
                    setState(() => _pageIndex = index);
                    _pageNumberController.text = (index + 1).toString();
                    unawaited(
                      _saveCurrentPage(widget.catalog.mushafPages[index]),
                    );
                  },
                  itemBuilder: (context, index) {
                    final page = widget.catalog.mushafPages[index];
                    final refs = widget.catalog.ayahsOnPage(page);
                    final startReference = refs.first;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                      child: Column(
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(16, 20, 16, 19),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFDF7),
                              border: Border.all(color: line),
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: const [
                                BoxShadow(
                                  color: Color(0x10000000),
                                  blurRadius: 9,
                                  offset: Offset(0, 3),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      startReference.surah.name,
                                      style: const TextStyle(
                                        color: green,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      'الجزء ${_arabicDigits(page.juzNumber)}',
                                      textDirection: TextDirection.rtl,
                                      style: const TextStyle(
                                        color: green,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ],
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Divider(height: 1, color: line),
                                ),
                                Text.rich(
                                  TextSpan(
                                    children: _pageSpans(
                                      refs,
                                      widget.preferences.fontSize,
                                    ),
                                  ),
                                  textAlign: TextAlign.center,
                                  textDirection: TextDirection.rtl,
                                  style: const TextStyle(
                                    fontFamily: 'serif',
                                    color: ink,
                                  ),
                                ),
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 10),
                                  child: Divider(height: 1, color: line),
                                ),
                                Text(
                                  'Page ${page.number} of ${widget.catalog.mushafPages.length}',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (_showTranslation)
                            Card(
                              margin: const EdgeInsets.only(top: 12),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Text(
                                  refs
                                      .map(
                                        (reference) =>
                                            '${reference.ayah.english} (${reference.surah.number}:${reference.ayah.number})',
                                      )
                                      .join(' '),
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 14,
                                    height: 1.6,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 12),
                child: Row(
                  children: [
                    IconButton.filledTonal(
                      tooltip: 'Next page',
                      onPressed: _pageIndex <
                              widget.catalog.mushafPages.length - 1
                          ? () => _pageController.nextPage(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOut,
                              )
                          : null,
                      icon: const Icon(Icons.chevron_left_rounded),
                    ),
                    Expanded(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${start.surah.name} · ',
                            style: const TextStyle(
                              color: muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(
                            width: 46,
                            child: TextField(
                              controller: _pageNumberController,
                              textAlign: TextAlign.center,
                              keyboardType: TextInputType.number,
                              onSubmitted: (_) => _goToPage(),
                              decoration: const InputDecoration(
                                isDense: true,
                                contentPadding: EdgeInsets.symmetric(
                                  vertical: 8,
                                  horizontal: 4,
                                ),
                              ),
                            ),
                          ),
                          Text(
                            ' / ${widget.catalog.mushafPages.length}',
                            style: const TextStyle(
                              color: muted,
                              fontSize: 10,
                            ),
                          ),
                          IconButton(
                            tooltip: 'Go to page',
                            onPressed: _goToPage,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 17,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: 'Previous page',
                      onPressed: _pageIndex > 0
                          ? () => _pageController.previousPage(
                                duration: const Duration(milliseconds: 240),
                                curve: Curves.easeOut,
                              )
                          : null,
                      icon: const Icon(Icons.chevron_right_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
