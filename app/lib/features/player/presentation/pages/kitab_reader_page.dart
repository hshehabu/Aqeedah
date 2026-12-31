import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../../../core/storage/preferences_provider.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/page_header.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../../../lessons/domain/entities/kitab.dart';
import '../keep_awake.dart';
import '../widgets/kitab_gate.dart';
import '../widgets/kitab_scaffold.dart';
import '../widgets/kitab_view.dart';
import '../widgets/page_slider.dart';
import '../widgets/scan_page.dart';
import 'lesson_page.dart';
import '../../../study/presentation/study_providers.dart';
import '../../../lessons/presentation/widgets/kitab_name.dart';

/// The full kitab, for reading without the player. Audio that is playing goes on.
/// The page is remembered for the next time.
class KitabReaderPage extends ConsumerStatefulWidget {
  const KitabReaderPage({super.key, required this.kitab, required this.page});

  final Kitab kitab;
  final int page;

  static String _key(Kitab kitab) => 'reader.page.v1.${kitab.id}';

  /// Opens at [page], or where the reader left off.
  static Future<void> open(BuildContext context, Kitab kitab, {int? page}) {
    final preferences = ProviderScope.containerOf(context).read(preferencesProvider);
    final start = math.max(page ?? preferences.getInt(_key(kitab)) ?? 1, kitab.firstPage);
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KitabReaderPage(kitab: kitab, page: start),
      ),
    );
  }

  @override
  ConsumerState<KitabReaderPage> createState() => _KitabReaderPageState();
}

class _KitabReaderPageState extends ConsumerState<KitabReaderPage> {
  final _view = GlobalKey<KitabViewState>();
  late final _page = ValueNotifier(widget.page);

  /// The page under the thumb while the slider is dragged.
  final _target = ValueNotifier<int?>(null);

  @override
  void dispose() {
    _page.dispose();
    _target.dispose();
    super.dispose();
  }

  void _onPage(int page) {
    _page.value = page;
    ref.read(preferencesProvider).setInt(KitabReaderPage._key(widget.kitab), page).ignore();
  }

  @override
  Widget build(BuildContext context) {
    final kitab = widget.kitab;
    if (kitab.isRemote && !ref.watch(kitabFileProvider(kitab)).ready) {
      return Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              _title(),
              Expanded(
                child: KitabGate(kitab: kitab, child: SizedBox.shrink),
              ),
            ],
          ),
        ),
      );
    }
    return _reader(context);
  }

  Widget _title({Widget? trailing, bool thin = false}) => PageHeader(
    space: EdgeInsets.only(top: thin ? 4 : 12, bottom: spaceUnderBar),
    title: KitabName(widget.kitab, size: 18, height: 28, maxLines: 1),
    trailing: trailing,
  );

  Widget _reader(BuildContext context) {
    ref.watch(keepAwakeProvider);
    final scans = kitabDocument(widget.kitab);
    return KitabScaffold(
      bar: (landscape, thin) => _title(
        trailing: _LessonButton(page: _page, kitab: widget.kitab),
        thin: thin,
      ),
      kitab: (landscape, focus, toggleFocus) => Stack(
        children: [
          KitabView(
            key: _view,
            kitab: widget.kitab,
            startPage: widget.page,
            firstPage: widget.kitab.firstPage,
            onPageChanged: _onPage,
            onTap: toggleFocus,
            fitWidth: landscape,
            focus: focus,
          ),
          Positioned.fill(
            child: PdfDocumentViewBuilder(
              documentRef: scans,
              builder: (context, document) => document == null
                  ? const SizedBox.shrink()
                  : PageScrub(document: document, target: _target, fitWidth: landscape),
            ),
          ),
        ],
      ),
      controls: (landscape) => PdfDocumentViewBuilder(
        documentRef: scans,
        builder: (context, document) => PageSlider(
          page: _page,
          target: _target,
          first: widget.kitab.firstPage,
          count: document?.pages.length ?? widget.page,
          offset: widget.kitab.pageOffset,
          onGo: (page) => _view.currentState?.goTo(page, jump: true),
        ),
      ),
    );
  }
}

/// The lesson that explains the page in view: tap to listen to it.
class _LessonButton extends ConsumerWidget {
  const _LessonButton({required this.page, required this.kitab});

  final ValueNotifier<int> page;
  final Kitab kitab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessons = (ref.watch(lessonsProvider).value ?? const []).where((l) => l.kitab == kitab);
    final lessonFor = ref.watch(lessonForPageProvider);
    return ValueListenableBuilder(
      valueListenable: page,
      builder: (context, page, _) {
        final lesson = lessonFor(lessons, page);
        if (lesson == null) {
          // Between two lessons but read in neither: the earphone crossed out, explained on a tap.
          final inside =
              lessons.any((l) => l.startPage < page) && lessons.any((l) => (l.lastPage ?? l.startPage) > page);
          if (!inside) return const SizedBox.shrink();
          return Tooltip(
            message: AppLocalizations.of(context).notInAudio,
            triggerMode: TooltipTriggerMode.tap,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(Icons.headset_off_rounded, size: 20, color: AppPalette.of(context).muted),
            ),
          );
        }
        return Tooltip(
          message: AppLocalizations.of(context).lessonExplains,
          child: SizedBox(
            width: 92,
            child: TonalPill(
              label: '${lesson.number}',
              // Step by step: a lock until the lessons before it are done.
              icon: ref.watch(lockedByProvider(lesson.id)) == null ? AppIcons.headphones : AppIcons.lock,
              onTap: () => LessonPage.open(context, lesson.id, kitab: true),
            ),
          ),
        );
      },
    );
  }
}
