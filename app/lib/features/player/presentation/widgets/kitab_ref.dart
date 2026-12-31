import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pdfrx/pdfrx.dart';

/// A kitab from the app's assets, or a downloaded one from [file], opened whole from memory.
///
/// pdfrx reads files above 1 MB in pieces, asking for each one across threads. That is
/// slower, and on Windows (where the tests run) it can wait for ever for a piece.
class KitabRef extends PdfDocumentRef {
  KitabRef(this.asset, {this.file}) : super(key: PdfDocumentRefKey(file ?? asset), autoDispose: false);

  final String asset;
  final String? file;

  @override
  Future<PdfDocument> loadDocument(PdfDocumentLoaderProgressCallback progressCallback) async {
    await pdfrxFlutterInitialize();
    final path = this.file;
    final ByteData file = path == null
        ? await rootBundle.load(asset)
        : ByteData.sublistView(await File(path).readAsBytes());
    final size = file.lengthInBytes;
    return PdfDocument.openCustom(
      read: (buffer, position, length) {
        buffer.setRange(0, length, file.buffer.asUint8List(file.offsetInBytes, size), position);
        return length;
      },
      fileSize: size,
      sourceName: path == null ? 'asset:$asset' : 'file:$path',
      maxSizeToCacheOnMemory: size,
    );
  }

  @override
  bool get firstAttemptByEmptyPassword => true;

  @override
  PdfPasswordProvider? get passwordProvider => null;
}
