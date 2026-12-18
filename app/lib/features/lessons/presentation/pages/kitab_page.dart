import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/list_end.dart';
import '../../../../core/widgets/soft_back_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/widgets/bulk_download.dart';
import '../../../player/presentation/pages/kitab_reader_page.dart';
import '../../../player/presentation/player_providers.dart';
import '../../../player/presentation/widgets/full_kitab_cover.dart';
import '../../../player/presentation/widgets/kitab_view.dart';
import '../../../player/presentation/widgets/mini_player.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import '../providers/lessons_providers.dart';
import '../widgets/lesson_tile.dart';
import '../widgets/mode_switch.dart';

/// One kitab: its cover and progress, then a card for every lesson. Opens at the lesson last listened to.
class KitabPage extends ConsumerStatefulWidget {
  const KitabPage({super.key, required this.kitab});

  final int kitab;

  static Future<void> open(BuildContext context, int kitab) {
    FocusManager.instance.primaryFocus?.unfocus();
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KitabPage(kitab: kitab)));
  }

  @override
  ConsumerState<KitabPage> createState() => _KitabPageState();
}

class _KitabPageState extends ConsumerState<KitabPage> {
  final _lastKey = GlobalKey();
  final _scroll = ScrollController();
  bool _scrolled = false, _titleInBar = false;

  // Rough heights used only to jump near a lesson that is not built yet.
  static const _headerHeight = 224.0;
  static const _rowHeight = 68.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final scrolled = _scroll.offset > 8; // divider under the top bar once the list moves
      final title = _scroll.offset > 70;
      if (scrolled != _scrolled || title != _titleInBar) {
        setState(() {
          _scrolled = scrolled;
          _titleInBar = title;
        });
      }
    });
    // Ready by the time a lesson is tapped.
    final kitab = _book?.kitab;
    if (kitab != null) Future.delayed(const Duration(milliseconds: 350), () => warmUpKitab(kitab));
    WidgetsBinding.instance.addPostFrameCallback((_) => _revealLast());
  }

  void _revealLast() {
    final last = ref.read(progressProvider).lastLesson;
    if (!mounted || last == null || !_scroll.hasClients) return;
    final i = _lessons.indexWhere((l) => l.id == last);
    if (i < 0) return;
    final bottom = _headerHeight + (i + 1) * _rowHeight;
    if (bottom < _scroll.position.viewportDimension) return; // already in view
    _scroll.jumpTo((_headerHeight + i * _rowHeight - 200).clamp(0.0, _scroll.position.maxScrollExtent));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _lastKey.currentContext;
      if (target != null && target.mounted) Scrollable.ensureVisible(target, alignment: 0.35);
    });
  }

  KitabLessons? get _book =>
      ref.read(kitabLessonsProvider).value?.where((k) => k.kitab.number == widget.kitab).firstOrNull;
  List<Lesson> get _lessons => _book?.lessons ?? const [];

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final book = ref.watch(kitabLessonsProvider).value?.where((k) => k.kitab.number == widget.kitab).firstOrNull;
    final last = ref.read(progressProvider).lastLesson;

    // Back, and the title once the header has scrolled away.
    final topBar = SizedBox(
      height: 58,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 20, 0),
        child: Row(
          children: [
            const SoftBackButton(),
            const SizedBox(width: 12),
            Expanded(
              child: AnimatedOpacity(
                opacity: _titleInBar ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Text(
                  book?.kitab.title ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: UiFonts.classical,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: p.title,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      bottomNavigationBar: ref.watch(playerProvider.select((s) => s.lesson != null)) ? const MiniPlayer() : null,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            topBar,
            AnimatedOpacity(
              opacity: _scrolled ? 1 : 0,
              duration: const Duration(milliseconds: 150),
              child: Divider(height: 1, color: p.border),
            ),
            Expanded(
              child: book == null
                  ? const SizedBox.shrink()
                  : CustomScrollView(
                      controller: _scroll,
                      slivers: [
                        SliverToBoxAdapter(child: _Header(book: book)),
                        // Stays in view over the lessons: it tells how they open.
                        PinnedHeaderSliver(
                          child: ColoredBox(
                            color: Theme.of(context).scaffoldBackgroundColor,
                            child: const Padding(
                              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
                              child: Align(
                                alignment: AlignmentDirectional.centerStart,
                                heightFactor: 1,
                                child: ModeSwitch(),
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                          sliver: SliverList.separated(
                            itemCount: book.lessons.length,
                            itemBuilder: (_, i) {
                              final lesson = book.lessons[i];
                              return LessonTile(key: lesson.id == last ? _lastKey : null, lesson: lesson);
                            },
                            separatorBuilder: (_, _) => const SizedBox(height: 8),
                          ),
                        ),
                        const SliverToBoxAdapter(child: ListEnd()),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The cover, with title, lesson count, progress and download beside it.
class _Header extends ConsumerWidget {
  const _Header({required this.book});

  final KitabLessons book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final ids = book.lessons.map((l) => l.id).toSet();
    final done = ref.watch(progressProvider.select((s) => s.completed.where(ids.contains).length));
    final total = book.lessons.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          FullKitabCover(
            kitab: book.kitab,
            width: 112,
            heroTag: 'cover-${book.kitab.id}',
            onTap: () => KitabReaderPage.open(context, book.kitab),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.kitab.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: UiFonts.classical,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    color: p.title,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  done == 0 ? t.lessonsInKitab(total) : t.completedCount(done, total),
                  style: TextStyle(fontSize: 13, color: p.muted),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: total == 0 ? 0 : done / total,
                  minHeight: 4,
                  borderRadius: BorderRadius.circular(2),
                  backgroundColor: p.border,
                ),
                const SizedBox(height: 4),
                BulkDownloadLine(lessons: book.lessons),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
