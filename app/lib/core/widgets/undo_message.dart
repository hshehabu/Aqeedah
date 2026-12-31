import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/gen/app_localizations.dart';
import '../theme/app_icons.dart';
import '../theme/app_palette.dart';

/// Says what was just changed, with the way back, for [undoStays]. [lost]: there is no other way back, so it cannot be
/// missed by looking away: after [undoStaysLost] it waits for the next touch elsewhere, and only then goes away.
void showUndo(BuildContext context, String message, VoidCallback undo, {bool lost = false}) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          persist: true, // it closes itself, see below
          padding: const EdgeInsetsDirectional.only(start: 16, end: 8),
          content: _Undo(message, undo, lost),
        ),
      );

/// How long a message with "Undo" is there whatever is touched.
const undoStays = Duration(seconds: 5), undoStaysLost = Duration(seconds: 8);

class _Undo extends StatefulWidget {
  const _Undo(this.message, this.undo, this.lost);

  final String message;
  final VoidCallback undo;
  final bool lost;

  @override
  State<_Undo> createState() => _UndoState();
}

class _UndoState extends State<_Undo> {
  bool _waits = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.lost ? undoStaysLost : undoStays, () {
      if (!widget.lost) return _close();
      _waits = true;
      // Another page was opened meanwhile: it is not about that one.
      if (!(ModalRoute.of(context)?.isCurrent ?? true)) _close();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _close() => ScaffoldMessenger.of(context).hideCurrentSnackBar();

  @override
  Widget build(BuildContext context) {
    final on = AppPalette.of(context).onToast;
    return TapRegion(
      onTapOutside: (_) {
        if (_waits) _close();
      },
      child: Row(
        children: [
          Expanded(
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 14), child: Text(widget.message)),
          ),
          const SizedBox(width: 12),
          TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: on,
              backgroundColor: on.withValues(alpha: .16),
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: Theme.of(context).snackBarTheme.contentTextStyle?.copyWith(fontWeight: FontWeight.w600),
            ),
            icon: const Icon(AppIcons.undo, size: 20),
            label: Text(AppLocalizations.of(context).undo),
            onPressed: () {
              _close();
              widget.undo();
            },
          ),
        ],
      ),
    );
  }
}
