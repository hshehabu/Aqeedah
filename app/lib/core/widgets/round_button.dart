import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_palette.dart';

/// A light circle with an icon, for the corners of a page; [filled] for the one thing to do there.
class RoundButton extends StatelessWidget {
  const RoundButton({super.key, required this.label, required this.onTap, required this.child, this.filled = false});

  /// Said when it is held, and read out.
  final String label;
  final VoidCallback onTap;
  final Widget child;
  final bool filled;

  static const size = 44.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Tooltip(
      message: label,
      child: Material(
        color: filled ? p.primary : p.card,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: IconTheme.merge(
              data: IconThemeData(size: 22, color: filled ? p.onPrimary : p.title),
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}

/// Back to the page before; the arrow points right in Arabic.
class SoftBackButton extends StatelessWidget {
  const SoftBackButton({super.key});

  @override
  Widget build(BuildContext context) => RoundButton(
    label: MaterialLocalizations.of(context).backButtonTooltip,
    onTap: () => Navigator.maybePop(context),
    child: const Icon(AppIcons.back),
  );
}
