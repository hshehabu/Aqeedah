import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/soft_back_button.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../downloads/presentation/widgets/download_button.dart';
import '../../../lessons/presentation/providers/lessons_providers.dart';
import '../player_providers.dart';
import '../widgets/kitab_view.dart';
import '../widgets/player_panel.dart';

/// The kitab, opened at the lesson's start page, with the player underneath.
/// Follows the player: skipping to another lesson re-opens the kitab at its page.
///
/// Tapping the kitab toggles focus mode (no app bar, controls or system bars);
/// in landscape the controls shrink to one row and the page fits the width.
class LessonPage extends ConsumerStatefulWidget {
  const LessonPage({super.key, required this.lessonId});

  final int lessonId;

  static Future<void> open(BuildContext context, int lessonId) {
    // Otherwise the route restores focus to the search field on the way back,
    // popping the keyboard up on the home page.
    FocusManager.instance.primaryFocus?.unfocus();
    return Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => LessonPage(lessonId: lessonId)));
  }

  @override
  ConsumerState<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends ConsumerState<LessonPage> with SingleTickerProviderStateMixin {
  bool _focus = false;

  /// 0 = normal, 1 = focus mode. The bars fold away with it and the page grows.
  late final _focusAnimation = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
  late final _focusAmount = CurvedAnimation(parent: _focusAnimation, curve: Curves.easeInOut);

  /// False until the player has moved to this page's lesson. Until then the lesson that
  /// was playing before must not show, or the kitab opens at its page and then jumps.
  bool _arrived = false;

  /// Room of the system bars, remembered while focus mode hides them: otherwise it
  /// drops to zero at once and the page jumps.
  EdgeInsets _systemBars = EdgeInsets.zero;
  Orientation? _orientation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final all = await ref.read(lessonsProvider.future);
      final lesson = all.where((l) => l.id == widget.lessonId).firstOrNull;
      if (lesson != null && mounted) await ref.read(playerProvider.notifier).open(lesson);
    });
  }

  void _toggleFocus() {
    setState(() => _focus = !_focus);
    _focus ? _focusAnimation.forward() : _focusAnimation.reverse();
    SystemChrome.setEnabledSystemUIMode(_focus ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
  }

  @override
  void dispose() {
    if (_focus) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _focusAmount.dispose();
    _focusAnimation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final media = MediaQuery.of(context);
    final landscape = media.orientation == Orientation.landscape;
    final now = media.viewPadding;
    if (_orientation != media.orientation) {
      _orientation = media.orientation;
      _systemBars = now;
    } else {
      final kept = _systemBars;
      _systemBars = EdgeInsets.fromLTRB(
        math.max(kept.left, now.left),
        math.max(kept.top, now.top),
        math.max(kept.right, now.right),
        math.max(kept.bottom, now.bottom),
      );
    }
    final bars = _systemBars;
    final toolbarHeight = landscape ? 44.0 : kToolbarHeight;
    final playing = ref.watch(playerProvider.select((s) => s.lesson));
    if (playing?.id == widget.lessonId) _arrived = true;
    final lesson = _arrived ? playing : ref.watch(lessonByIdProvider(widget.lessonId));
    final subtitle = lesson?.kitab.title ?? '';

    final appBar = AppBar(
      titleSpacing: 4,
      leadingWidth: 60,
      leading: const Center(child: SoftBackButton()),
      toolbarHeight: toolbarHeight,
      title: lesson == null
          ? null
          : landscape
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
            ),
      actions: [
        if (lesson != null) DownloadButton(lesson: lesson),
        const SizedBox(width: 4),
      ],
    );

    return PopScope(
      // Back leaves focus mode first.
      canPop: !_focus,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _focus) _toggleFocus();
      },
      child: MediaQuery(
        data: media.copyWith(padding: bars, viewPadding: bars),
        child: Scaffold(
          body: lesson == null
              ? const SizedBox()
              : Column(
                  children: [
                    _Folding(
                      focus: _focusAmount,
                      edge: Alignment.bottomCenter,
                      child: SizedBox(height: toolbarHeight + bars.top, child: appBar),
                    ),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: _focusAmount,
                        // In focus mode the page stays clear of the camera cut-out.
                        builder: (context, child) => ColoredBox(
                          color: Color.lerp(p.kitabDesk, Colors.white, _focusAmount.value)!,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(bars.left, bars.top * _focusAmount.value, bars.right, 0),
                            child: child,
                          ),
                        ),
                        child: KitabView(
                          key: ValueKey(lesson.kitab.number),
                          kitab: lesson.kitab,
                          startPage: lesson.startPage,
                          onTap: _toggleFocus,
                          fitWidth: landscape,
                          focus: _focusAmount,
                        ),
                      ),
                    ),
                    _Folding(
                      focus: _focusAmount,
                      edge: Alignment.topCenter,
                      child: PlayerPanel(compact: landscape),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// A bar that slides off its screen edge as focus mode opens. It stays in the tree, so
/// it comes back complete instead of being rebuilt.
class _Folding extends StatelessWidget {
  const _Folding({required this.focus, required this.edge, required this.child});

  final Animation<double> focus;

  /// The side of the bar that stays visible longest (the one next to the kitab).
  final Alignment edge;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: focus,
    builder: (context, child) => ClipRect(
      child: Align(
        alignment: edge,
        heightFactor: 1 - focus.value,
        child: ExcludeSemantics(excluding: focus.value == 1, child: child),
      ),
    ),
    child: child,
  );
}
