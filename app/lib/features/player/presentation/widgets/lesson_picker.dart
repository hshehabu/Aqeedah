import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/arabic_text.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../../lessons/domain/usecases/search_lessons.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../../../lessons/presentation/widgets/kitab_name.dart';
import '../../../lessons/presentation/widgets/search_field.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../study/presentation/study_providers.dart';
import 'player_panel.dart';

/// The lessons of [current]'s kitab, under its chapters where it has them, in a panel that slides in from the
/// side, as high as the screen and scrolled to [current]: a tap goes there ([onGo]). Where there are more than are seen
/// at once, what is typed over them finds a lesson, a page ([onGo] with it) or a topic. The open one can be played,
/// a finished one has a check; one that step by step keeps closed has a lock and is passed to [onLocked],
/// which explains. A tap beside it or a slide back closes it.
Future<void> showLessonPicker(
  BuildContext context, {
  required Lesson current,
  required void Function(Lesson lesson, int? page) onGo,
  required ValueChanged<Lesson> onLocked,
}) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: true,
  barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
  barrierColor: const Color(0x61121A28),
  transitionDuration: const Duration(milliseconds: 240),
  pageBuilder: (context, _, _) => _Picker(current: current, onGo: onGo, onLocked: onLocked),
  transitionBuilder: (context, animation, _, child) => SlideTransition(
    textDirection: Directionality.of(context),
    position: Tween(
      begin: const Offset(-1, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic)),
    child: child,
  ),
);

class _Picker extends ConsumerStatefulWidget {
  const _Picker({required this.current, required this.onGo, required this.onLocked});

  final Lesson current;
  final void Function(Lesson lesson, int? page) onGo;
  final ValueChanged<Lesson> onLocked;

  @override
  ConsumerState<_Picker> createState() => _PickerState();
}

class _PickerState extends ConsumerState<_Picker> {
  /// From here on a handle at the side leads through them.
  static const _many = 30;

  /// Up to here they are all seen at once: nothing to search.
  static const _few = 12;

  final _words = TextEditingController();

  /// What is typed; the list of what is found begins at its top.
  String _typed = '';
  ScrollController? _scroll;
  ScrollController _found = ScrollController();

  @override
  void initState() {
    super.initState();
    _words.addListener(() {
      final typed = _words.text.trim();
      if (typed == _typed) return;
      final old = _found;
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      setState(() {
        _typed = typed;
        _found = ScrollController();
      });
    });
  }

  @override
  void dispose() {
    _words.dispose();
    _scroll?.dispose();
    _found.dispose();
    super.dispose();
  }

  void _go(Lesson lesson, [int? page]) {
    Navigator.of(context).pop();
    if (lesson == widget.current && page == null) return;
    ref.read(lockedByProvider(lesson.id)) != null ? widget.onLocked(lesson) : widget.onGo(lesson, page);
  }

  /// For a number: that lesson and the page, then the lessons that begin with it. For words: the topics with their
  /// lessons.
  List<Object> _foundItems(List<Lesson> lessons) {
    final found = const SearchLessons()(_typed, lessons);
    return [
      ?found.lesson,
      ?found.page,
      ...found.like,
      for (final topic in found.topics) ...[topic.name, ...topic.lessons],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final Lesson current = widget.current;
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final lessons = [
      for (final l in ref.watch(lessonsProvider).value ?? const <Lesson>[])
        if (l.kitab == current.kitab) l,
    ];
    final done = ref.watch(progressProvider.select((s) => s.completed));
    // A chapter stands over the lesson it begins in.
    final named = <String>{};
    final searching = _typed.isNotEmpty;
    final items = searching
        ? _foundItems(lessons)
        : <Object>[
            for (final l in lessons) ...[
              for (final topic in l.topics)
                if (named.add(topic)) topic,
              l,
            ],
          ];
    final scaler = MediaQuery.textScalerOf(context);
    final row = math.max(50.0, scaler.scale(24) + 20), heading = scaler.scale(22) + _Chapter.below;
    double above(Object item) => item == items.first ? _Chapter.aboveFirst : _Chapter.over;
    double heightOf(Object item) => item is String ? heading + above(item) : row;
    double sum(Iterable<Object> some) => some.fold(0, (sum, item) => sum + heightOf(item));

    final size = MediaQuery.sizeOf(context), bars = MediaQuery.paddingOf(context);
    final inset = Directionality.of(context) == TextDirection.rtl ? bars.right : bars.left; // the camera
    final width = (size.width * .72).clamp(264.0, 340.0);
    final low = isLow(context), many = lessons.length > _few;
    // On its side the box stands beside the title.
    final title = !many
        ? scaler.scale(30) + (low ? 16 : 28)
        : low
        ? SearchField.heightOf(context) + 14
        : scaler.scale(30) + 24 + SearchField.heightOf(context) + 6;
    final height = size.height - bars.top - title, foot = bars.bottom + 6;
    final scroll = searching
        ? _found
        : _scroll ??= ScrollController(
            initialScrollOffset: () {
              // The current lesson a little below the top, so the ones before it show too: from the name of its
              // chapter on, unless that is too far up.
              final at = items.indexOf(current), here = sum(items.take(at));
              final chapter = sum(items.take(math.max(0, items.lastIndexWhere((item) => item is String, at))));
              final from = named.isNotEmpty && here + row - chapter < height * .75
                  ? chapter +
                        (chapter > 0 ? _Chapter.over - _Chapter.aboveFirst : 0) // the title is over it
                  : here - math.min(2 * row, (height - row) / 2);
              return math.min(math.max(0.0, from), math.max(0.0, sum(items) + 6 + foot - height));
            }(),
          );

    final name = Align(
      alignment: AlignmentDirectional.centerStart,
      child: FittedBox(fit: BoxFit.scaleDown, child: KitabName(current.kitab, size: 18, height: 28, maxLines: 1)),
    );
    final box = SearchField(
      controller: _words,
      inPanel: true,
      // Not every kitab has topics.
      hint: low
          ? t.search
          : lessons.any((l) => l.topics.isNotEmpty || l.about.isNotEmpty)
          ? t.searchHint
          : t.searchNumbers,
      onDone: () {
        // A number and the key of the keyboard: there.
        switch (items.firstOrNull) {
          case final Lesson l:
            _go(l);
          case (:final int page, :final Lesson lesson):
            _go(lesson, page);
        }
      },
    );

    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Dismissible(
        key: const ValueKey('lessons'),
        direction: DismissDirection.endToStart,
        resizeDuration: null,
        onDismissed: (_) => Navigator.of(context).pop(),
        child: Material(
          color: p.card,
          borderRadius: const BorderRadiusDirectional.horizontal(
            end: Radius.circular(AppPalette.cardRadius),
          ).resolve(Directionality.of(context)),
          clipBehavior: Clip.antiAlias,
          child: Container(
            width: width + inset,
            padding: EdgeInsetsDirectional.only(
              start: inset,
              top: bars.top,
              bottom: MediaQuery.viewInsetsOf(context).bottom, // the keyboard
            ),
            child: Column(
              children: [
                Container(
                  height: title,
                  padding: many ? EdgeInsets.fromLTRB(14, low ? 8 : 14, 14, 6) : EdgeInsets.zero,
                  child: !many
                      ? Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: name)
                      : low
                      ? Row(
                          children: [
                            const SizedBox(width: 4),
                            Expanded(child: name),
                            const SizedBox(width: 10),
                            SizedBox(width: width * .5, child: box),
                          ],
                        )
                      : Column(
                          children: [
                            Expanded(
                              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: name),
                            ),
                            const SizedBox(height: 10),
                            box,
                          ],
                        ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? SingleChildScrollView(
                          padding: const EdgeInsets.all(18),
                          child: Text(t.nothingFound, style: TextStyle(fontSize: 15, height: 1.6, color: p.muted)),
                        )
                      : RawScrollbar(
                          key: ValueKey(_typed),
                          controller: scroll,
                          interactive: true,
                          thumbVisibility: items.length > _many,
                          thumbColor: p.muted.withValues(alpha: .5),
                          thickness: 5,
                          radius: const Radius.circular(3),
                          minThumbLength: 56,
                          padding:
                              EdgeInsets.zero, // else it keeps clear of the phone's own bars, which are not in here
                          crossAxisMargin: 4,
                          mainAxisMargin: 16,
                          child: ListView.builder(
                            controller: scroll,
                            padding: EdgeInsets.only(top: 6, bottom: foot),
                            itemExtentBuilder: (i, _) => i < items.length ? heightOf(items[i]) : null,
                            itemCount: items.length,
                            itemBuilder: (context, i) {
                              switch (items[i]) {
                                case final String topic:
                                  return _Chapter(topic, above: above(topic));
                                case (:final int page, :final Lesson lesson):
                                  return _Row(
                                    onTap: () => _go(lesson, page),
                                    name: t.pageN(lesson.kitab.printedPage(page)),
                                    end: t.lessonN(lesson.number),
                                  );
                                case final Lesson l:
                                  final here = l == current;
                                  final locked = ref.watch(lockedByProvider(l.id)) != null;
                                  return _Row(
                                    onTap: () => _go(l),
                                    here: here,
                                    locked: locked,
                                    sign: here && !locked
                                        ? PlayButton(lesson: l, size: 26)
                                        : locked
                                        ? Icon(AppIcons.lock, size: 18, color: p.muted)
                                        : done.contains(l.id)
                                        ? Icon(AppIcons.check, size: 18, color: p.primary)
                                        : null,
                                    name: t.lessonN(l.number),
                                    end: t.pageN(l.printedStartPage),
                                  );
                                default:
                                  return const SizedBox.shrink();
                              }
                            },
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.onTap,
    required this.name,
    required this.end,
    this.sign,
    this.here = false,
    this.locked = false,
  });

  final VoidCallback onTap;
  final String name, end;
  final Widget? sign;
  final bool here, locked;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 6),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: here ? p.selected : null,
          borderRadius: BorderRadius.circular(AppPalette.rowRadius),
        ),
        child: Row(
          children: [
            SizedBox(width: 26, child: sign),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: here ? FontWeight.w600 : FontWeight.w400,
                  color: locked ? p.muted : p.title,
                ),
              ),
            ),
            Text(end, style: TextStyle(fontSize: 14, color: p.muted)),
          ],
        ),
      ),
    );
  }
}

class _Chapter extends StatelessWidget {
  const _Chapter(this.name, {required this.above});

  final String name;

  /// More than [below]: it belongs to the lessons under it. The first one has the title over it already.
  final double above;

  static const over = 24.0, aboveFirst = 14.0, below = 6.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(18, above, 18, 0),
    child: ArabicText(name, size: 14, height: 22, color: AppPalette.of(context).primary, maxLines: 1),
  );
}
