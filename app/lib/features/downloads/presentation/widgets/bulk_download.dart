import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/lesson.dart';
import '../../../player/presentation/widgets/kitab_gate.dart';
import '../../domain/entities/bulk_downloads.dart';
import '../bulk_downloads_provider.dart';
import 'download_mark.dart';
import '../downloads_providers.dart';

BulkView _watch(WidgetRef ref, List<Lesson> lessons) {
  final bulk = ref.watch(bulkDownloadsProvider);
  return ref.watch(downloadsProvider.select((s) => bulkView(lessons, s.value ?? const {}, bulk)));
}

int _mb(int bytes) => bytes ~/ (1024 * 1024);

/// "151 MB", or "1.5 GB".
String _size(AppLocalizations t, int bytes) => _mb(bytes) < 1000
    ? t.megabytes('${(bytes / (1024 * 1024)).round()}')
    : t.gigabytes((bytes / (1024 * 1024 * 1024)).toStringAsFixed(1));

/// "356 of 756 MB". Rounded down, so that it never says "756 of 756" before the last byte.
String _soFar(AppLocalizations t, int got, int size) =>
    t.downloadSize('${_mb(got)}', '${(size / (1024 * 1024)).round()}');

/// All the lessons of a kitab and the kitab itself, to study without internet, on one button: "Download" with how much is still to come, then how far it is with
/// pause and cancel, then "Downloaded". It keeps its place and size, so nothing moves.
class BulkDownloadPill extends ConsumerWidget {
  const BulkDownloadPill({super.key, required this.lessons});

  final List<Lesson> lessons;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final v = _watch(ref, lessons);
    final ctrl = ref.read(bulkDownloadsProvider.notifier);
    final kitab = lessons.first.kitab, pages = kitabFileProvider(kitab);
    final file = ref.watch(pages), scan = ref.read(pages.notifier);
    final size = v.size + (kitab.pdfBytes ?? 0), got = v.got + ((kitab.pdfBytes ?? 0) * file.progress).floor();
    // The lessons are here: what is left is the kitab.
    final phase = v.phase != BulkPhase.done || file.ready
        ? v.phase
        : file.running
        ? BulkPhase.running
        : BulkPhase.idle;
    switch (phase) {
      case BulkPhase.done:
        return TonalPill(onGround: true, mark: const DownloadMark.done(), label: t.downloaded);
      case BulkPhase.idle:
        return Tooltip(
          message: t.downloadAll,
          child: TonalPill(
            onGround: true,
            icon: AppIcons.download,
            label: '${t.download} · ${_size(t, math.max(size - got, 1024 * 1024))}',
            onTap: () {
              scan.download();
              ctrl.start(lessons);
            },
          ),
        );
      case BulkPhase.running || BulkPhase.paused:
        final paused = phase == BulkPhase.paused;
        return TonalPill(
          onGround: true,
          child: Row(
            children: [
              _Action(
                icon: paused ? AppIcons.play : AppIcons.pause,
                label: paused ? t.resumeDownload : t.pauseDownload,
                onTap: () {
                  paused ? scan.download() : scan.pause();
                  paused ? ctrl.resume(lessons) : ctrl.pause(lessons);
                },
                ring: size == 0 ? 0 : got / size,
              ),
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _soFar(t, got, size),
                    maxLines: 1,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: paused ? p.muted : p.primary),
                  ),
                ),
              ),
              _Action(
                icon: AppIcons.close,
                label: MaterialLocalizations.of(context).cancelButtonLabel,
                onTap: () {
                  scan.dismiss();
                  ctrl.cancel(lessons);
                },
              ),
            ],
          ),
        );
    }
  }
}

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
        radius: 24,
        child: SizedBox.square(
          dimension: TonalPill.height,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (ring != null)
                SizedBox.square(
                  dimension: 24,
                  child: CircularProgressIndicator(value: ring, strokeWidth: 2.2, backgroundColor: p.off),
                ),
              Icon(icon, size: ring == null ? 18 : 12, color: ring == null ? p.muted : p.primary),
            ],
          ),
        ),
      ),
    );
  }
}
