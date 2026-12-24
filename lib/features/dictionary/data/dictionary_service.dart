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

/// Owns the downloaded Dictionary Pack: remembers which pack the user chose,
/// opens what is installed, checks that pack's manifest on launch, downloads a
/// new version in the background, and serves lookups once a verified pack is ready.
class DictionaryService implements ReadingSource, DictionaryDownloads {
  DictionaryService({
    required AppDatabase db,
    required Directory directory,
    required Uri manifestUrl,
    required Uri fullManifestUrl,
    DictionaryDownloader? downloader,
    DateTime Function()? clock,
    Future<HttpClient> Function()? clientFactory,
    this.requestTimeout = const Duration(seconds: 20),
    this.responseTimeout = const Duration(seconds: 30),
    this.streamTimeout = const Duration(seconds: 30),
  }) : _db = db, // ignore: prefer_initializing_formals
       _directory = directory,
       _manifestUrl = manifestUrl, // ignore: prefer_initializing_formals
       // ignore: prefer_initializing_formals
       _fullManifestUrl = fullManifestUrl,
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
  final Uri _fullManifestUrl;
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
  DictionaryPack? _pack;
  CancelToken? _cancel;
  Future<void>? _running;
  bool _packChanged = false;

  /// Kept beside the pack rather than in Settings: backups copy Settings, and
  /// a restore must not switch the pack on another phone.
  File get _choiceFile => File('${_directory.path}/chosen-pack');

  bool get _chosenInstalled => _source != null && installedPack == _pack;

  @override
  DictionaryStatus get status => _status;

  @override
  Stream<DictionaryStatus> get changes => _changes.stream;

  @override
  DictionaryPack? get pack => _pack;

  @override
  DictionaryPack? get installedPack => switch (_version) {
    null => null,
    final version => DictionaryPack.ofVersion(version),
  };

  /// Reads the saved choice and opens the installed pack (if any) without
  /// touching the network.
  Future<void> start() async {
    try {
      _pack = DictionaryPack.values
          .asNameMap()[await _choiceFile.readAsString()];
    } on FileSystemException {
      // No choice saved yet.
    }
    await _openInstalled();
  }

  @override
  void choose(DictionaryPack pack) {
    _directory.createSync(recursive: true);
    _choiceFile.writeAsStringSync(pack.name, flush: true);
    if (pack != _pack) {
      _pack = pack;
      if (_running != null) {
        _packChanged = true;
        _cancel?.cancel();
      }
    }
    unawaited(refresh());
  }

  /// Fetches the small manifest in the background and installs a new version
  /// only when its version differs from the installed one. A call during a
  /// running refresh joins it.
  @override
  Future<void> refresh() async {
    if (_pack == null) return;
    await (_running ??= _refreshChosen().whenComplete(() => _running = null));
  }

  Future<void> _refreshChosen() async {
    do {
      _packChanged = false;
      await _refreshOnce();
    } while (_packChanged);
  }

  Future<void> _refreshOnce() async {
    final cancel = _cancel = CancelToken();
    if (!_chosenInstalled) {
      _set(const DictionaryChecking());
    } else if (_status is! DictionaryReady) {
      _set(DictionaryReady(_version!));
    }
    try {
      final release = await _fetchManifest(cancel);
      if (_source != null && _version == release.version) {
        // Drops what a cancelled switch left behind.
        await _deleteOldPacks(_fileFor(release.version));
        await _downloadFont(release, cancel: cancel);
        _set(DictionaryReady(release.version));
        return;
      }
      await _install(release, cancel);
    } catch (_) {
      if (_packChanged) return;
      if (cancel.isCancelled) {
        _set(const DictionaryUnavailable(DictionaryProblem.paused));
      } else if (_chosenInstalled) {
        // Keep the installed pack; retry the update on the next launch.
        _set(DictionaryReady(_version!));
      } else {
        _set(const DictionaryUnavailable(DictionaryProblem.failed));
      }
    } finally {
      _cancel = null;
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
    if (meta != null) _pack ??= DictionaryPack.ofVersion(meta.version);
    if (meta == null) {
      _set(const DictionaryUnavailable(DictionaryProblem.notDownloaded));
      return;
    }
    final file = _fileFor(meta.version);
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

  File _fileFor(String version) =>
      File('${_directory.path}/${dictionaryFileName(version)}');

  Future<void> _install(DictionaryRelease release, CancelToken cancel) async {
    _set(DictionaryDownloading(received: 0, total: release.size));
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
    // A different size means the release changed its font but not its pack.
    if (!force && await target.exists() && await target.length() == font.size) {
      return;
    }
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

  Future<DictionaryRelease> _fetchManifest(CancelToken cancel) async {
    final url = switch (_pack!) {
      DictionaryPack.n5n1 => _manifestUrl,
      DictionaryPack.full => _fullManifestUrl,
    };
    final client = await _clientFactory();
    cancel.onCancel(() => client.close(force: true));
    try {
      final request = await client.getUrl(url).timeout(requestTimeout);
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
      cancel.throwIfCancelled();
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
      if (entry is! File || entry.path == current.path) continue;
      final name = entry.uri.pathSegments.last;
      // 0.1.0 stored its question font as biz-udmincho.ttf.
      if (name.startsWith('jmdict-') || name.startsWith('biz-udmincho.ttf')) {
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
