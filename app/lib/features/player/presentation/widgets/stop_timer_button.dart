import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/choice_row.dart';
import '../../../../core/widgets/labelled_action.dart';
import '../../../../core/widgets/sheet_title.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../stop_timer.dart';

/// When the sound is to stop by itself. While that is chosen it is lit and says how long it still is.
class StopTimerButton extends ConsumerWidget {
  const StopTimerButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final (on, lesson, left) = ref.watch(stopTimerProvider.select((s) => (s.on, s.lesson, s.minutesLeft)));
    return Tooltip(
      message: t.stopTimerHelp,
      child: LabelledAction(
        icon: const Icon(AppIcons.timer),
        label: !on
            ? t.stopTimer
            : lesson
            ? t.stopAtEnd
            : t.minutes(left),
        on: on,
        onTap: () => showAppSheet<void>(context, const _Choices(), side: 12),
      ),
    );
  }
}

class _Choices extends ConsumerWidget {
  const _Choices();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final (minutes, lesson) = ref.watch(stopTimerProvider.select((s) => (s.minutes, s.lesson)));
    Widget choice(String label, bool selected, StopAfter after) => ChoiceRow(
      label: label,
      selected: selected,
      onTap: () {
        // The one that is on already goes on counting.
        if (!selected) ref.read(stopTimerProvider.notifier).choose(after);
        Navigator.of(context).pop();
      },
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(t.stopTimer, gap: 2),
        Text(
          t.stopTimerHelp,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, height: 1.5, color: AppPalette.of(context).muted),
        ),
        const SizedBox(height: 12),
        choice(t.stopNever, minutes == null && !lesson, const StopAfter.off()),
        for (final m in AudioConfig.stopAfter)
          choice(t.minutes(m), minutes == m, StopAfter.minutes(m, Duration(minutes: m))),
        choice(t.stopWithLesson, lesson, const StopAfter.lesson()),
      ],
    );
  }
}
