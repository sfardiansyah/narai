import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/features/decoy/data/decoy_repository.dart';
import 'package:seikai/features/note/domain/face.dart';

import '../../../support/seed.dart';

void main() {
  late AppDatabase db;
  late DriftDecoyRepository decoys;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    decoys = DriftDecoyRepository(db);
  });

  tearDown(() => db.close());

  test('pauseJobs holds jobs until its next retry time', () async {
    final deck = await seedDeck(db);
    final entryId = await db
        .into(db.entries)
        .insert(
          EntriesCompanion.insert(
            deckId: Value(deck.id),
            writing: 'kanji',
            kanji: '猫',
            reading: 'ねこ',
            gloss: 'kucing',
            createdAt: DateTime(2026, 12, 12),
          ),
        );
    await decoys.enqueueJob(entryId, [Face.gloss]);
    final tomorrow = DateTime(2026, 12, 13);

    await decoys.pauseJobs(tomorrow);

    expect(await decoys.dueJobs(DateTime(2026, 12, 12, 23)), isEmpty);
    final resumed = await decoys.dueJobs(tomorrow);
    expect(resumed, hasLength(1));
    expect(resumed.single.status, 'paused');
    expect(resumed.single.faces, [Face.gloss]);
    expect(resumed.single.nextRetryAt, tomorrow);
  });
}
