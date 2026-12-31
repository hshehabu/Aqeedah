import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/widgets/bulk_download.dart';
import '../../../player/presentation/pages/kitab_reader_page.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../study/presentation/study_providers.dart';
import '../../domain/entities/kitab.dart';
import 'lesson_in_hand_card.dart';

/// The top of a kitab's page: the lesson to go on with; the kitab itself, and all its lessons to download. Its name
/// stands in the header.
class KitabSummary extends ConsumerWidget {
  const KitabSummary({super.key, required this.book, this.cardKey});

  final KitabLessons book;

  /// Of the card to go on with.
  final Key? cardKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final KitabLessons(:kitab, :lessons) = book;
    final lesson = ref.watch(offeredInKitabProvider(kitab.number));
    // Once all of it is heard it begins again.
    final begun = ref.watch(
      progressProvider.select((s) {
        final done = s.doneOf(book.ids);
        return done < lessons.length && done > 0 || book.ids.any((id) => s.positionOf(id) > Duration.zero);
      }),
    );
    return Column(
      children: [
        if (lesson != null) ...[LessonInHandCard(lesson, key: cardKey, begun: begun), const SizedBox(height: 10)],
        Row(
          spacing: 10,
          children: [
            Expanded(
              child: TonalPill(
                onGround: true,
                icon: AppIcons.book,
                label: AppLocalizations.of(context).fullKitab,
                onTap: () => KitabReaderPage.open(context, kitab),
              ),
            ),
            Expanded(child: BulkDownloadPill(lessons: lessons)),
          ],
        ),
      ],
    );
  }
}
