import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/app_sheet.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/sheet_title.dart';
import '../../../../l10n/gen/app_localizations.dart';

/// Asks for a page by the number printed on it, from [first] to [last]. Null when nothing was chosen.
Future<int?> askPageNumber(BuildContext context, {required int first, required int last}) =>
    showAppSheet<int>(context, _PageNumber(first: first, last: last), maxWidth: 420);

class _PageNumber extends StatefulWidget {
  const _PageNumber({required this.first, required this.last});

  final int first, last;

  @override
  State<_PageNumber> createState() => _PageNumberState();
}

class _PageNumberState extends State<_PageNumber> {
  int? _page;
  bool _unknown = false;

  /// Digits of the Arabic keyboard count too.
  static int? _read(String text) =>
      int.tryParse(String.fromCharCodes([for (final c in text.runes) c >= 0x660 && c <= 0x669 ? c - 0x660 + 0x30 : c]));

  void _go() {
    final page = _page;
    if (page != null && page >= widget.first && page <= widget.last) {
      Navigator.pop(context, page);
    } else {
      setState(() => _unknown = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(t.goToPage),
        TextField(
          autofocus: true,
          onChanged: (text) => setState(() {
            _page = _read(text);
            _unknown = false;
          }),
          onSubmitted: (_) => _go(),
          onEditingComplete: () {}, // the keyboard stays until the page is found
          textInputAction: TextInputAction.go,
          keyboardType: TextInputType.number,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[0-9\u0660-\u0669]')),
            LengthLimitingTextInputFormatter(4),
          ],
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 28, height: 1.3, fontWeight: FontWeight.w600, color: p.title),
          cursorColor: p.primary,
          decoration: InputDecoration(
            filled: true,
            fillColor: p.canvas,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(Radius.circular(18)),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Which numbers there are; in red after one that is not.
        Text(
          '${widget.first} – ${widget.last}',
          textAlign: TextAlign.center,
          textDirection: TextDirection.ltr,
          style: TextStyle(fontSize: 14, height: 1.5, color: _unknown ? p.destructive : p.muted),
        ),
        const SizedBox(height: 14),
        PillButton(label: t.go, onTap: _go),
      ],
    );
  }
}
