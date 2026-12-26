import '../../../core/l10n/app_localizations.dart';
import '../domain/entry.dart';

String writingTypeLabel(WritingType type, AppLocalizations l10n) =>
    switch (type) {
      WritingType.kanji => l10n.writingTypeKanji,
      WritingType.kana => l10n.writingTypeKana,
      WritingType.katakana => l10n.writingTypeKatakana,
    };
