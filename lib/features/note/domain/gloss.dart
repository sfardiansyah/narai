const maxGlossLength = 48;

/// The non-empty ";"-separated meanings in a Gloss.
List<String> glossSenses(String value) => [
  for (final part in value.split(';'))
    if (part.trim().isNotEmpty) part.trim(),
];
