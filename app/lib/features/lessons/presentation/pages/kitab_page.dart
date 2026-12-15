import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/sheikh_logo.dart';
import '../../../../core/widgets/soft_back_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/widgets/bulk_download.dart';
import '../../../player/presentation/widgets/mini_player.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../../player/presentation/widgets/kitab_view.dart';
import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import '../providers/lessons_providers.dart';
import '../widgets/lesson_tile.dart';

/// One book, in the same language as the home page: a header with the title and
/// progress, then its lessons in one card. Opens at the lesson last listened to.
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
  bool _scrolled = false;

  // Rough heights used only to jump near a lesson that is not built yet.
  static const _headerHeight = 190.0;
  static const _rowHeight = 66.0;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final show = _scroll.offset > 8; // divider under the top bar once the list moves
      if (show != _scrolled) setState(() => _scrolled = show);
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

    final t = AppLocalizations.of(context);
    // The home page's top, mirrored: the back button takes the settings button's
    // place on the start side; title and logo, at the same sizes, sit on the end side.
    final topBar = Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(12, 16, 20, 8),
      child: Row(
        children: [
          const SoftBackButton(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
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
          const SizedBox(width: 14),
          const SheikhLogo(size: 52),
        ],
      ),
    );

    return Scaffold(
      bottomNavigationBar: const MiniPlayer(),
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
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                          sliver: SliverToBoxAdapter(
                            child: _LessonsCard(lessons: book.lessons, lastLesson: last, lastKey: _lastKey),
                          ),
                        ),
                        const SliverToBoxAdapter(child: SizedBox(height: 24)),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Title, lesson count and progress, as on the home page.
class _Header extends ConsumerWidget {
  const _Header({required this.book});

  final KitabLessons book;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final numbers = book.lessons.map((l) => l.id).toSet();
    final done = ref.watch(progressProvider.select((s) => s.completed.where(numbers.contains).length));
    final total = book.lessons.length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            book.kitab.title,
            style: TextStyle(
              fontFamily: UiFonts.classical,
              fontSize: 26,
              fontWeight: FontWeight.w700,
              color: p.title,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Text(
                t.lessonsInKitab(total),
                style: TextStyle(fontSize: 13, color: p.muted),
              ),
              const Spacer(),
              Text(t.completedCount(done, total), style: TextStyle(fontSize: 12, color: p.muted)),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: total == 0 ? 0 : done / total,
            minHeight: 4,
            borderRadius: BorderRadius.circular(2),
            backgroundColor: p.border,
          ),
          const SizedBox(height: 6),
          BulkDownloadLine(lessons: book.lessons),
        ],
      ),
    );
  }
}

/// All lessons of the kitab in one bordered card.
class _LessonsCard extends StatelessWidget {
  const _LessonsCard({required this.lessons, required this.lastLesson, required this.lastKey});

  final List<Lesson> lessons;
  final int? lastLesson;
  final GlobalKey lastKey;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Material(
      color: p.canvas,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppPalette.sheetRadius),
        side: BorderSide(color: p.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (final (i, lesson) in lessons.indexed) ...[
            if (i > 0) Divider(height: 1, indent: 64, color: p.border),
            LessonTile(key: lesson.id == lastLesson ? lastKey : null, lesson: lesson),
          ],
        ],
      ),
    );
  }
}
