import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/fading_top.dart';
import '../../../../core/widgets/list_end.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../core/widgets/round_button.dart';
import '../../../../core/widgets/section_title.dart';
import '../../../../core/widgets/sheikh_logo.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../bookmarks/bookmarks_page.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/mini_player.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import '../../../study/presentation/study_providers.dart';
import '../../../updates/update_card.dart';
import '../providers/lessons_providers.dart';
import '../widgets/continue_card.dart';
import '../widgets/others_row.dart';
import '../widgets/shelf_section.dart';
import '../widgets/welcome_card.dart';

/// The kitab played last on a big card, the others that are begun beside each other under it, then the shelf with all
/// of them. The bar with the player comes only once the big card is out of sight, so that a lesson is never shown twice.
class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _scroll = ScrollController(), _card = GlobalKey();

  /// The big card is scrolled away.
  bool _away = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_look);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _look() {
    if (!mounted || !_scroll.hasClients) return;
    final card = _card.currentContext?.findRenderObject();
    // Not built any more: far away.
    final away = card is! RenderBox || !card.attached
        ? _scroll.offset > 0
        : _scroll.offset > RenderAbstractViewport.of(card).getOffsetToReveal(card, 0).offset + card.size.height * .9;
    if (away != _away) setState(() => _away = away);
  }

  @override
  Widget build(BuildContext context) {
    final loaded = ref.watch(playerProvider.select((s) => s.lesson != null));
    // None before the first lesson: then a word of welcome, and the kitabs to choose from.
    final goingOn = ref.watch(goingOnProvider);
    final books = ref.watch(shelfProvider);

    // On its side a phone is low: the title scrolls away with the shelf.
    final low = isLow(context), side = pageEdge(context);

    return Scaffold(
      bottomNavigationBar: loaded && _away ? const MiniPlayer(rises: true) : null,
      body: SafeArea(
        left: false,
        right: false,
        bottom: false,
        child: Column(
          // From below: the header is painted last, its shadows over what scrolls away under it.
          verticalDirection: VerticalDirection.up,
          children: [
            Expanded(
              child: books.when(
                loading: () => const SizedBox.shrink(),
                error: (e, _) => Center(child: Text('$e')),
                data: (books) => FadingTop(
                  height: low ? 0 : 16,
                  // Also when the list became shorter, or the phone was turned.
                  child: NotificationListener<ScrollMetricsNotification>(
                    onNotification: (_) {
                      WidgetsBinding.instance.addPostFrameCallback((_) => _look());
                      return false;
                    },
                    child: CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        if (low) const SliverToBoxAdapter(child: _Header()),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(top: low ? 6 : 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: side),
                                  child: const UpdateCard(),
                                ),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: side),
                                  child: goingOn.isEmpty
                                      ? const WelcomeCard()
                                      : ContinueCard(
                                          goingOn.first,
                                          key: _card,
                                          width: MediaQuery.sizeOf(context).width - 2 * side,
                                        ),
                                ),
                                if (goingOn.length > 1) ...[
                                  Padding(
                                    padding: EdgeInsets.fromLTRB(side, low ? 10 : 18, side, low ? 6 : 10),
                                    child: SectionTitle(AppLocalizations.of(context).otherStarted),
                                  ),
                                  OthersRow(goingOn.sublist(1)),
                                ],
                                SizedBox(height: low ? 8 : 14),
                                ShelfSection(books: books),
                              ],
                            ),
                          ),
                        ),
                        const SliverToBoxAdapter(child: ListEnd()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (!low) const _Header(),
          ],
        ),
      ),
    );
  }
}

/// The Sheikh's logo and the title, with bookmarks and settings; stays in place while the shelf scrolls.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(pageEdge(context), isLow(context) ? 6 : 12, pageEdge(context), 4),
      child: Row(
        children: [
          const SheikhLogo(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // The title stays Arabic in every language.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'دروس العقيدة',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      fontFamily: UiFonts.arabic,
                      fontSize: 22,
                      height: 28 / 22,
                      fontWeight: FontWeight.w700,
                      color: p.title,
                    ),
                  ),
                ),
                // A long name is shown whole, only smaller.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    t.teacher,
                    maxLines: 1,
                    style: TextStyle(fontSize: 14, height: 20 / 14, color: p.muted),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          RoundButton(
            label: t.bookmarks,
            onTap: () => BookmarksPage.open(context),
            child: const Icon(AppIcons.bookmarks),
          ),
          const SizedBox(width: 8),
          RoundButton(label: t.settings, onTap: () => SettingsPage.open(context), child: const Icon(AppIcons.settings)),
        ],
      ),
    );
  }
}
