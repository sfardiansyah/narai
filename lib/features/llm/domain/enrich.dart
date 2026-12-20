import 'dart:convert';

import '../../deck/domain/gloss_language.dart';
import 'llm.dart';

/// One piece of an example sentence and its kana reading, for Furigana.
class FuriganaSegment {
  const FuriganaSegment(this.text, [this.reading = '']);

  final String text;

  /// Empty for kana and punctuation.
  final String reading;
}

/// The Gloss, example sentence and meaning-Decoy candidates from one Enrich
/// call, written in the Deck's Gloss Language.
class Enrichment {
  const Enrichment({
    required this.gloss,
    required this.example,
    required this.translation,
    required this.decoys,
  });

  final String gloss;
  final List<FuriganaSegment> example;
  final String translation;
  final List<String> decoys;
}

/// Suggests a Gloss and example for an Entry with one LLM call.
class EnrichEntry {
  const EnrichEntry(this.client);

  final LlmClient client;

  /// The stable prefix, so providers can cache it across words.
  static const systemPrompt =
      'You are a Japanese vocabulary assistant. Reply with one JSON object '
      'only.\n'
      'Return these keys:\n'
      '- "gloss": the word\'s meaning in the target language. If the word has '
      'several distinct meanings, separate them with ";". Each meaning is 1 '
      'to 3 words and may add a short parenthetical context, for example '
      '"tenggelam (karena berat)".\n'
      '- "example": one natural Japanese sentence using the word, split into '
      'segments. Each segment is a two-item array [text, kana reading]. Put '
      'the kana reading in the second item, and an empty string for kana or '
      'punctuation.\n'
      '- "translation": the example sentence translated into the target '
      'language.\n'
      '- "decoys": exactly five plausible wrong meanings in the target '
      'language. Match the word\'s part of speech, length and the gloss\'s '
      'format: use the same number of ";"-separated meanings, each with '
      'optional parenthetical context. A decoy may reuse the gloss\'s base '
      'word only with a different parenthetical context that makes it '
      'incorrect. Never use a synonym or another correct translation.\n'
      'Write the gloss, translation and decoys in the target language. Use '
      'the optional English sense only as a hint. No markdown or explanation.';

  Future<Enrichment> call({
    required String word,
    required String reading,
    required GlossLanguage language,
    List<String> partOfSpeech = const [],
    String? senseHint,
  }) async {
    final response = await client.complete(
      LlmRequest(
        task: LlmTask.enrich,
        system: systemPrompt,
        prompt: jsonEncode({
          'word': word,
          'reading': reading,
          'language': language.englishName,
          if (partOfSpeech.isNotEmpty) 'part_of_speech': partOfSpeech.join(','),
          if (senseHint != null && senseHint.trim().isNotEmpty)
            'sense_hint': senseHint.trim(),
        }),
        json: true,
        // Thinking tokens share the output budget with the JSON reply.
        maxTokens: 4096,
        cacheKey: LlmCacheKey(
          word: word,
          reading: reading,
          lang: language.name,
        ),
      ),
    );
    return parse(response.text);
  }

  static Enrichment parse(String text) {
    Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw _invalid();
    }
    if (decoded is! Map) throw _invalid();

    final gloss = decoded['gloss'];
    if (gloss is! String || gloss.trim().isEmpty) throw _invalid();

    final translation = decoded['translation'];
    final decoys = <String>[];
    if (decoded['decoys'] case final List<dynamic> values) {
      for (final value in values) {
        if (value is String && value.trim().isNotEmpty) {
          decoys.add(value.trim());
        }
      }
    }

    final example = <FuriganaSegment>[];
    if (decoded['example'] case final List<dynamic> segments) {
      for (final segment in segments) {
        if (segment is! List || segment.length < 2) continue;
        final text = segment[0];
        final reading = segment[1];
        if (text is String && text.isNotEmpty && reading is String) {
          example.add(FuriganaSegment(text, reading.trim()));
        }
      }
    }

    return Enrichment(
      gloss: gloss.trim(),
      example: example,
      translation: translation is String ? translation.trim() : '',
      decoys: decoys,
    );
  }

  static LlmFailure _invalid() => const LlmFailure(
    LlmFailureKind.invalidResponse,
    'The suggestion was not readable JSON.',
  );
}
