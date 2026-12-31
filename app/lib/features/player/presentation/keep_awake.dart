import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../settings/presentation/settings_providers.dart';

const _channel = MethodChannel('dars/screen'); // MainActivity.kt

/// Watched by the pages of a lesson and by the full kitab: as long as one is open the screen stays on, if the
/// student has chosen that. Only while the app is in front; the phone sees to it.
final keepAwakeProvider = Provider.autoDispose<void>((ref) {
  if (!ref.watch(settingsProvider.select((s) => s.keepAwake))) return;
  void keepOn(bool on) => _channel.invokeMethod<void>('keepOn', on).catchError((Object _) {});
  keepOn(true);
  ref.onDispose(() => keepOn(false));
});
