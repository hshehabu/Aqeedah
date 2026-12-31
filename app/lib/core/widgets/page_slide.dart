import 'package:flutter/cupertino.dart' show CupertinoPageTransition;
import 'package:flutter/material.dart';

/// Pages come in from the side and leave to it, in Arabic from the other one. The same movement
/// whether the app's own button, the phone's or a finger ([SwipeBack]) closes them: Android's own
/// builder shows another one for the phone's button.
class PageSlide extends PageTransitionsBuilder {
  const PageSlide();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 400);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => CupertinoPageTransition(
    primaryRouteAnimation: animation,
    secondaryRouteAnimation: secondaryAnimation,
    linearTransition: route.popGestureInProgress,
    child: child,
  );
}

/// Slid sideways anywhere, towards where it came from, the page follows the finger and closes: to
/// the right, or to the left in Arabic. For pages in which nothing else moves sideways.
class SwipeBack extends StatefulWidget {
  const SwipeBack({super.key, required this.child});

  final Widget child;

  @override
  State<SwipeBack> createState() => _SwipeBackState();
}

class _SwipeBackState extends State<SwipeBack> {
  /// While a finger has hold of it.
  PageRoute<Object?>? _route;

  /// How far it has gone, as a share of the width.
  double _gone = 0;

  /// 1 when the way back is to the right.
  int get _way => Directionality.of(context) == TextDirection.ltr ? 1 : -1;
  double get _width => context.size?.width ?? 1;

  void _start(DragStartDetails _) {
    if (ModalRoute.of(context) case final PageRoute<Object?> route when route.isCurrent && route.popGestureEnabled) {
      _gone = 0;
      _route = route..handleStartBackGesture(progress: 1);
    }
  }

  void _move(DragUpdateDetails drag) {
    if (_route == null) return;
    _gone = (_gone + _way * drag.primaryDelta! / _width).clamp(0, 1);
    _route!.handleUpdateBackGestureProgress(progress: 1 - _gone);
  }

  void _end(double velocity) {
    final route = _route;
    if (route == null) return;
    _route = null;
    // A flick decides, else whether it is more than a third gone.
    final speed = _way * velocity / _width;
    final leaves = speed.abs() > 1 ? speed > 0 : _gone > .35;
    if (!leaves || !route.isCurrent) return route.handleCancelBackGesture();
    // On from where the finger left it; the route's own way of finishing would begin again.
    final navigator = route.navigator!, animation = route.animation!;
    navigator.pop();
    if (!animation.isAnimating) return navigator.didStopUserGesture();
    void done(AnimationStatus _) {
      animation.removeStatusListener(done);
      navigator.didStopUserGesture();
    }

    animation.addStatusListener(done);
  }

  @override
  void dispose() {
    // Closed another way with the finger still down.
    if (_route case final route?) {
      final navigator = route.navigator;
      WidgetsBinding.instance.addPostFrameCallback((_) => navigator?.didStopUserGesture());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onHorizontalDragStart: _start,
    onHorizontalDragUpdate: _move,
    onHorizontalDragEnd: (d) => _end(d.primaryVelocity ?? 0),
    onHorizontalDragCancel: () => _end(0),
    child: widget.child,
  );
}
