import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In id, this message translates to:
  /// **'Narai'**
  String get appTitle;

  /// No description provided for @decksTitle.
  ///
  /// In id, this message translates to:
  /// **'Dek'**
  String get decksTitle;

  /// No description provided for @noDecks.
  ///
  /// In id, this message translates to:
  /// **'Belum ada dek. Buat satu untuk mulai.'**
  String get noDecks;

  /// No description provided for @createDeck.
  ///
  /// In id, this message translates to:
  /// **'Buat dek'**
  String get createDeck;

  /// No description provided for @deckName.
  ///
  /// In id, this message translates to:
  /// **'Nama dek'**
  String get deckName;

  /// No description provided for @glossLanguage.
  ///
  /// In id, this message translates to:
  /// **'Bahasa arti'**
  String get glossLanguage;

  /// No description provided for @languageIndonesian.
  ///
  /// In id, this message translates to:
  /// **'Bahasa Indonesia'**
  String get languageIndonesian;

  /// No description provided for @languageEnglish.
  ///
  /// In id, this message translates to:
  /// **'Inggris'**
  String get languageEnglish;

  /// No description provided for @deckLanguageLocked.
  ///
  /// In id, this message translates to:
  /// **'Bahasa arti tidak dapat diubah. Untuk belajar dalam bahasa lain, buat dek baru.'**
  String get deckLanguageLocked;

  /// No description provided for @entriesCount.
  ///
  /// In id, this message translates to:
  /// **'{count} entri'**
  String entriesCount(int count);

  /// No description provided for @reviewDue.
  ///
  /// In id, this message translates to:
  /// **'Ulasan ({count})'**
  String reviewDue(int count);

  /// No description provided for @dueCount.
  ///
  /// In id, this message translates to:
  /// **'{count} jatuh tempo'**
  String dueCount(int count);

  /// No description provided for @deckSettings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan dek'**
  String get deckSettings;

  /// No description provided for @enabledDirections.
  ///
  /// In id, this message translates to:
  /// **'Arah yang aktif'**
  String get enabledDirections;

  /// No description provided for @dailyLimits.
  ///
  /// In id, this message translates to:
  /// **'Batas harian'**
  String get dailyLimits;

  /// No description provided for @newEntriesPerDay.
  ///
  /// In id, this message translates to:
  /// **'Entri baru per hari'**
  String get newEntriesPerDay;

  /// No description provided for @reviewsPerDay.
  ///
  /// In id, this message translates to:
  /// **'Ulasan per hari'**
  String get reviewsPerDay;

  /// No description provided for @roundSize.
  ///
  /// In id, this message translates to:
  /// **'Ukuran ronde'**
  String get roundSize;

  /// No description provided for @leechThreshold.
  ///
  /// In id, this message translates to:
  /// **'Lupa sebelum ditangguhkan'**
  String get leechThreshold;

  /// No description provided for @unlockStability.
  ///
  /// In id, this message translates to:
  /// **'Stabilitas untuk membuka (hari)'**
  String get unlockStability;

  /// No description provided for @unlockStabilityHelp.
  ///
  /// In id, this message translates to:
  /// **'Arti→kanji dan arti→bacaan tetap tersembunyi sampai arah mengenali mencapai stabilitas ini.'**
  String get unlockStabilityHelp;

  /// No description provided for @dayBoundary.
  ///
  /// In id, this message translates to:
  /// **'Hari dimulai pukul'**
  String get dayBoundary;

  /// No description provided for @reminders.
  ///
  /// In id, this message translates to:
  /// **'Pengingat harian'**
  String get reminders;

  /// No description provided for @reminderTime.
  ///
  /// In id, this message translates to:
  /// **'Waktu pengingat'**
  String get reminderTime;

  /// No description provided for @deckSaveError.
  ///
  /// In id, this message translates to:
  /// **'Dek gagal disimpan.'**
  String get deckSaveError;

  /// No description provided for @settingsSaveError.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan gagal disimpan.'**
  String get settingsSaveError;

  /// No description provided for @invalidSettings.
  ///
  /// In id, this message translates to:
  /// **'Masukkan angka lebih dari nol.'**
  String get invalidSettings;

  /// No description provided for @selectDirection.
  ///
  /// In id, this message translates to:
  /// **'Biarkan setidaknya satu arah aktif.'**
  String get selectDirection;

  /// No description provided for @answerPrompt.
  ///
  /// In id, this message translates to:
  /// **'Pilih arti yang benar'**
  String get answerPrompt;

  /// No description provided for @answerPromptReading.
  ///
  /// In id, this message translates to:
  /// **'Pilih bacaan yang benar'**
  String get answerPromptReading;

  /// No description provided for @answerPromptKanji.
  ///
  /// In id, this message translates to:
  /// **'Pilih kanji yang benar'**
  String get answerPromptKanji;

  /// No description provided for @next.
  ///
  /// In id, this message translates to:
  /// **'Berikutnya'**
  String get next;

  /// No description provided for @correct.
  ///
  /// In id, this message translates to:
  /// **'Benar'**
  String get correct;

  /// No description provided for @wrongAnswer.
  ///
  /// In id, this message translates to:
  /// **'Salah'**
  String get wrongAnswer;

  /// No description provided for @incorrect.
  ///
  /// In id, this message translates to:
  /// **'Salah. Jawaban yang benar: {answer}'**
  String incorrect(String answer);

  /// No description provided for @noCardsDue.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada kartu yang jatuh tempo.'**
  String get noCardsDue;

  /// No description provided for @reportDecoy.
  ///
  /// In id, this message translates to:
  /// **'Laporkan pengecoh yang buruk'**
  String get reportDecoy;

  /// No description provided for @decoyReported.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh dihapus dan kumpulan diisi ulang.'**
  String get decoyReported;

  /// No description provided for @decoyReportError.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh gagal dilaporkan.'**
  String get decoyReportError;

  /// No description provided for @regenerateDecoys.
  ///
  /// In id, this message translates to:
  /// **'Buat ulang pengecoh'**
  String get regenerateDecoys;

  /// No description provided for @decoyPoolFailed.
  ///
  /// In id, this message translates to:
  /// **'Sebagian pengecoh gagal dibuat.'**
  String get decoyPoolFailed;

  /// No description provided for @decoysRegenerated.
  ///
  /// In id, this message translates to:
  /// **'Kumpulan pengecoh dibuat ulang.'**
  String get decoysRegenerated;

  /// No description provided for @regenerateError.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh gagal dibuat ulang.'**
  String get regenerateError;

  /// No description provided for @replaceManualTitle.
  ///
  /// In id, this message translates to:
  /// **'Ganti pengecoh ini?'**
  String get replaceManualTitle;

  /// No description provided for @replaceManualBody.
  ///
  /// In id, this message translates to:
  /// **'Kumpulan ini ditandai sebagai hasil suntinganmu. Membuat ulang akan mengganti pengecohnya.'**
  String get replaceManualBody;

  /// No description provided for @replaceManual.
  ///
  /// In id, this message translates to:
  /// **'Ganti'**
  String get replaceManual;

  /// No description provided for @aiDecoysWorking.
  ///
  /// In id, this message translates to:
  /// **'Meminta pengecoh yang lebih baik dari AI…'**
  String get aiDecoysWorking;

  /// No description provided for @aiDecoysNoReply.
  ///
  /// In id, this message translates to:
  /// **'AI tidak memberi pengecoh yang bisa dipakai, jadi pengecoh luring ini dipertahankan.'**
  String get aiDecoysNoReply;

  /// No description provided for @aiDecoysRejected.
  ///
  /// In id, this message translates to:
  /// **'Terlalu sedikit pengecoh AI yang bisa dipakai, jadi pengecoh luring ini dipertahankan. Ditolak: {items}.'**
  String aiDecoysRejected(String items);

  /// No description provided for @rejectedDuplicate.
  ///
  /// In id, this message translates to:
  /// **'berulang atau pernah dilaporkan'**
  String get rejectedDuplicate;

  /// No description provided for @rejectedScript.
  ///
  /// In id, this message translates to:
  /// **'aksara salah'**
  String get rejectedScript;

  /// No description provided for @rejectedLength.
  ///
  /// In id, this message translates to:
  /// **'panjang tidak sesuai'**
  String get rejectedLength;

  /// No description provided for @rejectedMeanings.
  ///
  /// In id, this message translates to:
  /// **'terlalu banyak makna'**
  String get rejectedMeanings;

  /// No description provided for @rejectedOverlap.
  ///
  /// In id, this message translates to:
  /// **'terlalu mirip jawaban'**
  String get rejectedOverlap;

  /// No description provided for @rejectedAlsoCorrect.
  ///
  /// In id, this message translates to:
  /// **'bisa juga benar'**
  String get rejectedAlsoCorrect;

  /// No description provided for @decoysRejected.
  ///
  /// In id, this message translates to:
  /// **'Tidak disimpan: {items}. Pengecoh harus berbeda dari jawaban dan pengecoh lain, dengan panjang dan aksara yang mirip.'**
  String decoysRejected(String items);

  /// No description provided for @decoysIncomplete.
  ///
  /// In id, this message translates to:
  /// **'Tersimpan. Kata ini tidak muncul di sebagian ulasan sampai setiap set punya tiga pengecoh.'**
  String get decoysIncomplete;

  /// No description provided for @reviewCount.
  ///
  /// In id, this message translates to:
  /// **'Ulasan tersimpan: {count}'**
  String reviewCount(int count);

  /// No description provided for @loadError.
  ///
  /// In id, this message translates to:
  /// **'Kartu gagal dimuat.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In id, this message translates to:
  /// **'Coba lagi'**
  String get retry;

  /// No description provided for @addEntry.
  ///
  /// In id, this message translates to:
  /// **'Tambah entri'**
  String get addEntry;

  /// No description provided for @editEntry.
  ///
  /// In id, this message translates to:
  /// **'Ubah entri'**
  String get editEntry;

  /// No description provided for @exampleSentence.
  ///
  /// In id, this message translates to:
  /// **'Contoh kalimat'**
  String get exampleSentence;

  /// No description provided for @exampleTranslation.
  ///
  /// In id, this message translates to:
  /// **'Terjemahan contoh'**
  String get exampleTranslation;

  /// No description provided for @partOfSpeechHelp.
  ///
  /// In id, this message translates to:
  /// **'Tag kamus dipisah koma, misalnya n, v1.'**
  String get partOfSpeechHelp;

  /// No description provided for @entryWord.
  ///
  /// In id, this message translates to:
  /// **'Kata'**
  String get entryWord;

  /// No description provided for @entryDetails.
  ///
  /// In id, this message translates to:
  /// **'Detail'**
  String get entryDetails;

  /// No description provided for @decoyPools.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh'**
  String get decoyPools;

  /// No description provided for @decoyPool.
  ///
  /// In id, this message translates to:
  /// **'Kumpulan pengecoh'**
  String get decoyPool;

  /// No description provided for @regeneratePool.
  ///
  /// In id, this message translates to:
  /// **'Buat ulang kumpulan ini'**
  String get regeneratePool;

  /// No description provided for @japaneseSpelling.
  ///
  /// In id, this message translates to:
  /// **'Tulisan Jepang'**
  String get japaneseSpelling;

  /// No description provided for @reading.
  ///
  /// In id, this message translates to:
  /// **'Bacaan'**
  String get reading;

  /// No description provided for @writingType.
  ///
  /// In id, this message translates to:
  /// **'Jenis tulisan'**
  String get writingType;

  /// No description provided for @writingTypeKanji.
  ///
  /// In id, this message translates to:
  /// **'Kanji'**
  String get writingTypeKanji;

  /// No description provided for @writingTypeKana.
  ///
  /// In id, this message translates to:
  /// **'Biasanya kana'**
  String get writingTypeKana;

  /// No description provided for @writingTypeKatakana.
  ///
  /// In id, this message translates to:
  /// **'Katakana'**
  String get writingTypeKatakana;

  /// No description provided for @kanjiDirections.
  ///
  /// In id, this message translates to:
  /// **'Pelajari juga arah kanji'**
  String get kanjiDirections;

  /// No description provided for @partOfSpeech.
  ///
  /// In id, this message translates to:
  /// **'Kelas kata'**
  String get partOfSpeech;

  /// No description provided for @gloss.
  ///
  /// In id, this message translates to:
  /// **'Arti'**
  String get gloss;

  /// No description provided for @suggestWithAi.
  ///
  /// In id, this message translates to:
  /// **'Saran dengan AI'**
  String get suggestWithAi;

  /// No description provided for @useSuggestion.
  ///
  /// In id, this message translates to:
  /// **'Pakai saran'**
  String get useSuggestion;

  /// No description provided for @suggestFailed.
  ///
  /// In id, this message translates to:
  /// **'Saran gagal dimuat. Ketik arti sendiri.'**
  String get suggestFailed;

  /// No description provided for @suggestTemporaryFailure.
  ///
  /// In id, this message translates to:
  /// **'AI sedang tidak tersedia. Coba lagi atau ketik arti sendiri.'**
  String get suggestTemporaryFailure;

  /// No description provided for @suggestSetupFailure.
  ///
  /// In id, this message translates to:
  /// **'Penyedia AI tidak dapat digunakan. Periksa pengaturannya, atau ketik arti sendiri.'**
  String get suggestSetupFailure;

  /// No description provided for @suggestDailyLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas harian penyedia AI sudah tercapai. Coba lagi besok atau ketik arti sendiri.'**
  String get suggestDailyLimit;

  /// No description provided for @meaningDecoys.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh arti (opsional)'**
  String get meaningDecoys;

  /// No description provided for @meaningDecoy.
  ///
  /// In id, this message translates to:
  /// **'Pengecoh {number}'**
  String meaningDecoy(int number);

  /// No description provided for @save.
  ///
  /// In id, this message translates to:
  /// **'Simpan'**
  String get save;

  /// No description provided for @saveAndAddAnother.
  ///
  /// In id, this message translates to:
  /// **'Simpan dan tambah lagi'**
  String get saveAndAddAnother;

  /// No description provided for @entrySaved.
  ///
  /// In id, this message translates to:
  /// **'{word} tersimpan.'**
  String entrySaved(String word);

  /// No description provided for @discardChangesTitle.
  ///
  /// In id, this message translates to:
  /// **'Buang perubahan?'**
  String get discardChangesTitle;

  /// No description provided for @discardChangesBody.
  ///
  /// In id, this message translates to:
  /// **'Perubahan yang belum disimpan akan hilang.'**
  String get discardChangesBody;

  /// No description provided for @discardChanges.
  ///
  /// In id, this message translates to:
  /// **'Buang'**
  String get discardChanges;

  /// No description provided for @keepEditing.
  ///
  /// In id, this message translates to:
  /// **'Lanjut mengedit'**
  String get keepEditing;

  /// No description provided for @moreActions.
  ///
  /// In id, this message translates to:
  /// **'Tindakan lain'**
  String get moreActions;

  /// No description provided for @saveError.
  ///
  /// In id, this message translates to:
  /// **'Entri gagal disimpan.'**
  String get saveError;

  /// No description provided for @duplicateEntry.
  ///
  /// In id, this message translates to:
  /// **'Kata ini sudah ada di dek.'**
  String get duplicateEntry;

  /// No description provided for @noEntries.
  ///
  /// In id, this message translates to:
  /// **'Belum ada entri. Tambahkan kata untuk mulai.'**
  String get noEntries;

  /// No description provided for @searchEntries.
  ///
  /// In id, this message translates to:
  /// **'Cari entri'**
  String get searchEntries;

  /// No description provided for @clearSearch.
  ///
  /// In id, this message translates to:
  /// **'Hapus pencarian'**
  String get clearSearch;

  /// No description provided for @noMatchingEntries.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada entri yang cocok dengan pencarianmu.'**
  String get noMatchingEntries;

  /// No description provided for @review.
  ///
  /// In id, this message translates to:
  /// **'Ulasan'**
  String get review;

  /// No description provided for @startReview.
  ///
  /// In id, this message translates to:
  /// **'Mulai ulasan'**
  String get startReview;

  /// No description provided for @faceKanji.
  ///
  /// In id, this message translates to:
  /// **'kanji'**
  String get faceKanji;

  /// No description provided for @faceReading.
  ///
  /// In id, this message translates to:
  /// **'bacaan'**
  String get faceReading;

  /// No description provided for @faceGloss.
  ///
  /// In id, this message translates to:
  /// **'arti'**
  String get faceGloss;

  /// No description provided for @dictionaryNoMatch.
  ///
  /// In id, this message translates to:
  /// **'Tidak ada di kamus.'**
  String get dictionaryNoMatch;

  /// No description provided for @lookupError.
  ///
  /// In id, this message translates to:
  /// **'Kamus gagal dimuat.'**
  String get lookupError;

  /// No description provided for @dictionaryNotReady.
  ///
  /// In id, this message translates to:
  /// **'Kamus sedang diunduh. Ketik bacaan sendiri dulu.'**
  String get dictionaryNotReady;

  /// No description provided for @dictionaryChecking.
  ///
  /// In id, this message translates to:
  /// **'Memeriksa kamus…'**
  String get dictionaryChecking;

  /// No description provided for @dictionaryDownloading.
  ///
  /// In id, this message translates to:
  /// **'Mengunduh kamus Jepang'**
  String get dictionaryDownloading;

  /// No description provided for @dictionaryCancel.
  ///
  /// In id, this message translates to:
  /// **'Batal'**
  String get dictionaryCancel;

  /// No description provided for @dictionaryPaused.
  ///
  /// In id, this message translates to:
  /// **'Unduhan kamus dijeda.'**
  String get dictionaryPaused;

  /// No description provided for @dictionaryResume.
  ///
  /// In id, this message translates to:
  /// **'Lanjutkan'**
  String get dictionaryResume;

  /// No description provided for @dictionaryNotDownloaded.
  ///
  /// In id, this message translates to:
  /// **'Kamus belum diunduh.'**
  String get dictionaryNotDownloaded;

  /// No description provided for @dictionaryDownload.
  ///
  /// In id, this message translates to:
  /// **'Unduh'**
  String get dictionaryDownload;

  /// No description provided for @dictionaryFailed.
  ///
  /// In id, this message translates to:
  /// **'Kamus gagal diunduh.'**
  String get dictionaryFailed;

  /// No description provided for @dictionaryPackTitle.
  ///
  /// In id, this message translates to:
  /// **'Kamus'**
  String get dictionaryPackTitle;

  /// No description provided for @dictionaryPackIntro.
  ///
  /// In id, this message translates to:
  /// **'Pilih kamus Jepang yang akan diunduh. Pilihan ini bisa diganti nanti di Pengaturan.'**
  String get dictionaryPackIntro;

  /// No description provided for @dictionaryPackSwitchHelp.
  ///
  /// In id, this message translates to:
  /// **'Kamus lama tetap bisa dipakai sampai kamus baru siap. Dek dan riwayat ulasan tidak berubah.'**
  String get dictionaryPackSwitchHelp;

  /// No description provided for @dictionaryPackName.
  ///
  /// In id, this message translates to:
  /// **'{pack, select, full{JMdict lengkap} other{JLPT N5–N1}}'**
  String dictionaryPackName(String pack);

  /// No description provided for @dictionaryPackDetails.
  ///
  /// In id, this message translates to:
  /// **'{pack, select, full{Sekitar 295.000 kata, kebanyakan tanpa level JLPT. Unduhan sekitar 26 MB, memakai sekitar 65 MB.} other{Sekitar 8.800 kata untuk ujian JLPT. Unduhan sekitar 25 MB, memakai sekitar 25 MB.}}'**
  String dictionaryPackDetails(String pack);

  /// No description provided for @dictionaryPackKeep.
  ///
  /// In id, this message translates to:
  /// **'Tetap pakai kamus ini'**
  String get dictionaryPackKeep;

  /// No description provided for @attributionTitle.
  ///
  /// In id, this message translates to:
  /// **'Tentang'**
  String get attributionTitle;

  /// No description provided for @attributionJmdict.
  ///
  /// In id, this message translates to:
  /// **'JMdict © Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0.'**
  String get attributionJmdict;

  /// No description provided for @attributionJlpt.
  ///
  /// In id, this message translates to:
  /// **'Daftar kosakata JLPT © Jonathan Waller, CC BY 4.0.'**
  String get attributionJlpt;

  /// No description provided for @attributionFont.
  ///
  /// In id, this message translates to:
  /// **'Zen Old Mincho © 2021 The Zen Old Mincho Project Authors, SIL Open Font License 1.1.'**
  String get attributionFont;

  /// No description provided for @attributionChanges.
  ///
  /// In id, this message translates to:
  /// **'Data kamus diringkas menjadi kata, bacaan, kelas kata, dan arti singkat. Kamus JLPT hanya memuat kata N5–N1. Perubahan mengikuti lisensi CC BY-SA 4.0.'**
  String get attributionChanges;

  /// No description provided for @jlptLevel.
  ///
  /// In id, this message translates to:
  /// **'JLPT N{level}'**
  String jlptLevel(int level);

  /// No description provided for @posNoun.
  ///
  /// In id, this message translates to:
  /// **'kata benda'**
  String get posNoun;

  /// No description provided for @posVerb.
  ///
  /// In id, this message translates to:
  /// **'kata kerja'**
  String get posVerb;

  /// No description provided for @posAdjective.
  ///
  /// In id, this message translates to:
  /// **'kata sifat'**
  String get posAdjective;

  /// No description provided for @posAdverb.
  ///
  /// In id, this message translates to:
  /// **'kata keterangan'**
  String get posAdverb;

  /// No description provided for @posExpression.
  ///
  /// In id, this message translates to:
  /// **'ungkapan'**
  String get posExpression;

  /// No description provided for @posConjunction.
  ///
  /// In id, this message translates to:
  /// **'konjungsi'**
  String get posConjunction;

  /// No description provided for @posParticle.
  ///
  /// In id, this message translates to:
  /// **'partikel'**
  String get posParticle;

  /// No description provided for @posCounter.
  ///
  /// In id, this message translates to:
  /// **'kata bantu bilangan'**
  String get posCounter;

  /// No description provided for @posPrefix.
  ///
  /// In id, this message translates to:
  /// **'awalan'**
  String get posPrefix;

  /// No description provided for @posSuffix.
  ///
  /// In id, this message translates to:
  /// **'akhiran'**
  String get posSuffix;

  /// No description provided for @posOther.
  ///
  /// In id, this message translates to:
  /// **'lainnya'**
  String get posOther;

  /// No description provided for @roundRecap.
  ///
  /// In id, this message translates to:
  /// **'Ronde {round}'**
  String roundRecap(int round);

  /// No description provided for @roundScore.
  ///
  /// In id, this message translates to:
  /// **'{correct} dari {size} benar'**
  String roundScore(int correct, int size);

  /// No description provided for @averageResponse.
  ///
  /// In id, this message translates to:
  /// **'Rata-rata waktu jawab: {seconds} detik'**
  String averageResponse(String seconds);

  /// No description provided for @remainingCards.
  ///
  /// In id, this message translates to:
  /// **'{count} kartu tersisa'**
  String remainingCards(int count);

  /// No description provided for @sessionScore.
  ///
  /// In id, this message translates to:
  /// **'Sesi: {correct} dari {answers} benar'**
  String sessionScore(int correct, int answers);

  /// No description provided for @nextRound.
  ///
  /// In id, this message translates to:
  /// **'Ronde berikutnya'**
  String get nextRound;

  /// No description provided for @finishReview.
  ///
  /// In id, this message translates to:
  /// **'Akhiri sesi'**
  String get finishReview;

  /// No description provided for @doneReview.
  ///
  /// In id, this message translates to:
  /// **'Selesai'**
  String get doneReview;

  /// No description provided for @sessionFinished.
  ///
  /// In id, this message translates to:
  /// **'Sesi selesai.'**
  String get sessionFinished;

  /// No description provided for @reviewDailyLimit.
  ///
  /// In id, this message translates to:
  /// **'Batas ulasan harian tercapai.'**
  String get reviewDailyLimit;

  /// No description provided for @sessionProgress.
  ///
  /// In id, this message translates to:
  /// **'{correct} / {total} benar'**
  String sessionProgress(int correct, int total);

  /// No description provided for @gradeAgain.
  ///
  /// In id, this message translates to:
  /// **'Ulangi'**
  String get gradeAgain;

  /// No description provided for @gradeHard.
  ///
  /// In id, this message translates to:
  /// **'Sulit'**
  String get gradeHard;

  /// No description provided for @gradeGood.
  ///
  /// In id, this message translates to:
  /// **'Baik'**
  String get gradeGood;

  /// No description provided for @gradeEasy.
  ///
  /// In id, this message translates to:
  /// **'Mudah'**
  String get gradeEasy;

  /// No description provided for @llmProviders.
  ///
  /// In id, this message translates to:
  /// **'Penyedia LLM'**
  String get llmProviders;

  /// No description provided for @llmProvidersEmpty.
  ///
  /// In id, this message translates to:
  /// **'Belum ada penyedia. Tambahkan satu untuk membuat pengecoh arti.'**
  String get llmProvidersEmpty;

  /// No description provided for @addProvider.
  ///
  /// In id, this message translates to:
  /// **'Tambah penyedia'**
  String get addProvider;

  /// No description provided for @editProvider.
  ///
  /// In id, this message translates to:
  /// **'Ubah penyedia'**
  String get editProvider;

  /// No description provided for @deleteEntry.
  ///
  /// In id, this message translates to:
  /// **'Hapus entri'**
  String get deleteEntry;

  /// No description provided for @deleteEntryConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus {word}? Kartu, pengecoh, dan riwayat ulasannya ikut dihapus permanen.'**
  String deleteEntryConfirm(String word);

  /// No description provided for @deleteDeck.
  ///
  /// In id, this message translates to:
  /// **'Hapus dek'**
  String get deleteDeck;

  /// No description provided for @deleteDeckConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus {name}? {count} entri di dalamnya dan riwayat ulasannya ikut dihapus permanen. Untuk menyimpan salinan, ekspor basis data di Pengaturan dulu.'**
  String deleteDeckConfirm(String name, int count);

  /// No description provided for @deleteError.
  ///
  /// In id, this message translates to:
  /// **'Gagal menghapus.'**
  String get deleteError;

  /// No description provided for @deleteProvider.
  ///
  /// In id, this message translates to:
  /// **'Hapus penyedia'**
  String get deleteProvider;

  /// No description provided for @deleteProviderConfirm.
  ///
  /// In id, this message translates to:
  /// **'Hapus {label}? Kunci API dan catatan penggunaannya ikut dihapus.'**
  String deleteProviderConfirm(String label);

  /// No description provided for @providerType.
  ///
  /// In id, this message translates to:
  /// **'Penyedia'**
  String get providerType;

  /// No description provided for @providerTypeCustom.
  ///
  /// In id, this message translates to:
  /// **'Kustom (kompatibel OpenAI)'**
  String get providerTypeCustom;

  /// No description provided for @providerLabel.
  ///
  /// In id, this message translates to:
  /// **'Label'**
  String get providerLabel;

  /// No description provided for @providerBaseUrl.
  ///
  /// In id, this message translates to:
  /// **'URL dasar'**
  String get providerBaseUrl;

  /// No description provided for @providerModel.
  ///
  /// In id, this message translates to:
  /// **'Model bawaan'**
  String get providerModel;

  /// No description provided for @providerApiKey.
  ///
  /// In id, this message translates to:
  /// **'Kunci API'**
  String get providerApiKey;

  /// No description provided for @providerApiKeyHint.
  ///
  /// In id, this message translates to:
  /// **'Disimpan di Keychain/Keystore sistem.'**
  String get providerApiKeyHint;

  /// No description provided for @providerApiKeySet.
  ///
  /// In id, this message translates to:
  /// **'Kunci tersimpan. Biarkan kosong untuk mempertahankannya.'**
  String get providerApiKeySet;

  /// No description provided for @providerDailyTokenCap.
  ///
  /// In id, this message translates to:
  /// **'Batas token harian'**
  String get providerDailyTokenCap;

  /// No description provided for @providerDailyCostCap.
  ///
  /// In id, this message translates to:
  /// **'Batas biaya harian (USD)'**
  String get providerDailyCostCap;

  /// No description provided for @providerCostCapHint.
  ///
  /// In id, this message translates to:
  /// **'Perkiraan dari harga model bawaan.'**
  String get providerCostCapHint;

  /// No description provided for @providerPriority.
  ///
  /// In id, this message translates to:
  /// **'Prioritas (kecil lebih dulu)'**
  String get providerPriority;

  /// No description provided for @providerEnabled.
  ///
  /// In id, this message translates to:
  /// **'Aktif'**
  String get providerEnabled;

  /// No description provided for @providerDisabled.
  ///
  /// In id, this message translates to:
  /// **'nonaktif'**
  String get providerDisabled;

  /// No description provided for @providerSaveError.
  ///
  /// In id, this message translates to:
  /// **'Penyedia gagal disimpan.'**
  String get providerSaveError;

  /// No description provided for @aiConsentTitle.
  ///
  /// In id, this message translates to:
  /// **'Izinkan AI?'**
  String get aiConsentTitle;

  /// No description provided for @aiConsentBody.
  ///
  /// In id, this message translates to:
  /// **'Dengan menyetujui, kata, bacaan, arti, kelas kata, dan beberapa jawaban dari dek yang sama akan dikirim ke {provider} untuk membuat saran dan pengecoh. Tidak ada data lain yang dikirim. Anda dapat mencabut izin ini kapan saja.'**
  String aiConsentBody(String provider);

  /// No description provided for @aiConsentAgree.
  ///
  /// In id, this message translates to:
  /// **'Setuju'**
  String get aiConsentAgree;

  /// No description provided for @aiConsentDecline.
  ///
  /// In id, this message translates to:
  /// **'Tidak sekarang'**
  String get aiConsentDecline;

  /// No description provided for @aiConsentGranted.
  ///
  /// In id, this message translates to:
  /// **'Izin AI diberikan.'**
  String get aiConsentGranted;

  /// No description provided for @aiConsentRevoked.
  ///
  /// In id, this message translates to:
  /// **'Izin AI dicabut.'**
  String get aiConsentRevoked;

  /// No description provided for @aiConsentOff.
  ///
  /// In id, this message translates to:
  /// **'izin AI mati'**
  String get aiConsentOff;

  /// No description provided for @grantAiConsent.
  ///
  /// In id, this message translates to:
  /// **'Izinkan AI'**
  String get grantAiConsent;

  /// No description provided for @revokeAiConsent.
  ///
  /// In id, this message translates to:
  /// **'Cabut izin AI'**
  String get revokeAiConsent;

  /// No description provided for @invalidProvider.
  ///
  /// In id, this message translates to:
  /// **'Isi label, model, dan URL dasar. Batas harus lebih dari nol.'**
  String get invalidProvider;

  /// No description provided for @insecureBaseUrl.
  ///
  /// In id, this message translates to:
  /// **'Gunakan alamat https://. http:// hanya boleh untuk localhost dan jaringan pribadi.'**
  String get insecureBaseUrl;

  /// No description provided for @noApiKey.
  ///
  /// In id, this message translates to:
  /// **'Tambahkan kunci API dulu.'**
  String get noApiKey;

  /// No description provided for @testConnection.
  ///
  /// In id, this message translates to:
  /// **'Uji koneksi'**
  String get testConnection;

  /// No description provided for @connectionOk.
  ///
  /// In id, this message translates to:
  /// **'Koneksi berhasil: {reply}'**
  String connectionOk(String reply);

  /// No description provided for @connectionFailed.
  ///
  /// In id, this message translates to:
  /// **'Koneksi gagal: {error}'**
  String connectionFailed(String error);

  /// No description provided for @usageTokensToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini: {tokens} token'**
  String usageTokensToday(String tokens);

  /// No description provided for @usageToday.
  ///
  /// In id, this message translates to:
  /// **'Hari ini: {tokens} token · ~{cost} (perkiraan, model bawaan)'**
  String usageToday(String tokens, String cost);

  /// No description provided for @usageTask.
  ///
  /// In id, this message translates to:
  /// **'{task}: {input} masuk · {cached} cache · {output} keluar'**
  String usageTask(String task, int input, int cached, int output);

  /// No description provided for @dailyCapReached.
  ///
  /// In id, this message translates to:
  /// **'Batas harian tercapai. Permintaan AI bisa dilanjutkan besok.'**
  String get dailyCapReached;

  /// No description provided for @taskRouting.
  ///
  /// In id, this message translates to:
  /// **'Perutean tugas'**
  String get taskRouting;

  /// No description provided for @taskRoutingHelp.
  ///
  /// In id, this message translates to:
  /// **'Pilih penyedia untuk tiap tugas. Biarkan model kosong untuk memakai bawaan penyedia; model verifikasi yang lebih murah disarankan.'**
  String get taskRoutingHelp;

  /// No description provided for @routeAutomatic.
  ///
  /// In id, this message translates to:
  /// **'Otomatis (prioritas penyedia)'**
  String get routeAutomatic;

  /// No description provided for @routeProvider.
  ///
  /// In id, this message translates to:
  /// **'Penyedia'**
  String get routeProvider;

  /// No description provided for @routeModel.
  ///
  /// In id, this message translates to:
  /// **'Model (opsional)'**
  String get routeModel;

  /// No description provided for @taskDecoys.
  ///
  /// In id, this message translates to:
  /// **'Pembuatan pengecoh'**
  String get taskDecoys;

  /// No description provided for @taskVerify.
  ///
  /// In id, this message translates to:
  /// **'Verifikasi'**
  String get taskVerify;

  /// No description provided for @taskEnrich.
  ///
  /// In id, this message translates to:
  /// **'Pengayaan'**
  String get taskEnrich;

  /// No description provided for @settings.
  ///
  /// In id, this message translates to:
  /// **'Pengaturan'**
  String get settings;

  /// No description provided for @more.
  ///
  /// In id, this message translates to:
  /// **'Lainnya'**
  String get more;

  /// No description provided for @appearance.
  ///
  /// In id, this message translates to:
  /// **'Tampilan'**
  String get appearance;

  /// No description provided for @theme.
  ///
  /// In id, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In id, this message translates to:
  /// **'Sistem'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In id, this message translates to:
  /// **'Terang'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In id, this message translates to:
  /// **'Gelap'**
  String get themeDark;

  /// No description provided for @questionFont.
  ///
  /// In id, this message translates to:
  /// **'Font pertanyaan'**
  String get questionFont;

  /// No description provided for @questionFontMincho.
  ///
  /// In id, this message translates to:
  /// **'Mincho (gaya JLPT)'**
  String get questionFontMincho;

  /// No description provided for @questionFontGothic.
  ///
  /// In id, this message translates to:
  /// **'Gothic (font sistem)'**
  String get questionFontGothic;

  /// No description provided for @questionFontTextbook.
  ///
  /// In id, this message translates to:
  /// **'Gaya buku teks'**
  String get questionFontTextbook;

  /// No description provided for @questionFontHelp.
  ///
  /// In id, this message translates to:
  /// **'Font Mincho diunduh bersama kamus. Font sistem dipakai sampai unduhan selesai.'**
  String get questionFontHelp;

  /// No description provided for @autoAdvance.
  ///
  /// In id, this message translates to:
  /// **'Lanjut otomatis saat benar'**
  String get autoAdvance;

  /// No description provided for @autoAdvanceHelp.
  ///
  /// In id, this message translates to:
  /// **'Kartu berikutnya muncul sesaat kemudian. Jawaban salah tetap menunggu tombol Berikutnya.'**
  String get autoAdvanceHelp;

  /// No description provided for @backup.
  ///
  /// In id, this message translates to:
  /// **'Cadangan'**
  String get backup;

  /// No description provided for @exportBackup.
  ///
  /// In id, this message translates to:
  /// **'Ekspor basis data'**
  String get exportBackup;

  /// No description provided for @importBackup.
  ///
  /// In id, this message translates to:
  /// **'Impor basis data'**
  String get importBackup;

  /// No description provided for @backupExported.
  ///
  /// In id, this message translates to:
  /// **'Cadangan tersimpan.'**
  String get backupExported;

  /// No description provided for @backupExportError.
  ///
  /// In id, this message translates to:
  /// **'Gagal mengekspor basis data.'**
  String get backupExportError;

  /// No description provided for @backupImported.
  ///
  /// In id, this message translates to:
  /// **'Cadangan dipulihkan.'**
  String get backupImported;

  /// No description provided for @backupImportError.
  ///
  /// In id, this message translates to:
  /// **'Gagal mengimpor cadangan.'**
  String get backupImportError;

  /// No description provided for @backupInvalidFile.
  ///
  /// In id, this message translates to:
  /// **'Berkas ini bukan cadangan Narai yang valid.'**
  String get backupInvalidFile;

  /// No description provided for @backupVersionMismatch.
  ///
  /// In id, this message translates to:
  /// **'Versi skema cadangan {found} tidak didukung. Aplikasi ini memakai versi {supported}.'**
  String backupVersionMismatch(int found, int supported);

  /// No description provided for @backupImportConfirmTitle.
  ///
  /// In id, this message translates to:
  /// **'Pulihkan cadangan?'**
  String get backupImportConfirmTitle;

  /// No description provided for @backupImportConfirmBody.
  ///
  /// In id, this message translates to:
  /// **'Ini menggantikan semua dek, entri, kartu, ulasan, dan pengaturan saat ini. Kunci API tidak ada di cadangan dan harus dimasukkan lagi.'**
  String get backupImportConfirmBody;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
