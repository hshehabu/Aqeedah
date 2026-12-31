import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/arabic_text.dart';
import '../../../../core/widgets/soft_card.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../progress/presentation/progress_providers.dart';
import '../../domain/entities/kitab.dart';
import '../../domain/entities/lesson.dart';
import 'lesson_tile.dart';

/// The chapters of a kitab on one card. A tap opens one to its lessons, or closes it again; the
/// one with [study], which carries [studyKey], is open from the start. One opened low on the screen moves up,
/// so its lessons are seen without another slide.
class ChaptersCard extends StatefulWidget {
  const ChaptersCard({super.key, required this.chapters, this.study, this.studyKey, this.open = const {}});

  final List<TopicLessons> chapters;
  final Lesson? study;
  final Key? studyKey;

  /// Other chapters that are open from the start.
  final Set<String> open;

  @override
  State<ChaptersCard> createState() => _ChaptersCardState();
}

class _ChaptersCardState extends State<ChaptersCard> {
  /// A lesson under two chapters is met in the one it starts in.
  late final _here = widget.study?.topics.firstOrNull;
  late final Set<String> _open = {?_here, ...widget.open};

  /// The chapter of [context] is open: all of it into view, or as much as there is room for under its name.
  void _show(BuildContext context) {
    final list = Scrollable.of(context).position, box = context.findRenderObject()!;
    if (list.isScrollingNotifier.value) return; // the student is already on the way elsewhere
    final view = RenderAbstractViewport.of(box);
    final whole = view.getOffsetToReveal(box, 1).offset, name = view.getOffsetToReveal(box, 0).offset;
    final to = math.min(whole, name - 8).clamp(0.0, list.maxScrollExtent);
    if (to <= list.pixels) return;
    list.animateTo(to, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) => SoftCard(
    child: Column(
      children: [
        for (final chapter in widget.chapters)
          Builder(
            builder: (context) => Column(
              children: [
                _Heading(
                  chapter: chapter,
                  open: _open.contains(chapter.name),
                  onTap: () => setState(() {
                    if (!_open.remove(chapter.name)) _open.add(chapter.name);
                  }),
                ),
                AnimatedSize(
                  onEnd: () => _open.contains(chapter.name) ? _show(context) : null,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: _open.contains(chapter.name)
                      ? Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Column(
                            spacing: 2,
                            children: [
                              for (final lesson in chapter.lessons)
                                LessonTile(
                                  key: lesson == widget.study && chapter.name == _here ? widget.studyKey : null,
                                  lesson: lesson,
                                ),
                            ],
                          ),
                        )
                      : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}

class _Heading extends ConsumerWidget {
  const _Heading({required this.chapter, required this.open, required this.onTap});

  final TopicLessons chapter;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final lessons = chapter.lessons;
    final heard = ref.watch(progressProvider.select((s) => s.doneOf(chapter.ids))) == lessons.length;
    final range = lessons.length == 1
        ? t.lessonN(lessons.first.number)
        : t.lessonsFromTo(lessons.first.number, lessons.last.number);
    return Semantics(
      expanded: open,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppPalette.rowRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 66),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(14, 10, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 2,
                    children: [
                      ArabicText(chapter.name, size: 15, height: 24),
                      Row(
                        spacing: 5,
                        children: [
                          if (heard) Icon(AppIcons.check, size: 15, color: p.primary),
                          Flexible(
                            child: Text(
                              heard ? '$range · ${t.heard}' : range,
                              style: TextStyle(fontSize: 14, height: 20 / 14, color: p.muted),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                AnimatedRotation(
                  turns: open ? .5 : 0,
                  duration: const Duration(milliseconds: 220),
                  child: Icon(AppIcons.down, size: 20, color: p.icon),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
