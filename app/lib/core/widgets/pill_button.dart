import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// The one thing to do here: wide and filled.
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, required this.onTap, this.icon});

  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.primary,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: _Label(
          height: 56,
          icon: icon,
          iconSize: 22,
          gap: 10,
          label: label,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: p.onPrimary),
        ),
      ),
    );
  }
}

/// A quieter one beside it. [mark] takes the place of the icon, [child] of the icon and the label.
class TonalPill extends StatelessWidget {
  const TonalPill({super.key, this.label = '', this.icon, this.mark, this.onTap, this.child, this.onGround = false});

  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final Widget? mark, child;

  /// On the ground of the page, not on a card: as light as a card itself.
  final bool onGround;

  static const height = 48.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: onGround ? p.card : p.tonal,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: child == null
            ? _Label(
                height: height,
                icon: icon,
                mark: mark,
                iconSize: 20,
                gap: 8,
                label: label,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.primary),
              )
            : SizedBox(height: height, child: child),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({
    required this.height,
    required this.icon,
    required this.iconSize,
    required this.gap,
    required this.label,
    required this.style,
    this.mark,
  });

  final double height, iconSize, gap;
  final IconData? icon;
  final Widget? mark;
  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Center(
        // A long label shrinks a little instead of being cut.
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null || mark != null) ...[
                mark ?? Icon(icon, size: iconSize, color: style.color),
                SizedBox(width: gap),
              ],
              Text(label, maxLines: 1, style: style),
            ],
          ),
        ),
      ),
    ),
  );
}
