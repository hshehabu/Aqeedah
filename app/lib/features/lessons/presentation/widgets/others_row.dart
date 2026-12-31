import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/widgets/page_edges.dart';
import '../../domain/entities/lesson.dart';
import 'other_card.dart';

/// The other kitabs that were begun, each on a small card, the one played last first. When there are more than fit they
/// are swiped to the side, and a part of the next one is always in sight.
class OthersRow extends StatefulWidget {
  const OthersRow(this.lessons, {super.key});

  /// The one to go on with in each kitab, that of the kitab played last first.
  final List<Lesson> lessons;

  static const _gap = 10.0, _least = 214.0;

  /// How wide each of [count] cards is, on a screen of [width] with [side] left free on both sides, when their names
  /// need cards of [needed]: small ones, so that much of the next one is seen, but wide enough for the longest name.
  static double widthOf(double width, double side, int count, double needed) {
    final cover = math.min(64.0, width * .2);
    // The widest: only the cover of the next one looks in.
    final whole = width - side - math.min(90, width * .2);
    final most = whole / math.max(1, whole ~/ (math.max(_least, needed) + _gap)) - _gap;
    final least = math.max(most * .75, math.min(needed, most));
    // All of them beside each other, from edge to edge.
    final each = (width - 2 * side + _gap) / count - _gap;
    if (each >= least) return each;
    for (var card = least; card < most; card++) {
      // Neither a sliver of the next one nor nearly all of it: it has to be plain that there is more.
      final next = (width - side) % (card + _gap);
      if (next >= cover && next <= card * .85) return card;
    }
    return most;
  }

  @override
  State<OthersRow> createState() => _OthersRowState();
}

class _OthersRowState extends State<OthersRow> with SingleTickerProviderStateMixin {
  late final _arrival = AnimationController(vsync: this, duration: const Duration(milliseconds: 450), value: 1);

  /// From the beginning of a card to that of the next one.
  double _step = 1;

  /// How often other kitabs came, or the same in another order.
  int _changes = 0;

  @override
  void didUpdateWidget(OthersRow old) {
    super.didUpdateWidget(old);
    // The one that is played went up to the big card, and another took its place under the finger: it fades in, and
    // until it is there a second tap does not start it by mistake.
    List<int> kutub(OthersRow row) => [for (final lesson in row.lessons) lesson.kitab.number];
    if (listEquals(kutub(old), kutub(widget))) return;
    _changes++;
    _arrival.forward(from: 0);
  }

  @override
  void dispose() {
    _arrival.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final side = pageEdge(context);
    final needed = widget.lessons.map((lesson) => OtherCard.needed(context, lesson)).reduce(math.max);
    final width = OthersRow.widthOf(MediaQuery.sizeOf(context).width, side, widget.lessons.length, needed);
    _step = width + OthersRow._gap;
    return AnimatedBuilder(
      animation: _arrival,
      builder: (_, row) => IgnorePointer(
        ignoring: _arrival.isAnimating,
        child: Opacity(opacity: Curves.easeOut.transform(_arrival.value), child: row),
      ),
      child: SingleChildScrollView(
        // Seen from the beginning again.
        key: ValueKey(_changes),
        scrollDirection: Axis.horizontal,
        physics: _ToCards(() => _step),
        padding: EdgeInsets.symmetric(horizontal: side),
        // All as high as the highest.
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: OthersRow._gap,
            children: [
              for (final lesson in widget.lessons)
                SizedBox(
                  key: ValueKey(lesson.kitab.number),
                  width: width,
                  child: OtherCard(lesson, width: width),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Comes to rest where a card begins, [step] after [step]; asked each time, for it changes when the phone is turned.
class _ToCards extends ScrollPhysics {
  const _ToCards(this.step, {super.parent});

  final ValueGetter<double> step;

  @override
  _ToCards applyTo(ScrollPhysics? ancestor) => _ToCards(step, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final free = super.createBallisticSimulation(position, velocity);
    if (position.outOfRange) return free;
    final step = this.step();
    // Where the swipe would have ended, but at least the next card in its direction.
    final from = position.pixels / step, end = (free?.x(double.infinity) ?? position.pixels) / step;
    final slow = velocity.abs() < toleranceFor(position).velocity;
    final card = slow
        ? from.round()
        : velocity > 0
        ? math.max(end.round(), from.floor() + 1)
        : math.min(end.round(), from.ceil() - 1);
    var to = (card * step).clamp(position.minScrollExtent, position.maxScrollExtent);
    // The end of the row is a place to rest as well, though no card begins there.
    final toEnd = position.maxScrollExtent - position.pixels;
    if (slow && toEnd < (to - position.pixels).abs()) to = position.maxScrollExtent;
    if ((to - position.pixels).abs() < toleranceFor(position).distance) return null;
    return ScrollSpringSimulation(spring, position.pixels, to, velocity, tolerance: toleranceFor(position));
  }
}
