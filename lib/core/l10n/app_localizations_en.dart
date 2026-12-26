// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Narai';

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
  String entriesCount(int count) {
    return '$count entries';
  }

  @override
  String reviewDue(int count) {
    return 'Review ($count)';
  }

  @override
  String dueCount(int count) {
    return '$count due';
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
  String get answerPromptReading => 'Choose the correct reading';

  @override
  String get answerPromptKanji => 'Choose the correct kanji';

  @override
  String get next => 'Next';

  @override
  String get correct => 'Correct';

  @override
  String get wrongAnswer => 'Wrong';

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
  String get decoyPoolFailed => 'Some decoys could not be made.';

  @override
  String get decoysRegenerated => 'Decoy pools regenerated.';

  @override
  String get regenerateError => 'Could not regenerate decoys.';

  @override
  String get replaceManualTitle => 'Replace these decoys?';

  @override
  String get replaceManualBody =>
      'This pool is marked as edited by you. Regenerating replaces its decoys.';

  @override
  String get replaceManual => 'Replace';

  @override
  String get aiDecoysWorking => 'Asking the AI for better decoys…';

  @override
  String get aiDecoysNoReply =>
      'The AI did not return usable decoys, so these offline ones stay.';

  @override
  String aiDecoysRejected(String items) {
    return 'Too few AI decoys were usable, so these offline ones stay. Rejected: $items.';
  }

  @override
  String get rejectedDuplicate => 'repeated or reported';

  @override
  String get rejectedScript => 'wrong script';

  @override
  String get rejectedLength => 'wrong length';

  @override
  String get rejectedMeanings => 'too many meanings';

  @override
  String get rejectedOverlap => 'too close to the answer';

  @override
  String get rejectedAlsoCorrect => 'could also be correct';

  @override
  String decoysRejected(String items) {
    return 'Not saved: $items. A decoy must differ from the answer and the other decoys, with a similar length and script.';
  }

  @override
  String get decoysIncomplete =>
      'Saved. This word stays out of some reviews until each decoy set has three decoys.';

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
  String get editEntry => 'Edit entry';

  @override
  String get exampleSentence => 'Example sentence';

  @override
  String get exampleTranslation => 'Example translation';

  @override
  String get partOfSpeechHelp =>
      'Comma-separated dictionary tags, such as n, v1.';

  @override
  String get entryWord => 'Word';

  @override
  String get entryDetails => 'Details';

  @override
  String get decoyPools => 'Decoys';

  @override
  String get decoyPool => 'Decoy pool';

  @override
  String get regeneratePool => 'Regenerate this pool';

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
  String get suggestWithAi => 'Suggest with AI';

  @override
  String get useSuggestion => 'Use suggestion';

  @override
  String get suggestFailed =>
      'Could not get a suggestion. Type the meaning yourself.';

  @override
  String get suggestTemporaryFailure =>
      'AI is temporarily unavailable. Try again or type the meaning yourself.';

  @override
  String get suggestSetupFailure =>
      'Could not use the AI provider. Check its settings, or type the meaning yourself.';

  @override
  String get suggestDailyLimit =>
      'The AI provider\'s daily limit is reached. Try again tomorrow or type the meaning yourself.';

  @override
  String get meaningDecoys => 'Meaning decoys (optional)';

  @override
  String meaningDecoy(int number) {
    return 'Decoy $number';
  }

  @override
  String get save => 'Save';

  @override
  String get saveAndAddAnother => 'Save and add another';

  @override
  String entrySaved(String word) {
    return '$word saved.';
  }

  @override
  String get discardChangesTitle => 'Discard changes?';

  @override
  String get discardChangesBody => 'Your unsaved changes will be lost.';

  @override
  String get discardChanges => 'Discard';

  @override
  String get keepEditing => 'Keep editing';

  @override
  String get moreActions => 'More actions';

  @override
  String get saveError => 'Could not save the entry.';

  @override
  String get duplicateEntry => 'This word is already in your deck.';

  @override
  String get noEntries => 'No entries yet. Add a word to get started.';

  @override
  String get searchEntries => 'Search entries';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get noMatchingEntries => 'No entries match your search.';

  @override
  String get review => 'Review';

  @override
  String get startReview => 'Start review';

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
  String get dictionaryPackTitle => 'Dictionary';

  @override
  String get dictionaryPackIntro =>
      'Choose the Japanese dictionary to download. You can change it later in Settings.';

  @override
  String get dictionaryPackSwitchHelp =>
      'The old dictionary keeps working until the new one is ready. Your decks and review history do not change.';

  @override
  String dictionaryPackName(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': 'Full JMdict',
      'other': 'JLPT N5–N1',
    });
    return '$_temp0';
  }

  @override
  String dictionaryPackDetails(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': 'About 295,000 words, most without a JLPT level. Downloads about 26 MB, uses about 65 MB.',
      'other': 'About 8,800 words for the JLPT exams. Downloads about 25 MB, uses about 25 MB.',
    });
    return '$_temp0';
  }

  @override
  String get dictionaryPackKeep => 'Keep this dictionary';

  @override
  String get attributionTitle => 'About';

  @override
  String get attributionJmdict =>
      'JMdict © Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0.';

  @override
  String get attributionJlpt =>
      'JLPT vocabulary lists © Jonathan Waller, CC BY 4.0.';

  @override
  String get attributionFont =>
      'Zen Old Mincho © 2021 The Zen Old Mincho Project Authors, SIL Open Font License 1.1.';

  @override
  String get attributionChanges =>
      'The dictionary is reduced to words, readings, parts of speech, and short definitions. The JLPT dictionary keeps only N5–N1 words. Changes follow the CC BY-SA 4.0 licence.';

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
  String get finishReview => 'Finish session';

  @override
  String get doneReview => 'Done';

  @override
  String get sessionFinished => 'Session finished.';

  @override
  String get reviewDailyLimit => 'Daily review limit reached.';

  @override
  String sessionProgress(int correct, int total) {
    return '$correct / $total correct';
  }

  @override
  String get gradeAgain => 'Again';

  @override
  String get gradeHard => 'Hard';

  @override
  String get gradeGood => 'Good';

  @override
  String get gradeEasy => 'Easy';

  @override
  String get llmProviders => 'LLM providers';

  @override
  String get llmProvidersEmpty =>
      'No providers yet. Add one to generate meaning decoys.';

  @override
  String get addProvider => 'Add provider';

  @override
  String get editProvider => 'Edit provider';

  @override
  String get deleteEntry => 'Delete entry';

  @override
  String deleteEntryConfirm(String word) {
    return 'Delete $word? Its cards, decoys and review history are removed for good.';
  }

  @override
  String get deleteDeck => 'Delete deck';

  @override
  String deleteDeckConfirm(String name, int count) {
    return 'Delete $name? Its $count entries and their review history are removed for good. To keep a copy, export the database in Settings first.';
  }

  @override
  String get deleteError => 'Could not delete.';

  @override
  String get deleteProvider => 'Delete provider';

  @override
  String deleteProviderConfirm(String label) {
    return 'Delete $label? Its API key and usage records are removed.';
  }

  @override
  String get providerType => 'Provider';

  @override
  String get providerTypeCustom => 'Custom (OpenAI-compatible)';

  @override
  String get providerLabel => 'Label';

  @override
  String get providerBaseUrl => 'Base URL';

  @override
  String get providerModel => 'Default model';

  @override
  String get providerApiKey => 'API key';

  @override
  String get providerApiKeyHint => 'Stored in the system Keychain/Keystore.';

  @override
  String get providerApiKeySet => 'A key is saved. Leave blank to keep it.';

  @override
  String get providerDailyTokenCap => 'Daily token cap';

  @override
  String get providerDailyCostCap => 'Daily cost cap (USD)';

  @override
  String get providerCostCapHint =>
      'Estimated from the default model\'s price.';

  @override
  String get providerPriority => 'Priority (lower first)';

  @override
  String get providerEnabled => 'Enabled';

  @override
  String get providerDisabled => 'disabled';

  @override
  String get providerSaveError => 'Could not save the provider.';

  @override
  String get aiConsentTitle => 'Allow AI?';

  @override
  String aiConsentBody(String provider) {
    return 'If you agree, the word, reading, gloss, part of speech and a few answers from the same deck are sent to $provider to make suggestions and decoys. Nothing else is sent. You can revoke this consent at any time.';
  }

  @override
  String get aiConsentAgree => 'Agree';

  @override
  String get aiConsentDecline => 'Not now';

  @override
  String get aiConsentGranted => 'AI consent granted.';

  @override
  String get aiConsentRevoked => 'AI consent revoked.';

  @override
  String get aiConsentOff => 'AI consent off';

  @override
  String get grantAiConsent => 'Allow AI';

  @override
  String get revokeAiConsent => 'Revoke AI consent';

  @override
  String get invalidProvider =>
      'Fill in the label, model and base URL. Caps must be greater than zero.';

  @override
  String get insecureBaseUrl =>
      'Use an https:// address. http:// is only allowed for localhost and private networks.';

  @override
  String get noApiKey => 'Add an API key first.';

  @override
  String get testConnection => 'Test connection';

  @override
  String connectionOk(String reply) {
    return 'Connection OK: $reply';
  }

  @override
  String connectionFailed(String error) {
    return 'Connection failed: $error';
  }

  @override
  String usageTokensToday(String tokens) {
    return 'Today: $tokens tokens';
  }

  @override
  String usageToday(String tokens, String cost) {
    return 'Today: $tokens tokens · ~$cost (estimate, default model)';
  }

  @override
  String usageTask(String task, int input, int cached, int output) {
    return '$task: $input in · $cached cached · $output out';
  }

  @override
  String get dailyCapReached =>
      'Daily cap reached. AI requests can resume tomorrow.';

  @override
  String get taskRouting => 'Task routing';

  @override
  String get taskRoutingHelp =>
      'Choose a provider per task. Leave the model blank to use the provider\'s default; a cheaper verify model is a good idea.';

  @override
  String get routeAutomatic => 'Automatic (provider priority)';

  @override
  String get routeProvider => 'Provider';

  @override
  String get routeModel => 'Model (optional)';

  @override
  String get taskDecoys => 'Decoy generation';

  @override
  String get taskVerify => 'Verification';

  @override
  String get taskEnrich => 'Enrichment';

  @override
  String get settings => 'Settings';

  @override
  String get more => 'More';

  @override
  String get appearance => 'Appearance';

  @override
  String get theme => 'Theme';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get questionFont => 'Question font';

  @override
  String get questionFontMincho => 'Mincho (JLPT style)';

  @override
  String get questionFontGothic => 'Gothic (system font)';

  @override
  String get questionFontTextbook => 'Textbook style';

  @override
  String get questionFontHelp =>
      'Mincho is downloaded with the dictionary. The system font is used until the download completes.';

  @override
  String get autoAdvance => 'Continue automatically when correct';

  @override
  String get autoAdvanceHelp =>
      'The next card appears after a moment. Wrong answers still wait for Next.';

  @override
  String get backup => 'Backup';

  @override
  String get exportBackup => 'Export database';

  @override
  String get importBackup => 'Import database';

  @override
  String get backupExported => 'Backup saved.';

  @override
  String get backupExportError => 'Could not export the database.';

  @override
  String get backupImported => 'Backup restored.';

  @override
  String get backupImportError => 'Could not import the backup.';

  @override
  String get backupInvalidFile => 'This is not a valid Narai backup.';

  @override
  String backupVersionMismatch(int found, int supported) {
    return 'Backup schema version $found is not supported. This app uses version $supported.';
  }

  @override
  String get backupImportConfirmTitle => 'Restore backup?';

  @override
  String get backupImportConfirmBody =>
      'This replaces all current decks, entries, cards, reviews and settings. API keys are not in the backup and must be entered again.';
}
