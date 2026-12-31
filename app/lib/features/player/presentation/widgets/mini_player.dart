import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/edge_progress.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/presentation/widgets/kitab_cover.dart';
import '../../../study/presentation/study_providers.dart';
import '../pages/lesson_page.dart';
import '../player_providers.dart';
import 'player_panel.dart';
import '../../../lessons/presentation/widgets/kitab_name.dart';

/// The familiar "now playing" bar under the lists while a lesson is loaded: the kitab with the number of
/// the lesson, the time under it and as a line along the upper edge, previous, play and next, and well apart
/// from them a cross that stops it and puts the bar away (a swipe to the side does too). Tap anywhere else to
/// go back to the lesson.
class MiniPlayer extends ConsumerWidget {
  const MiniPlayer({super.key, this.rises = false});

  /// It comes up from below when it is first shown.
  final bool rises;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(playerProvider.select((s) => s.lesson));
    if (current == null) return const SizedBox.shrink();
    // A finished lesson gives its place to the next one: one tap goes on.
    final upNext = ref.watch(upNextProvider);
    final lesson = upNext ?? current;
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final playing = ref.watch(playbackStateProvider.select((s) => s.value?.playing ?? false));
    final position = upNext != null ? Duration.zero : ref.watch(positionProvider).value ?? Duration.zero;
    final player = ref.read(playerProvider.notifier);

    final failed = ref.watch(playerProvider.select((s) => s.failed));

    final bar = Dismissible(
      key: ValueKey(lesson.id),
      onDismissed: (_) => player.close(),
      child: EdgeProgress(
        position.inSeconds / lesson.duration.inSeconds,
        child: Material(
          color: p.card,
          child: InkWell(
            onTap: () => LessonPage.open(context, lesson.id, asLast: true),
            child: SafeArea(
              left: false,
              right: false,
              top: false,
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  pageEdge(context) - 2,
                  landscape ? 6 : 12,
                  pageEdge(context) - 14,
                  landscape ? 6 : 12,
                ),
                child: Row(
                  children: [
                    // The words come first where there is little room.
                    if (MediaQuery.sizeOf(context).width >= 380) ...[
                      KitabCover(kitab: lesson.kitab, width: landscape ? 28 : 36, radius: 6),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // A long name is a little smaller, then takes more lines. It is never cut; as in the
                          // header, very large letters are held back, or its words would not fit.
                          MediaQuery.withClampedTextScaling(
                            maxScaleFactor: 1.3,
                            child: LayoutBuilder(
                              builder: (_, room) => FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: AlignmentDirectional.centerStart,
                                child: ConstrainedBox(
                                  constraints: BoxConstraints(maxWidth: room.maxWidth / .85),
                                  child: KitabName(lesson.kitab, lesson: lesson.number, size: 15, height: 21),
                                ),
                              ),
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              failed
                                  ? t.playbackFailed
                                  : upNext != null
                                  ? t.nextUp(lesson.number)
                                  : formatProgress(position, lesson.duration),
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 14,
                                height: 20 / 14,
                                color: failed ? p.destructive : p.muted,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Play controls keep their order in every language.
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: t.previousLesson,
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(AppIcons.previous),
                            onPressed: () => player.skip(-1),
                          ),
                          IconButton.filled(
                            onPressed: upNext != null ? () => player.open(upNext) : player.togglePlay,
                            style: IconButton.styleFrom(backgroundColor: p.primary, foregroundColor: p.onPrimary),
                            icon: Icon(playing ? AppIcons.pause : AppIcons.play, size: 20),
                          ),
                          const NextLessonButton(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                      visualDensity: VisualDensity.compact,
                      iconSize: 18,
                      color: p.muted,
                      icon: const Icon(AppIcons.close),
                      onPressed: player.close,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    if (!rises) return bar;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      builder: (_, up, child) => ClipRect(
        child: Align(alignment: Alignment.topCenter, heightFactor: up, child: child),
      ),
      child: bar,
    );
  }
}
