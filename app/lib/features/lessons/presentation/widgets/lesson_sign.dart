import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/pages/lesson_page.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/player_panel.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../study/presentation/study_providers.dart';
import '../../domain/entities/lesson.dart';

/// The sign of a lesson: play, with a ring for how much of it is heard, which opens and plays it; a check once all of
/// it is heard, or a lock while step by step keeps it closed, which leave the tap to the row. The one in the player is
/// filled, and plays or pauses right here.
class LessonSign extends ConsumerWidget {
  const LessonSign(this.lesson, {super.key, this.here = false});

  final Lesson lesson;

  /// Its row is the coloured one.
  final bool here;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // At its end the next one is up.
    final inPlayer = ref.watch(playerProvider.select((s) => s.lesson == lesson)) && ref.watch(upNextProvider) == null;
    if (inPlayer) {
      return SizedBox.square(
        dimension: SignDisc.room,
        child: Center(
          child: PlayButton(lesson: lesson, size: SignDisc.size),
        ),
      );
    }
    if (ref.watch(lockedByProvider(lesson.id)) != null) return SignDisc(AppIcons.lock, here: here);
    if (ref.watch(progressProvider.select((s) => s.completed.contains(lesson.id)))) {
      return SignDisc(AppIcons.check, here: here);
    }
    final heard = ref.watch(progressProvider.select((s) => s.positionOf(lesson.id)));
    return SignDisc(
      AppIcons.play,
      here: here,
      ring: heard.inMinutes > 0 ? heard.inSeconds / lesson.duration.inSeconds : null,
      label: AppLocalizations.of(context).continueLesson(lesson.number),
      onTap: () => LessonPage.open(context, lesson.id, play: true),
    );
  }
}

/// A light circle with a sign, in the [room] a finger needs. [ring]: a part of it around the sign instead.
class SignDisc extends StatelessWidget {
  const SignDisc(this.icon, {super.key, this.here = false, this.ring, this.label, this.onTap});

  final IconData icon;

  /// On a coloured row: the colour of the cards, or it would not be seen.
  final bool here;
  final double? ring;
  final String? label;
  final VoidCallback? onTap;

  static const size = 36.0, room = 48.0;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final disc = SizedBox.square(
      dimension: room,
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: here
                ? p.card
                : ring == null
                ? p.tint
                : null,
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (ring case final ring?)
                Padding(
                  padding: const EdgeInsets.all(1.5),
                  child: CircularProgressIndicator(
                    value: ring,
                    strokeWidth: 3,
                    strokeCap: StrokeCap.round,
                    backgroundColor: p.track,
                  ),
                ),
              Icon(icon, size: icon == AppIcons.play ? 17 : 18, color: icon == AppIcons.lock ? p.muted : p.primary),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return disc;
    return Semantics(
      button: true,
      label: label,
      child: InkResponse(onTap: onTap, radius: room / 2, child: disc),
    );
  }
}
