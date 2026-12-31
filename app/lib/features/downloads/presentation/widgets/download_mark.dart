import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';

/// How much of a lesson is on the phone: an arrow, a ring that fills, and beside the word
/// "downloaded" a filled circle with the arrow. Never a tick: that is for a lesson that was heard.
class DownloadMark extends StatelessWidget {
  const DownloadMark({super.key, this.fraction = 0, this.active = false, this.quiet = false});

  /// It is on the phone.
  const DownloadMark.done({super.key}) : fraction = null, active = false, quiet = false;

  /// From 0 to 1; null when all of it is here.
  final double? fraction;

  /// Bytes are arriving: a tap stops them.
  final bool active;

  /// In a list, where there are many: smaller, so that they do not outshine the lesson to study.
  final bool quiet;

  static const _size = 22.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final color = active || !quiet ? p.primary : p.icon;
    final fraction = this.fraction;
    if (fraction == null) {
      return Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: p.primary),
        child: Icon(Icons.arrow_downward_rounded, size: 14, color: p.onPrimary),
      );
    }
    if (fraction == 0) return Icon(AppIcons.download, size: quiet ? 20 : _size, color: color);
    return Stack(
      alignment: Alignment.center,
      children: [
        SizedBox.square(
          dimension: _size,
          child: CircularProgressIndicator(value: fraction, strokeWidth: 2.2, color: color, backgroundColor: p.track),
        ),
        Icon(active ? AppIcons.close : AppIcons.download, size: 12, color: color),
      ],
    );
  }
}
