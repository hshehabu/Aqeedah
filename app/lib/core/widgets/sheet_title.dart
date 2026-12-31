import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// The name of a bottom sheet, in the middle over its rows.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.text, {super.key, this.gap = 14});

  final String text;
  final double gap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: gap),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(fontSize: 20, height: 1.4, fontWeight: FontWeight.w600, color: AppPalette.of(context).title),
    ),
  );
}
