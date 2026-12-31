import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_icons.dart';
import '../../../core/theme/app_palette.dart';
import '../../../core/widgets/app_sheet.dart';
import '../../../core/widgets/pill_button.dart';
import '../../../l10n/gen/app_localizations.dart';
import '../../lessons/domain/entities/lesson.dart';
import '../../settings/presentation/settings_providers.dart';

/// A locked lesson was tapped. A picture says why (the open lesson, then the lock), one line says
/// what to do, and the filled button does it: [goOn] opens [at], the lesson the student is at.
/// Step by step can be turned off right here.
Future<void> showLockedSheet(
  BuildContext context, {
  required int lessonNumber,
  required Lesson at,
  required VoidCallback goOn,
}) => showAppSheet<void>(context, _Locked(lessonNumber: lessonNumber, at: at, goOn: goOn));

class _Locked extends ConsumerWidget {
  const _Locked({required this.lessonNumber, required this.at, required this.goOn});

  final int lessonNumber;
  final Lesson at;
  final VoidCallback goOn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    Widget circle(Color color, List<Widget> children) => Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: children),
    );
    Text number(int n, double size, Color color) => Text(
      '$n',
      textScaler: TextScaler.noScaling,
      style: TextStyle(fontSize: size, height: 1.15, fontWeight: FontWeight.w600, color: color),
    );
    void set(bool on) => ref.read(settingsProvider.notifier).setStepByStep(on);
    final on = ref.watch(settingsProvider.select((s) => s.stepByStep));

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              circle(p.primary, [number(at.number, 22, p.onPrimary)]),
              const SizedBox(width: 9),
              for (var i = 0; i < 3; i++)
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.symmetric(horizontal: 3.5),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: p.disabled),
                ),
              const SizedBox(width: 9),
              circle(p.tint, [Icon(AppIcons.lock, size: 20, color: p.muted), number(lessonNumber, 14, p.muted)]),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          t.finishFirst(at.number),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 20, height: 28 / 20, fontWeight: FontWeight.w600, color: p.title),
        ),
        const SizedBox(height: 20),
        PillButton(
          icon: AppIcons.play,
          label: t.lessonN(at.number),
          onTap: () {
            Navigator.pop(context);
            goOn();
          },
        ),
        const SizedBox(height: 14),
        Material(
          color: p.canvas,
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => set(!on),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.stepByStep,
                          style: TextStyle(fontSize: 15, height: 22 / 15, fontWeight: FontWeight.w600, color: p.title),
                        ),
                        Text(
                          t.stepByStepHelp,
                          style: TextStyle(fontSize: 14, height: 20 / 14, color: p.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Switch(value: on, onChanged: set),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
