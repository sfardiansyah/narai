import '../../deck/domain/deck.dart';
import '../../decoy/domain/decoy_validator.dart';
import '../domain/card.dart';
import '../domain/entry.dart';
import '../domain/face.dart';
import '../domain/repositories.dart';

sealed class InsertResult {
  const InsertResult();
}

final class EntryInserted extends InsertResult {
  const EntryInserted(this.entry);

  final Entry entry;
}

final class DuplicateEntry extends InsertResult {
  const DuplicateEntry();
}

/// Nothing was saved: [decoys] cannot be used as wrong options.
final class RejectedDecoys extends InsertResult {
  const RejectedDecoys(this.decoys);

  final List<String> decoys;
}

/// Called after an Entry and its Cards are stored, so Fallback Decoy Pools can
/// be attempted without making a save fail.
typedef EntrySaved = Future<void> Function(
  Entry entry,
  int deckId,
  List<CardDirection> directions,
  DateTime now,
);

/// Turns user input into an Entry and its Cards. A word missing from the
/// dictionary is normal input, not an error.
class InsertEntry {
  const InsertEntry(this.entries, {this.onSaved});

  final EntryRepository entries;
  final EntrySaved? onSaved;

  Future<InsertResult> call({
    required Deck deck,
    required String kanji,
    required String reading,
    required String gloss,
    required DateTime now,
    WritingType? writingType,
    bool kanjiEnabled = false,
    List<String> partOfSpeech = const [],
    List<String> manualDecoys = const [],
    String exampleJa = '',
    String exampleTr = '',
  }) async {
    final spelling = kanji.trim();
    final kana = reading.trim();
    final meaning = gloss.trim();
    if (spelling.isEmpty) {
      throw ArgumentError.value(kanji, 'kanji', 'must not be blank');
    }
    if (meaning.isEmpty) {
      throw ArgumentError.value(gloss, 'gloss', 'must not be blank');
    }
    if (kana.isEmpty) {
      throw ArgumentError.value(reading, 'reading', 'must not be blank');
    }
    if (await entries.findByWord(deck.id, spelling, kana) != null) {
      return const DuplicateEntry();
    }
    final rejected = DecoyValidator.rejected(
      manualDecoys,
      const DecoyValidator().valid(
        face: Face.gloss,
        answer: meaning,
        candidates: manualDecoys,
      ),
    );
    if (rejected.isNotEmpty) return RejectedDecoys(rejected);
    // shortcut: the duplicate check is read-then-write; the app has one local
    // writer, add a unique index when sync or concurrent writers arrive.

    final entry = Entry(
      id: 0,
      kanji: spelling,
      reading: kana,
      gloss: meaning,
      glossLanguage: deck.language,
      writingType: writingType ?? writingTypeFor(spelling),
      kanjiEnabled: kanjiEnabled,
      partOfSpeech: partOfSpeech,
      exampleJa: exampleJa.trim(),
      exampleTr: exampleTr.trim(),
    );
    final directions = materialiseCards(entry)
        .where(deck.isEnabled)
        .toList(growable: false);
    final saved = await entries.add(
      deck.id,
      entry,
      directions,
      now,
      manualDecoys: manualDecoys,
    );
    try {
      await onSaved?.call(saved, deck.id, directions, now);
    } catch (_) {
      // Fallback pools are best-effort; the Entry and its Cards are already
      // saved, so a pool failure must not turn the save into an error.
    }
    return EntryInserted(saved);
  }
}
