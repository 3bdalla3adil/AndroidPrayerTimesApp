import 'package:flutter/cupertino.dart';

/// Visual tokens for the traditional Madinah-style Mushaf reading surface.
/// Keep these separate from the application theme: the reader should feel
/// like a printed book, not like another dashboard card.
class MushafTheme {
  const MushafTheme._();

  static const paper = Color(0xFFF7F1E5);
  static const ink = Color(0xFF28251F);
  static const olive = Color(0xFF65704F);
  static const gold = Color(0xFFB99A58);
  static const border = Color(0xFFD1C3A5);
  static const darkPaper = Color(0xFF292923);
  static const darkInk = Color(0xFFF1EBDD);
  static const darkOlive = Color(0xFFC8BE9E);
  static const darkBorder = Color(0xFF756D58);

  static const maxPageWidth = 620.0;
  static const minHorizontalInset = 8.0;
  static const contentHorizontalPadding = 16.0;
}

/// A restrained double-rule frame that gives the rendered ayah text a
/// traditional Mushaf page presence while keeping the words dominant.
class MushafPageFrame extends StatelessWidget {
  const MushafPageFrame({
    super.key,
    required this.dark,
    required this.child,
  });

  final bool dark;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final paper = dark ? MushafTheme.darkPaper : MushafTheme.paper;
    final rule = dark ? MushafTheme.darkBorder : MushafTheme.border;
    final ornament = dark ? MushafTheme.darkOlive : MushafTheme.olive;

    return ColoredBox(
      color: paper,
      child: Center(
        child: ConstrainedBox(
          key: const ValueKey('mushaf-page-width-constraint'),
          constraints: const BoxConstraints(maxWidth: MushafTheme.maxPageWidth),
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(
              horizontal: MushafTheme.minHorizontalInset,
              vertical: 6,
            ),
            padding: const EdgeInsets.fromLTRB(
              MushafTheme.contentHorizontalPadding,
              16,
              MushafTheme.contentHorizontalPadding,
              12,
            ),
            decoration: BoxDecoration(
              color: paper,
              border: Border.all(color: rule, width: 1.1),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF392F1E).withValues(alpha: dark ? 0 : .07),
                  blurRadius: 9,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(color: ornament.withValues(alpha: .32), width: .55),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 6),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
