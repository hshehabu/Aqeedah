import 'dart:io';

import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import '../../../core/config/app_config.dart';
import '../../lessons/domain/entities/kitab.dart';

/// The scans do not come inside the app ([Kitab.isRemote]): each is downloaded once, the first
/// time the kitab is opened, into the app's own folder, then read from there offline.
class KitabFiles {
  KitabFiles({required List<Uri> Function(String file) urisFor, Dio? dio})
    // ignore: prefer_initializing_formals
    : _urisFor = urisFor,
      _dio =
          dio ??
          Dio(BaseOptions(connectTimeout: const Duration(seconds: 20), receiveTimeout: const Duration(seconds: 30)));

  final List<Uri> Function(String file) _urisFor;
  final Dio _dio;

  /// Set once at start ([init]); until then no downloaded kitab is seen.
  static String? folder;

  static Future<void> init() async => folder = '${(await getApplicationSupportDirectory()).path}/kitab';

  /// Where [kitab]'s scan is kept, or null before [init].
  static String? pathOf(Kitab kitab) => folder == null ? null : '$folder/${kitab.id}.pdf';

  /// Whether the whole scan is here. A bundled kitab always is.
  static bool has(Kitab kitab) {
    if (!kitab.isRemote) return true;
    final path = pathOf(kitab);
    if (path == null) return false;
    final file = File(path);
    return file.existsSync() && file.lengthSync() == kitab.pdfBytes;
  }

  static File _part(Kitab kitab) => File('${pathOf(kitab)}.${kitab.pdfBytes}.part');

  /// How much of it is here already (0..1), of a download that was paused or broke off.
  static double begun(Kitab kitab) {
    if (!kitab.isRemote || folder == null) return 0;
    final part = _part(kitab);
    return part.existsSync() ? (part.lengthSync() / kitab.pdfBytes!).clamp(0, 1).toDouble() : 0;
  }

  /// Forgets what is here of an unfinished download. Only once that has stopped.
  Future<void> discard(Kitab kitab) async {
    if (folder == null) return;
    final part = _part(kitab);
    if (part.existsSync()) await part.delete();
  }

  /// Fetches the scan, trying each address in turn; [onProgress] gets 0..1. What a cut connection
  /// leaves is kept, and it goes on from there; only the whole file becomes the kitab.
  Future<void> download(Kitab kitab, {void Function(double)? onProgress, CancelToken? cancel}) async {
    if (folder == null) await init();
    final path = pathOf(kitab)!;
    final part = _part(kitab);
    await part.parent.create(recursive: true);
    int here() => part.existsSync() ? part.lengthSync() : 0;
    Object? error;
    // Asked again as long as some more comes every time.
    for (var before = -1; here() > before;) {
      before = here();
      for (final uri in _urisFor(ContentConfig.kitabFile(kitab.id))) {
        try {
          await _fetch(uri, part, here(), kitab.pdfBytes!, onProgress, cancel);
          await part.rename(path);
          return;
        } on DioException catch (e) {
          if (CancelToken.isCancel(e)) rethrow;
          error = e;
        } on IOException catch (e) {
          error = e;
        }
      }
    }
    throw error ?? const FileSystemException('no address');
  }

  /// The bytes of [part] from [from] on, until it has [size]. Throws when they are not all there.
  Future<void> _fetch(
    Uri uri,
    File part,
    int from,
    int size,
    void Function(double)? onProgress,
    CancelToken? cancel,
  ) async {
    if (from == size) return;
    final response = await _dio.getUri<ResponseBody>(
      uri,
      cancelToken: cancel,
      options: Options(responseType: ResponseType.stream, headers: {if (from > 0) 'range': 'bytes=$from-'}),
    );
    var got = response.statusCode == HttpStatus.partialContent ? from : 0; // the host may ignore ranges
    final length = int.tryParse(response.headers.value(Headers.contentLengthHeader) ?? '');
    if (length != null && got + length != size) {
      response.data!.stream.listen(null).cancel().ignore();
      throw const HttpException('not this kitab'); // a web page: what is here stays
    }
    final out = await part.open(mode: got > 0 ? FileMode.append : FileMode.write);
    try {
      await for (final chunk in response.data!.stream) {
        await out.writeFrom(chunk);
        got += chunk.length;
        onProgress?.call((got / size).clamp(0, 1).toDouble());
      }
      await out.flush();
    } finally {
      await out.close();
    }
    if (got == size) return;
    // It said it was finished: these bytes are not the kitab's.
    await part.delete();
    throw const HttpException('incomplete');
  }
}
