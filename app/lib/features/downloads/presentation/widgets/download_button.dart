import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/labelled_action.dart';
import '../../../../core/widgets/round_button.dart';
import '../../../../core/utils/format.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../domain/entities/download_status.dart';
import '../bulk_downloads_provider.dart';
import '../downloads_providers.dart';
import 'download_mark.dart';

/// How a [DownloadButton] looks: round for the corner of a page, with its name for the row under the
/// player, or the picture alone for the end of a lesson's row.
enum DownloadLook { round, labelled, plain }

/// Brings one lesson onto the phone (see [DownloadMark]). While bytes arrive a tap stops, and the
/// next one goes on from there (nothing is fetched twice). Once it is here only light dots are left,
/// which open a small menu to delete it; that is asked once more.
class DownloadButton extends ConsumerWidget {
  const DownloadButton({super.key, required this.lesson, this.look = DownloadLook.round});

  final Lesson lesson;
  final DownloadLook look;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final status = ref.watch(downloadsProvider.select((s) => s.value?[lesson.id])) ?? const NotDownloaded();
    final ctrl = ref.read(downloadsProvider.notifier);

    final quiet = look == DownloadLook.plain;
    final icon = switch (status) {
      // A start to be seen.
      Downloading(:final progress) => DownloadMark(fraction: progress.clamp(.03, 1), active: true, quiet: quiet),
      NotDownloaded(:final partial) => DownloadMark(fraction: partial > 0 ? partial.clamp(.03, 1) : 0, quiet: quiet),
      Downloaded() when look == DownloadLook.labelled => const DownloadMark.done(),
      Downloaded() => Icon(Icons.more_vert_rounded, size: 22, color: AppPalette.of(context).muted),
    };
    final size = t.megabytes(formatMegabytes(lesson.sizeBytes));
    final tooltip = switch (status) {
      Downloading() => t.stopDownload,
      Downloaded() => t.downloaded,
      NotDownloaded(:final partial) => '${partial > 0 ? t.resumeDownload : t.download} · $size',
    };

    Future<void> onTap() async {
      switch (status) {
        case Downloading():
          ref.read(bulkDownloadsProvider.notifier).pause([lesson]); // when it is part of a whole book
          ctrl.stop(lesson.id);
        case Downloaded():
          if (await _menu(context, t) != true || !context.mounted) return;
          if (await _confirmed(context, t)) await ctrl.delete(lesson.id);
        case NotDownloaded():
          try {
            await ctrl.download(lesson);
          } catch (_) {
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t.downloadFailed)));
            }
          }
      }
    }

    return switch (look) {
      DownloadLook.round => RoundButton(label: tooltip, onTap: onTap, child: icon),
      DownloadLook.labelled => Tooltip(
        message: tooltip,
        child: LabelledAction(icon: icon, label: status is Downloaded ? t.downloaded : t.download, onTap: onTap),
      ),
      DownloadLook.plain => Tooltip(
        message: tooltip,
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: SizedBox(width: 44, height: 48, child: Center(child: icon)),
        ),
      ),
    };
  }

  /// Under the button. Says first that the lesson is here and how big it is; true when "delete" is chosen.
  Future<bool?> _menu(BuildContext context, AppLocalizations t) {
    final p = AppPalette.of(context);
    final button = context.findRenderObject()! as RenderBox;
    final screen = Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    return showMenu<bool>(
      context: context,
      position: RelativeRect.fromRect(
        button.localToGlobal(Offset(0, button.size.height + 4), ancestor: screen) & button.size,
        Offset.zero & screen.size,
      ),
      items: [
        PopupMenuItem(
          enabled: false,
          height: 40,
          child: Text(
            '${t.downloaded} · ${t.megabytes(formatMegabytes(lesson.sizeBytes))}',
            style: TextStyle(fontSize: 14, color: p.muted),
          ),
        ),
        PopupMenuItem(
          value: true,
          child: Row(
            spacing: 10,
            children: [
              Icon(Icons.delete_outline_rounded, size: 22, color: p.destructive),
              Flexible(
                child: Text(t.deleteDownload, style: TextStyle(fontSize: 15, color: p.destructive)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<bool> _confirmed(BuildContext context, AppLocalizations t) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(t.lessonN(lesson.number)),
        content: Text(t.deleteDownloadQuestion(formatMegabytes(lesson.sizeBytes))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
          ),
          // Plain, in the warning colour: deleting is never the button that invites the tap.
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            style: TextButton.styleFrom(foregroundColor: AppPalette.of(c).destructive),
            child: Text(t.deleteDownload),
          ),
        ],
      ),
    );
    return ok ?? false;
  }
}
