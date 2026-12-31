import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// Shows a black-on-white page in the colours of the theme: light letters on the night
/// background, or a soft black on the paper of the cards, never bright white.
class ScanColors extends StatelessWidget {
  const ScanColors({super.key, required this.child});

  final Widget child;

  /// The colour the white of the page turns into.
  static Color paper(AppPalette p) => p.card;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return ColorFiltered(colorFilter: p.brightness == Brightness.dark ? _night(p) : _day(p), child: child);
  }

  /// White becomes the paper, and black [_soft] of it.
  static ColorFilter _day(AppPalette p) {
    final paper = ScanColors.paper(p);
    List<double> row(int channel, double to) => [
      for (var i = 0; i < 3; i++) i == channel ? to * (1 - _soft) : 0,
      0,
      to * _soft * 255,
    ];
    return ColorFilter.matrix([
      ...row(0, paper.r),
      ...row(1, paper.g),
      ...row(2, paper.b),
      0, 0, 0, 1, 0, //
    ]);
  }

  static const _soft = .08;

  /// Turns light and dark around but keeps the hue (red headings stay red), then sets
  /// white to the paper and black to the ink of the theme.
  static ColorFilter _night(AppPalette p) {
    final paper = ScanColors.paper(p), ink = p.body;
    const light = [0.2126, 0.7152, 0.0722];
    List<double> row(int channel, double from, double to) => [
      // turned = colour + 1 - 2 * lightness; then from the paper to the ink
      for (var i = 0; i < 3; i++) (to - from) * ((i == channel ? 1 : 0) - 2 * light[i]),
      0,
      (from + (to - from)) * 255,
    ];
    return ColorFilter.matrix([
      ...row(0, paper.r, ink.r),
      ...row(1, paper.g, ink.g),
      ...row(2, paper.b, ink.b),
      0, 0, 0, 1, 0, //
    ]);
  }
}
