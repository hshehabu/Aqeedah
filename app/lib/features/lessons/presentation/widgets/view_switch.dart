import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';

/// Covers | List: how the kitabs are shown. Both signs always stand there, and a light circle lies behind the one
/// that is on.
class ViewSwitch extends StatelessWidget {
  const ViewSwitch({super.key, required this.list, required this.onChanged});

  final bool list;
  final ValueChanged<bool> onChanged;

  static const _side = 44.0, _circle = 38.0;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Material(
      color: p.tonal,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          AnimatedPositionedDirectional(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            start: (list ? _side : 0) + (_side - _circle) / 2,
            top: (_side - _circle) / 2,
            width: _circle,
            height: _circle,
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: p.chosen),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (side, icon, label) in [
                (false, AppIcons.covers, t.showCovers),
                (true, AppIcons.list, t.showAsList),
              ])
                Semantics(
                  button: true,
                  selected: side == list,
                  child: Tooltip(
                    message: label,
                    child: InkResponse(
                      radius: _side / 2,
                      onTap: () => onChanged(side),
                      child: SizedBox.square(
                        dimension: _side,
                        child: Icon(icon, size: 20, color: side == list ? p.primary : p.muted),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
