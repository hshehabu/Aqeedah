import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/soft_back_button.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/downloads_providers.dart';
import '../../../downloads/presentation/widgets/download_button.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../player_providers.dart';
import '../widgets/full_kitab_cover.dart';
import '../widgets/kitab_scaffold.dart';
import '../widgets/kitab_view.dart';
import '../widgets/player_panel.dart';
import 'kitab_reader_page.dart';
import '../../../study/presentation/study_providers.dart';
import '../../../settings/presentation/settings_providers.dart';

/// The kitab, opened at the lesson's start page, with the player underneath.
/// Follows the player: skipping to another lesson re-opens the kitab at its page.
/// Only the lesson's own pages are shown; the cover in the bar opens the full kitab.
class LessonPage extends ConsumerStatefulWidget {
  const LessonPage({super.key, required this.lessonId});

  final int lessonId;

  static Future<void> open(BuildContext context, int lessonId) {
    // Step by step: a lesson that is not open yet offers the one the student is at,
    // or to turn step by step off and open it all the same.
    final container = ProviderScope.containerOf(context, listen: false);
    final at = container.read(lockedByProvider(lessonId));
    if (at != null) {
      return showLockedSheet(
        context,
        lesson: container.read(lessonsProvider).requireValue.firstWhere((l) => l.id == lessonId),
        at: at,
        goOn: () => context.mounted ? open(context, at.id) : null,
        openAnyway: () {
          container.read(settingsProvider.notifier).setStepByStep(false);
          if (context.mounted) open(context, lessonId);
        },
      );
    }
    // Otherwise the route restores focus to the search field on the way back,
    // popping the keyboard up on the home page.
    FocusManager.instance.primaryFocus?.unfocus();
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LessonPage(lessonId: lessonId)));
  }

  @override
  ConsumerState<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends ConsumerState<LessonPage> {
  /// False until the player has moved to this page's lesson. Until then the lesson that
  /// was playing before must not show, or the kitab opens at its page and then jumps.
  bool _arrived = false;

  /// The page in view, where the full kitab opens, and the lesson it belongs to.
  int? _page, _pageOf;

  /// Kept to say "left" when the page closes, when [ref] can no longer be used.
  late final _onScreen = ref.read(lessonOnScreenProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final all = await ref.read(lessonsProvider.future);
      final lesson = all.where((l) => l.id == widget.lessonId).firstOrNull;
      if (lesson != null && mounted) await ref.read(playerProvider.notifier).open(lesson);
    });
  }

  @override
  void dispose() {
    final shown = _pageOf ?? widget.lessonId;
    Future.microtask(() => _onScreen.hide(shown)); // not while the tree is being torn down
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final playing = ref.watch(playerProvider.select((s) => s.lesson));
    if (playing?.id == widget.lessonId) _arrived = true;
    final lesson = _arrived ? playing : ref.watch(lessonByIdProvider(widget.lessonId));
    final subtitle = lesson?.kitab.title ?? '';

    if (lesson == null) return const Scaffold(body: SizedBox());
    if (lesson.id != _pageOf) {
      _pageOf = lesson.id;
      _page = null; // another lesson: its own start page
      final shown = _pageOf!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _onScreen.show(shown));
    }

    Widget title(bool landscape) => landscape
        // One line in landscape: every pixel of height goes to the kitab.
        ? Text.rich(
            TextSpan(
              text: '${t.lessonN(lesson.number)}  ',
              children: [
                TextSpan(
                  text: subtitle,
                  style: TextStyle(fontFamily: UiFonts.classical, fontSize: 14, color: p.muted),
                ),
              ],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.lessonN(lesson.number)),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontFamily: UiFonts.classical, fontSize: 14, color: p.muted),
              ),
            ],
          );

    return KitabScaffold(
      appBar: (landscape, toolbarHeight) => AppBar(
        titleSpacing: 4,
        leadingWidth: 60,
        leading: const Center(child: SoftBackButton()),
        toolbarHeight: toolbarHeight,
        title: Row(
          children: [
            FullKitabCover(
              kitab: lesson.kitab,
              width: landscape ? 25 : 32,
              radius: 4,
              onTap: () => KitabReaderPage.open(context, lesson.kitab, page: _page ?? lesson.startPage),
            ),
            const SizedBox(width: 12),
            Expanded(child: title(landscape)),
          ],
        ),
        actions: [
          DownloadButton(lesson: lesson),
          const SizedBox(width: 4),
        ],
      ),
      kitab: (landscape, focus, toggleFocus) => KitabView(
        key: ValueKey(lesson.id),
        kitab: lesson.kitab,
        startPage: lesson.startPage,
        firstPage: lesson.startPage,
        lastPage: lesson.lastPage,
        onPageChanged: (page) => _page = page,
        onTap: toggleFocus,
        fitWidth: landscape,
        focus: focus,
      ),
      controls: (landscape) => PlayerPanel(compact: landscape),
    );
  }
}
