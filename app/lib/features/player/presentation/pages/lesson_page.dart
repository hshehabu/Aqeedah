import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/round_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../bookmarks/bookmarks_page.dart';
import '../../../downloads/presentation/widgets/download_button.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/settings_providers.dart';
import '../../../study/presentation/locked_sheet.dart';
import '../../../study/presentation/study_providers.dart';
import '../keep_awake.dart';
import '../player_providers.dart';
import '../widgets/kitab_gate.dart';
import '../widgets/kitab_scaffold.dart';
import '../widgets/kitab_view.dart';
import '../widgets/lesson_picker.dart';
import '../widgets/player_panel.dart';
import '../widgets/scan_page.dart';
import '../widgets/study_bar.dart';
import 'audio_page.dart';
import 'kitab_reader_page.dart';

/// The kitab, opened at the lesson's start page or where the reader left it, with the player underneath. Opening it
/// starts nothing and fetches nothing: the lesson begins with the play button (or the
/// download ring), and whatever was playing goes on until then. While its lesson plays
/// it follows the player to the next one. Only the lesson's own pages are shown; "Full kitab"
/// over them opens the rest.
class LessonPage extends ConsumerStatefulWidget {
  const LessonPage({super.key, required this.lessonId, this.page, this.play = false});

  final int lessonId;

  /// The page to open at instead of the one last in view (a bookmark).
  final int? page;

  /// Opened by a play button: start at once.
  final bool play;

  /// Opens the lesson the way chosen last ([StudySwitch]), or with the [kitab] in any case.
  /// Without the kitab it waits for the play button, unless that was what was tapped ([play]).
  /// [asLast]: the way this lesson itself was studied last, if it was.
  static Future<void> open(
    BuildContext context,
    int lessonId, {
    bool? kitab,
    bool play = false,
    int? page,
    bool asLast = false,
  }) {
    // Step by step: a lesson that is not open yet offers the one the student is at.
    final container = ProviderScope.containerOf(context, listen: false);
    final at = container.read(lockedByProvider(lessonId));
    if (at != null) {
      return showLockedSheet(
        context,
        lessonNumber: container.read(lessonsProvider).requireValue.firstWhere((l) => l.id == lessonId).number,
        at: at,
        goOn: () => context.mounted ? open(context, at.id, kitab: kitab, play: true) : null,
      );
    }
    // Otherwise the route restores focus to the search field on the way back,
    // popping the keyboard up on the home page.
    FocusManager.instance.primaryFocus?.unfocus();
    final before = asLast ? container.read(progressProvider).withKitab[lessonId] : null;
    final pages = kitab ?? before ?? container.read(settingsProvider).mode == StudyMode.kitab;
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            pages ? LessonPage(lessonId: lessonId, page: page, play: play) : AudioPage(lessonId: lessonId, play: play),
      ),
    );
  }

  /// The same lesson the other way, in the place of this page.
  static void turnTo(BuildContext context, int lessonId, StudyMode mode) => Navigator.of(context).pushReplacement(
    _AtOnce<void>(
      builder: (_) => mode == StudyMode.kitab ? LessonPage(lessonId: lessonId) : AudioPage(lessonId: lessonId),
    ),
  );

  @override
  ConsumerState<LessonPage> createState() => _LessonPageState();
}

/// Comes without a movement, and leaves like any other page.
class _AtOnce<T> extends MaterialPageRoute<T> {
  _AtOnce({required super.builder});

  @override
  Duration get transitionDuration => Duration.zero;

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);
}

class _LessonPageState extends ConsumerState<LessonPage> {
  /// The lesson shown: the one opened, or where its playing went on to.
  late int _id = widget.lessonId;

  /// The page in view, where the full kitab opens, and the lesson it belongs to.
  ValueNotifier<int> _page = ValueNotifier(1);
  int? _pageOf;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      ref.read(progressProvider.notifier).studied(widget.lessonId, kitab: true);
      // A bookmark: from now on this is where the reader is.
      if (widget.page case final page?) ref.read(progressProvider.notifier).turnedTo(widget.lessonId, page);
      if (!widget.play) return;
      final all = await ref.read(lessonsProvider.future);
      final lesson = all.where((l) => l.id == widget.lessonId).firstOrNull;
      if (lesson != null && mounted) await ref.read(playerProvider.notifier).play(lesson);
    });
  }

  /// The page asked for, of a bookmark or in the panel of lessons: used once.
  late int? _asked = widget.page;

  /// How often one was asked for in here: the kitab opens anew at it.
  int _times = 0;

  /// While this lesson plays, the next one plays on; otherwise only the page turns.
  void _go(Lesson lesson, Lesson to, [int? page]) {
    ref.read(progressProvider.notifier).studied(to.id, kitab: true);
    final playing = ref.read(playbackStateProvider).value?.playing ?? false;
    if (playing && ref.read(playerProvider).lesson == lesson) ref.read(playerProvider.notifier).open(to);
    if (page != null) ref.read(progressProvider.notifier).turnedTo(to.id, page);
    setState(() {
      _id = to.id;
      if (page == null) return;
      _asked = page;
      _pageOf = null;
      _times++;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Also when the bar, the notification or the headphones go to another lesson.
    ref.listen(playerProvider.select((s) => s.lesson), (before, now) {
      if (now == null || before?.id != _id) return;
      ref.read(progressProvider.notifier).studied(now.id, kitab: true);
      setState(() => _id = now.id);
    });
    ref.watch(keepAwakeProvider);
    final lesson = ref.watch(lessonByIdProvider(_id));
    if (lesson == null) return const Scaffold(body: SizedBox());
    if (lesson.id != _pageOf) {
      // Never before the lesson: its start may have been corrected since a bookmark was made. Coming back to the lesson
      // opens it as any other.
      _page = ValueNotifier(
        _asked == null
            ? ref.read(resumePageProvider)(ref.read(progressProvider), lesson)
            : math.max(_asked!, lesson.firstPage),
      );
      _asked = null;
      _pageOf = lesson.id;
    }
    final next = ref.read(adjacentLessonProvider)(ref.watch(lessonsProvider).value ?? const [], lesson, 1);
    // The next lesson begins on this one's last page: where, so the page shown twice is understood.
    // Or the reading stops before the next lesson (the pages between are in no recording): from there.
    final nextStart = switch ((next, next?.startLine)) {
      _ when lesson.endLine != null && lesson.lastPage != null => (
        page: lesson.lastPage!,
        top: lesson.endLine!,
        bottom: null,
      ),
      (final next?, final line?) when next.startPage == (lesson.lastPage ?? next.startPage) => (
        page: next.startPage,
        top: line.top,
        bottom: lesson.footnotesTop,
      ),
      _ => null,
    };

    return KitabScaffold(
      bar: (landscape, thin) {
        final line = _Line(
          low: !landscape,
          lesson: lesson,
          page: _page,
          onPick: () => showLessonPicker(
            context,
            current: lesson,
            onGo: (to, page) => _go(lesson, to, page),
            onLocked: (to) => LessonPage.open(context, to.id, kitab: true),
          ),
          onFullKitab: () => KitabReaderPage.open(context, lesson.kitab, page: _page.value),
        );
        final download = DownloadButton(lesson: lesson);
        // One row in landscape: every pixel of height goes to the kitab.
        if (landscape) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
            child: Row(
              spacing: 12,
              children: [
                const SoftBackButton(),
                StudySwitch(lesson: lesson, mode: StudyMode.kitab, height: 40),
                Expanded(child: line),
                download,
              ],
            ),
          );
        }
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            StudyBar(
              lesson: lesson,
              mode: StudyMode.kitab,
              trailing: download,
              space: thin ? const EdgeInsets.only(top: 4) : const EdgeInsets.only(top: 12, bottom: 8),
              height: thin ? 44 : 48,
            ),
            Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: line),
          ],
        );
      },
      kitab: (landscape, focus, toggleFocus) => KitabGate(
        kitab: lesson.kitab,
        child: () => KitabView(
          key: ValueKey((lesson.id, _times)),
          kitab: lesson.kitab,
          startPage: lesson.startPage,
          openAt: _page.value,
          startLine: lesson.startLine,
          nextStart: nextStart,
          firstPage: lesson.firstPage,
          lastPage: lesson.lastPage,
          onPageChanged: (page) {
            _page.value = page;
            ref.read(progressProvider.notifier).turnedTo(lesson.id, page);
          },
          onTap: toggleFocus,
          fitWidth: landscape,
          focus: focus,
        ),
      ),
      controls: (landscape) => AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: PlayerPanel(
          lesson: lesson,
          compact: landscape,
          onGo: (to) => _go(lesson, to),
          onBookmark: () => addBookmark(context, ref, lesson, _page.value),
        ),
      ),
    );
  }
}

/// Over the page: which lesson and page this is, and the way to the whole kitab. A tap on the
/// lesson lists the kitab's lessons, to jump to any of them.
class _Line extends StatelessWidget {
  const _Line({
    required this.lesson,
    required this.page,
    required this.onPick,
    required this.onFullKitab,
    required this.low,
  });

  final Lesson lesson;
  final ValueNotifier<int> page;
  final VoidCallback onPick;
  final VoidCallback onFullKitab;

  /// The words stand at the foot of it (see [spaceUnderBar]), else in the middle.
  final bool low;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return LayoutBuilder(
      builder: (context, box) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: InkWell(
              onTap: onPick,
              borderRadius: BorderRadius.circular(AppPalette.rowRadius),
              child: SizedBox(
                height: 36,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: low ? AlignmentDirectional.bottomStart : AlignmentDirectional.centerStart,
                  child: Row(
                    children: [
                      // The lessons come in from this side.
                      Icon(AppIcons.list, size: 18, color: p.icon),
                      const SizedBox(width: 8),
                      Text(
                        t.lessonN(lesson.number),
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.title),
                      ),
                      ValueListenableBuilder(
                        valueListenable: page,
                        builder: (_, page, _) => Text(
                          ' · ${t.pageN(lesson.kitab.printedPage(page))}',
                          style: TextStyle(fontSize: 15, color: p.muted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            onTap: onFullKitab,
            borderRadius: BorderRadius.circular(AppPalette.rowRadius),
            child: Container(
              height: 36,
              // Large letters: neither side pushes the other out.
              constraints: BoxConstraints(maxWidth: box.maxWidth * .45),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: low ? AlignmentDirectional.bottomEnd : AlignmentDirectional.centerEnd,
                child: Row(
                  children: [
                    Text(t.fullKitab, style: TextStyle(fontSize: 15, color: p.muted)),
                    const SizedBox(width: 4),
                    Icon(AppIcons.forward, size: 16, color: p.icon),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
