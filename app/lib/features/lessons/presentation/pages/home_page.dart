import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/list_end.dart';
import '../../../../core/widgets/sheikh_logo.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/mini_player.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../providers/lessons_providers.dart';
import '../widgets/continue_card.dart';
import '../widgets/kitab_card.dart';
import '../widgets/mode_switch.dart';

/// A shelf of the kitabs, as cards with their covers.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  static const _gap = 14.0, _side = 16.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lastId = ref.watch(progressProvider.select((s) => s.lastLesson));
    final last = lastId == null ? null : ref.watch(lessonByIdProvider(lastId));
    final loaded = ref.watch(playerProvider.select((s) => s.lesson != null));
    final books = ref.watch(kitabLessonsProvider);

    return Scaffold(
      bottomNavigationBar: loaded ? const MiniPlayer() : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const _Header(),
            Expanded(
              child: books.when(
                loading: () => const SizedBox.shrink(),
                error: (e, _) => Center(child: Text('$e')),
                data: (books) => LayoutBuilder(
                  builder: (context, box) {
                    final room = box.maxWidth - 2 * _side;
                    final columns = (room / 190).round().clamp(2, 6);
                    final width = (room - _gap * (columns - 1)) / columns;
                    return CustomScrollView(
                      slivers: [
                        // The mini player already shows a loaded lesson; this is for a fresh launch.
                        if (last != null && !loaded)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(_side, 8, _side, 6),
                            sliver: SliverToBoxAdapter(child: ContinueCard(lesson: last)),
                          ),
                        const SliverPadding(
                          padding: EdgeInsets.fromLTRB(_side, 8, _side, 4),
                          sliver: SliverToBoxAdapter(
                            child: Align(alignment: AlignmentDirectional.centerStart, child: ModeSwitch()),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(_side, 8, _side, 0),
                          sliver: SliverGrid.builder(
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: columns,
                              mainAxisSpacing: _gap,
                              crossAxisSpacing: _gap,
                              mainAxisExtent: KitabCard.heightFor(context, width),
                            ),
                            itemCount: books.length,
                            itemBuilder: (_, i) => KitabCard(book: books[i]),
                          ),
                        ),
                        const SliverToBoxAdapter(child: ListEnd()),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Title and Sheikh, with the settings; stays in place while the shelf scrolls.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 8, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The title stays Arabic in every language.
                Text(
                  'دروس العقيدة',
                  style: TextStyle(
                    fontFamily: UiFonts.classical,
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: p.primaryDark,
                    height: 1.3,
                  ),
                ),
                Text(t.teacher, style: TextStyle(fontSize: 13, color: p.muted)),
              ],
            ),
          ),
          const SheikhLogo(size: 52),
          IconButton(
            tooltip: t.settings,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => SettingsPage.open(context),
          ),
        ],
      ),
    );
  }
}
