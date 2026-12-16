import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/deck/domain/gloss_language.dart';
import 'package:seikai/features/decoy/data/decoy_repository.dart';
import 'package:seikai/features/decoy/domain/decoy_pool.dart';
import 'package:seikai/features/decoy/domain/edit_decoy_pool.dart';
import 'package:seikai/features/note/data/entry_repository.dart';
import 'package:seikai/features/note/domain/card.dart';
import 'package:seikai/features/note/domain/entry.dart';
import 'package:seikai/features/note/domain/face.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftEntryRepository entries;
  late DriftDecoyRepository decoys;
  final now = DateTime.utc(2026, 12, 13, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    entries = DriftEntryRepository(db);
    decoys = DriftDecoyRepository(db);
  });

  tearDown(() => db.close());

  test(
    'a directly edited pool becomes manual and is never an AI target',
    () async {
      final deck = await seedDeck(db);
      const word = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deck.id,
        word,
        materialiseCards(word),
        now,
      );
      await decoys.savePool(
        entryId: saved.id,
        answerFace: Face.gloss,
        lang: 'id',
        decoys: const ['anjing', 'burung', 'ikan'],
        status: DecoyPoolStatus.ready,
        source: DecoySources.fallback,
        promptVersion: 'fallback-v1',
        now: now,
      );

      await EditDecoyPool(decoys)(
        entry: saved,
        answerFace: Face.gloss,
        decoys: const ['meja', 'kursi', 'pintu'],
        now: now,
      );

      final pool = (await decoys.poolFor(saved.id, Face.gloss))!;
      expect(pool.source, DecoySources.manual);
      expect(pool.status, DecoyPoolStatus.ready);
      expect(pool.decoys, ['meja', 'kursi', 'pintu']);
      expect(await decoys.upgradeTargets(now: now), isEmpty);
    },
  );

  test(
    'an incomplete manual pool stays pending until three valid decoys',
    () async {
      final deck = await seedDeck(db);
      const word = Entry(
        id: 0,
        kanji: '猫',
        reading: 'ねこ',
        gloss: 'kucing',
        glossLanguage: GlossLanguage.id,
      );
      final saved = await entries.add(
        deck.id,
        word,
        materialiseCards(word),
        now,
      );

      await EditDecoyPool(decoys)(
        entry: saved,
        answerFace: Face.gloss,
        decoys: const ['meja', 'kucing'],
        now: now,
      );

      final pool = (await decoys.poolFor(saved.id, Face.gloss))!;
      expect(pool.status, DecoyPoolStatus.pending);
      expect(pool.source, DecoySources.manual);
      expect(pool.decoys, ['meja']);
    },
  );
}
