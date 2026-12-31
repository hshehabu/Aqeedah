import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'page_edges.dart';

/// A sheet from below: as high as [child], which scrolls when there is no room for it, over the keyboard,
/// and in the middle of the screen, whichever side has the camera.
Future<T?> showAppSheet<T>(BuildContext context, Widget child, {double maxWidth = listWidth, double side = 24}) {
  final media = MediaQuery.of(context);
  final cutOut = math.max(media.padding.left, media.padding.right);
  return showModalBottomSheet<T>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    constraints: BoxConstraints(
      maxWidth: math.min(maxWidth, media.size.width - 2 * cutOut),
      maxHeight: media.size.height - media.padding.top,
    ),
    builder: (context) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        left: false,
        right: false,
        top: false,
        child: SingleChildScrollView(padding: EdgeInsets.fromLTRB(side, 0, side, 16), child: child),
      ),
    ),
  );
}
