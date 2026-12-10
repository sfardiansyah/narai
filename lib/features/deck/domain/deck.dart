import 'dart:convert';

import '../../note/domain/card.dart';
import '../../note/domain/face.dart';
import 'gloss_language.dart';

export 'gloss_language.dart';

/// The six directions between distinct Faces, before knowing whether an Entry
/// has a Reading.
final List<CardDirection> allCardDirections = [
  for (final prompt in Face.values)
    for (final answer in Face.values)
      if (prompt != answer) CardDirection(prompt, answer),
];

/// A set of Entries studied together, with one immutable Gloss Language.
class Deck {
  const Deck({
    required this.id,
    required this.name,
    required this.language,
    required this.enabledDirections,
    required this.createdAt,
  });

  final int id;
  final String name;
  final GlossLanguage language;
  final Set<CardDirection> enabledDirections;
  final DateTime createdAt;

  /// An empty set predates the setting and means every direction.
  bool isEnabled(CardDirection direction) =>
      enabledDirections.isEmpty || enabledDirections.contains(direction);
}

/// A Deck with the counts its list row shows.
class DeckWithCounts {
  const DeckWithCounts({
    required this.deck,
    required this.entryCount,
    required this.dueCount,
  });

  final Deck deck;
  final int entryCount;
  final int dueCount;
}

String encodeCardDirections(Iterable<CardDirection> directions) => jsonEncode([
  for (final direction in directions)
    '${direction.prompt.name}:${direction.answer.name}',
]);

/// Reads the stored direction list. An empty or unreadable value means the
/// legacy default: every direction.
List<CardDirection> decodeCardDirections(String value) {
  if (value.isEmpty) return allCardDirections;
  final decoded = jsonDecode(value);
  if (decoded is! List) return allCardDirections;
  return [
    for (final item in decoded)
      if (item is String)
        if (item.split(':') case [final prompt, final answer])
          if (Face.values.asNameMap()[prompt] case final promptFace?)
            if (Face.values.asNameMap()[answer] case final answerFace?)
              if (promptFace != answerFace)
                CardDirection(promptFace, answerFace),
  ];
}
