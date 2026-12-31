import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// The name of a part of a page, over it.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      style: TextStyle(fontSize: 18, height: 26 / 18, fontWeight: FontWeight.w600, color: AppPalette.of(context).title),
    ),
  );
}
