import '../../dictionary/domain/dictionary.dart';
import '../../note/domain/entry.dart';
import '../../note/domain/face.dart';
import 'decoy_guard.dart';
import 'decoy_pool.dart';
import 'decoy_validator.dart';
import 'repositories.dart';

/// Saves a user-edited Decoy Pool. Saving always marks it `manual`, so the
/// LLM upgrade never overwrites it. Returns the Decoys that were rejected; when
/// there are any, nothing is saved and the stored pool stays reviewable.
class EditDecoyPool {
  const EditDecoyPool(
    this.decoys, {
    required this.readings,
    this.validator = const DecoyValidator(),
  });

  final DecoyRepository decoys;
  final ReadingSource readings;
  final DecoyValidator validator;

  Future<List<String>> call({
    required Entry entry,
    required Face answerFace,
    required List<String> decoys,
    required DateTime now,
  }) async {
    final forbidden = await DecoyGuard(readings)
        .forbiddenFor(entry, answerFace);
    if (forbidden == null) throw const DictionaryNotReady();
    final items = validator.valid(
      face: answerFace,
      answer: entry.valueFor(answerFace),
      candidates: decoys,
      forbidden: forbidden,
      requireKanjiShape: false,
    );
    final rejected = DecoyValidator.rejected(decoys, items);
    if (rejected.isNotEmpty) return rejected;
    await this.decoys.savePool(
      entryId: entry.id,
      answerFace: answerFace,
      lang: answerFace == Face.gloss ? entry.glossLanguage.name : '',
      decoys: items,
      status: items.length == 3
          ? DecoyPoolStatus.ready
          : DecoyPoolStatus.pending,
      source: DecoySources.manual,
      promptVersion: '',
      now: now,
    );
    return const [];
  }
}
