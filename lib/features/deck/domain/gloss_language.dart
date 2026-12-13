/// The language a Deck's Glosses are written in, chosen when it is created.
enum GlossLanguage {
  id('Indonesian'),
  en('English');

  const GlossLanguage(this.englishName);

  /// Used in LLM prompts, which name the target language in English.
  final String englishName;
}
