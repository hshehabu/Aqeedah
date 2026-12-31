import 'dart:io';

import 'package:flutter/services.dart';

/// The app's fonts, the phone's own (Roboto) and the Material icons, so pictures look as on a phone.
Future<void> loadAppFonts() async {
  final cache = '${File(Platform.resolvedExecutable).parent.parent.parent.path}/material_fonts';
  const ui = 'assets/fonts/ui';
  for (final (family, files) in [
    ('Almarai', ['$ui/Almarai-Regular.ttf', '$ui/Almarai-Bold.ttf']),
    ('Amiri', ['$ui/Amiri-Regular.ttf', '$ui/Amiri-Bold.ttf']),
    ('NotoSansEthiopic', ['$ui/NotoSansEthiopic-Regular.ttf', '$ui/NotoSansEthiopic-SemiBold.ttf']),
    ('AppIcons', ['$ui/AppIcons.ttf']),
    ('sans-serif', ['$cache/Roboto-Regular.ttf', '$cache/Roboto-Medium.ttf', '$cache/Roboto-Bold.ttf']),
    ('MaterialIcons', ['$cache/MaterialIcons-Regular.otf']),
  ]) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(File(file).readAsBytes().then(ByteData.sublistView));
    }
    await loader.load();
  }
}
