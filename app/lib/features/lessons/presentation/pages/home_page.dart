import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/sheikh_logo.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/mini_player.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../settings/presentation/widgets/settings_sheet.dart';
import '../providers/lessons_providers.dart';
import '../widgets/continue_card.dart';
import '../widgets/kitab_tile.dart';

/// The kitabs. The header stays fixed; only the list scrolls.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final lastId = ref.watch(progressProvider.select((s) => s.lastLesson));
    final last = lastId == null ? null : ref.watch(lessonByIdProvider(lastId));
    final loaded = ref.watch(playerProvider.select((s) => s.lesson != null));
    final books = ref.watch(kitabLessonsProvider);

    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(20, 16, 8, 8),
              child: Row(
                children: [
                  const SheikhLogo(size: 52),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // The title stays Arabic in every language.
                        Text(
                          'دروس العقيدة',
                          style: TextStyle(
                            fontFamily: UiFonts.classical,
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: p.title,
                            height: 1.3,
                          ),
                        ),
                        Text(t.teacher, style: TextStyle(fontSize: 13, color: p.muted)),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: t.settings,
                    icon: const Icon(Icons.tune_rounded),
                    onPressed: () => showSettingsSheet(context),
                  ),
                ],
              ),
            ),
            Expanded(
              child: books.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => Center(child: Text('$e')),
                data: (books) => CustomScrollView(
                  slivers: [
                    // The mini player already shows a loaded lesson; this is for a fresh launch.
                    if (last != null && !loaded)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
                        sliver: SliverToBoxAdapter(child: ContinueCard(lesson: last)),
                      ),
                    SliverPadding(
                      padding: const EdgeInsets.only(top: 8, bottom: 24),
                      sliver: SliverList.separated(
                        itemCount: books.length,
                        itemBuilder: (_, i) => KitabTile(book: books[i]),
                        separatorBuilder: (_, _) => const Divider(indent: 72),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
