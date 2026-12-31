import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Things that belong together, on one card.
class SoftCard extends StatelessWidget {
  const SoftCard({super.key, required this.child});

  final Widget child;

  static const inset = 6.0;

  static BoxDecoration decoration(AppPalette p) =>
      BoxDecoration(color: p.card, borderRadius: BorderRadius.circular(AppPalette.cardRadius));

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: decoration(AppPalette.of(context)),
    child: Material(
      type: MaterialType.transparency,
      child: Padding(padding: const EdgeInsets.all(inset), child: child),
    ),
  );
}
