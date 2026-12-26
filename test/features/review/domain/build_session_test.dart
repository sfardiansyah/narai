import 'package:flutter_test/flutter_test.dart';
import 'package:narai/features/decoy/domain/decoy_set.dart';
import 'package:narai/features/deck/domain/gloss_language.dart';
import 'package:narai/features/note/domain/card.dart';
import 'package:narai/features/note/domain/entry.dart';
import 'package:narai/features/note/domain/face.dart';
import 'package:narai/features/review/domain/build_session.dart';
import 'package:narai/features/review/domain/repositories.dart';
import 'package:narai/features/settings/domain/settings.dart';

void main() {
  final now = DateTime.utc(2026, 12, 8, 10);

  Card card(
    Face prompt,
    Face answer, {
    double? stability,
    int id = 10,
    DateTime? due,
  }) => Card(
    id: id,
    entryId: 1,
    promptFace: prompt,
    answerFace: answer,
    due: due ?? now,
    stability: stability,
  );

  test('Gloss→kanji waits for both recognition directions', () async {
    final later = now.add(const Duration(days: 2));
    final study = FakeStudy([
      card(Face.gloss, Face.kanji, id: 1),
      card(Face.kanji, Face.gloss, stability: 1, id: 2, due: later),
      card(Face.reading, Face.gloss, stability: 0.5, id: 3, due: later),
    ]);

    final result = await BuildSession(study)(now);

    expect(result, isNull);
  });

  test('Gloss→kanji unlocks once recognition directions are stable', () async {
    final later = now.add(const Duration(days: 2));
    final study = FakeStudy([
      card(Face.gloss, Face.kanji, id: 1),
      card(Face.kanji, Face.gloss, stability: 1, id: 2, due: later),
      card(Face.reading, Face.gloss, stability: 2, id: 3, due: later),
    ]);

    final result = await BuildSession(study)(now);

    expect(result?.card.id, 1);
  });

  test(
    'a Deck with no recognition direction does not lock its Cards',
    () async {
      final study = FakeStudy([card(Face.gloss, Face.kanji, id: 1)]);

      final result = await BuildSession(study)(now);

      expect(result?.card.id, 1);
    },
  );

  test('available applies skip, only and the new-Entry limit', () async {
    final later = now.add(const Duration(days: 2));
    final study = FakeStudy([
      card(Face.kanji, Face.gloss, id: 1),
      card(Face.kanji, Face.gloss, id: 2),
      card(Face.kanji, Face.gloss, id: 3, due: later),
    ]);
    final build = BuildSession(study);

    expect(await build.available(now), {1, 2});
    expect(await build.available(now, skip: {1}), {2});
    expect(await build.available(now, only: {1, 3}), {1});
    expect(await build.available(now, newEntryLimit: 0), isEmpty);
  });

  test(
    'a fresh Card is left out when the daily new limit is used up',
    () async {
      final study = FakeStudy(
        [
          card(Face.kanji, Face.gloss, id: 1),
          Card(
            id: 2,
            entryId: 2,
            promptFace: Face.kanji,
            answerFace: Face.gloss,
            due: now,
            state: CardState.review,
            stability: 3,
          ),
        ],
        entries: {
          2: const Entry(
            id: 2,
            kanji: '犬',
            reading: 'いぬ',
            gloss: 'anjing',
            glossLanguage: GlossLanguage.id,
          ),
        },
        decoys: {
          2: const DecoySet(
            id: 2,
            entryId: 2,
            answerFace: Face.gloss,
            decoys: ['kucing', 'burung', 'ikan'],
          ),
        },
      );

      expect(await BuildSession(study).available(now, newEntryLimit: 0), {2});
    },
  );

  test('a reviewed Gloss→kanji Card stays when recognition is added', () async {
    final later = now.add(const Duration(days: 2));
    final study = FakeStudy([
      Card(
        id: 1,
        entryId: 1,
        promptFace: Face.gloss,
        answerFace: Face.kanji,
        due: now,
        state: CardState.review,
        stability: 30,
      ),
      card(Face.kanji, Face.gloss, id: 2, due: later),
    ]);

    expect((await BuildSession(study)(now))?.card.id, 1);
  });

  test('a Card due later in the study day is presented already', () async {
    final session = BuildSession(
      FakeStudy([
        card(Face.kanji, Face.gloss, id: 1, due: DateTime(2026, 6, 2, 21)),
        card(Face.reading, Face.gloss, id: 2, due: DateTime(2026, 6, 3, 3, 59)),
        card(Face.gloss, Face.kanji, id: 3, due: DateTime(2026, 6, 3, 4)),
      ]),
    );
    const settings = AppSettings(unlockStability: 0);
    Future<int> count(DateTime at) async =>
        (await session.available(at, settings: settings)).length;

    expect(await count(DateTime(2026, 6, 2, 3, 59)), 0);
    expect(await count(DateTime(2026, 6, 2, 4)), 2);
    expect(await count(DateTime(2026, 6, 3, 3, 59)), 2);
    expect(await count(DateTime(2026, 6, 3, 4)), 3);
    expect((await session(DateTime(2026, 6, 2, 20), skip: {2}))?.card.id, 1);
  });

  test('passing over many blocked Cards reads the due Cards once', () async {
    final study = FakeStudy([
      for (var id = 1; id <= 500; id++) card(Face.kanji, Face.gloss, id: id),
    ]);

    expect(await BuildSession(study)(now, only: const {}), isNull);
    expect(study.dueReads, 1);
  });
}

class FakeStudy implements StudyRepository {
  FakeStudy(
    this.cards, {
    Map<int, Entry>? entries,
    Map<int, DecoySet>? decoys,
    this.presentEntry = const Entry(
      id: 1,
      kanji: '猫',
      reading: 'ねこ',
      gloss: 'kucing',
      glossLanguage: GlossLanguage.id,
    ),
    this.presentDecoys = const DecoySet(
      id: 1,
      entryId: 1,
      answerFace: Face.gloss,
      decoys: ['anjing', 'burung', 'ikan'],
    ),
  }) : entries = entries ?? {1: presentEntry},
       decoys = decoys ?? {1: presentDecoys};

  final List<Card> cards;
  final Map<int, Entry> entries;
  final Map<int, DecoySet> decoys;
  final Entry presentEntry;
  final DecoySet presentDecoys;
  int dueReads = 0;

  @override
  Future<List<Card>> dueCards(
    DateTime now, {
    int? deckId,
    bool shuffled = false,
  }) async {
    dueReads++;
    return [
      for (final card in cards)
        if (!card.due!.isAfter(now)) card,
    ];
  }

  @override
  Future<List<Card>> cardsForEntry(int entryId) async =>
      cards.where((card) => card.entryId == entryId).toList();

  @override
  Future<Card?> cardById(int id) async =>
      cards.where((card) => card.id == id).firstOrNull;

  @override
  Future<bool> hasReviews(int entryId) async => false;

  @override
  Future<Entry?> entryById(int id) async => entries[id];

  @override
  Future<DecoySet?> decoySetFor(int entryId, Face answerFace) async =>
      decoys[entryId];
}
