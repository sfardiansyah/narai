/// The Dictionary Packs a user can choose between.
enum DictionaryPack {
  n5n1,
  full;

  /// Full packs carry a `-full` version, so the two never share a file name.
  static DictionaryPack ofVersion(String version) =>
      version.endsWith('-full') ? full : n5n1;
}

/// The optional question font shipped alongside a Dictionary Pack release.
class QuestionFontRelease {
  const QuestionFontRelease({
    required this.url,
    required this.sha256,
    required this.size,
  });

  final Uri url;
  final String sha256;
  final int size;

  factory QuestionFontRelease.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('manifest font must be an object');
    }
    final parsed = _parseFile(
      json,
      name: 'font',
      missingUrl: 'manifest font url is missing',
      missingSha: 'manifest font sha256 is invalid',
      missingSize: 'manifest font size is invalid',
    );
    return QuestionFontRelease(
      url: parsed.url,
      sha256: parsed.sha,
      size: parsed.size,
    );
  }
}

/// The small manifest that names the current Dictionary Pack release.
class DictionaryRelease {
  const DictionaryRelease({
    required this.version,
    required this.url,
    required this.sha256,
    required this.size,
    this.unpackedSize,
    this.font,
  });

  /// Version of the pack; a change is the only reason to download again.
  final String version;

  /// Where the read-only SQLite pack is hosted.
  final Uri url;

  /// Lower-case hex SHA-256 of the pack file.
  final String sha256;

  /// Exact download size in bytes.
  final int size;

  /// Size of the SQLite file inside a gzipped download, or null when the
  /// download is the SQLite file itself.
  final int? unpackedSize;

  /// Optional Zen Old Mincho font downloaded alongside the pack.
  final QuestionFontRelease? font;

  factory DictionaryRelease.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('manifest must be an object');
    }
    final version = json['version'];
    if (version is! String || version.trim().isEmpty) {
      throw const FormatException('manifest version is missing');
    }
    final parsed = _parseFile(
      json,
      name: 'pack',
      missingUrl: 'manifest url is missing',
      missingSha: 'manifest sha256 is invalid',
      missingSize: 'manifest size is invalid',
    );
    final unpackedSize = json['unpackedSize'];
    if (unpackedSize != null && (unpackedSize is! int || unpackedSize <= 0)) {
      throw const FormatException('manifest unpackedSize is invalid');
    }
    final fontJson =
        json['font'] ?? json['question_font'] ?? json['questionFont'];
    return DictionaryRelease(
      version: version.trim(),
      url: parsed.url,
      sha256: parsed.sha,
      size: parsed.size,
      unpackedSize: unpackedSize as int?,
      font: fontJson == null ? null : QuestionFontRelease.fromJson(fontJson),
    );
  }
}

({Uri url, String sha, int size}) _parseFile(
  Map<String, dynamic> json, {
  required String name,
  required String missingUrl,
  required String missingSha,
  required String missingSize,
}) {
  final url = json['url'];
  final sha256 = json['sha256'];
  final size = json['size'];
  if (url is! String) throw FormatException(missingUrl);
  final parsedUrl = Uri.tryParse(url);
  if (parsedUrl == null ||
      !parsedUrl.isScheme('http') && !parsedUrl.isScheme('https')) {
    throw FormatException('$name url must be http(s)');
  }
  if (sha256 is! String || !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(sha256)) {
    throw FormatException(missingSha);
  }
  if (size is! int || size <= 0) {
    throw FormatException(missingSize);
  }
  return (url: parsedUrl, sha: sha256.toLowerCase(), size: size);
}

/// Where the N5–N1 release manifest lives. Override with
/// `--dart-define=DICTIONARY_MANIFEST_URL=...` for a CDN or staging pack.
const dictionaryManifestUrl = String.fromEnvironment(
  'DICTIONARY_MANIFEST_URL',
  defaultValue:
      'https://github.com/sfardiansyah/narai/releases/latest/download/'
      'dictionary-manifest.json',
);

/// Where the full JMdict manifest lives; `DICTIONARY_FULL_MANIFEST_URL`
/// overrides it.
const dictionaryFullManifestUrl = String.fromEnvironment(
  'DICTIONARY_FULL_MANIFEST_URL',
  defaultValue:
      'https://github.com/sfardiansyah/narai/releases/latest/download/'
      'dictionary-full-manifest.json',
);

/// The file name a release is stored under; the version is made path-safe.
String dictionaryFileName(String version) =>
    'jmdict-${version.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}.sqlite';
