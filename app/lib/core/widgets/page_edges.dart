import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// From the side of the screen to what stands on it, the same on both sides and clear of the
/// camera. [maxWidth]: on a wide screen the content keeps to the middle.
double pageEdge(BuildContext context, {double maxWidth = double.infinity}) {
  final padding = MediaQuery.paddingOf(context);
  final cutOut = math.max(padding.left, padding.right);
  return math.max(cutOut == 0 ? 20 : cutOut + 12, (MediaQuery.sizeOf(context).width - maxWidth) / 2);
}

/// How wide a list may get and still be read across.
const listWidth = 640.0;

/// A phone on its side: every bit of height counts.
bool isLow(BuildContext context) => MediaQuery.sizeOf(context).height < 500;

/// Around a scrolling list that does not reach the sides of the screen (with [Clip.none]): it is cut
/// at the top and bottom only.
class OpenSides extends StatelessWidget {
  const OpenSides({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(clipper: const _Sides(), child: child);
}

class _Sides extends CustomClipper<Rect> {
  const _Sides();

  @override
  Rect getClip(Size size) => Rect.fromLTRB(-40, 0, size.width + 40, size.height);

  @override
  bool shouldReclip(_Sides old) => false;
}
