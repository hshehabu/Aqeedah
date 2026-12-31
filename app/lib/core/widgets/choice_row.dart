import 'package:flutter/material.dart';

import '../theme/app_icons.dart';
import '../theme/app_palette.dart';

/// One of a few things to choose from in a sheet; the chosen one has a check.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
    this.detail,
  });

  final String label;
  final String? detail;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: selected ? p.selected : Colors.transparent,
      borderRadius: BorderRadius.circular(AppPalette.rowRadius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              if (icon != null) ...[Icon(icon, size: 20, color: p.muted), const SizedBox(width: 12)],
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? p.primary : p.title,
                  ),
                ),
              ),
              if (detail != null) Text(detail!, style: TextStyle(fontSize: 14, color: p.muted)),
              SizedBox(width: 34, child: selected ? Icon(AppIcons.check, size: 20, color: p.primary) : null),
            ],
          ),
        ),
      ),
    );
  }
}
