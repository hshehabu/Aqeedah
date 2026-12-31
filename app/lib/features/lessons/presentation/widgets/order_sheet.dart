import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/widgets/choice_row.dart';
import '../../../../core/widgets/sheet_title.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../domain/usecases/shelf_order.dart';
import '../providers/lessons_providers.dart';

/// In which order the kitabs stand on the shelf; closes with the numbers of the kitabs in the order chosen. The one they
/// stand in now has the check: that of the student, who moved one by hand, has a line of its own as long as it lasts.
class OrderSheet extends ConsumerWidget {
  const OrderSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final books = [...?ref.watch(kitabLessonsProvider).value];
    final now = [...?ref.watch(shelfProvider).value?.map((b) => b.kitab.number)];
    final standard = [for (final b in books) b.kitab.number];
    final byLevel = [for (final b in const ShelfOrder()(books, ContentConfig.byLevel)) b.kitab.number];
    // Equally long ones by their level.
    final at = {for (final (i, n) in byLevel.indexed) n: i};
    books.sort((a, b) {
      final by = a.lessons.length.compareTo(b.lessons.length);
      return by != 0 ? by : at[a.kitab.number]!.compareTo(at[b.kitab.number]!);
    });
    final byLessons = [for (final b in books) b.kitab.number];
    final own = ![standard, byLevel, byLessons].any((order) => listEquals(order, now));
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SheetTitle(t.order),
        for (final (name, order) in [
          (t.orderDefault, standard),
          (t.orderByLevel, byLevel),
          (t.orderByLessons, byLessons),
          if (own) (t.orderOwn, now),
        ])
          ChoiceRow(
            label: name,
            selected: listEquals(order, now),
            onTap: () => Navigator.of(context).pop(listEquals(order, now) ? null : order),
          ),
      ],
    );
  }
}
