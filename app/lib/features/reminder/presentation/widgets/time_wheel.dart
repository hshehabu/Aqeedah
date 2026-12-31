import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/ethiopian_time.dart';

/// The time on two wheels, in minutes after midnight, and beside them the half of the day. In
/// Amharic it is the Ethiopian clock (day and night), else AM and PM, or 24 hours where the phone
/// is set to them.
class TimeWheel extends StatefulWidget {
  const TimeWheel({super.key, required this.minutes, required this.onChanged});

  final int minutes;
  final ValueChanged<int> onChanged;

  @override
  State<TimeWheel> createState() => _TimeWheelState();
}

class _TimeWheelState extends State<TimeWheel> {
  /// The wheels go round: any item, counted from here.
  late final int _start = widget.minutes % (24 * 60);
  late int _hour = _start ~/ 60, _minute = _start % 60;
  late final _hours = FixedExtentScrollController(initialItem: _hour);
  late final _minutes = FixedExtentScrollController(initialItem: _minute);

  @override
  void dispose() {
    _hours.dispose();
    _minutes.dispose();
    super.dispose();
  }

  void _set({int? hour, int? minute}) {
    setState(() {
      _hour = hour ?? _hour;
      _minute = minute ?? _minute;
    });
    widget.onChanged(_hour * 60 + _minute);
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final ethiopian = Localizations.localeOf(context).languageCode == 'am';
    final whole = !ethiopian && MediaQuery.alwaysUse24HourFormatOf(context);
    final m = MaterialLocalizations.of(context);
    // The first half begins at 6 in the morning, or at midnight.
    final from = ethiopian ? 6 : 0;
    final second = (_hour - from) % 24 >= 12;
    final span = whole ? 24 : 12;
    // The wheel turns through one half only; the other is chosen beside it.
    int hourAt(int item) => whole ? item % 24 : (from + (second ? 12 : 0) + (item - from) % 12) % 24;
    String hourText(int item) =>
        '${ethiopian
            ? EthiopianTime.hour(item % 12)
            : whole
            ? item % 24
            : (item + 11) % 12 + 1}';

    return Stack(
      alignment: Alignment.center,
      children: [
        Container(
          height: 56,
          decoration: BoxDecoration(color: p.selected, borderRadius: BorderRadius.circular(20)),
        ),
        Row(
          mainAxisAlignment: whole ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
          children: [
            if (!whole) const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              textDirection: TextDirection.ltr, // hours first in every language
              children: [
                _Wheel(
                  at: _hours,
                  current: _hour,
                  count: span,
                  text: hourText,
                  onPick: (i) => _set(hour: hourAt(i)),
                ),
                Text(
                  ':',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600, color: p.title),
                ),
                _Wheel(
                  at: _minutes,
                  current: _minute,
                  count: 60,
                  text: (i) => '${i % 60}'.padLeft(2, '0'),
                  onPick: (i) => _set(minute: i % 60),
                ),
              ],
            ),
            if (!whole)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: _Halves(
                  names: ethiopian
                      ? const (EthiopianTime.day, EthiopianTime.night)
                      : (m.anteMeridiemAbbreviation, m.postMeridiemAbbreviation),
                  second: second,
                  onPick: (to) => to == second ? null : _set(hour: (_hour + 12) % 24),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel({
    required this.at,
    required this.current,
    required this.count,
    required this.text,
    required this.onPick,
  });

  final FixedExtentScrollController at;

  /// The value in the middle; items [count] apart are the same.
  final int current, count;
  final String Function(int item) text;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return SizedBox(
      width: MediaQuery.sizeOf(context).width < 360 ? 54 : 64,
      child: ListWheelScrollView.useDelegate(
        controller: at,
        itemExtent: 42,
        diameterRatio: 3,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onPick,
        childDelegate: ListWheelChildBuilderDelegate(
          builder: (context, i) {
            final here = (i - current) % count == 0;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => at.animateToItem(i, duration: const Duration(milliseconds: 220), curve: Curves.easeOut),
              child: Center(
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 120),
                  style: DefaultTextStyle.of(context).style.copyWith(
                    fontSize: here ? 26 : 18,
                    fontWeight: here ? FontWeight.w600 : FontWeight.w400,
                    color: here ? p.title : p.muted,
                  ),
                  child: Text(text(i), textScaler: TextScaler.noScaling),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Day | Night, or AM | PM.
class _Halves extends StatelessWidget {
  const _Halves({required this.names, required this.second, required this.onPick});

  final (String, String) names;
  final bool second;
  final ValueChanged<bool> onPick;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    Widget half(String name, bool side) => Semantics(
      button: true,
      selected: side == second,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onPick(side),
        child: Container(
          width: 56,
          height: 38,
          alignment: Alignment.center,
          decoration: ShapeDecoration(shape: const StadiumBorder(), color: side == second ? p.primary : null),
          child: Text(
            name,
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: side == second ? p.onPrimary : p.muted),
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: p.card),
      child: Row(children: [half(names.$1, false), half(names.$2, true)]),
    );
  }
}
