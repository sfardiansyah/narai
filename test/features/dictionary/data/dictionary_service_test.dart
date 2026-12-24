import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/theme/question_font.dart';
import 'package:narai/features/dictionary/data/dictionary_service.dart';
import 'package:narai/features/dictionary/domain/dictionary_release.dart';
import 'package:narai/features/dictionary/domain/dictionary_status.dart';
import 'package:narai/features/settings/data/database_backup.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../../../tool/dictionary_builder.dart';
import '../../../support/dictionary_server.dart';
import '../../../support/stalled_server.dart';

void main() {
  late Directory packDirectory;
  late List<int> packV1;
  late List<int> packV2;
  late List<int> fullPack;

  setUpAll(() async {
    packDirectory = await Directory.systemTemp.createTemp('seikai_pack');
    packV1 = await _buildPack(packDirectory, 'v1');
    packV2 = await _buildPack(packDirectory, 'v2');
    fullPack = await _buildPack(packDirectory, 'v1-full', full: true);
  });

  tearDownAll(() => packDirectory.delete(recursive: true));

  late Directory directory;
  late AppDatabase db;
  late DictionaryTestServer server;
  late File choice;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('seikai_service');
    db = AppDatabase(NativeDatabase.memory());
    server = await DictionaryTestServer.start(packV1);
    server
      ..fullPackBytes = gzip.encode(fullPack)
      ..fullUnpackedSize = fullPack.length;
    choice = File('${directory.path}/chosen-pack')..writeAsStringSync('n5n1');
  });

  tearDown(() async {
    await server.close();
    await db.close();
    await directory.delete(recursive: true);
  });

  DictionaryService service({Uri? manifestUrl}) => DictionaryService(
    db: db,
    directory: directory,
    manifestUrl: manifestUrl ?? server.manifestUrl,
    fullManifestUrl: server.fullManifestUrl,
    clock: () => DateTime.utc(2026, 12, 9),
  );

  Future<DictionaryService> installedService() async {
    final first = service();
    await first.start();
    await first.refresh();
    expect(first.status, isA<DictionaryReady>());
    first.close();
    return service();
  }

  test('a fresh launch downloads, records and serves the pack', () async {
    final dictionary = service();
    addTearDown(dictionary.close);

    await dictionary.start();
    expect(dictionary.status, isA<DictionaryUnavailable>());

    await dictionary.refresh();

    expect(dictionary.status, isA<DictionaryReady>());
    expect(server.packRequests, 1);
    expect(await dictionary.search('猫'), hasLength(1));

    final meta = await db.select(db.dictionaryMeta).getSingle();
    expect(meta.version, 'v1');
    expect(meta.checksum, hasLength(64));
    final file = File('${directory.path}/${dictionaryFileName('v1')}');
    expect(await file.exists(), isTrue);
  });

  test(
    'a launch with the same manifest version does not download again',
    () async {
      final first = await installedService();
      await first.start();
      await first.refresh();

      expect(first.status, isA<DictionaryReady>());
      expect(server.packRequests, 1);
      expect(await first.search('猫'), isNotEmpty);
      first.close();
    },
  );

  test('a changed manifest version replaces the pack', () async {
    final first = await installedService();
    addTearDown(first.close);
    await first.start();
    server.packBytes = packV2;
    server.version = 'v2';

    await first.refresh();

    expect(first.status, isA<DictionaryReady>());
    expect(server.packRequests, 2);
    final meta = await db.select(db.dictionaryMeta).getSingle();
    expect(meta.version, 'v2');
    expect(
      await File('${directory.path}/${dictionaryFileName('v1')}').exists(),
      isFalse,
    );
  });

  test('a corrupt download is rejected and retried once', () async {
    final dictionary = service();
    addTearDown(dictionary.close);
    server.corruptNextPack = true;

    await dictionary.start();
    await dictionary.refresh();

    expect(dictionary.status, isA<DictionaryReady>());
    expect(server.packRequests, 2);
  });

  test('a pack stamped with another version is rejected', () async {
    final dictionary = service();
    addTearDown(dictionary.close);
    // The manifest names v1 but the bytes were built as v2.
    server.packBytes = packV2;

    await dictionary.start();
    await dictionary.refresh();

    expect(dictionary.status, isA<DictionaryUnavailable>());
    expect(await db.select(db.dictionaryMeta).get(), isEmpty);
    expect(server.packRequests, 2);
  });

  test(
    'a pack with the right version but no words keeps the old pack',
    () async {
      final first = await installedService();
      addTearDown(first.close);
      await first.start();

      final broken = File('${packDirectory.path}/broken-v2.sqlite');
      sqlite3.open(broken.path)
        ..execute('CREATE TABLE pack_meta (version TEXT)')
        ..execute("INSERT INTO pack_meta VALUES ('v2')")
        ..close();
      server
        ..packBytes = await broken.readAsBytes()
        ..version = 'v2';

      await first.refresh();

      expect(first.status, isA<DictionaryReady>());
      expect(await first.search('猫'), hasLength(1));
      expect((await db.select(db.dictionaryMeta).getSingle()).version, 'v1');
      expect(
        await File('${directory.path}/${dictionaryFileName('v1')}').exists(),
        isTrue,
      );
      expect(server.packRequests, 3);
    },
  );

  test('an installed pack without forms is discarded and replaced', () async {
    final legacy = File('${directory.path}/${dictionaryFileName('legacy')}');
    legacy.writeAsBytesSync(packV1);
    final sqlite = sqlite3.open(legacy.path);
    sqlite.execute('DROP TABLE forms');
    sqlite.close();
    await db
        .into(db.dictionaryMeta)
        .insert(
          DictionaryMetaCompanion.insert(
            version: 'legacy',
            checksum: '0' * 64,
            downloadedAt: DateTime.utc(2026, 12, 8),
          ),
        );
    final dictionary = service();
    addTearDown(dictionary.close);

    await dictionary.start();
    expect(dictionary.status, isA<DictionaryUnavailable>());
    expect(await legacy.exists(), isFalse);

    await dictionary.refresh();
    expect(dictionary.status, isA<DictionaryReady>());
    expect(await dictionary.search('猫'), hasLength(1));
    expect((await db.select(db.dictionaryMeta).getSingle()).version, 'v1');
  });

  test('the question font downloads with the pack and verifies', () async {
    final dictionary = service();
    addTearDown(dictionary.close);
    final font = List<int>.generate(4096, (index) => (index * 7) % 251);
    server.fontBytes = font;

    await dictionary.start();
    await dictionary.refresh();

    expect(dictionary.status, isA<DictionaryReady>());
    expect(server.fontRequests, 1);
    final file = File('${directory.path}/$questionFontFileName');
    expect(await file.exists(), isTrue);
    expect(await file.readAsBytes(), font);
    expect(dictionary.directory.path, directory.path);
  });

  test('a new font replaces the old one when the pack is unchanged', () async {
    server.fontBytes = List.filled(64, 1);
    final first = await installedService();
    first.close();
    final legacy = File('${directory.path}/biz-udmincho.ttf');
    await legacy.writeAsBytes([1]);
    server.fontBytes = List.filled(128, 2);

    final second = service();
    addTearDown(second.close);
    await second.start();
    await second.refresh();
    await second.refresh();

    final file = File('${directory.path}/$questionFontFileName');
    expect(await file.readAsBytes(), server.fontBytes);
    expect(await legacy.exists(), isFalse);
    expect(server.fontRequests, 2);
    expect(server.packRequests, 1);
  });

  test('an installed pack still works when the manifest is offline', () async {
    final first = await installedService();
    final manifestUrl = server.manifestUrl;
    first.close();
    await server.close();

    final second = service(manifestUrl: manifestUrl);
    addTearDown(second.close);
    await second.start();
    await second.refresh();

    expect(second.status, isA<DictionaryReady>());
    expect(await second.search('猫'), hasLength(1));
  });

  test('restoring a backup keeps the installed pack', () async {
    final first = await installedService();
    first.close();
    final other = AppDatabase(NativeDatabase.memory());
    addTearDown(other.close);
    await other
        .into(other.dictionaryMeta)
        .insert(
          DictionaryMetaCompanion.insert(
            version: 'another-phone',
            checksum: '0' * 64,
            downloadedAt: DateTime.utc(2026, 12, 20),
          ),
        );
    await DatabaseBackup(db).import(await DatabaseBackup(other).export());

    final second = service();
    addTearDown(second.close);
    await second.start();
    expect(second.status, isA<DictionaryReady>());
    expect(await second.search('猫'), hasLength(1));

    await second.refresh();
    expect(server.packRequests, 1);
  });

  test('a stalled manifest times out and leaves refresh retryable', () async {
    final stalled = await StalledHttpServer.start();
    addTearDown(stalled.close);
    final dictionary = DictionaryService(
      db: db,
      directory: directory,
      manifestUrl: stalled.url,
      fullManifestUrl: stalled.url,
      clock: () => DateTime.utc(2026, 12, 9),
      requestTimeout: const Duration(milliseconds: 100),
      responseTimeout: const Duration(milliseconds: 100),
      streamTimeout: const Duration(milliseconds: 100),
    );
    addTearDown(dictionary.close);

    await dictionary.start();
    await dictionary.refresh();
    expect(
      dictionary.status,
      isA<DictionaryUnavailable>().having(
        (status) => status.problem,
        'problem',
        DictionaryProblem.failed,
      ),
    );
    expect(stalled.requests, 1);

    await dictionary.refresh();
    expect(stalled.requests, 2);
  });

  group('choosing a pack', () {
    // Only the full fixture pack has this word: it has no JLPT level.
    const fullOnlyWord = '反英';

    void slowServer() => server
      ..chunkSize = 128
      ..chunkDelay = const Duration(milliseconds: 20);

    Future<void> downloading(DictionaryService dictionary) =>
        dictionary.changes.firstWhere(
          (status) => status is DictionaryDownloading && status.received > 0,
        );

    List<String> files() => [
      for (final file in directory.listSync()) file.uri.pathSegments.last,
    ];

    test('nothing is requested before the first choice', () async {
      choice.deleteSync();
      final dictionary = service();
      addTearDown(dictionary.close);
      await dictionary.start();
      await dictionary.refresh();

      expect(dictionary.pack, isNull);
      expect(server.manifestRequests + server.fullManifestRequests, 0);
    });

    test('the full pack is unpacked, served and remembered', () async {
      choice.deleteSync();
      final first = service();
      await first.start();
      first.choose(DictionaryPack.full);
      await first.refresh();

      expect(first.status, isA<DictionaryReady>());
      expect(first.installedPack, DictionaryPack.full);
      expect(await first.search(fullOnlyWord), hasLength(1));
      expect(server.manifestRequests, 0);
      expect(
        files(),
        unorderedEquals(['chosen-pack', 'jmdict-v1-full.sqlite']),
      );
      first.close();

      final second = service();
      addTearDown(second.close);
      await second.start();
      await second.refresh();
      expect(second.pack, DictionaryPack.full);
      expect(server.fullPackRequests, 1);
    });

    test('an install from before the choice stays on N5–N1', () async {
      final dictionary = await installedService();
      addTearDown(dictionary.close);
      choice.deleteSync();
      await dictionary.start();

      expect(dictionary.pack, DictionaryPack.n5n1);
      expect(dictionary.status, isA<DictionaryReady>());
    });

    test('switching keeps lookups working and works both ways', () async {
      final dictionary = await installedService();
      addTearDown(dictionary.close);
      await dictionary.start();
      slowServer();

      final started = downloading(dictionary);
      dictionary.choose(DictionaryPack.full);
      await started;
      expect(dictionary.installedPack, DictionaryPack.n5n1);
      expect(await dictionary.search('猫'), hasLength(1));

      await dictionary.refresh();
      expect(dictionary.installedPack, DictionaryPack.full);
      expect(await dictionary.search(fullOnlyWord), hasLength(1));
      expect(files(), isNot(contains('jmdict-v1.sqlite')));

      dictionary.choose(DictionaryPack.n5n1);
      await dictionary.refresh();
      expect(dictionary.installedPack, DictionaryPack.n5n1);
      expect(await dictionary.search(fullOnlyWord), isEmpty);
      expect(files(), isNot(contains('jmdict-v1-full.sqlite')));
    });

    test('choosing the installed pack again cancels the switch', () async {
      final dictionary = await installedService();
      addTearDown(dictionary.close);
      await dictionary.start();
      slowServer();

      final started = downloading(dictionary);
      dictionary.choose(DictionaryPack.full);
      await started;
      dictionary.choose(DictionaryPack.n5n1);
      await dictionary.refresh();

      expect(dictionary.status, isA<DictionaryReady>());
      expect(dictionary.installedPack, DictionaryPack.n5n1);
      expect(server.packRequests, 1);
      expect(files(), unorderedEquals(['chosen-pack', 'jmdict-v1.sqlite']));
    });

    test(
      'changing the choice mid-download fetches only the last one',
      () async {
        choice.deleteSync();
        final dictionary = service();
        addTearDown(dictionary.close);
        await dictionary.start();
        slowServer();

        final started = downloading(dictionary);
        dictionary.choose(DictionaryPack.n5n1);
        await started;
        dictionary
          ..choose(DictionaryPack.full)
          ..choose(DictionaryPack.n5n1)
          ..choose(DictionaryPack.full);
        await dictionary.refresh();

        expect(dictionary.installedPack, DictionaryPack.full);
        expect(dictionary.status, isA<DictionaryReady>());
        expect(choice.readAsStringSync(), 'full');
      },
    );

    test('a cancelled switch resumes the archive after a restart', () async {
      final first = await installedService();
      await first.start();
      slowServer();

      final started = downloading(first);
      first.choose(DictionaryPack.full);
      await started;
      first.cancel();
      await first.refresh();
      expect(
        first.status,
        isA<DictionaryUnavailable>().having(
          (status) => status.problem,
          'problem',
          DictionaryProblem.paused,
        ),
      );
      expect(await first.search('猫'), hasLength(1));
      first.close();

      server.ranges.clear();
      final second = service();
      addTearDown(second.close);
      await second.start();
      expect(second.status, isA<DictionaryReady>());
      await second.refresh();
      expect(second.installedPack, DictionaryPack.full);
      expect(server.ranges.single, startsWith('bytes='));
    });

    test('an offline switch reports failure and keeps the old pack', () async {
      final dictionary = await installedService();
      addTearDown(dictionary.close);
      await dictionary.start();
      await server.close();

      dictionary.choose(DictionaryPack.full);
      await dictionary.refresh();
      expect(
        dictionary.status,
        isA<DictionaryUnavailable>().having(
          (status) => status.problem,
          'problem',
          DictionaryProblem.failed,
        ),
      );
      expect(await dictionary.search('猫'), hasLength(1));

      dictionary.choose(DictionaryPack.n5n1);
      await dictionary.refresh();
      expect(dictionary.status, isA<DictionaryReady>());
    });

    test('a broken archive leaves the old pack and no debris', () async {
      final dictionary = await installedService();
      addTearDown(dictionary.close);
      await dictionary.start();
      final archive = gzip.encode(fullPack);

      for (final broken in [
        List.filled(64, 7), // Not gzip.
        archive.sublist(0, archive.length ~/ 2), // Cut short before upload.
      ]) {
        server.fullPackBytes = broken;
        dictionary.choose(DictionaryPack.full);
        await dictionary.refresh();

        expect(dictionary.status, isA<DictionaryUnavailable>());
        expect(await dictionary.search('猫'), hasLength(1));
        expect(files(), unorderedEquals(['chosen-pack', 'jmdict-v1.sqlite']));
      }
      expect(server.fullPackRequests, 4);
    });
  });
}

Future<List<int>> _buildPack(
  Directory directory,
  String version, {
  bool full = false,
}) async {
  final pack = File('${directory.path}/$version.sqlite');
  await const DictionaryBuilder().build(
    jmdictJson: File('test/fixtures/dictionary/jmdict.json'),
    jlptJson: File('test/fixtures/dictionary/jlpt.json'),
    output: pack,
    levels: full ? null : const {5, 4},
    version: version,
    full: full,
  );
  return pack.readAsBytes();
}
