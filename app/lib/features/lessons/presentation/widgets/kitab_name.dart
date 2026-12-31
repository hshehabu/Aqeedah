import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/arabic_text.dart';
import '../../domain/entities/kitab.dart';

/// The name of a kitab in the language of the app: its cover shows the Arabic one already. In Arabic
/// in the hand of the printed books, else in the letters of everything around it.
class KitabName extends StatelessWidget {
  const KitabName(
    this.kitab, {
    super.key,
    this.lesson,
    required this.size,
    required this.height,
    this.bold = true,
    this.color,
    this.align,
    this.maxLines,
  });

  final Kitab kitab;

  /// The number of a lesson, after the name and never alone on a line.
  final int? lesson;

  /// The letters and the line, both in logical pixels, as for [ArabicText].
  final double size, height;
  final bool bold;
  final Color? color;
  final TextAlign? align;

  /// On one line a long name is shown whole, only smaller.
  final int? maxLines;

  static String of(BuildContext context, Kitab kitab) =>
      unbroken(kitab.nameIn(Localizations.localeOf(context).languageCode));

  /// A new line begins with a word, not after the hyphen of "al-Barbahari".
  static String unbroken(String name) => name.replaceAll('-', '-$_joined');
  static const _joined = '\u2060';

  static bool _inArabic(String name, Kitab kitab) => name == kitab.nameIn('ar');

  @override
  Widget build(BuildContext context) => maxLines == 1
      ? FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: _name(context))
      : _name(context);

  Widget _name(BuildContext context) {
    final name = of(context, kitab), whole = lesson == null ? name : '$name\u00A0$lesson';
    if (_inArabic(name, kitab)) {
      return ArabicText(whole, size: size, height: height, bold: bold, color: color, align: align, maxLines: maxLines);
    }
    return Text(
      whole,
      semanticsLabel: whole.replaceAll(_joined, ''),
      textAlign: align,
      maxLines: maxLines,
      overflow: maxLines == null ? null : TextOverflow.ellipsis,
      style: _styleOf(size, height, bold).copyWith(color: color ?? AppPalette.of(context).title),
    );
  }

  static TextStyle _styleOf(double size, double height, bool bold) => TextStyle(
    fontSize: size * .94,
    height: height / (size * .94),
    fontWeight: bold ? FontWeight.w600 : FontWeight.w400,
  );

  /// How high the name stands in [width].
  static double heightIn(
    BuildContext context,
    Kitab kitab, {
    required double width,
    required double size,
    required double height,
  }) {
    final name = _painted(context, kitab, size, height)..layout(maxWidth: width);
    final high = name.height;
    name.dispose();
    return high;
  }

  /// How wide the name has to be to stand on at most [lines] lines, with no word broken.
  static double widthIn(
    BuildContext context,
    Kitab kitab, {
    required int lines,
    required double size,
    required double height,
  }) {
    final name = _painted(context, kitab, size, height)..layout();
    var least = name.minIntrinsicWidth, enough = name.width;
    bool fits(double width) => (name..layout(maxWidth: width)).computeLineMetrics().length <= lines;
    if (fits(least)) enough = least;
    while (enough - least > 1) {
      final middle = (least + enough) / 2;
      fits(middle) ? enough = middle : least = middle;
    }
    name.dispose();
    return enough.ceilToDouble() + 1;
  }

  /// On one line where a little is enough, else on two.
  static const oneOrTwoLines = [(1.0, 1), (.95, 1), (.9, 1), (1.0, 2), (.9, 2)];
  static const upToThreeLines = [(1.0, 3), (.9, 3), (.8, 3)];

  /// By how much [size] and [height] shrink for the name to stand in [width]: the first of [steps] (how much, and on
  /// how many lines) that is enough; very large letters take as many lines as they need. No word is ever broken.
  static double shrinkIn(
    BuildContext context,
    Kitab kitab, {
    required double width,
    required double size,
    required double height,
    List<(double, int)> steps = oneOrTwoLines,
  }) {
    // Without a limit: within one a word that is too long would already be broken.
    double longestWord(TextPainter name) => (name..layout()).minIntrinsicWidth;
    for (final (scale, lines) in steps) {
      final name = _painted(context, kitab, size * scale, height * scale);
      final fits = longestWord(name) <= width && (name..layout(maxWidth: width)).computeLineMetrics().length <= lines;
      name.dispose();
      if (fits) return scale;
    }
    // Measured each time and not worked out: a word a hair too wide would be broken, and a phone may enlarge small
    // letters more than big ones.
    for (var scale = .8; ; scale *= .97) {
      final name = _painted(context, kitab, size * scale, height * scale), word = longestWord(name);
      name.dispose();
      if (word <= width || scale < .3) return scale;
    }
  }

  static TextPainter _painted(BuildContext context, Kitab kitab, double size, double height) {
    final name = of(context, kitab), arabic = _inArabic(name, kitab);
    final style = arabic ? ArabicText.styleOf(size, height) : _styleOf(size, height, true);
    return TextPainter(
      text: TextSpan(text: name, style: DefaultTextStyle.of(context).style.merge(style)),
      textDirection: arabic ? TextDirection.rtl : Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    );
  }
}
