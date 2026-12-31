import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/arabic_text.dart';
import '../../../../core/widgets/labelled_action.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../bookmarks/bookmarks_page.dart';
import '../../../downloads/presentation/widgets/download_button.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../../../lessons/presentation/widgets/kitab_cover.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/settings_providers.dart';
import '../keep_awake.dart';
import '../player_providers.dart';
import '../widgets/player_panel.dart';
import '../widgets/stop_timer_button.dart';
import '../widgets/study_bar.dart';
import '../../../lessons/presentation/widgets/kitab_name.dart';

/// A lesson without the kitab: only to listen. Nothing starts (and nothing is fetched)
/// before the play button is tapped; whatever was playing goes on until then.
class AudioPage extends ConsumerStatefulWidget {
  const AudioPage({super.key, required this.lessonId, this.play = false});

  final int lessonId;

  /// Opened by a play button: start at once.
  final bool play;

  @override
  ConsumerState<AudioPage> createState() => _AudioPageState();
}

class _AudioPageState extends ConsumerState<AudioPage> {
  late int _id = widget.lessonId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(progressProvider.notifier).studied(_id, kitab: false);
      if (!widget.play) return;
      final lesson = ref.read(lessonByIdProvider(_id));
      if (lesson == null) return;
      ref.read(playerProvider.notifier).play(lesson);
    });
  }

  /// While this lesson plays, the next one plays on; otherwise only the page turns.
  void _go(Lesson lesson, Lesson to) {
    final playing = ref.read(playbackStateProvider).value?.playing ?? false;
    if (playing && ref.read(playerProvider).lesson == lesson) {
      ref.read(playerProvider.notifier).open(to);
    }
    ref.read(progressProvider.notifier).studied(to.id, kitab: false);
    setState(() => _id = to.id);
  }

  @override
  Widget build(BuildContext context) {
    // Also when the notification or the headphones go to another lesson.
    ref.listen(playerProvider.select((s) => s.lesson), (before, now) {
      if (now == null || before?.id != _id) return;
      ref.read(progressProvider.notifier).studied(now.id, kitab: false);
      setState(() => _id = now.id);
    });
    ref.watch(keepAwakeProvider);
    final lesson = ref.watch(lessonByIdProvider(_id));
    if (lesson == null) return const Scaffold(body: SizedBox());
    final p = AppPalette.of(context);
    final panel = _Panel(lesson: lesson, onGo: (to) => _go(lesson, to));

    return Scaffold(
      resizeToAvoidBottomInset: false, // the keyboard belongs to a sheet above it
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          children: [
            StudyBar(lesson: lesson, mode: StudyMode.audio),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) {
                  if (box.maxWidth > box.maxHeight * 1.2) {
                    final edge = pageEdge(context, maxWidth: 1000);
                    return Row(
                      children: [
                        SizedBox(width: edge),
                        Expanded(child: _About(lesson: lesson)),
                        SizedBox(
                          // Never narrower than its buttons.
                          width: math.max((box.maxWidth - 2 * edge) / 2, 320) + 20 + edge,
                          child: Center(
                            child: SingleChildScrollView(
                              padding: EdgeInsetsDirectional.fromSTEB(
                                20,
                                4,
                                edge,
                                16 + MediaQuery.paddingOf(context).bottom,
                              ),
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: p.card,
                                  borderRadius: BorderRadius.circular(AppPalette.sheetRadius),
                                ),
                                child: Padding(padding: const EdgeInsets.fromLTRB(24, 20, 24, 16), child: panel),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      Expanded(child: _About(lesson: lesson)),
                      BottomPanel(
                        padding: const EdgeInsets.fromLTRB(24, 20, 24, 14),
                        radius: AppPalette.sheetRadius,
                        child: panel,
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The cover, as large as there is room for, with the lesson, its kitab and its topics: two where a second one begins
/// in the lesson.
class _About extends StatelessWidget {
  const _About({required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final more = math.max(0, lesson.topics.length - 1);
    final words = MediaQuery.textScalerOf(context).scale(144 + 26.0 * more);
    return LayoutBuilder(
      builder: (context, box) {
        final cover = (box.maxHeight - words).clamp(96.0, math.max(303.0, box.maxHeight * .5));
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight, minWidth: box.maxWidth),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  KitabCover(kitab: lesson.kitab, width: cover * KitabCover.aspectRatio, radius: cover > 200 ? 14 : 10),
                  SizedBox(height: cover > 200 ? 28 : 12),
                  Text(
                    AppLocalizations.of(context).lessonN(lesson.number),
                    style: TextStyle(fontSize: 24, height: 32 / 24, fontWeight: FontWeight.w600, color: p.title),
                  ),
                  const SizedBox(height: 4),
                  KitabName(lesson.kitab, size: 16, height: 26, align: TextAlign.center),
                  for (final (i, topic) in lesson.topics.indexed) ...[
                    if (i > 0) const SizedBox(height: 2),
                    ArabicText(
                      topic,
                      size: 15,
                      height: 24,
                      bold: false,
                      color: p.muted,
                      align: TextAlign.center,
                      maxLines: 1,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Five things with their names, the place in the lesson, and the play controls lowest, near the thumb.
class _Panel extends ConsumerWidget {
  const _Panel({required this.lesson, required this.onGo});

  final Lesson lesson;
  final ValueChanged<Lesson> onGo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final player = ref.watch(playerProvider.select((s) => (loaded: s.lesson == lesson, failed: s.failed)));
    final page = ref.watch(progressProvider.select((s) => ref.read(resumePageProvider)(s, lesson)));
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (player.loaded && player.failed) const PlaybackFailed(),
        if (player.loaded) const UpNextButton(),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final action in [
              const SpeedButton(labelled: true),
              const StopTimerButton(),
              const _Repeat(),
              LabelledAction(
                icon: const Icon(AppIcons.bookmark),
                label: t.bookmark,
                onTap: () => addBookmark(context, ref, lesson, page),
              ),
              DownloadButton(lesson: lesson, look: DownloadLook.labelled),
            ])
              Expanded(child: Center(child: action)),
          ],
        ),
        const SizedBox(height: 14),
        SeekBar(lesson: lesson, wide: true),
        const SizedBox(height: 6),
        TransportRow(lesson: lesson, onGo: onGo, playSize: 72),
      ],
    );
  }
}

/// Plain: the lesson ends and stops. Lit: the next one follows, or with a 1, this one again.
class _Repeat extends ConsumerWidget {
  const _Repeat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final repeat = ref.watch(settingsProvider.select((s) => s.repeat));
    return Tooltip(
      message: switch (repeat) {
        LessonRepeat.off => t.repeatOff,
        LessonRepeat.all => t.repeatAll,
        LessonRepeat.one => t.repeatOne,
      },
      child: LabelledAction(
        icon: Icon(repeat == LessonRepeat.one ? AppIcons.repeatOne : AppIcons.repeat),
        label: t.repeat,
        on: repeat != LessonRepeat.off,
        onTap: ref.read(settingsProvider.notifier).nextRepeat,
      ),
    );
  }
}
