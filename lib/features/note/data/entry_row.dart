import '../../../core/database/database.dart';
import '../../deck/domain/gloss_language.dart';
import '../domain/entry.dart';

/// The Entry stored in [row]; [language] is read through from its Deck.
Entry entryFromRow(EntryRow row, GlossLanguage language) => Entry.fromStored(
  id: row.id,
  kanji: row.kanji,
  reading: row.reading,
  gloss: row.gloss,
  glossLanguage: language,
  writing: row.writing,
  kanjiEnabled: row.kanjiEnabled,
  pos: row.pos,
  exampleJa: row.exampleJa,
  exampleTr: row.exampleTr,
);
