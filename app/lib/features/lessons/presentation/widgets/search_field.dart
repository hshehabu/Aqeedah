import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/text_side.dart';
import '../../../../l10n/gen/app_localizations.dart';

/// Where a topic, a lesson or a page is asked for. A cross empties it again, and closes an empty one that can be
/// closed.
class SearchField extends StatelessWidget {
  const SearchField({
    super.key,
    required this.controller,
    this.focus,
    this.hint,
    this.onDone,
    this.onClose,
    this.inPanel = false,
  });

  final TextEditingController controller;
  final FocusNode? focus;

  /// What can be looked for, when not given.
  final String? hint;

  /// The key of the keyboard that searches.
  final VoidCallback? onDone;

  /// Puts the field away. Null: it always stays.
  final VoidCallback? onClose;

  /// On a card, not on the ground of the page: tinted, without a line around it.
  final bool inPanel;

  static double heightOf(BuildContext context) => math.max(50, MediaQuery.textScalerOf(context).scale(24) + 22);

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final hint = this.hint ?? AppLocalizations.of(context).searchHint;
    final style = TextStyle(fontSize: 16, height: 1.5, color: p.title);
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) => Container(
        height: heightOf(context),
        padding: EdgeInsetsDirectional.only(start: inPanel ? 14 : 16, end: 4),
        decoration: ShapeDecoration(
          color: inPanel ? p.selected : p.card,
          shape: StadiumBorder(side: inPanel ? BorderSide.none : BorderSide(color: p.track)),
        ),
        child: Row(
          children: [
            Icon(AppIcons.search, size: 20, color: p.muted),
            SizedBox(width: inPanel ? 8 : 10),
            Expanded(
              child: TextField(
                controller: controller,
                focusNode: focus,
                onSubmitted: (_) => onDone?.call(),
                textInputAction: TextInputAction.search,
                autocorrect: false,
                textDirection: controller.text.isEmpty ? null : sideOf(controller.text),
                style: style,
                cursorColor: p.primary,
                // A tap anywhere in the box writes in it.
                expands: true,
                maxLines: null,
                keyboardType: TextInputType.text,
                textAlignVertical: TextAlignVertical.center,
                decoration: InputDecoration(
                  isCollapsed: true,
                  border: InputBorder.none,
                  // Large letters: smaller rather than cut.
                  hint: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(hint, maxLines: 1, style: style.copyWith(color: p.muted)),
                  ),
                ),
              ),
            ),
            if (controller.text.isEmpty && onClose == null)
              const SizedBox(width: 12)
            else
              IconButton(
                tooltip: controller.text.isEmpty
                    ? MaterialLocalizations.of(context).closeButtonTooltip
                    : MaterialLocalizations.of(context).deleteButtonTooltip,
                iconSize: 20,
                color: p.muted,
                constraints: const BoxConstraints.tightFor(width: 44, height: 44),
                icon: const Icon(AppIcons.close),
                onPressed: controller.text.isEmpty ? onClose : controller.clear,
              ),
          ],
        ),
      ),
    );
  }
}
