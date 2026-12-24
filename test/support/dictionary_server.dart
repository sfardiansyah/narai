import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// A local HTTP server that serves a dictionary manifest and pack, with Range
/// support so the downloader's resume path can be tested without the network.
class DictionaryTestServer {
  DictionaryTestServer._(this._server, this.packBytes) : _port = _server.port;

  static Future<DictionaryTestServer> start(List<int> packBytes) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final test = DictionaryTestServer._(server, packBytes);
    server.listen(test._handle);
    return test;
  }

  final HttpServer _server;
  final int _port;
  List<int> packBytes;
  List<int>? fontBytes;

  /// The gzipped full pack and the size of the SQLite file inside it.
  List<int> fullPackBytes = const [];
  int fullUnpackedSize = 0;
  int fullManifestRequests = 0;
  int fullPackRequests = 0;

  String version = 'v1';
  bool supportRange = true;
  bool corruptNextPack = false;
  int manifestRequests = 0;
  int packRequests = 0;
  int fontRequests = 0;
  final List<String?> ranges = [];
  Duration chunkDelay = Duration.zero;
  int chunkSize = 64 * 1024;

  Uri get manifestUrl =>
      Uri.parse('http://127.0.0.1:$_port/dictionary-manifest.json');

  Uri get fullManifestUrl =>
      Uri.parse('http://127.0.0.1:$_port/dictionary-full-manifest.json');

  Uri get fullPackUrl => Uri.parse('http://127.0.0.1:$_port/full.sqlite.gz');

  Uri get packUrl => Uri.parse('http://127.0.0.1:$_port/pack.sqlite');

  Uri get fontUrl => Uri.parse('http://127.0.0.1:$_port/zen-old-mincho.ttf');

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _server.close(force: true);
  }

  bool _closed = false;

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    if (request.uri.path == '/dictionary-manifest.json') {
      manifestRequests++;
      response.headers.contentType = ContentType.json;
      final font = fontBytes;
      response.write(
        jsonEncode({
          'version': version,
          'url': packUrl.toString(),
          'sha256': sha256.convert(packBytes).toString(),
          'size': packBytes.length,
          if (font != null)
            'font': {
              'url': fontUrl.toString(),
              'sha256': sha256.convert(font).toString(),
              'size': font.length,
            },
        }),
      );
      await response.close();
      return;
    }
    if (request.uri.path == '/dictionary-full-manifest.json') {
      fullManifestRequests++;
      response.write(
        jsonEncode({
          'version': '$version-full',
          'url': fullPackUrl.toString(),
          'sha256': sha256.convert(fullPackBytes).toString(),
          'size': fullPackBytes.length,
          'unpackedSize': fullUnpackedSize,
        }),
      );
      await response.close();
      return;
    }
    final isFull = request.uri.path == '/full.sqlite.gz';
    final isFont = request.uri.path == '/zen-old-mincho.ttf';
    if (request.uri.path != '/pack.sqlite' && !isFont && !isFull) {
      response.statusCode = HttpStatus.notFound;
      await response.close();
      return;
    }

    if (isFont) {
      fontRequests++;
    } else if (isFull) {
      fullPackRequests++;
    } else {
      packRequests++;
    }
    var bodyBytes = isFont
        ? (fontBytes ?? const <int>[])
        : isFull
        ? fullPackBytes
        : packBytes;
    final range = request.headers.value(HttpHeaders.rangeHeader);
    if (!isFont) ranges.add(range);
    var start = 0;
    if (supportRange && range != null) {
      start = int.parse(RegExp(r'bytes=(\d+)-').firstMatch(range)!.group(1)!);
      if (start >= bodyBytes.length) {
        response.statusCode = HttpStatus.requestedRangeNotSatisfiable;
        await response.close();
        return;
      }
    }

    var bytes = bodyBytes;
    if (!isFont && !isFull && corruptNextPack) {
      corruptNextPack = false;
      bytes = [...packBytes];
      bytes[0] = bytes[0] ^ 0xff;
    }

    response.statusCode = start > 0 ? HttpStatus.partialContent : HttpStatus.ok;
    if (start > 0) {
      response.headers.set(
        HttpHeaders.contentRangeHeader,
        'bytes $start-${bytes.length - 1}/${bytes.length}',
      );
    }
    response.headers.contentType = ContentType.binary;
    // Send each chunk at once, so small fixtures can be interrupted.
    response.bufferOutput = false;
    response.contentLength = bytes.length - start;
    for (var offset = start; offset < bytes.length; offset += chunkSize) {
      final end = offset + chunkSize < bytes.length
          ? offset + chunkSize
          : bytes.length;
      response.add(bytes.sublist(offset, end));
      await response.flush();
      if (chunkDelay > Duration.zero) await Future<void>.delayed(chunkDelay);
    }
    await response.close();
  }
}
