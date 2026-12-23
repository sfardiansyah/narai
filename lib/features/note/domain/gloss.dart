const maxGlossLength = 48;
const maxGlossSenses = 2;

/// The non-empty ";"-separated meanings in a Gloss.
List<String> glossSenses(String value) => [
  for (final part in value.split(';'))
    if (part.trim().isNotEmpty) part.trim(),
];

/// Whether [value] fits the Gloss limits used for study options.
bool glossWithinLimits(String value) =>
    value.length <= maxGlossLength &&
    glossSenses(value).length <= maxGlossSenses;
