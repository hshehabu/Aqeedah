import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../l10n/gen/app_localizations.dart';
import 'page_number_sheet.dart';
import 'player_panel.dart';
import 'scan_colors.dart';
import 'scan_page.dart';
import 'scan_pictures.dart';

/// A slider over all the pages. It runs from right to left, like the book, in every
/// language. While it is dragged [target] holds the page under the thumb, which [PageScrub]
/// shows in the place of the kitab; the kitab itself moves there on release. In a thick book a thumb cannot
/// hit one page: a tap on the number asks for it.
class PageSlider extends StatelessWidget {
  const PageSlider({
    super.key,
    required this.page,
    required this.target,
    required this.count,
    required this.onGo,
    this.first = 1,
    this.offset = 0,
  });

  final ValueNotifier<int> page;
  final ValueNotifier<int?> target;

  /// The first page and the last ([count]).
  final int first, count;
  final ValueChanged<int> onGo;

  /// Printed number minus page of the file, as in Kitab.pageOffset.
  final int offset;

  String label(int page) => '${page + offset}';

  Future<void> _ask(BuildContext context) async {
    final printed = await askPageNumber(context, first: math.max(1, first + offset), last: count + offset);
    if (printed == null) return;
    page.value = printed - offset;
    onGo(printed - offset);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget number(int page, {bool current = false}) => SizedBox(
      width: 52,
      child: Text(
        label(page),
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          fontWeight: current ? FontWeight.w600 : FontWeight.w400,
          color: current ? p.title : p.muted,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );

    final low = isLow(context);
    return BottomPanel(
      maxWidth: low ? double.infinity : 560,
      padding: low ? const EdgeInsets.fromLTRB(4, 4, 4, 4) : const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: ListenableBuilder(
          listenable: Listenable.merge([page, target]),
          builder: (context, _) {
            final shown = target.value ?? page.value;
            return Row(
              children: [
                Tooltip(
                  message: AppLocalizations.of(context).goToPage,
                  child: Material(
                    color: p.tonal,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: count <= first ? null : () => _ask(context),
                      child: SizedBox(height: 40, child: Center(child: number(shown, current: true))),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 36,
                    child: Slider(
                      min: first.toDouble(),
                      max: count <= first ? first + 1 : count.toDouble(),
                      value: shown.clamp(first, count <= first ? first + 1 : count).toDouble(),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      semanticFormatterCallback: (v) => label(v.round()),
                      onChanged: count <= first ? null : (v) => target.value = v.round(),
                      onChangeEnd: (v) {
                        page.value = v.round();
                        onGo(v.round());
                        target.value = null;
                      },
                    ),
                  ),
                ),
                number(count),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The page itself while the slider is dragged: it changes under the thumb, over the kitab.
class PageScrub extends StatefulWidget {
  const PageScrub({super.key, required this.document, required this.target, required this.fitWidth});

  final PdfDocument document;
  final ValueNotifier<int?> target;
  final bool fitWidth;

  @override
  State<PageScrub> createState() => _PageScrubState();
}

class _PageScrubState extends State<PageScrub> {
  late final _pictures = ScanPictures.of(widget.document);
  ui.Image? _picture;
  int? _page; // the one in the picture
  bool _drawing = false;

  @override
  void initState() {
    super.initState();
    widget.target.addListener(_onTarget);
  }

  @override
  void dispose() {
    widget.target.removeListener(_onTarget);
    _picture?.dispose();
    super.dispose();
  }

  void _onTarget() {
    if (widget.target.value == null) {
      // The kitab has moved there and begins with the same picture: nothing is seen to change.
      _picture?.dispose();
      setState(() => _picture = _page = null);
    } else {
      _draw();
    }
  }

  /// Draws the page pointed at now; pages passed meanwhile are skipped, so a fast drag
  /// never queues up work, and the last picture stays until the next one is ready.
  Future<void> _draw() async {
    if (_drawing) return;
    _drawing = true;
    try {
      while (mounted) {
        final page = widget.target.value;
        if (page == null || page == _page) return;
        await _pictures.draw(page, MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context) * 0.55);
        final picture = _pictures.copyOf(page);
        if (picture == null) return;
        if (!mounted || widget.target.value == null) return picture.dispose();
        final old = _picture;
        setState(() {
          _picture = picture;
          _page = page;
        });
        old?.dispose();
      }
    } finally {
      _drawing = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final picture = _picture, page = _page;
    if (picture == null || page == null) return const SizedBox.shrink();
    final p = AppPalette.of(context);
    final inset = scanInset(widget.fitWidth);
    return IgnorePointer(
      child: ColoredBox(
        color: p.canvas,
        child: LayoutBuilder(
          builder: (context, box) {
            final part = shownPart(widget.document, page);
            final size = scanSize(
              widget.document.pages[page - 1],
              part,
              inset.deflateSize(box.biggest),
              fitWidth: widget.fitWidth,
            );
            return ClipRect(
              child: Padding(
                padding: inset,
                child: OverflowBox(
                  alignment: widget.fitWidth ? Alignment.topCenter : Alignment.center,
                  maxHeight: double.infinity,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(pageRadius),
                    child: SizedBox(
                      width: size.width,
                      height: size.height,
                      child: ScanColors(
                        child: ShownPart(
                          part: part,
                          child: RawImage(image: picture, fit: BoxFit.fill),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
