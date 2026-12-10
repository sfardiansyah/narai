import '../../../core/l10n/app_localizations.dart';
import '../../note/domain/face.dart';
import '../domain/deck.dart';

String glossLanguageLabel(GlossLanguage language, AppLocalizations l10n) =>
    switch (language) {
      GlossLanguage.id => l10n.languageIndonesian,
      GlossLanguage.en => l10n.languageEnglish,
    };

String faceLabel(Face face, AppLocalizations l10n) => switch (face) {
  Face.kanji => l10n.faceKanji,
  Face.reading => l10n.faceReading,
  Face.gloss => l10n.faceGloss,
};
