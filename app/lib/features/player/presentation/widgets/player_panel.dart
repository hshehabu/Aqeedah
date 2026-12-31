import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/format.dart';
import '../../../../core/widgets/labelled_action.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../settings/presentation/settings_providers.dart';
import '../player_providers.dart';
import '../../../study/presentation/study_providers.dart';
import '../../../lessons/presentation/widgets/kitab_name.dart';

/// What stands at the bottom of a lesson: a sheet with round upper corners.
class BottomPanel extends StatelessWidget {
  const BottomPanel({super.key, required this.child, required this.padding, this.radius = 28, this.maxWidth = 560});

  final Widget child;
  final EdgeInsets padding;
  final double radius, maxWidth;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.card,
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: padding,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// The controls under the pages of the kitab: the place in the lesson, and one row of buttons.
/// [compact] (landscape): both on one short row, so the kitab keeps the height.
class PlayerPanel extends ConsumerWidget {
  const PlayerPanel({
    super.key,
    required this.lesson,
    required this.onGo,
    required this.onBookmark,
    this.compact = false,
  });

  final Lesson lesson;
  final ValueChanged<Lesson> onGo;
  final VoidCallback onBookmark;
  final bool compact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AppPalette.of(context);
    final player = ref.watch(playerProvider.select((s) => (loaded: s.lesson == lesson, failed: s.failed)));
    final row = TransportRow(
      lesson: lesson,
      onGo: onGo,
      playSize: compact ? 44 : 54,
      before: const SpeedButton(),
      after: IconButton(
        tooltip: AppLocalizations.of(context).addBookmark,
        color: p.primary,
        icon: const Icon(AppIcons.bookmark),
        onPressed: onBookmark,
      ),
    );
    return BottomPanel(
      // On its side the controls are as wide as the page over them.
      maxWidth: compact ? double.infinity : 560,
      padding: compact ? const EdgeInsets.fromLTRB(16, 4, 16, 4) : const EdgeInsets.fromLTRB(12, 10, 12, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (player.loaded && player.failed) const PlaybackFailed(),
          if (player.loaded) const UpNextButton(),
          if (compact)
            Row(
              textDirection: TextDirection.ltr,
              children: [
                Expanded(child: SeekBar(lesson: lesson)),
                const SizedBox(width: 16),
                Expanded(child: row),
              ],
            )
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: SeekBar(lesson: lesson),
            ),
            const SizedBox(height: 4),
            row,
          ],
        ],
      ),
    );
  }
}

/// Previous, 10 seconds back, play, 10 seconds on, next. In the same order in every language
/// (Material guidance: playback controls are not mirrored).
///
/// [lesson] need not be loaded: then play starts it, the jumps move its saved place, and
/// previous and next only turn to the other lesson ([onGo]).
class TransportRow extends ConsumerWidget {
  const TransportRow({
    super.key,
    required this.lesson,
    required this.onGo,
    required this.playSize,
    this.before,
    this.after,
  });

  final Lesson lesson;
  final ValueChanged<Lesson> onGo;
  final double playSize;

  /// One more button at each end.
  final Widget? before, after;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final player = ref.read(playerProvider.notifier);
    final all = ref.watch(lessonsProvider).value ?? const <Lesson>[];
    final step = ref.read(adjacentLessonProvider);
    final previous = step(all, lesson, -1), next = step(all, lesson, 1);
    final locked = next != null && ref.watch(lockedByProvider(next.id)) != null;

    Widget button(String label, IconData icon, VoidCallback? onPressed, [double size = 26]) => IconButton(
      tooltip: label,
      iconSize: size,
      color: p.title,
      disabledColor: p.disabled,
      padding: EdgeInsets.zero,
      icon: Icon(icon),
      onPressed: onPressed,
    );

    return Row(
      textDirection: TextDirection.ltr,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final part in [
          ?before,
          button(t.previousLesson, AppIcons.previous, previous == null ? null : () => onGo(previous)),
          button(t.back10, AppIcons.back10, () => player.seekIn(lesson, -AudioConfig.skip), 30),
          PlayButton(lesson: lesson, size: playSize),
          button(t.forward10, AppIcons.forward10, () => player.seekIn(lesson, AudioConfig.skip), 30),
          button(
            t.nextLesson,
            locked ? AppIcons.lock : AppIcons.next,
            next == null
                ? null
                : locked
                ? () => sayFinishFirst(context)
                : () => onGo(next),
          ),
          ?after,
        ])
          // Seven of them share the width, to fit the narrowest phones too, with some air beside play.
          if (before == null)
            part
          else if (part is PlayButton) ...[
            const Spacer(),
            part,
            const Spacer(),
          ] else
            Expanded(flex: 5, child: Center(child: part)),
      ],
    );
  }
}

/// The lesson is over: one wide button goes on with the next one.
class UpNextButton extends ConsumerWidget {
  const UpNextButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(upNextProvider);
    if (next == null) return const KitabEnd();
    return Padding(
      padding: const EdgeInsets.only(top: 4, bottom: 6),
      child: FilledButton.icon(
        onPressed: () => ref.read(playerProvider.notifier).open(next),
        icon: const Icon(AppIcons.next, size: 20),
        label: Text(AppLocalizations.of(context).nextUp(next.number)),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      ),
    );
  }
}

/// After the last lesson of a kitab, where "Next: lesson n" would be. The whole kitab done:
/// a check that grows in, Alhamdulillah, and the way back to the kitabs. Lessons skipped on
/// the way: how many, and the first of them.
class KitabEnd extends ConsumerWidget {
  const KitabEnd({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = ref.watch(kitabEndProvider);
    final kitab = ref.watch(playerProvider.select((s) => s.lesson?.kitab));
    if (left == null || kitab == null) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    if (left.isNotEmpty) {
      // Which ones, by number: a few are named, the rest summed up as "…".
      final numbers = [for (final l in left.take(6)) '${l.number}'].join(t.listSep) + (left.length > 6 ? '…' : '');
      return Padding(
        padding: const EdgeInsets.only(top: 4, bottom: 6),
        child: Column(
          children: [
            Text(
              t.lastLessonReached,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.title),
            ),
            const SizedBox(height: 2),
            Text(
              t.lessonsLeft(numbers),
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: p.muted),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: () => ref.read(playerProvider.notifier).open(left.first),
              icon: const Icon(AppIcons.play, size: 20),
              label: Text(t.finishLesson(left.first.number)),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 8),
      child: Column(
        children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.easeOutBack,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Icon(Icons.check_circle_rounded, size: 48, color: p.primary),
          ),
          const SizedBox(height: 8),
          Text(
            t.kitabDone,
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.title),
          ),
          KitabName(kitab, size: 15, height: 24, bold: false, color: p.muted, align: TextAlign.center),
          const SizedBox(height: 10),
          TonalPill(
            icon: AppIcons.book,
            label: t.otherKitab,
            onTap: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
        ],
      ),
    );
  }
}

/// The next lesson is locked: a few words that go away by themselves.
void sayFinishFirst(BuildContext context) => ScaffoldMessenger.of(context)
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).finishThisFirst)));

/// On to the next lesson, in the bar under the lists. Step by step: a lock until
/// this lesson is finished; a tap says so in a few words that go away by themselves.
class NextLessonButton extends ConsumerWidget {
  const NextLessonButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final locked = ref.watch(nextLockedProvider);
    return IconButton(
      tooltip: t.nextLesson,
      visualDensity: VisualDensity.compact,
      icon: Icon(locked ? AppIcons.lock : AppIcons.next),
      onPressed: locked ? () => sayFinishFirst(context) : () => ref.read(playerProvider.notifier).skip(1),
    );
  }
}

/// Play or pause [lesson]; when another one is loaded, or none, it starts this one.
class PlayButton extends ConsumerWidget {
  const PlayButton({super.key, required this.lesson, required this.size, this.room = 0, this.fill, this.sign});

  final Lesson lesson;
  final double size;

  /// So far around it a finger still hits it: where it stands on something that opens at a tap.
  final double room;

  /// Its own colours, where it stands on a coloured card or is not the first thing to be seen.
  final Color? fill, sign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = AppPalette.of(context);
    final (loaded, starts) = ref.watch(playerProvider.select((s) => (s.lesson == lesson, s.starts)));
    final state = loaded ? ref.watch(playbackStateProvider).value : null;
    final player = ref.read(playerProvider.notifier);
    final tap = loaded ? player.togglePlay : () => player.open(lesson);
    final sign = this.sign ?? p.onPrimary;
    final button = Material(
      color: fill ?? p.primary,
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tap,
        child: SizedBox.square(
          dimension: size,
          child: Center(
            child: state?.busy == true && (starts || state!.playing)
                ? SizedBox.square(
                    dimension: size * .36,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: sign),
                  )
                : Icon(state?.playing == true ? AppIcons.pause : AppIcons.play, size: size * .52, color: sign),
          ),
        ),
      ),
    );
    if (room == 0) return button;
    return InkResponse(
      onTap: tap,
      radius: size / 2 + room,
      excludeFromSemantics: true,
      child: Padding(padding: EdgeInsets.all(room), child: button),
    );
  }
}

/// No connection and not downloaded.
class PlaybackFailed extends ConsumerWidget {
  const PlaybackFailed({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 6, top: 4),
      padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 4),
      decoration: BoxDecoration(color: p.canvas, borderRadius: BorderRadius.circular(AppPalette.rowRadius)),
      child: Row(
        children: [
          Icon(Icons.wifi_off_rounded, size: 18, color: p.destructive),
          const SizedBox(width: 8),
          Expanded(
            child: Text(t.playbackFailed, style: TextStyle(fontSize: 14, color: p.body)),
          ),
          TextButton(onPressed: ref.read(playerProvider.notifier).retry, child: Text(t.retry)),
        ],
      ),
    );
  }
}

/// The speed, chosen from a small menu. [labelled]: with its name under it.
class SpeedButton extends ConsumerWidget {
  const SpeedButton({super.key, this.labelled = false});

  final bool labelled;

  static String _text(double s) => '${s.toString().replaceAll(RegExp(r'\.0$'), '')}×';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final label = AppLocalizations.of(context).speed;
    final speed = ref.watch(settingsProvider.select((s) => s.speed));
    final text = Text(_text(speed), textDirection: TextDirection.ltr);
    return PopupMenuButton<double>(
      tooltip: label,
      initialValue: speed,
      onSelected: ref.read(playerProvider.notifier).setSpeed,
      borderRadius: BorderRadius.circular(16),
      itemBuilder: (_) => [
        for (final s in AudioConfig.speeds)
          PopupMenuItem(
            value: s,
            child: Text(_text(s), textDirection: TextDirection.ltr),
          ),
      ],
      child: labelled
          ? LabelledAction(icon: text, label: label)
          : Container(
              height: 44,
              alignment: Alignment.center,
              child: DefaultTextStyle.merge(
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppPalette.of(context).primary),
                child: FittedBox(fit: BoxFit.scaleDown, child: text),
              ),
            ),
    );
  }
}

/// The place in [lesson]. It may not be loaded yet: then it shows where it will go on.
class SeekBar extends ConsumerStatefulWidget {
  const SeekBar({super.key, required this.lesson, this.wide = false});

  final Lesson lesson;

  /// The line takes the whole width and the times stand under its ends.
  final bool wide;

  @override
  ConsumerState<SeekBar> createState() => _SeekBarState();
}

class _SeekBarState extends ConsumerState<SeekBar> {
  double? _dragging; // seconds, while the thumb is held

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final lesson = widget.lesson;
    final loaded = ref.watch(playerProvider.select((s) => s.lesson == lesson));
    final position = loaded
        ? ref.watch(positionProvider).value ?? Duration.zero
        : ref.watch(progressProvider.select((s) => s.positionOf(lesson.id)));
    final total = (loaded ? ref.watch(audioPlayerRepositoryProvider).duration : null) ?? lesson.duration;
    final max = total.inSeconds.toDouble().clamp(1.0, double.infinity);
    final pos = (_dragging ?? position.inSeconds.toDouble()).clamp(0.0, max);
    final style = TextStyle(
      fontSize: 14,
      height: 20 / 14,
      color: p.muted,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    final now = Text(formatDuration(Duration(seconds: pos.round())), style: style);
    final end = Text(formatDuration(total), style: style);
    final slider = SizedBox(
      height: 32,
      child: Slider(
        value: pos,
        max: max,
        padding: EdgeInsets.zero,
        onChanged: (v) => setState(() => _dragging = v),
        onChangeEnd: (v) {
          ref.read(playerProvider.notifier).seekLesson(lesson, Duration(seconds: v.round()));
          setState(() => _dragging = null);
        },
      ),
    );

    // Time runs from left to right in every language, as on every player.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: widget.wide
          ? Column(
              children: [
                slider,
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [now, end]),
              ],
            )
          : Row(
              spacing: 12,
              children: [
                now,
                Expanded(child: slider),
                end,
              ],
            ),
    );
  }
}
