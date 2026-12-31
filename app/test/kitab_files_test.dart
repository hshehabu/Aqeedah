import 'dart:io';
import 'dart:math';

import 'package:aqeedah/features/lessons/domain/entities/kitab.dart';
import 'package:aqeedah/features/player/data/kitab_files.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

/// The big kitabs are downloaded once: only a whole file of the right size is kept,
/// and every address is tried in turn.
void main() {
  late Directory dir;
  late HttpServer server;
  final ranges = <String?>[];
  final pdf = List<int>.generate(50000, (i) => i % 251);

  setUp(() async {
    ranges.clear();
    dir = await Directory.systemTemp.createTemp('kitab');
    KitabFiles.folder = dir.path;
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      final path = request.uri.path;
      ranges.add(request.headers.value('range'));
      if (path == '/cut/kitab/big.pdf') {
        // 20,000 bytes at a time, then the connection breaks.
        final from = int.parse(RegExp(r'\d+').firstMatch(request.headers.value('range') ?? '0')![0]!);
        final to = min(from + 20000, pdf.length);
        request.response
          ..statusCode = from > 0 ? 206 : 200
          ..contentLength = pdf.length - from
          ..bufferOutput = false
          ..add(pdf.sublist(from, to));
        request.response.flush().then((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 50)); // it arrives before the break
          if (to < pdf.length) await request.response.addStream(Stream.error('cut')); // closes the connection
          await request.response.close();
        }).ignore();
        return;
      }
      if (path == '/still/kitab/big.pdf') {
        request.response
          ..contentLength = pdf.length
          ..bufferOutput = false
          ..add(pdf.sublist(0, 1000));
        request.response.flush().ignore(); // and nothing more
        return;
      }
      if (path == '/page/kitab/big.pdf') {
        request.response
          ..contentLength = 6
          ..write('<html>');
      } else if (path == '/good/kitab/big.pdf') {
        request.response.add(pdf);
      } else if (path == '/short/kitab/big.pdf') {
        request.response.add(pdf.sublist(0, 1000));
      } else {
        request.response.statusCode = 404;
      }
      request.response.close();
    });
  });

  tearDown(() async {
    await server.close(force: true);
    await dir.delete(recursive: true);
  });

  Uri base(String folder) => Uri.parse('http://127.0.0.1:${server.port}/$folder/');
  final big = Kitab(number: 9, id: 'big', title: 'big', pdfBytes: pdf.length);
  const bundled = Kitab(number: 1, id: 'small', title: 'small');

  test('a bundled kitab is always there; a downloaded one only once fetched', () async {
    expect(KitabFiles.has(bundled), isTrue);
    expect(KitabFiles.has(big), isFalse);

    final progress = <double>[];
    await KitabFiles(
      urisFor: (f) => [base('missing').resolve(f), base('good').resolve(f)],
    ).download(big, onProgress: progress.add);

    expect(KitabFiles.has(big), isTrue);
    expect(File(KitabFiles.pathOf(big)!).readAsBytesSync(), pdf);
    expect(progress.last, 1);
  });

  test('a connection that breaks goes on where it stopped', () async {
    final progress = <double>[];
    await KitabFiles(urisFor: (f) => [base('cut').resolve(f)]).download(big, onProgress: progress.add);
    expect(File(KitabFiles.pathOf(big)!).readAsBytesSync(), pdf);
    expect(ranges, [null, 'bytes=20000-', 'bytes=40000-']);
    expect(progress, orderedEquals([...progress]..sort())); // never back
  });

  test('a connection that stands still ends, and a web page harms nothing; the next time it goes on', () async {
    Future<void> from(String folder) => KitabFiles(
      urisFor: (f) => [base(folder).resolve(f)],
      dio: Dio(BaseOptions(receiveTimeout: const Duration(milliseconds: 300))),
    ).download(big);

    await expectLater(from('still'), throwsA(anything));
    final part = dir.listSync(recursive: true).whereType<File>().single;
    expect(part.lengthSync(), greaterThanOrEqualTo(1000));
    final had = part.lengthSync();
    await expectLater(from('page'), throwsA(anything));
    expect(part.lengthSync(), had);
    expect(KitabFiles.has(big), isFalse);

    await from('good'); // this one ignores ranges
    expect(File(KitabFiles.pathOf(big)!).readAsBytesSync(), pdf);
    expect(part.existsSync(), isFalse);
  });

  test('a short answer is not kept', () async {
    final files = KitabFiles(urisFor: (f) => [base('short').resolve(f)]);
    await expectLater(files.download(big), throwsA(anything));

    expect(KitabFiles.has(big), isFalse);
    expect(dir.listSync(recursive: true).whereType<File>(), isEmpty);
  });
}
