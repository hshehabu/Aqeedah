import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/utils/ethiopian_time.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/round_button.dart';
import '../../../../core/widgets/sheet_title.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/kitab.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../../../settings/presentation/settings_providers.dart';
import '../../domain/reminder.dart';
import '../reminder_providers.dart';
import 'time_wheel.dart';
import '../../../lessons/presentation/widgets/kitab_name.dart';

/// Some date on that day of the week (1 January 2024 was a Monday).
DateTime _weekday(int day) => DateTime(2024, 1, day);

/// "8:00 PM · Every day", with the Ethiopian clock in Amharic and the short names of the days.
String reminderWhen(BuildContext context, Reminder reminder) {
  final language = Localizations.localeOf(context).languageCode;
  final at = reminder.minutes;
  final time = language == 'am'
      ? EthiopianTime.format(at)
      : MaterialLocalizations.of(context).formatTimeOfDay(
          TimeOfDay(hour: at ~/ 60, minute: at % 60),
          alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
        );
  final name = DateFormat.E(language);
  final days = reminder.days.length == 7
      ? AppLocalizations.of(context).everyDay
      : [for (final d in reminder.days.toList()..sort()) name.format(_weekday(d))].join(' · ');
  return '$time · $days';
}

/// A bell: filled when a reminder is set, an outline when not.
class ReminderIcon extends StatelessWidget {
  const ReminderIcon({super.key, required this.on});

  final bool on;

  @override
  Widget build(BuildContext context) =>
      Icon(on ? AppIcons.bellOn : AppIcons.bell, size: 22, color: AppPalette.of(context).primary);
}

/// The bell of one kitab, on its page across from the back button.
class ReminderBell extends ConsumerWidget {
  const ReminderBell({super.key, required this.kitab});

  final Kitab kitab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminder = ref.watch(settingsProvider.select((s) => s.reminders[kitab.number]));
    final name = AppLocalizations.of(context).dailyReminder;
    return RoundButton(
      label: reminder == null ? name : '$name · ${reminderWhen(context, reminder)}',
      onTap: () => showReminderSheet(context, kitab),
      child: ReminderIcon(on: reminder != null),
    );
  }
}

Future<void> showReminderSheet(BuildContext context, Kitab kitab) =>
    showAppSheet<void>(context, _ReminderSheet(kitab), maxWidth: isLow(context) ? 760 : listWidth);

/// The time on a wheel, and the days from Monday to Sunday.
class _ReminderSheet extends ConsumerStatefulWidget {
  const _ReminderSheet(this.kitab);

  final Kitab kitab;

  @override
  ConsumerState<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends ConsumerState<_ReminderSheet> {
  late final Reminder? _saved = ref.read(settingsProvider).reminders[widget.kitab.number];
  late int _minutes = (_saved ?? const Reminder()).minutes;
  late final Set<int> _days = {...(_saved ?? const Reminder()).days};

  /// One day always stays: without any, the reminder is turned off instead.
  void _toggle(int day) => setState(() {
    if (!_days.remove(day) || _days.isEmpty) _days.add(day);
  });

  /// Asks the phone first (Android 13+), and says so when notifications are blocked.
  Future<void> _save() async {
    final settings = ref.read(settingsProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final blocked = AppLocalizations.of(context).notificationsOff;
    final reminder = Reminder(minutes: _minutes, days: Set.unmodifiable(_days));
    final allowed = await ref.read(reminderNotificationsProvider)?.allow() ?? true;
    if (allowed) {
      settings.setReminder(widget.kitab.number, reminder);
    } else {
      messenger.showSnackBar(SnackBar(content: Text(blocked)));
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final m = MaterialLocalizations.of(context);
    final full = DateFormat.EEEE(Localizations.localeOf(context).languageCode);
    // On its side the wheel stands beside the days, so that nothing is out of sight.
    final low = isLow(context), beside = low && MediaQuery.sizeOf(context).width >= 640;
    // Other kitabs that would come at the same moment: they share one notification.
    final now = Reminder(minutes: _minutes, days: _days);
    final reminders = ref.watch(settingsProvider.select((s) => s.reminders));
    final together = [
      for (final k in ref.watch(kutubProvider).value ?? const <Kitab>[])
        if (k != widget.kitab && (reminders[k.number]?.meets(now) ?? false)) KitabName.of(context, k),
    ];
    Widget column(List<Widget> children) =>
        Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    final time = column([
      SheetTitle(t.dailyReminder, gap: 0),
      KitabName(widget.kitab, size: 15, height: 24, bold: false, color: p.muted, align: TextAlign.center),
      const SizedBox(height: 12),
      SizedBox(
        height: low ? 126 : 200,
        child: TimeWheel(minutes: _minutes, onChanged: (at) => setState(() => _minutes = at)),
      ),
    ]);
    final rest = column([
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var day = 1; day <= 7; day++)
            _Day(
              letter: m.narrowWeekdays[day % 7], // that list begins with Sunday
              name: full.format(_weekday(day)),
              selected: _days.contains(day),
              onTap: () => _toggle(day),
            ),
        ],
      ),
      // Which other kitabs ring with this one; otherwise the choice in words, so that nothing
      // moves while the wheel turns.
      if (reminders.keys.any((k) => k != widget.kitab.number))
        Container(
          constraints: const BoxConstraints(minHeight: 66),
          margin: EdgeInsets.only(top: low ? 12 : 16),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          alignment: Alignment.center,
          decoration: BoxDecoration(color: p.canvas, borderRadius: BorderRadius.circular(AppPalette.rowRadius)),
          child: Text(
            together.isEmpty ? reminderWhen(context, now) : t.reminderTogether(together.join(t.listSep)),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, height: 1.6, color: p.muted),
          ),
        ),
      SizedBox(height: low ? 12 : 18),
      PillButton(label: m.saveButtonLabel, onTap: _save),
      if (_saved != null)
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: TextButton(
            onPressed: () {
              ref.read(settingsProvider.notifier).setReminder(widget.kitab.number, null);
              Navigator.pop(context);
            },
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
            child: Text(t.reminderOff, style: const TextStyle(fontSize: 15)),
          ),
        ),
    ]);
    if (!beside) return column([time, const SizedBox(height: 16), rest]);
    return Row(
      spacing: 28,
      children: [
        Expanded(child: time),
        Expanded(child: rest),
      ],
    );
  }
}

class _Day extends StatelessWidget {
  const _Day({required this.letter, required this.name, required this.selected, required this.onTap});

  final String letter, name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Semantics(
      button: true,
      selected: selected,
      label: name,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? p.primary : p.tint,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox.square(
            dimension: MediaQuery.sizeOf(context).width < 360 ? 36 : 42,
            child: Center(
              child: Text(
                letter,
                textScaler: TextScaler.noScaling,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: selected ? p.onPrimary : p.muted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
