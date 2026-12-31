import 'package:flutter/material.dart';

import '../config/app_config.dart';
import '../theme/app_palette.dart';

/// The name of a topic, Arabic in every language, or of a kitab in Arabic: it stands on the side where the
/// interface begins, and a long one is cut at its own end. Its lines begin under each other on the right,
/// also where the whole of it stands on the left.
class ArabicText extends StatelessWidget {
  const ArabicText(
    this.text, {
    super.key,
    required this.size,
    required this.height,
    this.bold = true,
    this.color,
    this.align,
    this.maxLines,
  });

  /// Its letters are smaller than those of other fonts at the same size.
  static const _larger = 1.2;

  final String text;

  /// The letters and the line, both in logical pixels.
  final double size, height;
  final bool bold;
  final Color? color;
  final TextAlign? align;
  final int? maxLines;

  @override
  Widget build(BuildContext context) => align != null || Directionality.of(context) == TextDirection.rtl
      ? _text(context)
      // Only as wide as its longest line.
      : Align(alignment: Alignment.centerLeft, widthFactor: 1, heightFactor: 1, child: _text(context));

  Widget _text(BuildContext context) => Text(
    text,
    textDirection: TextDirection.rtl,
    textAlign: align ?? TextAlign.right,
    textWidthBasis: TextWidthBasis.longestLine,
    maxLines: maxLines,
    overflow: maxLines == null ? null : TextOverflow.ellipsis,
    style: styleOf(size, height, bold: bold).copyWith(color: color ?? AppPalette.of(context).title),
  );

  static TextStyle styleOf(double size, double height, {bool bold = true}) => TextStyle(
    fontFamily: UiFonts.classical,
    fontSize: size * _larger,
    height: height / (size * _larger),
    leadingDistribution: TextLeadingDistribution.even,
    fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
  );
}
