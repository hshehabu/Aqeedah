import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// An icon with its name under it, so it needs no guessing. [on]: it is at work.
class LabelledAction extends StatelessWidget {
  const LabelledAction({super.key, required this.icon, required this.label, this.on = false, this.onTap});

  final Widget icon;
  final String label;
  final bool on;

  /// Null inside a button that already takes the tap.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final content = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 52,
          height: 32,
          alignment: Alignment.center,
          decoration: ShapeDecoration(shape: const StadiumBorder(), color: on ? p.tonal : null),
          child: IconTheme.merge(
            data: IconThemeData(size: 22, color: p.primary),
            child: DefaultTextStyle.merge(
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.primary),
              child: FittedBox(fit: BoxFit.scaleDown, child: icon),
            ),
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3), // from the one beside it
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(fontSize: 14, height: 20 / 14, color: p.muted),
            ),
          ),
        ),
      ],
    );
    if (onTap == null) return content;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(16), child: content);
  }
}
