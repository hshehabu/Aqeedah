import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// What scrolls away under the header of a page fades out there instead of being cut. Nothing is veiled
/// while the page stands at its beginning.
class FadingTop extends StatefulWidget {
  const FadingTop({super.key, this.height = 16, required this.child});

  final double height;
  final Widget child;

  @override
  State<FadingTop> createState() => _FadingTopState();
}

class _FadingTopState extends State<FadingTop> {
  /// 0 at the beginning, 1 once a [FadingTop.height] is scrolled away.
  final _veil = ValueNotifier(0.0);

  @override
  void dispose() {
    _veil.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification n) {
    if (n.depth == 0 && n.metrics.axis == Axis.vertical && widget.height > 0) {
      _veil.value = (n.metrics.pixels / widget.height).clamp(0, 1);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final canvas = AppPalette.of(context).canvas;
    return Stack(
      fit: StackFit.expand,
      children: [
        NotificationListener<ScrollNotification>(onNotification: _onScroll, child: widget.child),
        Align(
          alignment: Alignment.topCenter,
          child: IgnorePointer(
            child: ValueListenableBuilder(
              valueListenable: _veil,
              builder: (_, veil, _) => Container(
                height: widget.height,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      canvas.withValues(alpha: veil),
                      canvas.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
