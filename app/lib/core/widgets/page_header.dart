import 'package:flutter/material.dart';

import '../theme/app_palette.dart';
import 'page_edges.dart';
import 'round_button.dart';

/// The top of a page: back, its title, and maybe a button across from them.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.trailing, this.maxWidth = double.infinity, this.space});

  final Widget title;
  final Widget? trailing;

  /// Of the content under it, to stand over its sides.
  final double maxWidth;

  /// Over and under it, where a page of the kitab needs the height.
  final EdgeInsets? space;

  @override
  Widget build(BuildContext context) => Padding(
    padding:
        (space ?? EdgeInsets.symmetric(vertical: isLow(context) ? 6 : 12)) +
        EdgeInsets.symmetric(horizontal: pageEdge(context, maxWidth: maxWidth)),
    child: Row(
      children: [
        const SoftBackButton(),
        const SizedBox(width: 14),
        Expanded(
          child: DefaultTextStyle.merge(
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: AppPalette.of(context).title),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: title,
          ),
        ),
        if (trailing != null) ...[const SizedBox(width: 12), trailing!],
      ],
    ),
  );
}
