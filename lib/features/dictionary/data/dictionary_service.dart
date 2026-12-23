import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';

import '../../../core/database/database.dart';
import '../../../core/theme/question_font.dart';
import '../domain/dictionary.dart';
import '../domain/dictionary_release.dart';
import '../domain/dictionary_status.dart';
import 'dictionary_downloader.dart';
import 'dictionary_pack.dart';

/// Owns the downloaded Dictionary Pack: opens what is installed, checks the
/// manifest on launch, downloads a new version in the background, and serves
/// lookups once a verified pack is ready.
class DictionaryService implements ReadingSource, DictionaryDownloads {
  DictionaryService({
    required AppDatabase db,
    required Directory directory,
    required Uri manifestUrl,
    DictionaryDownloader? downloader,
    DateTime Function()? clock,
    Future<HttpClient> Function()? clientFactory,
    this.requestTimeout = const Duration(seconds: 20),
    this.responseTimeout = const Duration(seconds: 30),
    this.streamTimeout = const Duration(seconds: 30),
  }) : _db = db, // ignore: prefer_initializing_formals
       _directory = directory,
       _manifestUrl = manifestUrl, // ignore: prefer_initializing_formals
       _downloader =
           downloader ??
           DictionaryDownloader(
             directory: directory,
             clientFactory: clientFactory,
             requestTimeout: requestTimeout,
             responseTimeout: responseTimeout,
             streamTimeout: streamTimeout,
           ),
       _clientFactory = clientFactory ?? (() async => HttpClient()),
       _clock = clock ?? DateTime.now;

  final AppDatabase _db;
  final Directory _directory;
  final Uri _manifestUrl;
  final DictionaryDownloader _downloader;
  final Future<HttpClient> Function() _clientFactory;
  final DateTime Function() _clock;
  final Duration requestTimeout;
  final Duration responseTimeout;
  final Duration streamTimeout;

  /// Where the pack and the question font are stored.
  Directory get directory => _directory;

  final StreamController<DictionaryStatus> _changes =
      StreamController.broadcast();
  DictionaryStatus _status = const DictionaryChecking();

  SqliteDictionarySource? _source;
  String? _version;
  CancelToken? _cancel;
  bool _updating = false;

  @override
  DictionaryStatus get status => _status;

  @override
  Stream<DictionaryStatus> get changes => _changes.stream;

  /// Opens the installed pack (if any) without touching the network.
  Future<void> start() => _openInstalled();

  /// Fetches the small manifest in the background and installs a new version
  /// only when its version differs from the installed one.
  @override
  Future<void> refresh() async {
    if (_updating) return;
    _updating = true;
    if (_source == null) _set(const DictionaryChecking());
    try {
      final release = await _fetchManifest();
      if (_source != null && _version == release.version) {
        await _downloadFont(release);
        _set(DictionaryReady(release.version));
        return;
      }
      await _install(release);
    } on DownloadCancelled {
      _set(const DictionaryUnavailable(DictionaryProblem.paused));
    } catch (_) {
      if (_source == null) {
        _set(const DictionaryUnavailable(DictionaryProblem.failed));
      } else {
        // Keep the installed pack; retry the update on the next launch.
        _set(DictionaryReady(_version!));
      }
    } finally {
      _updating = false;
    }
  }

  @override
  void cancel() => _cancel?.cancel();

  @override
  Future<List<DictionaryWord>> search(String text) async =>
      _requireSource().search(text);

  @override
  Future<List<DictionaryWord>> homophones(String reading) async =>
      _requireSource().homophones(reading);

  ReadingSource _requireSource() =>
      _source ?? (throw const DictionaryNotReady());

  Future<void> _openInstalled() async {
    final meta =
        await (_db.select(_db.dictionaryMeta)
              ..orderBy([(row) => OrderingTerm.desc(row.downloadedAt)])
              ..limit(1))
            .getSingleOrNull();
    if (meta == null) {
      _set(const DictionaryUnavailable(DictionaryProblem.notDownloaded));
      return;
    }
    final file = File('${_directory.path}/${dictionaryFileName(meta.version)}');
    if (!await file.exists()) {
      _set(const DictionaryUnavailable(DictionaryProblem.notDownloaded));
      return;
    }
    SqliteDictionarySource? source;
    try {
      source = SqliteDictionarySource.open(file);
      if (source.packVersion != meta.version || !source.isComplete) {
        throw const FormatException('pack version or schema mismatch');
      }
      _source = source;
      source = null;
      _version = meta.version;
      _set(DictionaryReady(meta.version));
    } catch (_) {
      source?.close();
      await _discard(meta.version, file);
      _set(const DictionaryUnavailable(DictionaryProblem.failed));
    }
  }

  Future<void> _install(DictionaryRelease release) async {
    final cancel = _cancel = CancelToken();
    _set(DictionaryDownloading(received: 0, total: release.size));
    try {
      File file;
      SqliteDictionarySource source;
      for (var attempt = 0; ; attempt++) {
        try {
          file = await _downloader.download(
            release,
            cancel: cancel,
            onProgress: (received, total) {
              if (!cancel.isCancelled) {
                _set(DictionaryDownloading(received: received, total: total));
              }
            },
          );
          source = await _openVerified(file, release);
          break;
        } on CorruptDictionaryPack {
          if (attempt >= 1) rethrow;
        }
      }
      try {
        await _record(release);
      } catch (_) {
        source.close();
        rethrow;
      }
      _source?.close();
      _source = source;
      _version = release.version;
      await _deleteOldPacks(file);
      await _downloadFont(release, cancel: cancel, force: true);
      _set(DictionaryReady(release.version));
    } finally {
      _cancel = null;
    }
  }

  /// The font is best effort: the dictionary still works with the system font
  /// when it cannot be fetched.
  Future<void> _downloadFont(
    DictionaryRelease release, {
    CancelToken? cancel,
    bool force = false,
  }) async {
    final font = release.font;
    if (font == null) return;
    final target = File('${_directory.path}/$questionFontFileName');
    if (!force && await target.exists()) return;
    try {
      await _downloader.downloadFont(font, cancel: cancel);
    } catch (_) {
      // Keep the last good font, or fall back to the system font.
    }
  }

  Future<SqliteDictionarySource> _openVerified(
    File file,
    DictionaryRelease release,
  ) async {
    final source = SqliteDictionarySource.open(file);
    try {
      if (source.packVersion == release.version && source.isComplete) {
        return source;
      }
    } catch (_) {
      source.close();
      await file.delete();
      rethrow;
    }
    source.close();
    await file.delete();
    throw const CorruptDictionaryPack();
  }

  Future<DictionaryRelease> _fetchManifest() async {
    final client = await _clientFactory();
    try {
      final request = await client.getUrl(_manifestUrl).timeout(requestTimeout);
      request.headers.set(HttpHeaders.userAgentHeader, 'narai');
      final response = await request.close().timeout(responseTimeout);
      if (response.statusCode != HttpStatus.ok) {
        await response.drain<void>().timeout(streamTimeout);
        throw DictionaryDownloadException(
          'manifest request failed with ${response.statusCode}',
        );
      }
      final text = await utf8.decoder
          .bind(response.timeout(streamTimeout))
          .join();
      return DictionaryRelease.fromJson(jsonDecode(text));
    } on TimeoutException {
      throw const DictionaryDownloadException('manifest request timed out');
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _record(DictionaryRelease release) => _db.transaction(() async {
    await _db.delete(_db.dictionaryMeta).go();
    await _db
        .into(_db.dictionaryMeta)
        .insert(
          DictionaryMetaCompanion.insert(
            version: release.version,
            checksum: release.sha256,
            downloadedAt: _clock(),
          ),
        );
  });

  Future<void> _discard(String version, File file) async {
    if (await file.exists()) await file.delete();
    await (_db.delete(
      _db.dictionaryMeta,
    )..where((row) => row.version.equals(version))).go();
  }

  Future<void> _deleteOldPacks(File current) async {
    await for (final entry in _directory.list()) {
      if (entry is File &&
          entry.path != current.path &&
          (entry.path.endsWith('.sqlite') ||
              entry.path.endsWith('.sqlite.part'))) {
        await entry.delete();
      }
    }
  }

  void _set(DictionaryStatus value) {
    if (identical(_status, value)) return;
    _status = value;
    if (!_changes.isClosed) _changes.add(value);
  }

  /// Releases the open pack. Call from tests and when the app tears down.
  void close() {
    _source?.close();
    _source = null;
    unawaited(_changes.close());
  }
}
