import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../core/widgets/round_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../../settings/domain/entities/app_settings.dart';
import '../../../settings/presentation/settings_providers.dart';
import '../pages/lesson_page.dart';

/// The top of a lesson: back, and in the middle how to study it.
class StudyBar extends StatelessWidget {
  const StudyBar({super.key, required this.lesson, required this.mode, this.trailing, this.space, this.height = 48});

  final Lesson lesson;
  final StudyMode mode;
  final Widget? trailing;

  /// Over and under it, where a page of the kitab needs the height.
  final EdgeInsets? space;

  /// Of the switch.
  final double height;

  @override
  Widget build(BuildContext context) => Padding(
    padding:
        (space ?? EdgeInsets.symmetric(vertical: isLow(context) ? 6 : 12)) +
        EdgeInsets.symmetric(horizontal: pageEdge(context)),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const SoftBackButton(),
        const SizedBox(width: 12),
        Flexible(
          child: StudySwitch(lesson: lesson, mode: mode, height: height),
        ),
        const SizedBox(width: 12),
        SizedBox.square(dimension: RoundButton.size, child: trailing),
      ],
    ),
  );
}

/// Audio | Kitab: the same lesson only to listen to, or with its pages. The next lessons open the
/// way that was chosen last.
class StudySwitch extends ConsumerWidget {
  const StudySwitch({super.key, required this.lesson, required this.mode, this.height = 48});

  final Lesson lesson;
  final StudyMode mode;
  final double height;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);

    Widget side(StudyMode side, IconData icon, String label) {
      final on = side == mode;
      final color = on ? p.primary : p.muted;
      return Expanded(
        child: Semantics(
          button: true,
          selected: on,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: on
                ? null
                : () {
                    ref.read(settingsProvider.notifier).setMode(side);
                    LessonPage.turnTo(context, lesson.id, side);
                  },
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: ShapeDecoration(shape: const StadiumBorder(), color: on ? p.chosen : null),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Icon(icon, size: 18, color: color),
                    const SizedBox(width: 7),
                    Text(
                      label,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 208,
      height: height,
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: p.tonal),
      child: Row(
        children: [
          side(StudyMode.audio, AppIcons.headphones, t.modeAudio),
          side(StudyMode.kitab, AppIcons.book, t.modeKitab),
        ],
      ),
    );
  }
}
