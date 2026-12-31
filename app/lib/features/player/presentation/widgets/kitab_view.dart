import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../lessons/domain/entities/kitab.dart';
import '../../data/kitab_files.dart';
import 'kitab_ref.dart';
import 'scan_colors.dart';
import 'scan_page.dart';

/// One document per kitab, never released: opening a scan takes a moment, so each is
/// opened once and reused by all its lessons.
///
/// Loaded in one go: with progressive loading pdfrx reports the remaining pages
/// later and clears pages it has already drawn, which shows as a white blink.
final _refs = <String, PdfDocumentRef>{};

/// A downloaded kitab ([Kitab.isRemote]) only once [KitabFiles.has] it: see [KitabGate].
PdfDocumentRef kitabDocument(Kitab kitab) => _refs.putIfAbsent(kitab.asset, () {
  final ref = KitabRef(kitab.asset, file: kitab.isRemote ? KitabFiles.pathOf(kitab) : null);
  // The permanent listener matters: pdfrx forgets the document when the last listener
  // leaves, even with autoDispose off.
  ref.resolveListenable()
    ..addListener(() {})
    ..load();
  return ref;
});

/// Opens a kitab ahead of its first lesson, so the page is there at once.
/// One still to be downloaded is left alone.
void warmUpKitab(Kitab kitab) {
  if (KitabFiles.has(kitab)) kitabDocument(kitab);
}

/// The scanned kitab as a right-to-left book: swipe right for the next page.
/// Opens at [startPage] and shows only [firstPage]..[lastPage] (by default the whole kitab).
/// Give it a new key when the lesson changes.
///
/// - Zoom and move as in any PDF reader (see [ScanPage]).
/// - Tap the page: [onTap] (the lesson page toggles focus mode).
/// - [fitWidth] (landscape): the page fills the width and scrolls vertically; the first one opens
///   at the line where the Sheikh begins.
/// - [focus]: 0 → 1 as focus mode opens. At 1 only the page itself is left: no round
///   corners, padding or colour around it.
class KitabView extends StatefulWidget {
  const KitabView({
    super.key,
    required this.kitab,
    required this.startPage,
    this.openAt,
    required this.focus,
    this.firstPage = 1,
    this.lastPage,
    this.startLine,
    this.nextStart,
    this.onPageChanged,
    this.onTap,
    this.fitWidth = false,
  });

  final Kitab kitab;

  // Pages are 1-based PDF pages.
  final int startPage, firstPage;

  /// The page it opens at, when not [startPage] (a bookmark, or where the reader left off).
  final int? openAt;
  final int? lastPage;

  /// Where on [startPage] the Sheikh begins: marked beside the line.
  final ({double top, double bottom})? startLine;

  /// The next lesson begins on this lesson's last page: from its line ([top]) on the page is
  /// softened under a thin line, so the page that is shown twice is understood; down to [bottom]
  /// (the footnotes' rule) when given, else to the foot of the page.
  final ({int page, double top, double? bottom})? nextStart;

  final ValueChanged<int>? onPageChanged;
  final VoidCallback? onTap;
  final bool fitWidth;
  final Animation<double> focus;

  @override
  State<KitabView> createState() => KitabViewState();
}

class KitabViewState extends State<KitabView> {
  late final PageController _pages = PageController(initialPage: _current - widget.firstPage);
  late int _current = widget.openAt ?? widget.startPage;

  /// Where the finger took hold of the book, as an index.
  int _from = 0;
  late final _turning = _TurnPhysics(() => _from);

  @override
  void initState() {
    super.initState();
    warmUpKitab(widget.kitab);
  }

  /// [jump]: at once, as after the slider, which showed the page already.
  void goTo(int page, {bool jump = false}) {
    if (!_pages.hasClients || page == _current) return;
    final far = jump || (page - _current).abs() > 2; // animating across many scans renders them all
    final index = page - widget.firstPage;
    far
        ? _pages.jumpToPage(index)
        : _pages.animateToPage(index, duration: const Duration(milliseconds: 280), curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  /// The marks were measured on the whole scan; they are drawn on the part of it that is shown.
  Widget _page(BuildContext context, PdfDocument document, int number) {
    final p = AppPalette.of(context);
    final part = shownPart(document, number);
    double at(double y) => (y - part.top) / part.height;
    final start = switch (widget.startLine) {
      final line? when number == widget.startPage => (top: at(line.top), bottom: at(line.bottom)),
      _ => null,
    };
    final next = switch (widget.nextStart) {
      final next? when number == next.page => (
        page: number,
        top: at(next.top),
        bottom: next.bottom == null ? null : at(next.bottom!),
      ),
      _ => null,
    };
    return ScanPage(
      document: document,
      number: number,
      focus: widget.focus,
      fitWidth: widget.fitWidth,
      line: start?.top,
      onTap: widget.onTap,
      marks: _Marks.of(start: start, next: next, paper: ScanColors.paper(p)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return AnimatedBuilder(
      animation: widget.focus,
      builder: (context, child) =>
          ColoredBox(color: Color.lerp(p.canvas, ScanColors.paper(p), widget.focus.value)!, child: child),
      child: PdfDocumentViewBuilder(
        documentRef: kitabDocument(widget.kitab),
        builder: (context, document) {
          if (document == null) return const _LateSpinner();
          // Right-to-left like the printed book, whatever the interface language.
          return Directionality(
            textDirection: TextDirection.rtl,
            child: NotificationListener<ScrollStartNotification>(
              onNotification: (start) {
                if (start.dragDetails != null) _from = _pages.page!.round();
                return false;
              },
              child: PageView.builder(
                controller: _pages,
                physics: _turning,
                pageSnapping: false, // [_TurnPhysics] does it
                itemCount:
                    math.min(widget.lastPage ?? document.pages.length, document.pages.length) - widget.firstPage + 1,
                onPageChanged: (i) {
                  setState(() => _current = widget.firstPage + i);
                  widget.onPageChanged?.call(_current);
                },
                itemBuilder: (context, i) => _page(context, document, widget.firstPage + i),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Turns the page easily: a flick, or a slow drag over [_enough] of the page (Flutter's own wants
/// half of it), and it comes to rest sooner. Flicks right after each other each turn one.
class _TurnPhysics extends PageScrollPhysics {
  const _TurnPhysics(this.from, {super.parent});

  /// The page (an index) the finger took hold of.
  final int Function() from;

  static const _enough = .2;

  @override
  _TurnPhysics applyTo(ScrollPhysics? ancestor) => _TurnPhysics(from, parent: buildParent(ancestor));

  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(mass: .5, stiffness: 180, ratio: 1.1);

  @override
  Simulation? createBallisticSimulation(ScrollMetrics position, double velocity) {
    final width = position.viewportDimension, page = position.pixels / width, moved = page - from();
    final atRest = velocity == 0 && (page - page.round()).abs() < .001;
    if (position.outOfRange || atRest || moved.abs() > 1) return super.createBallisticSimulation(position, velocity);
    final on = switch (velocity) {
      > 0 => moved >= 0 ? 1 : 0,
      < 0 => moved <= 0 ? -1 : 0,
      _ => moved.abs() < _enough ? 0 : moved.sign.toInt(),
    };
    final to = ((from() + on) * width).clamp(position.minScrollExtent, position.maxScrollExtent);
    if (to == position.pixels) return null;
    return ScrollSpringSimulation(spring, position.pixels, to, velocity, tolerance: toleranceFor(position));
  }
}

/// The Sheikh begins on this line: it is softly tinted, as with a highlighter, and an arrow
/// stands in the margin. Always on the right, where an Arabic line starts. Where the next
/// lesson begins, the rest of the page is softened under a thin line.
class _Marks extends CustomPainter {
  const _Marks(this.start, this.next, this.paper);

  static _Marks? of({
    ({double top, double bottom})? start,
    ({int page, double top, double? bottom})? next,
    required Color paper,
  }) => start == null && next == null ? null : _Marks(start, next, paper);

  final ({double top, double bottom})? start;
  final ({int page, double top, double? bottom})? next;
  final Color paper;

  static const ink = Color(0xFF2F4E7A);

  @override
  void paint(Canvas canvas, Size size) {
    if (start case final line?) _start(canvas, size, line.top, line.bottom);
    if (next case final next?) _next(canvas, size, next.top, next.bottom);
  }

  /// A thin line with a dot in the margin; below it the page is a little softer, down to the
  /// footnotes' rule when there is one ([bottom]): those notes belong to this lesson and stay clear.
  /// No text: it would cover the words.
  void _next(Canvas canvas, Size size, double top, double? bottom) {
    final y = size.height * top - size.height * .006;
    final end = bottom == null ? size.height : size.height * bottom - size.height * .004;
    if (end > y) {
      canvas.drawRect(Rect.fromLTRB(0, y, size.width, end), Paint()..color = paper.withValues(alpha: .3));
    }
    final stroke = math.max(1.5, size.width * .004);
    canvas.drawLine(
      Offset(size.width * .015, y),
      Offset(size.width * .96, y),
      Paint()
        ..color = ink.withValues(alpha: .8)
        ..strokeWidth = stroke,
    );
    canvas.drawCircle(Offset(size.width * .98, y), stroke * 2.6, Paint()..color = ink);
  }

  void _start(Canvas canvas, Size size, double top, double bottom) {
    final y = size.height * (top + bottom) / 2, w = size.width * .02, x = size.width * .996;
    canvas.drawRRect(
      RRect.fromLTRBR(
        size.width * .015,
        size.height * top,
        size.width * .972,
        size.height * bottom,
        Radius.circular(size.width * .01),
      ),
      Paint()..color = ink.withValues(alpha: .16),
    );
    canvas.drawPath(
      Path()
        ..moveTo(x, y - w * .8)
        ..lineTo(x - w, y)
        ..lineTo(x, y + w * .8)
        ..close(),
      Paint()..color = ink,
    );
  }

  @override
  bool shouldRepaint(_Marks old) => old.start != start || old.next != next || old.paper != paper;
}

/// Only appears when the kitab is slow to open, so a quick opening never flashes it.
class _LateSpinner extends StatelessWidget {
  const _LateSpinner();

  @override
  Widget build(BuildContext context) => Center(
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 900),
      curve: const Interval(0.7, 1),
      builder: (context, opacity, child) => Opacity(opacity: opacity, child: child),
      child: const CircularProgressIndicator(),
    ),
  );
}
