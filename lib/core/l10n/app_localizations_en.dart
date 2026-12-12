// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Seikai';

  @override
  String get decksTitle => 'Decks';

  @override
  String get noDecks => 'No decks yet. Create one to get started.';

  @override
  String get createDeck => 'Create deck';

  @override
  String get deckName => 'Deck name';

  @override
  String get glossLanguage => 'Gloss language';

  @override
  String get languageIndonesian => 'Indonesian';

  @override
  String get languageEnglish => 'English';

  @override
  String get deckLanguageLocked =>
      'The gloss language cannot be changed. To study in another language, create a new deck.';

  @override
  String deckDetails(int entries, int due) {
    return '$entries entries · $due due';
  }

  @override
  String get deckSettings => 'Deck settings';

  @override
  String get enabledDirections => 'Enabled directions';

  @override
  String get dailyLimits => 'Daily limits';

  @override
  String get newEntriesPerDay => 'New entries per day';

  @override
  String get reviewsPerDay => 'Reviews per day';

  @override
  String get roundSize => 'Round size';

  @override
  String get leechThreshold => 'Lapses before suspension';

  @override
  String get unlockStability => 'Unlock stability (days)';

  @override
  String get unlockStabilityHelp =>
      'Gloss→kanji and Gloss→reading stay hidden until recognition directions reach this stability.';

  @override
  String get dayBoundary => 'Day starts at';

  @override
  String get reminders => 'Daily reminder';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get deckSaveError => 'Could not save the deck.';

  @override
  String get settingsSaveError => 'Could not save the settings.';

  @override
  String get invalidSettings => 'Enter a number greater than zero.';

  @override
  String get selectDirection => 'Keep at least one direction enabled.';

  @override
  String get answerPrompt => 'Choose the correct meaning';

  @override
  String get next => 'Next';

  @override
  String get correct => 'Correct';

  @override
  String incorrect(String answer) {
    return 'Wrong. The correct answer is: $answer';
  }

  @override
  String get noCardsDue => 'No cards are due.';

  @override
  String get reportDecoy => 'Report bad decoy';

  @override
  String get decoyReported => 'Decoy removed and the pool refilled.';

  @override
  String get decoyReportError => 'Could not report the decoy.';

  @override
  String get regenerateDecoys => 'Regenerate decoys';

  @override
  String get decoyPoolFailed =>
      'Some decoy pools failed. Tap refresh to retry.';

  @override
  String get decoysRegenerated => 'Decoy pools regenerated.';

  @override
  String get regenerateError => 'Could not regenerate decoys.';

  @override
  String reviewCount(int count) {
    return 'Reviews saved: $count';
  }

  @override
  String get loadError => 'Could not load the card.';

  @override
  String get retry => 'Try again';

  @override
  String get addEntry => 'Add entry';

  @override
  String get japaneseSpelling => 'Japanese spelling';

  @override
  String get reading => 'Reading';

  @override
  String get writingType => 'Writing type';

  @override
  String get writingTypeKanji => 'Kanji';

  @override
  String get writingTypeKana => 'Usually kana';

  @override
  String get writingTypeKatakana => 'Katakana';

  @override
  String get kanjiDirections => 'Also study kanji directions';

  @override
  String get partOfSpeech => 'Part of speech';

  @override
  String get gloss => 'Meaning';

  @override
  String get meaningDecoys => 'Meaning decoys (optional)';

  @override
  String meaningDecoy(int number) {
    return 'Decoy $number';
  }

  @override
  String get save => 'Save';

  @override
  String get saveError => 'Could not save the entry.';

  @override
  String get duplicateEntry => 'This word is already in your deck.';

  @override
  String get noEntries => 'No entries yet. Add a word to get started.';

  @override
  String get review => 'Review';

  @override
  String get startReview => 'Start review';

  @override
  String cardsCount(int count) {
    return '$count cards';
  }

  @override
  String get faceKanji => 'kanji';

  @override
  String get faceReading => 'reading';

  @override
  String get faceGloss => 'meaning';

  @override
  String get dictionaryNoMatch => 'Not in the dictionary.';

  @override
  String get lookupError => 'Could not load the dictionary.';

  @override
  String get dictionaryNotReady =>
      'The dictionary is still downloading. Type the reading yourself.';

  @override
  String get dictionaryChecking => 'Checking the dictionary…';

  @override
  String get dictionaryDownloading => 'Downloading the Japanese dictionary';

  @override
  String get dictionaryCancel => 'Cancel';

  @override
  String get dictionaryPaused => 'Dictionary download paused.';

  @override
  String get dictionaryResume => 'Resume';

  @override
  String get dictionaryNotDownloaded => 'Dictionary not downloaded yet.';

  @override
  String get dictionaryDownload => 'Download';

  @override
  String get dictionaryFailed => 'Could not download the dictionary.';

  @override
  String get attributionTitle => 'Dictionary credits';

  @override
  String get attributionJmdict =>
      'JMdict © Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0.';

  @override
  String get attributionJlpt =>
      'JLPT vocabulary lists © Jonathan Waller, CC BY 4.0.';

  @override
  String get attributionChanges =>
      'The dictionary is reduced to N5–N1 words, readings, parts of speech, and short definitions. Changes follow the CC BY-SA 4.0 licence.';

  @override
  String jlptLevel(int level) {
    return 'JLPT N$level';
  }

  @override
  String get posNoun => 'noun';

  @override
  String get posVerb => 'verb';

  @override
  String get posAdjective => 'adjective';

  @override
  String get posAdverb => 'adverb';

  @override
  String get posExpression => 'expression';

  @override
  String get posConjunction => 'conjunction';

  @override
  String get posParticle => 'particle';

  @override
  String get posCounter => 'counter';

  @override
  String get posPrefix => 'prefix';

  @override
  String get posSuffix => 'suffix';

  @override
  String get posOther => 'other';

  @override
  String get undo => 'Undo';

  @override
  String roundRecap(int round) {
    return 'Round $round';
  }

  @override
  String roundScore(int correct, int size) {
    return '$correct of $size correct';
  }

  @override
  String averageResponse(String seconds) {
    return 'Average response time: $seconds s';
  }

  @override
  String remainingCards(int count) {
    return '$count cards remaining';
  }

  @override
  String sessionScore(int correct, int answers) {
    return 'Session: $correct of $answers correct';
  }

  @override
  String get nextRound => 'Next round';

  @override
  String get finishReview => 'Finish';

  @override
  String get gradeAgain => 'Again';

  @override
  String get gradeHard => 'Hard';

  @override
  String get gradeGood => 'Good';

  @override
  String get gradeEasy => 'Easy';
}
