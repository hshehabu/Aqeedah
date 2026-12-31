import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/entities/kitab.dart';
import 'kitab_card.dart';
import 'kitab_row.dart';

/// The covers in rows, each as high as its longest title, or a [list] of lines. A long press lifts a kitab to put
/// it elsewhere, like the icons on the phone's own home screen: the others make room, and the page scrolls when it
/// is held at its edge.
class KitabShelf extends StatefulWidget {
  const KitabShelf({
    super.key,
    required this.books,
    required this.columns,
    required this.gap,
    required this.onArranged,
    this.list = false,
  });

  final List<KitabLessons> books;
  final int columns;
  final double gap;

  /// The numbers of the kitabs in their new order.
  final ValueChanged<List<int>> onArranged;
  final bool list;

  @override
  State<KitabShelf> createState() => _KitabShelfState();
}

class _KitabShelfState extends State<KitabShelf> {
  final _shelf = GlobalKey();

  /// While a kitab is lifted: which one, the order it makes, and where the finger is.
  int? _lifted;
  List<int> _order = const [];
  Offset _finger = Offset.zero;
  EdgeDraggingAutoScroller? _scroller;

  /// The books came in another order (back to the order of study): they glide there. Not when the phone is turned.
  bool _rearranged = false;

  static List<int> _numbers(List<KitabLessons> books) => [for (final b in books) b.kitab.number];

  @override
  void didUpdateWidget(KitabShelf old) {
    super.didUpdateWidget(old);
    _rearranged = !listEquals(_numbers(old.books), _numbers(widget.books));
  }

  RenderWrap get _wrap => _shelf.currentContext!.findRenderObject()! as RenderWrap;

  List<_RenderGlide> get _places => [
    for (var child = _wrap.firstChild; child != null; child = _wrap.childAfter(child)) child as _RenderGlide,
  ];

  void _lift(int kitab) => setState(() {
    _lifted = kitab;
    _order = _numbers(widget.books);
  });

  void _move() {
    final at = _wrap.globalToLocal(_finger), places = _places;
    var to = places.indexWhere((p) => p.place.contains(at));
    if (to < 0) {
      // The empty space after the last one, or under it.
      final last = places.last.place, rtl = Directionality.of(context) == TextDirection.rtl;
      final after = at.dy > last.top && (rtl ? at.dx < last.left : at.dx > last.right);
      if (!after && at.dy < last.bottom) return;
      to = places.length - 1;
    }
    if (_order[to] == _lifted) return;
    setState(
      () => _order
        ..remove(_lifted)
        ..insert(to, _lifted!),
    );
  }

  void _scrollAtEdge() {
    _scroller ??= EdgeDraggingAutoScroller(
      Scrollable.of(context),
      velocityScalar: 30,
      onScrollViewScrolled: () {
        if (_lifted == null) return;
        _move();
        _scrollAtEdge();
      },
    );
    _scroller!.startAutoScrollIfNecessary(Rect.fromCenter(center: _finger, width: 1, height: 160));
  }

  void _put(Offset from) {
    _scroller?.stopAutoScroll();
    _places[_order.indexOf(_lifted!)].glideFrom(_wrap.globalToLocal(from));
    final order = _order, moved = !listEquals(order, _numbers(widget.books));
    setState(() => _lifted = null);
    if (moved) widget.onArranged(order);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = (box.maxWidth - widget.gap * (widget.columns - 1)) / widget.columns;
        final byNumber = {for (final b in widget.books) b.kitab.number: b};
        final order = _lifted == null ? _numbers(widget.books) : _order;
        final cards = [
          if (widget.list)
            for (final n in order) KitabRow(book: byNumber[n]!, width: width)
          else
            for (var i = 0; i < order.length; i += widget.columns)
              ..._besideEachOther([for (final n in order.skip(i).take(widget.columns)) byNumber[n]!], width),
        ];
        return Wrap(
          key: _shelf,
          spacing: widget.gap,
          runSpacing: widget.list ? 8 : widget.gap,
          children: [
            for (final (i, n) in order.indexed)
              _Glide(
                key: ValueKey(n),
                on: _lifted != null || _rearranged,
                child: SizedBox(width: width, child: _movable(n, cards[i], width)),
              ),
          ],
        );
      },
    );
  }

  /// Equally high.
  List<Widget> _besideEachOther(List<KitabLessons> books, double width) {
    final nameHeight = KitabCard.nameHeightOf(context, books, width);
    return [for (final book in books) KitabCard(book: book, width: width, nameHeight: nameHeight)];
  }

  Widget _movable(int number, Widget card, double width) {
    return LongPressDraggable<int>(
      data: number,
      maxSimultaneousDrags: 1,
      feedback: _Lifted(
        width: width,
        by: widget.list ? 1.02 : 1.04,
        radius: widget.list ? KitabRow.radius : KitabCard.radius,
        child: card,
      ),
      onDragStarted: () => _lift(number),
      onDragUpdate: (d) {
        _finger = d.globalPosition;
        _move();
        _scrollAtEdge();
      },
      onDragEnd: (d) => _put(d.offset),
      child: AnimatedOpacity(
        opacity: _lifted == number ? .25 : 1,
        duration: Duration(milliseconds: _lifted == number ? 120 : 0),
        child: card,
      ),
    );
  }
}

/// The card or the line under the finger, a little bigger.
class _Lifted extends StatelessWidget {
  const _Lifted({required this.width, required this.by, required this.radius, required this.child});

  final double width, by, radius;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 1.0, end: by),
    duration: const Duration(milliseconds: 160),
    curve: Curves.easeOut,
    builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
    child: Container(
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppPalette.of(context).liftShadow,
      ),
      child: child,
    ),
  );
}

/// Shows its child on the way to a new place instead of jumping there.
class _Glide extends StatefulWidget {
  const _Glide({super.key, required this.on, required this.child});

  final bool on;
  final Widget child;

  @override
  State<_Glide> createState() => _GlideState();
}

class _GlideState extends State<_Glide> with SingleTickerProviderStateMixin {
  late final _way = AnimationController(vsync: this, duration: const Duration(milliseconds: 240), value: 1);

  @override
  void dispose() {
    _way.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _GlideBox(way: _way, on: widget.on, child: widget.child);
}

class _GlideBox extends SingleChildRenderObjectWidget {
  const _GlideBox({required this.way, required this.on, required super.child});

  final AnimationController way;
  final bool on;

  @override
  RenderObject createRenderObject(BuildContext context) => _RenderGlide(way, on);

  @override
  void updateRenderObject(BuildContext context, _RenderGlide renderObject) => renderObject.on = on;
}

class _RenderGlide extends RenderProxyBox {
  _RenderGlide(this._way, this.on);

  final AnimationController _way;
  bool on;

  /// Its place at the last painting, and how far from it the way began.
  Offset? _at;
  Offset _from = Offset.zero;

  /// The way starts after this frame, which still shows the beginning of it.
  bool _waiting = false;

  Offset get _offset => (parentData! as BoxParentData).offset;

  /// In the shelf's own measure.
  Rect get place => _offset & size;

  Offset get _shift => _waiting ? _from : _from * (1 - Curves.easeOutCubic.transform(_way.value));

  /// Goes to its place from [start].
  void glideFrom(Offset start) {
    _begin(start - _offset);
    _at = _offset;
    markNeedsPaint();
  }

  void _begin(Offset from) {
    _from = from;
    if (_waiting) return;
    _waiting = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _waiting = false;
      if (attached) _way.forward(from: 0);
    });
  }

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _way.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _way.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_at case final before? when on && before != _offset) _begin(before + _shift - _offset);
    _at = _offset;
    super.paint(context, offset + _shift);
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    super.applyPaintTransform(child, transform);
    transform.translateByDouble(_shift.dx, _shift.dy, 0, 1);
  }
}
