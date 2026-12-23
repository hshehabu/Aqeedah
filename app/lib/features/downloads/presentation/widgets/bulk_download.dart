import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../domain/entities/bulk_downloads.dart';
import '../bulk_downloads_provider.dart';
import '../downloads_providers.dart';

BulkView _watch(WidgetRef ref, List<Lesson> lessons) {
  final bulk = ref.watch(bulkDownloadsProvider);
  return ref.watch(downloadsProvider.select((s) => bulkView(lessons, s.value ?? const {}, bulk)));
}

String _mb(int bytes) => (bytes / (1024 * 1024)).round().toString();

/// "756 MB", or "356 of 756 MB" once something is here. Rounded down, so that it never says
/// "756 of 756" before the last byte.
String _amount(AppLocalizations t, BulkView v) =>
    v.got < 1024 * 1024 ? t.megabytes(_mb(v.size)) : t.downloadSize('${v.got ~/ (1024 * 1024)}', _mb(v.size));

/// One quiet line in a book's header: "Download all", then the megabytes with pause and
/// cancel, then "Downloaded". The height never changes, so nothing below it moves.
class BulkDownloadLine extends ConsumerWidget {
  const BulkDownloadLine({super.key, required this.lessons});

  final List<Lesson> lessons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (lessons.isEmpty) return const SizedBox.shrink();
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final v = _watch(ref, lessons);
    final ctrl = ref.read(bulkDownloadsProvider.notifier);
    final muted = TextStyle(fontSize: 13, color: p.muted);
    final isPaused = v.phase == BulkPhase.paused;

    final child = switch (v.phase) {
      BulkPhase.idle => Align(
        alignment: AlignmentDirectional.centerStart,
        child: InkWell(
          onTap: () => ctrl.start(lessons),
          borderRadius: BorderRadius.circular(AppPalette.radius),
          child: SizedBox(
            height: 40,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_circle_down_outlined, size: 20, color: p.primary),
                const SizedBox(width: 8),
                Flexible(
                  child: Text.rich(
                    TextSpan(
                      text: t.downloadAll,
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.primary),
                      children: [TextSpan(text: ' · ${_amount(t, v)}', style: muted)],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        ),
      ),
      BulkPhase.done => Row(
        children: [
          Icon(Icons.check_rounded, size: 18, color: p.muted),
          const SizedBox(width: 8),
          Text(t.downloaded, style: muted),
        ],
      ),
      BulkPhase.running || BulkPhase.paused => Row(
        children: [
          Expanded(
            child: Text(
              t.downloadSize('${v.got ~/ (1024 * 1024)}', _mb(v.size)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: isPaused ? p.muted : p.primary),
            ),
          ),
          _Action(
            icon: isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            label: isPaused ? t.resumeDownload : t.pauseDownload,
            onTap: () => isPaused ? ctrl.resume(lessons) : ctrl.pause(lessons),
            ring: v.size == 0 ? 0 : v.got / v.size,
          ),
          _cancel(context, ctrl, lessons),
        ],
      ),
    };
    return SizedBox(height: 40, child: child);
  }
}

Widget _cancel(BuildContext context, BulkDownloadsController ctrl, List<Lesson> lessons) => _Action(
  icon: Icons.close_rounded,
  label: MaterialLocalizations.of(context).cancelButtonLabel,
  onTap: () => ctrl.cancel(lessons),
);

class _Action extends StatelessWidget {
  const _Action({required this.icon, required this.label, required this.onTap, this.ring});

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Draws the icon small inside a progress ring (0..1).
  final double? ring;

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Tooltip(
      message: label,
      child: InkResponse(
        onTap: onTap,
        radius: 20,
        child: SizedBox(
          width: 40,
          height: 36,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (ring != null)
                SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(value: ring, strokeWidth: 2, backgroundColor: p.border),
                ),
              Icon(icon, size: ring == null ? 20 : 12, color: ring == null ? p.muted : p.primary),
            ],
          ),
        ),
      ),
    );
  }
}
