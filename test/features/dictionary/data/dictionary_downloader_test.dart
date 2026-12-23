import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/dictionary/data/dictionary_downloader.dart';
import 'package:narai/features/dictionary/domain/dictionary_release.dart';

import '../../../support/dictionary_server.dart';
import '../../../support/stalled_server.dart';

void main() {
  late Directory directory;
  late DictionaryTestServer server;
  final bytes = List<int>.generate(100 * 1024, (index) => index % 251);

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('seikai_download');
    server = await DictionaryTestServer.start(bytes);
  });

  tearDown(() async {
    await server.close();
    await directory.delete(recursive: true);
  });

  DictionaryRelease release() => DictionaryRelease(
    version: 'v1',
    url: server.packUrl,
    sha256: sha256.convert(bytes).toString(),
    size: bytes.length,
  );

  test('an existing part file resumes with an HTTP Range request', () async {
    final part = File('${directory.path}/${dictionaryFileName('v1')}.part');
    await part.writeAsBytes(bytes.sublist(0, 4096));

    final file = await DictionaryDownloader(directory: directory)
        .download(release());

    expect(server.ranges, ['bytes=4096-']);
    expect(await file.readAsBytes(), bytes);
    expect(await part.exists(), isFalse);
  });

  test('cancel keeps the partial file and a retry resumes it', () async {
    server
      ..chunkSize = 4096
      ..chunkDelay = const Duration(milliseconds: 2);
    final downloader = DictionaryDownloader(directory: directory);
    final cancel = CancelToken();

    await expectLater(
      downloader.download(
        release(),
        cancel: cancel,
        onProgress: (received, _) {
          if (received > 0) cancel.cancel();
        },
      ),
      throwsA(isA<DownloadCancelled>()),
    );

    final part = File('${directory.path}/${dictionaryFileName('v1')}.part');
    final partialLength = await part.length();
    expect(partialLength, greaterThan(0));
    expect(partialLength, lessThan(bytes.length));

    final file = await downloader.download(release());

    expect(server.ranges.last, 'bytes=$partialLength-');
    expect(await file.readAsBytes(), bytes);
  });

  test('a checksum mismatch deletes the corrupt part', () async {
    final release = DictionaryRelease(
      version: 'v1',
      url: server.packUrl,
      sha256: '0' * 64,
      size: bytes.length,
    );

    await expectLater(
      DictionaryDownloader(directory: directory).download(release),
      throwsA(isA<CorruptDictionaryPack>()),
    );

    final part = File('${directory.path}/${dictionaryFileName('v1')}.part');
    expect(await part.exists(), isFalse);
  });

  test('a server that ignores Range restarts from zero', () async {
    server.supportRange = false;
    final part = File('${directory.path}/${dictionaryFileName('v1')}.part');
    await part.writeAsBytes(bytes.sublist(0, 4096));

    final file = await DictionaryDownloader(directory: directory)
        .download(release());

    expect(server.ranges, ['bytes=4096-']);
    expect(await file.readAsBytes(), bytes);
    expect(await part.exists(), isFalse);
  });

  test('a stalled response or body times out as a download failure', () async {
    for (final sendHeaders in [false, true]) {
      final stalled = await StalledHttpServer.start(sendHeaders: sendHeaders);
      addTearDown(stalled.close);
      final downloader = DictionaryDownloader(
        directory: directory,
        requestTimeout: const Duration(milliseconds: 100),
        responseTimeout: const Duration(milliseconds: 100),
        streamTimeout: const Duration(milliseconds: 100),
      );
      final stalledRelease = DictionaryRelease(
        version: 'stalled',
        url: stalled.url,
        sha256: '0' * 64,
        size: bytes.length,
      );

      await expectLater(
        downloader.download(stalledRelease),
        throwsA(isA<DictionaryDownloadException>()),
        reason: sendHeaders ? 'stalled body' : 'stalled headers',
      );
      await stalled.close();
    }
  });
}
