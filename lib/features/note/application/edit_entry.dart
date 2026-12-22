import '../../deck/domain/deck.dart';
import '../../review/domain/repositories.dart';
import '../domain/card.dart';
import '../domain/entry.dart';
import '../domain/face.dart';
import '../domain/repositories.dart';

sealed class EditEntryResult {
  const EditEntryResult();
}

final class EntryEdited extends EditEntryResult {
  const EntryEdited(this.entry);

  final Entry entry;
}

final class DuplicateEditedEntry extends EditEntryResult {
  const DuplicateEditedEntry();
}

/// Called after the Entry and its Cards are stored. The stale Answer Faces
/// drive pool regeneration without touching the Entry's Review history; a
/// kanji or Reading change also stales every prompt-dependent pool.
typedef EntryEditedCallback = Future<void> Function(
  Entry original,
  Entry updated,
  int deckId,
  Set<Face> changedAnswerFaces,
  DateTime now,
);

/// Edits an Entry in place, keeping its Cards, Reviews and FSRS schedule.
class EditEntry {
  const EditEntry(this.entries, {this.reviews, this.onEdited});

  final EntryRepository entries;
  final ReviewRepository? reviews;
  final EntryEditedCallback? onEdited;

  Future<EditEntryResult> call({
    required Deck deck,
    required Entry original,
    required String kanji,
    required String reading,
    required String gloss,
    required DateTime now,
    WritingType? writingType,
    bool? kanjiEnabled,
    List<String>? partOfSpeech,
    String? exampleJa,
    String? exampleTr,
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
    final duplicate = await entries.findByWord(deck.id, spelling, kana);
    if (duplicate != null && duplicate.id != original.id) {
      return const DuplicateEditedEntry();
    }

    final updated = Entry(
      id: original.id,
      kanji: spelling,
      reading: kana,
      gloss: meaning,
      glossLanguage: deck.language,
      writingType: writingType ?? original.writingType,
      kanjiEnabled: kanjiEnabled ?? original.kanjiEnabled,
      partOfSpeech: partOfSpeech ?? original.partOfSpeech,
      exampleJa: exampleJa?.trim() ?? original.exampleJa,
      exampleTr: exampleTr?.trim() ?? original.exampleTr,
    );
    final directions = materialiseCards(updated)
        .where(deck.isEnabled)
        .toList(growable: false);
    await entries.update(deck.id, updated, directions, now);
    await reviews?.unsuspendForEntry(updated.id);

    final answerFaces = {
      for (final direction in materialiseCards(updated)) direction.answer,
    };
    final promptChanged =
        original.kanji != updated.kanji || original.reading != updated.reading;
    final changed = <Face>{
      if (promptChanged) ...answerFaces,
      if (original.gloss != updated.gloss) Face.gloss,
    };
    try {
      await onEdited?.call(original, updated, deck.id, changed, now);
    } catch (_) {
      // Pools are filled best-effort; the edited Entry is already saved.
    }
    return EntryEdited(updated);
  }
}
