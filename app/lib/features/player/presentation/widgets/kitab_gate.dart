import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/audio_hosts.dart';
import '../../../../core/theme/app_icons.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/pill_button.dart';
import '../../../../core/widgets/thin_progress.dart';
import '../../../../l10n/gen/app_localizations.dart';
import '../../../lessons/domain/entities/kitab.dart';
import '../../data/kitab_files.dart';

final kitabFilesProvider = Provider((ref) => KitabFiles(urisFor: ref.watch(audioHostsProvider).urisFor));

/// A kitab's scan: here ([ready]), or how much of it is ([progress], 0..1), whether more is coming, and whether the last
/// try broke off. Neither coming nor failed, with some of it here: paused.
typedef KitabFileState = ({bool ready, bool running, bool failed, double progress});

final kitabFileProvider = NotifierProvider.family<KitabFile, KitabFileState, Kitab>(KitabFile.new);

/// The download goes on while the student listens or looks around, and what came is kept, also when the app is closed.
class KitabFile extends Notifier<KitabFileState> {
  KitabFile(this.kitab);

  final Kitab kitab;

  /// Of the download that runs.
  CancelToken? _stop;

  /// The last download, which may still be letting go of the file: only one writes to it.
  Future<void> _last = Future.value();

  @override
  KitabFileState build() => KitabFiles.has(kitab)
      ? (ready: true, running: false, failed: false, progress: 1)
      : (ready: false, running: false, failed: false, progress: KitabFiles.begun(kitab));

  void _set({bool ready = false, bool running = false, bool failed = false, double? progress}) =>
      state = (ready: ready, running: running, failed: failed, progress: progress ?? state.progress);

  /// Begins, or goes on from where it was.
  Future<void> download() {
    if (state.ready || state.running) return Future.value();
    final stop = _stop = CancelToken(), before = _last;
    _set(running: true);
    return _last = _fetch(stop, before);
  }

  Future<void> _fetch(CancelToken stop, Future<void> before) async {
    await before;
    bool current() => identical(_stop, stop);
    if (!current()) return;
    try {
      await ref
          .read(kitabFilesProvider)
          .download(
            kitab,
            cancel: stop,
            onProgress: (p) {
              if (current()) _set(running: true, progress: p);
            },
          );
      _stop = null; // the last bytes came just as it was stopped: here all the same
      _set(ready: true, progress: 1);
    } on Object {
      if (current()) _set(failed: true, progress: KitabFiles.begun(kitab));
    }
  }

  void pause() {
    if (!state.running) return;
    _halt();
    _set();
  }

  void _halt() {
    _stop?.cancel();
    _stop = null;
  }

  /// Stops it and forgets what came.
  Future<void> dismiss() async {
    if (state.ready) return;
    _halt();
    _set(progress: 0);
    final before = _last;
    await (_last = () async {
      await before;
      if (!state.ready) await ref.read(kitabFilesProvider).discard(kitab);
    }());
  }
}

/// Shows [child] once the kitab's scan is on the phone. Until then it offers the download, with its size; while it comes,
/// how far it is, with pause and cancel.
class KitabGate extends ConsumerWidget {
  const KitabGate({super.key, required this.kitab, required this.child});

  final Kitab kitab;
  final Widget Function() child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!kitab.isRemote) return child();
    final file = ref.watch(kitabFileProvider(kitab));
    if (file.ready) return child();

    final t = AppLocalizations.of(context);
    final p = AppPalette.of(context);
    final ctrl = ref.read(kitabFileProvider(kitab).notifier);
    String mb(double bytes) => (bytes / 1e6).toStringAsFixed(1);
    final size = mb(kitab.pdfBytes!.toDouble());
    final begun = file.running || file.progress > 0;
    final soFar = t.downloadSize(mb(kitab.pdfBytes! * file.progress), size);
    return LayoutBuilder(
      builder: (context, box) {
        // On its side a phone has no height for the picture: the buttons come first.
        final low = box.maxHeight < 240, gap = low ? 8.0 : 16.0;
        return ColoredBox(
          color: p.canvas,
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: low ? 460 : 340),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!low) ...[Icon(AppIcons.book, size: 44, color: p.primary), const SizedBox(height: 16)],
                    Text(
                      file.failed ? t.downloadFailed : t.kitabDownloadNote(size),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.body, fontSize: 15, height: 1.5),
                    ),
                    SizedBox(height: gap + 4),
                    if (!begun)
                      PillButton(
                        icon: file.failed ? AppIcons.repeat : AppIcons.download,
                        label: file.failed ? t.retry : t.downloadKitab,
                        onTap: ctrl.download,
                      )
                    else ...[
                      ThinProgress(file.progress, height: 6),
                      const SizedBox(height: 10),
                      Text(
                        file.running || file.failed ? soFar : '${t.paused} · $soFar',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.muted, fontSize: 14, height: 20 / 14),
                      ),
                      SizedBox(height: gap),
                      Row(
                        spacing: 10,
                        children: [
                          Expanded(
                            child: file.running
                                ? TonalPill(icon: AppIcons.pause, label: t.pauseDownload, onTap: ctrl.pause)
                                : TonalPill(
                                    icon: file.failed ? AppIcons.repeat : AppIcons.play,
                                    label: file.failed ? t.retry : t.resumeDownload,
                                    onTap: ctrl.download,
                                  ),
                          ),
                          Expanded(
                            child: TonalPill(
                              icon: AppIcons.close,
                              label: MaterialLocalizations.of(context).cancelButtonLabel,
                              onTap: ctrl.dismiss,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
