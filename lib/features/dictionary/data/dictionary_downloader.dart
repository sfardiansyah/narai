import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';

import '../../../core/theme/question_font.dart';
import '../domain/dictionary_release.dart';

/// Cancels an in-flight download while keeping the partial file for resume.
class CancelToken {
  bool _cancelled = false;
  final List<void Function()> _aborters = [];

  bool get isCancelled => _cancelled;

  void cancel() {
    _cancelled = true;
    for (final abort in _aborters) {
      abort();
    }
    _aborters.clear();
  }

  void onCancel(void Function() abort) {
    if (_cancelled) {
      abort();
    } else {
      _aborters.add(abort);
    }
  }

  void throwIfCancelled() {
    if (_cancelled) throw const DownloadCancelled();
  }
}

class DownloadCancelled implements Exception {
  const DownloadCancelled();
}

/// The server returned fewer bytes than the manifest promised.
class DictionaryDownloadException implements Exception {
  const DictionaryDownloadException(this.message);

  final String message;

  @override
  String toString() => 'DictionaryDownloadException: $message';
}

/// The downloaded bytes do not match the manifest checksum.
class CorruptDictionaryPack implements Exception {
  const CorruptDictionaryPack();
}

typedef DownloadProgress = void Function(int received, int total);

/// Downloads the pack over HTTP, resuming a `.part` file with a Range request
/// and verifying it against the manifest checksum before installing it.
class DictionaryDownloader {
  DictionaryDownloader({
    required this.directory,
    Future<HttpClient> Function()? clientFactory,
    this.requestTimeout = const Duration(seconds: 20),
    this.responseTimeout = const Duration(seconds: 30),
    this.streamTimeout = const Duration(seconds: 30),
  }) : _clientFactory = clientFactory ?? (() async => HttpClient());

  final Directory directory;
  final Future<HttpClient> Function() _clientFactory;
  final Duration requestTimeout;
  final Duration responseTimeout;
  final Duration streamTimeout;

  Future<File> download(
    DictionaryRelease release, {
    DownloadProgress? onProgress,
    CancelToken? cancel,
  }) => _downloadFile(
    url: release.url,
    expectedSha: release.sha256,
    size: release.size,
    fileName: dictionaryFileName(release.version),
    onProgress: onProgress,
    cancel: cancel,
  );

  Future<File> downloadFont(
    QuestionFontRelease font, {
    DownloadProgress? onProgress,
    CancelToken? cancel,
  }) => _downloadFile(
    url: font.url,
    expectedSha: font.sha256,
    size: font.size,
    fileName: questionFontFileName,
    onProgress: onProgress,
    cancel: cancel,
  );

  Future<File> _downloadFile({
    required Uri url,
    required String expectedSha,
    required int size,
    required String fileName,
    DownloadProgress? onProgress,
    CancelToken? cancel,
  }) async {
    await directory.create(recursive: true);
    final part = File('${directory.path}/$fileName.part');
    final target = File('${directory.path}/$fileName');

    var existing = await part.exists() ? await part.length() : 0;
    if (existing > size) {
      await part.delete();
      existing = 0;
    }

    final client = await _clientFactory();
    try {
      final request = await client.getUrl(url).timeout(requestTimeout);
      cancel?.onCancel(request.abort);
      request.headers.set(HttpHeaders.userAgentHeader, 'narai');
      if (existing > 0) {
        request.headers.set(HttpHeaders.rangeHeader, 'bytes=$existing-');
      }
      final response = await request.close().timeout(responseTimeout);

      if (response.statusCode == HttpStatus.requestedRangeNotSatisfiable &&
          existing == size) {
        await response.drain<void>().timeout(streamTimeout);
      } else if (response.statusCode == HttpStatus.ok) {
        // The server ignored the Range request; restart from zero.
        existing = 0;
        await _receive(response, part, size, existing, onProgress, cancel);
      } else if (response.statusCode == HttpStatus.partialContent) {
        await _receive(response, part, size, existing, onProgress, cancel);
      } else {
        await response.drain<void>().timeout(streamTimeout);
        throw DictionaryDownloadException(
          'pack request failed with ${response.statusCode}',
        );
      }
    } on TimeoutException {
      if (cancel?.isCancelled ?? false) throw const DownloadCancelled();
      throw const DictionaryDownloadException('download timed out');
    } catch (_) {
      if (cancel?.isCancelled ?? false) throw const DownloadCancelled();
      rethrow;
    } finally {
      client.close(force: true);
    }

    if (await part.length() != size) {
      throw DictionaryDownloadException('pack is incomplete');
    }
    final digest = await sha256.bind(part.openRead()).first;
    if (digest.toString() != expectedSha) {
      // A corrupt part is useless; the next attempt starts cleanly.
      await part.delete();
      throw const CorruptDictionaryPack();
    }

    if (await target.exists()) await target.delete();
    return part.rename(target.path);
  }

  Future<void> _receive(
    HttpClientResponse response,
    File part,
    int total,
    int existing,
    DownloadProgress? onProgress,
    CancelToken? cancel,
  ) async {
    final sink = part.openWrite(
      mode: existing == 0 ? FileMode.write : FileMode.append,
    );
    var received = existing;
    onProgress?.call(received, total);
    try {
      await for (final chunk in response.timeout(streamTimeout)) {
        cancel?.throwIfCancelled();
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
    } finally {
      await sink.flush();
      await sink.close();
    }
  }
}
