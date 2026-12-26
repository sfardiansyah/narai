// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Indonesian (`id`).
class AppLocalizationsId extends AppLocalizations {
  AppLocalizationsId([String locale = 'id']) : super(locale);

  @override
  String get appTitle => 'Narai';

  @override
  String get decksTitle => 'Dek';

  @override
  String get noDecks => 'Belum ada dek. Buat satu untuk mulai.';

  @override
  String get createDeck => 'Buat dek';

  @override
  String get deckName => 'Nama dek';

  @override
  String get glossLanguage => 'Bahasa arti';

  @override
  String get languageIndonesian => 'Bahasa Indonesia';

  @override
  String get languageEnglish => 'Inggris';

  @override
  String get deckLanguageLocked =>
      'Bahasa arti tidak dapat diubah. Untuk belajar dalam bahasa lain, buat dek baru.';

  @override
  String entriesCount(int count) {
    return '$count entri';
  }

  @override
  String reviewDue(int count) {
    return 'Ulasan ($count)';
  }

  @override
  String dueCount(int count) {
    return '$count jatuh tempo';
  }

  @override
  String get deckSettings => 'Pengaturan dek';

  @override
  String get enabledDirections => 'Arah yang aktif';

  @override
  String get dailyLimits => 'Batas harian';

  @override
  String get newEntriesPerDay => 'Entri baru per hari';

  @override
  String get reviewsPerDay => 'Ulasan per hari';

  @override
  String get roundSize => 'Ukuran ronde';

  @override
  String get leechThreshold => 'Lupa sebelum ditangguhkan';

  @override
  String get unlockStability => 'Stabilitas untuk membuka (hari)';

  @override
  String get unlockStabilityHelp =>
      'Arti→kanji dan arti→bacaan tetap tersembunyi sampai arah mengenali mencapai stabilitas ini.';

  @override
  String get dayBoundary => 'Hari dimulai pukul';

  @override
  String get reminders => 'Pengingat harian';

  @override
  String get reminderTime => 'Waktu pengingat';

  @override
  String get deckSaveError => 'Dek gagal disimpan.';

  @override
  String get settingsSaveError => 'Pengaturan gagal disimpan.';

  @override
  String get invalidSettings => 'Masukkan angka lebih dari nol.';

  @override
  String get selectDirection => 'Biarkan setidaknya satu arah aktif.';

  @override
  String get answerPrompt => 'Pilih arti yang benar';

  @override
  String get answerPromptReading => 'Pilih bacaan yang benar';

  @override
  String get answerPromptKanji => 'Pilih kanji yang benar';

  @override
  String get next => 'Berikutnya';

  @override
  String get correct => 'Benar';

  @override
  String get wrongAnswer => 'Salah';

  @override
  String incorrect(String answer) {
    return 'Salah. Jawaban yang benar: $answer';
  }

  @override
  String get noCardsDue => 'Tidak ada kartu yang jatuh tempo.';

  @override
  String get reportDecoy => 'Laporkan pengecoh yang buruk';

  @override
  String get decoyReported => 'Pengecoh dihapus dan kumpulan diisi ulang.';

  @override
  String get decoyReportError => 'Pengecoh gagal dilaporkan.';

  @override
  String get regenerateDecoys => 'Buat ulang pengecoh';

  @override
  String get decoyPoolFailed => 'Sebagian pengecoh gagal dibuat.';

  @override
  String get decoysRegenerated => 'Kumpulan pengecoh dibuat ulang.';

  @override
  String get regenerateError => 'Pengecoh gagal dibuat ulang.';

  @override
  String get replaceManualTitle => 'Ganti pengecoh ini?';

  @override
  String get replaceManualBody =>
      'Kumpulan ini ditandai sebagai hasil suntinganmu. Membuat ulang akan mengganti pengecohnya.';

  @override
  String get replaceManual => 'Ganti';

  @override
  String get aiDecoysWorking => 'Meminta pengecoh yang lebih baik dari AI…';

  @override
  String get aiDecoysNoReply =>
      'AI tidak memberi pengecoh yang bisa dipakai, jadi pengecoh luring ini dipertahankan.';

  @override
  String aiDecoysRejected(String items) {
    return 'Terlalu sedikit pengecoh AI yang bisa dipakai, jadi pengecoh luring ini dipertahankan. Ditolak: $items.';
  }

  @override
  String get rejectedDuplicate => 'berulang atau pernah dilaporkan';

  @override
  String get rejectedScript => 'aksara salah';

  @override
  String get rejectedLength => 'panjang tidak sesuai';

  @override
  String get rejectedMeanings => 'terlalu banyak makna';

  @override
  String get rejectedOverlap => 'terlalu mirip jawaban';

  @override
  String get rejectedAlsoCorrect => 'bisa juga benar';

  @override
  String decoysRejected(String items) {
    return 'Tidak disimpan: $items. Pengecoh harus berbeda dari jawaban dan pengecoh lain, dengan panjang dan aksara yang mirip.';
  }

  @override
  String get decoysIncomplete =>
      'Tersimpan. Kata ini tidak muncul di sebagian ulasan sampai setiap set punya tiga pengecoh.';

  @override
  String reviewCount(int count) {
    return 'Ulasan tersimpan: $count';
  }

  @override
  String get loadError => 'Kartu gagal dimuat.';

  @override
  String get retry => 'Coba lagi';

  @override
  String get addEntry => 'Tambah entri';

  @override
  String get editEntry => 'Ubah entri';

  @override
  String get exampleSentence => 'Contoh kalimat';

  @override
  String get exampleTranslation => 'Terjemahan contoh';

  @override
  String get partOfSpeechHelp => 'Tag kamus dipisah koma, misalnya n, v1.';

  @override
  String get entryWord => 'Kata';

  @override
  String get entryDetails => 'Detail';

  @override
  String get decoyPools => 'Pengecoh';

  @override
  String get decoyPool => 'Kumpulan pengecoh';

  @override
  String get regeneratePool => 'Buat ulang kumpulan ini';

  @override
  String get japaneseSpelling => 'Tulisan Jepang';

  @override
  String get reading => 'Bacaan';

  @override
  String get writingType => 'Jenis tulisan';

  @override
  String get writingTypeKanji => 'Kanji';

  @override
  String get writingTypeKana => 'Biasanya kana';

  @override
  String get writingTypeKatakana => 'Katakana';

  @override
  String get kanjiDirections => 'Pelajari juga arah kanji';

  @override
  String get partOfSpeech => 'Kelas kata';

  @override
  String get gloss => 'Arti';

  @override
  String get suggestWithAi => 'Saran dengan AI';

  @override
  String get useSuggestion => 'Pakai saran';

  @override
  String get suggestFailed => 'Saran gagal dimuat. Ketik arti sendiri.';

  @override
  String get suggestTemporaryFailure =>
      'AI sedang tidak tersedia. Coba lagi atau ketik arti sendiri.';

  @override
  String get suggestSetupFailure =>
      'Penyedia AI tidak dapat digunakan. Periksa pengaturannya, atau ketik arti sendiri.';

  @override
  String get suggestDailyLimit =>
      'Batas harian penyedia AI sudah tercapai. Coba lagi besok atau ketik arti sendiri.';

  @override
  String get meaningDecoys => 'Pengecoh arti (opsional)';

  @override
  String meaningDecoy(int number) {
    return 'Pengecoh $number';
  }

  @override
  String get save => 'Simpan';

  @override
  String get saveAndAddAnother => 'Simpan dan tambah lagi';

  @override
  String entrySaved(String word) {
    return '$word tersimpan.';
  }

  @override
  String get discardChangesTitle => 'Buang perubahan?';

  @override
  String get discardChangesBody => 'Perubahan yang belum disimpan akan hilang.';

  @override
  String get discardChanges => 'Buang';

  @override
  String get keepEditing => 'Lanjut mengedit';

  @override
  String get moreActions => 'Tindakan lain';

  @override
  String get saveError => 'Entri gagal disimpan.';

  @override
  String get duplicateEntry => 'Kata ini sudah ada di dek.';

  @override
  String get noEntries => 'Belum ada entri. Tambahkan kata untuk mulai.';

  @override
  String get searchEntries => 'Cari entri';

  @override
  String get clearSearch => 'Hapus pencarian';

  @override
  String get noMatchingEntries =>
      'Tidak ada entri yang cocok dengan pencarianmu.';

  @override
  String get review => 'Ulasan';

  @override
  String get startReview => 'Mulai ulasan';

  @override
  String get faceKanji => 'kanji';

  @override
  String get faceReading => 'bacaan';

  @override
  String get faceGloss => 'arti';

  @override
  String get dictionaryNoMatch => 'Tidak ada di kamus.';

  @override
  String get lookupError => 'Kamus gagal dimuat.';

  @override
  String get dictionaryNotReady =>
      'Kamus sedang diunduh. Ketik bacaan sendiri dulu.';

  @override
  String get dictionaryChecking => 'Memeriksa kamus…';

  @override
  String get dictionaryDownloading => 'Mengunduh kamus Jepang';

  @override
  String get dictionaryCancel => 'Batal';

  @override
  String get dictionaryPaused => 'Unduhan kamus dijeda.';

  @override
  String get dictionaryResume => 'Lanjutkan';

  @override
  String get dictionaryNotDownloaded => 'Kamus belum diunduh.';

  @override
  String get dictionaryDownload => 'Unduh';

  @override
  String get dictionaryFailed => 'Kamus gagal diunduh.';

  @override
  String get dictionaryPackTitle => 'Kamus';

  @override
  String get dictionaryPackIntro =>
      'Pilih kamus Jepang yang akan diunduh. Pilihan ini bisa diganti nanti di Pengaturan.';

  @override
  String get dictionaryPackSwitchHelp =>
      'Kamus lama tetap bisa dipakai sampai kamus baru siap. Dek dan riwayat ulasan tidak berubah.';

  @override
  String dictionaryPackName(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': 'JMdict lengkap',
      'other': 'JLPT N5–N1',
    });
    return '$_temp0';
  }

  @override
  String dictionaryPackDetails(String pack) {
    String _temp0 = intl.Intl.selectLogic(pack, {
      'full': 'Sekitar 295.000 kata, kebanyakan tanpa level JLPT. Unduhan sekitar 26 MB, memakai sekitar 65 MB.',
      'other': 'Sekitar 8.800 kata untuk ujian JLPT. Unduhan sekitar 25 MB, memakai sekitar 25 MB.',
    });
    return '$_temp0';
  }

  @override
  String get dictionaryPackKeep => 'Tetap pakai kamus ini';

  @override
  String get attributionTitle => 'Tentang';

  @override
  String get attributionJmdict =>
      'JMdict © Electronic Dictionary Research and Development Group (EDRDG), CC BY-SA 4.0.';

  @override
  String get attributionJlpt =>
      'Daftar kosakata JLPT © Jonathan Waller, CC BY 4.0.';

  @override
  String get attributionFont =>
      'Zen Old Mincho © 2021 The Zen Old Mincho Project Authors, SIL Open Font License 1.1.';

  @override
  String get attributionChanges =>
      'Data kamus diringkas menjadi kata, bacaan, kelas kata, dan arti singkat. Kamus JLPT hanya memuat kata N5–N1. Perubahan mengikuti lisensi CC BY-SA 4.0.';

  @override
  String jlptLevel(int level) {
    return 'JLPT N$level';
  }

  @override
  String get posNoun => 'kata benda';

  @override
  String get posVerb => 'kata kerja';

  @override
  String get posAdjective => 'kata sifat';

  @override
  String get posAdverb => 'kata keterangan';

  @override
  String get posExpression => 'ungkapan';

  @override
  String get posConjunction => 'konjungsi';

  @override
  String get posParticle => 'partikel';

  @override
  String get posCounter => 'kata bantu bilangan';

  @override
  String get posPrefix => 'awalan';

  @override
  String get posSuffix => 'akhiran';

  @override
  String get posOther => 'lainnya';

  @override
  String roundRecap(int round) {
    return 'Ronde $round';
  }

  @override
  String roundScore(int correct, int size) {
    return '$correct dari $size benar';
  }

  @override
  String averageResponse(String seconds) {
    return 'Rata-rata waktu jawab: $seconds detik';
  }

  @override
  String remainingCards(int count) {
    return '$count kartu tersisa';
  }

  @override
  String sessionScore(int correct, int answers) {
    return 'Sesi: $correct dari $answers benar';
  }

  @override
  String get nextRound => 'Ronde berikutnya';

  @override
  String get finishReview => 'Akhiri sesi';

  @override
  String get doneReview => 'Selesai';

  @override
  String get sessionFinished => 'Sesi selesai.';

  @override
  String get reviewDailyLimit => 'Batas ulasan harian tercapai.';

  @override
  String sessionProgress(int correct, int total) {
    return '$correct / $total benar';
  }

  @override
  String get gradeAgain => 'Ulangi';

  @override
  String get gradeHard => 'Sulit';

  @override
  String get gradeGood => 'Baik';

  @override
  String get gradeEasy => 'Mudah';

  @override
  String get llmProviders => 'Penyedia LLM';

  @override
  String get llmProvidersEmpty =>
      'Belum ada penyedia. Tambahkan satu untuk membuat pengecoh arti.';

  @override
  String get addProvider => 'Tambah penyedia';

  @override
  String get editProvider => 'Ubah penyedia';

  @override
  String get deleteEntry => 'Hapus entri';

  @override
  String deleteEntryConfirm(String word) {
    return 'Hapus $word? Kartu, pengecoh, dan riwayat ulasannya ikut dihapus permanen.';
  }

  @override
  String get deleteDeck => 'Hapus dek';

  @override
  String deleteDeckConfirm(String name, int count) {
    return 'Hapus $name? $count entri di dalamnya dan riwayat ulasannya ikut dihapus permanen. Untuk menyimpan salinan, ekspor basis data di Pengaturan dulu.';
  }

  @override
  String get deleteError => 'Gagal menghapus.';

  @override
  String get deleteProvider => 'Hapus penyedia';

  @override
  String deleteProviderConfirm(String label) {
    return 'Hapus $label? Kunci API dan catatan penggunaannya ikut dihapus.';
  }

  @override
  String get providerType => 'Penyedia';

  @override
  String get providerTypeCustom => 'Kustom (kompatibel OpenAI)';

  @override
  String get providerLabel => 'Label';

  @override
  String get providerBaseUrl => 'URL dasar';

  @override
  String get providerModel => 'Model bawaan';

  @override
  String get providerApiKey => 'Kunci API';

  @override
  String get providerApiKeyHint => 'Disimpan di Keychain/Keystore sistem.';

  @override
  String get providerApiKeySet =>
      'Kunci tersimpan. Biarkan kosong untuk mempertahankannya.';

  @override
  String get providerDailyTokenCap => 'Batas token harian';

  @override
  String get providerDailyCostCap => 'Batas biaya harian (USD)';

  @override
  String get providerCostCapHint => 'Perkiraan dari harga model bawaan.';

  @override
  String get providerPriority => 'Prioritas (kecil lebih dulu)';

  @override
  String get providerEnabled => 'Aktif';

  @override
  String get providerDisabled => 'nonaktif';

  @override
  String get providerSaveError => 'Penyedia gagal disimpan.';

  @override
  String get aiConsentTitle => 'Izinkan AI?';

  @override
  String aiConsentBody(String provider) {
    return 'Dengan menyetujui, kata, bacaan, arti, kelas kata, dan beberapa jawaban dari dek yang sama akan dikirim ke $provider untuk membuat saran dan pengecoh. Tidak ada data lain yang dikirim. Anda dapat mencabut izin ini kapan saja.';
  }

  @override
  String get aiConsentAgree => 'Setuju';

  @override
  String get aiConsentDecline => 'Tidak sekarang';

  @override
  String get aiConsentGranted => 'Izin AI diberikan.';

  @override
  String get aiConsentRevoked => 'Izin AI dicabut.';

  @override
  String get aiConsentOff => 'izin AI mati';

  @override
  String get grantAiConsent => 'Izinkan AI';

  @override
  String get revokeAiConsent => 'Cabut izin AI';

  @override
  String get invalidProvider =>
      'Isi label, model, dan URL dasar. Batas harus lebih dari nol.';

  @override
  String get insecureBaseUrl =>
      'Gunakan alamat https://. http:// hanya boleh untuk localhost dan jaringan pribadi.';

  @override
  String get noApiKey => 'Tambahkan kunci API dulu.';

  @override
  String get testConnection => 'Uji koneksi';

  @override
  String connectionOk(String reply) {
    return 'Koneksi berhasil: $reply';
  }

  @override
  String connectionFailed(String error) {
    return 'Koneksi gagal: $error';
  }

  @override
  String usageTokensToday(String tokens) {
    return 'Hari ini: $tokens token';
  }

  @override
  String usageToday(String tokens, String cost) {
    return 'Hari ini: $tokens token · ~$cost (perkiraan, model bawaan)';
  }

  @override
  String usageTask(String task, int input, int cached, int output) {
    return '$task: $input masuk · $cached cache · $output keluar';
  }

  @override
  String get dailyCapReached =>
      'Batas harian tercapai. Permintaan AI bisa dilanjutkan besok.';

  @override
  String get taskRouting => 'Perutean tugas';

  @override
  String get taskRoutingHelp =>
      'Pilih penyedia untuk tiap tugas. Biarkan model kosong untuk memakai bawaan penyedia; model verifikasi yang lebih murah disarankan.';

  @override
  String get routeAutomatic => 'Otomatis (prioritas penyedia)';

  @override
  String get routeProvider => 'Penyedia';

  @override
  String get routeModel => 'Model (opsional)';

  @override
  String get taskDecoys => 'Pembuatan pengecoh';

  @override
  String get taskVerify => 'Verifikasi';

  @override
  String get taskEnrich => 'Pengayaan';

  @override
  String get settings => 'Pengaturan';

  @override
  String get more => 'Lainnya';

  @override
  String get appearance => 'Tampilan';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistem';

  @override
  String get themeLight => 'Terang';

  @override
  String get themeDark => 'Gelap';

  @override
  String get questionFont => 'Font pertanyaan';

  @override
  String get questionFontMincho => 'Mincho (gaya JLPT)';

  @override
  String get questionFontGothic => 'Gothic (font sistem)';

  @override
  String get questionFontTextbook => 'Gaya buku teks';

  @override
  String get questionFontHelp =>
      'Font Mincho diunduh bersama kamus. Font sistem dipakai sampai unduhan selesai.';

  @override
  String get autoAdvance => 'Lanjut otomatis saat benar';

  @override
  String get autoAdvanceHelp =>
      'Kartu berikutnya muncul sesaat kemudian. Jawaban salah tetap menunggu tombol Berikutnya.';

  @override
  String get backup => 'Cadangan';

  @override
  String get exportBackup => 'Ekspor basis data';

  @override
  String get importBackup => 'Impor basis data';

  @override
  String get backupExported => 'Cadangan tersimpan.';

  @override
  String get backupExportError => 'Gagal mengekspor basis data.';

  @override
  String get backupImported => 'Cadangan dipulihkan.';

  @override
  String get backupImportError => 'Gagal mengimpor cadangan.';

  @override
  String get backupInvalidFile => 'Berkas ini bukan cadangan Narai yang valid.';

  @override
  String backupVersionMismatch(int found, int supported) {
    return 'Versi skema cadangan $found tidak didukung. Aplikasi ini memakai versi $supported.';
  }

  @override
  String get backupImportConfirmTitle => 'Pulihkan cadangan?';

  @override
  String get backupImportConfirmBody =>
      'Ini menggantikan semua dek, entri, kartu, ulasan, dan pengaturan saat ini. Kunci API tidak ada di cadangan dan harus dimasukkan lagi.';
}
