import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/widgets/fading_top.dart';
import '../../../../core/widgets/list_end.dart';
import '../../../../core/widgets/page_edges.dart';
import '../../../../core/widgets/page_slide.dart';
import '../../../../core/widgets/round_button.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/kitab_view.dart';
import '../../../player/presentation/widgets/mini_player.dart';
import '../../../reminder/presentation/widgets/reminder_sheet.dart';
import '../../../study/presentation/study_providers.dart';
import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import '../providers/lessons_providers.dart';
import '../widgets/chapters_card.dart';
import '../widgets/heard_line.dart';
import '../widgets/kitab_name.dart';
import '../widgets/kitab_summary.dart';
import '../widgets/lesson_results.dart';
import '../widgets/lesson_tile.dart';
import '../widgets/lessons_card.dart';
import '../widgets/search_field.dart';

/// One kitab: the lesson to go on with, then all its lessons on a white card, under their chapters where the kitab
/// has them. Opens with the lesson to study in view. A long kitab can be searched from its header: the field and what
/// it finds take the place of the summary. On a wide screen the summary stands beside the lessons.
class KitabPage extends ConsumerStatefulWidget {
  const KitabPage({super.key, required this.kitab});

  final int kitab;

  /// From so many lessons on there is a search: in a shorter list a lesson is found by looking.
  static const searchFrom = 50;

  static Future<void> open(BuildContext context, int kitab) {
    FocusManager.instance.primaryFocus?.unfocus();
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KitabPage(kitab: kitab)));
  }

  @override
  ConsumerState<KitabPage> createState() => _KitabPageState();
}

class _KitabPageState extends ConsumerState<KitabPage> {
  /// The lesson to study when the page was opened.
  late final Lesson? _study = ref.read(nextInKitabProvider(widget.kitab));
  final _studyKey = GlobalKey(), _summaryKey = GlobalKey(), _chaptersKey = GlobalKey(), _cardKey = GlobalKey();
  final _scroll = ScrollController(), _words = TextEditingController(), _focus = FocusNode();

  /// The search is open, and what is asked for.
  bool _searching = false;
  String _asked = '';

  /// Where the list was before the search. Null once its chapters were folded anew meanwhile.
  double? _from;

  /// The card of the lesson to go on with is scrolled away: a small button stands in for it at the top.
  bool _away = false;
  Timer? _warmUp;

  static const _pane = 320.0, _gap = 28.0;

  /// The summary beside the lessons; null before the first look.
  bool? _beside;

  @override
  void initState() {
    super.initState();
    // Ready by the time a lesson is tapped.
    final kitab = ref.read(kitabProvider(widget.kitab))?.kitab;
    if (kitab != null) _warmUp = Timer(const Duration(milliseconds: 350), () => warmUpKitab(kitab));
    _scroll.addListener(() {
      final away = _isCardAway();
      if (away != _away) setState(() => _away = away);
    });
    _words.addListener(() {
      final asked = _words.text.trim();
      if (asked == _asked) return;
      if (_scroll.hasClients && _scroll.offset > 0) _scroll.jumpTo(0); // what is found begins at the top
      if (ref.read(topicsProvider(widget.kitab)).isNotEmpty) _from = null;
      setState(() => _asked = asked);
    });
  }

  void _openSearch() {
    _from = _scroll.offset;
    _scroll.jumpTo(0);
    setState(() => _searching = true);
    _focus.requestFocus();
  }

  void _closeSearch() {
    final from = _from;
    _focus.unfocus();
    _words.clear();
    _scroll.jumpTo(0);
    setState(() => _searching = false);
    // Back to where the lessons were left.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      from == null ? _reveal() : _scroll.jumpTo(from.clamp(0, _scroll.position.maxScrollExtent));
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final screen = MediaQuery.sizeOf(context);
    final beside = screen.width > screen.height && screen.width - 2 * pageEdge(context) >= _pane + _gap + 310;
    if (beside == _beside) return;
    _beside = beside;
    // Opened, or the phone was turned and the list begins anew.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reveal());
  }

  @override
  void dispose() {
    _warmUp?.cancel();
    _scroll.dispose();
    _words.dispose();
    _focus.dispose();
    super.dispose();
  }

  /// More than half of it is over the edge.
  bool _isCardAway() {
    final card = _cardKey.currentContext?.findRenderObject();
    if (_beside! || card is! RenderBox) return false;
    return _scroll.offset > RenderAbstractViewport.of(card).getOffsetToReveal(card, 0).offset + card.size.height / 2;
  }

  /// Brings the lesson to study into view, unless it can be seen from the top already.
  void _reveal() {
    final study = _study, book = ref.read(kitabProvider(widget.kitab));
    if (!mounted || study == null || book == null || _searching || !_scroll.hasClients) return;
    final view = _scroll.position.viewportDimension, row = LessonTile.heightOf(context, study);
    final double top;
    if (_studyKey.currentContext?.findRenderObject() case final tile?) {
      top = RenderAbstractViewport.of(tile).getOffsetToReveal(tile, 0).offset;
    } else {
      // In a long list it is not built yet, but the height of every row is known.
      final summary = _summaryKey.currentContext?.size?.height ?? 0;
      top = summary + SoftCard.inset + LessonsCard.heightOf(context, book.lessons.takeWhile((l) => l != study));
    }
    if (top + row > view) _scroll.jumpTo((top - view * .35).clamp(0, _scroll.position.maxScrollExtent));
  }

  @override
  Widget build(BuildContext context) {
    final book = ref.watch(kitabProvider(widget.kitab));
    if (book == null) return const Scaffold();
    final chapters = ref.watch(topicsProvider(widget.kitab));
    final beside = _beside!;
    final edge = pageEdge(context, maxWidth: beside ? _pane + _gap + listWidth : listWidth);
    final summary = KitabSummary(book: book, cardKey: _cardKey);
    final cardAway = !beside && (_away || _searching);
    // The card plays the lesson of this kitab: the bar comes when the card is out of sight.
    final loaded = ref.watch(playerProvider.select((s) => s.lesson?.kitab.number));
    final header = _Header(
      book: book,
      loaded: loaded != null,
      playShown: cardAway,
      searching: _searching,
      onSearch: book.lessons.length >= KitabPage.searchFrom ? _openSearch : null,
    );

    /// Under the search field while that is open. [above] scrolls away with the lessons.
    Widget list(EdgeInsetsDirectional edges, {Widget? above}) => Column(
      children: [
        if (_searching)
          Padding(
            padding: edges.copyWith(top: 8, bottom: 4),
            child: SearchField(controller: _words, focus: _focus, onClose: _closeSearch),
          ),
        Expanded(
          child: FadingTop(
            height: _searching ? 8 : 16,
            child: CustomScrollView(
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                if (above != null && !_searching) SliverToBoxAdapter(child: above),
                SliverPadding(
                  padding: _searching ? edges.copyWith(top: 8) : edges,
                  sliver: _asked.isNotEmpty
                      ? LessonResults(_asked, book: book)
                      : chapters.isNotEmpty
                      ? SliverToBoxAdapter(
                          child: ChaptersCard(
                            key: _chaptersKey,
                            chapters: chapters,
                            study: _study,
                            studyKey: _studyKey,
                          ),
                        )
                      : LessonsCard(book.lessons),
                ),
                const SliverToBoxAdapter(child: ListEnd()),
              ],
            ),
          ),
        ),
      ],
    );

    return PopScope(
      // Back leaves the search first.
      canPop: !_searching,
      onPopInvokedWithResult: (left, _) {
        if (!left) _closeSearch();
      },
      child: SwipeBack(
        child: Scaffold(
          bottomNavigationBar: loaded != null && (loaded != widget.kitab || cardAway)
              ? const MiniPlayer(rises: true)
              : null,
          body: SafeArea(
            left: false,
            right: false,
            bottom: false,
            child: beside
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(
                        width: edge + _pane + _gap / 2,
                        child: Column(
                          children: [
                            Padding(padding: EdgeInsetsDirectional.fromSTEB(edge, 6, _gap / 2, 6), child: header),
                            Expanded(
                              child: SingleChildScrollView(
                                padding: EdgeInsetsDirectional.fromSTEB(edge, 4, _gap / 2, 0),
                                child: Column(children: [summary, const ListEnd()]),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(child: list(EdgeInsetsDirectional.fromSTEB(_gap / 2, 10, edge, 0))),
                    ],
                  )
                : Column(
                    children: [
                      Padding(padding: EdgeInsets.fromLTRB(edge, isLow(context) ? 6 : 12, edge, 8), child: header),
                      Expanded(
                        child: list(
                          EdgeInsetsDirectional.symmetric(horizontal: edge),
                          above: Padding(
                            key: _summaryKey,
                            padding: EdgeInsets.fromLTRB(edge, 4, edge, 16),
                            child: summary,
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

/// Back, the name of the kitab with how much of it is heard, the search of a long one, and its reminder.
class _Header extends StatelessWidget {
  const _Header({
    required this.book,
    required this.loaded,
    required this.playShown,
    required this.searching,
    required this.onSearch,
  });

  final KitabLessons book;

  /// A lesson is in the player: the bar below plays it.
  final bool loaded;

  /// The small button to go on with is in sight.
  final bool playShown;

  /// The search is open: its field is under the header.
  final bool searching;

  /// Opens it. Null: this kitab has none.
  final VoidCallback? onSearch;

  @override
  Widget build(BuildContext context) {
    final bell = ReminderBell(kitab: book.kitab);
    Widget play({Widget? otherwise}) =>
        _ContinueButton(kitab: book.kitab.number, shown: playShown && !loaded, otherwise: otherwise);
    return Row(
      children: [
        const SoftBackButton(),
        const SizedBox(width: 12),
        Expanded(child: _Name(book)),
        const SizedBox(width: 10),
        // Two at most, or the name has no room: far down the lessons the way on takes the place of the bell.
        if (onSearch != null && !searching) ...[
          RoundButton(
            label: MaterialLocalizations.of(context).searchFieldLabel,
            onTap: onSearch!,
            child: const Icon(AppIcons.search),
          ),
          const SizedBox(width: 8),
          play(otherwise: bell),
        ] else ...[
          if (!loaded || onSearch != null) ...[play(), const SizedBox(width: 8)],
          bell,
        ],
      ],
    );
  }
}

class _Name extends StatelessWidget {
  const _Name(this.book);

  final KitabLessons book;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // It stays in sight, and leaves the room to the lessons.
    maxScaleFactor: 1.3,
    child: LayoutBuilder(
      builder: (context, box) {
        const size = 18.0, height = 26.0;
        final shrink = KitabName.shrinkIn(
          context,
          book.kitab,
          width: box.maxWidth,
          size: size,
          height: height,
          steps: const [(1.0, 1), (.95, 1), (.9, 1), (.9, 2), (.8, 2)],
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: KitabName(book.kitab, size: size * shrink, height: height * shrink),
            ),
            HeardWords(book),
          ],
        );
      },
    ),
  );
}

/// The way on with the kitab, in small, while its card is out of sight.
class _ContinueButton extends ConsumerWidget {
  const _ContinueButton({required this.kitab, required this.shown, this.otherwise});

  final int kitab;
  final bool shown;

  /// What stands in its place while it is not shown.
  final Widget? otherwise;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = ref.watch(offeredInKitabProvider(kitab));
    // Its room is always kept: the title beside it does not change its size.
    return SizedBox.square(
      dimension: RoundButton.size,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 180),
        transitionBuilder: (child, animation) => ScaleTransition(
          scale: animation,
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: next == null || !shown
            ? otherwise
            : RoundButton(
                filled: true,
                label: AppLocalizations.of(context).continueLesson(next.number),
                onTap: () => ref.read(playerProvider.notifier).play(next),
                child: const Icon(AppIcons.play),
              ),
      ),
    );
  }
}
