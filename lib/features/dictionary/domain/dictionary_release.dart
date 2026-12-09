/// The small manifest that names the current Dictionary Pack release.
class DictionaryRelease {
  const DictionaryRelease({
    required this.version,
    required this.url,
    required this.sha256,
    required this.size,
  });

  /// Version of the pack; a change is the only reason to download again.
  final String version;

  /// Where the read-only SQLite pack is hosted.
  final Uri url;

  /// Lower-case hex SHA-256 of the pack file.
  final String sha256;

  /// Exact pack size in bytes.
  final int size;

  factory DictionaryRelease.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('manifest must be an object');
    }
    final version = json['version'];
    final url = json['url'];
    final sha256 = json['sha256'];
    final size = json['size'];
    if (version is! String || version.trim().isEmpty) {
      throw const FormatException('manifest version is missing');
    }
    if (url is! String) throw const FormatException('manifest url is missing');
    final parsedUrl = Uri.tryParse(url);
    if (parsedUrl == null ||
        !parsedUrl.isScheme('http') && !parsedUrl.isScheme('https')) {
      throw const FormatException('manifest url must be http(s)');
    }
    if (sha256 is! String || !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(sha256)) {
      throw const FormatException('manifest sha256 is invalid');
    }
    if (size is! int || size <= 0) {
      throw const FormatException('manifest size is invalid');
    }
    return DictionaryRelease(
      version: version.trim(),
      url: parsedUrl,
      sha256: sha256.toLowerCase(),
      size: size,
    );
  }
}

/// Where the release manifest lives. Override with
/// `--dart-define=DICTIONARY_MANIFEST_URL=...` for a CDN or staging pack.
const dictionaryManifestUrl = String.fromEnvironment(
  'DICTIONARY_MANIFEST_URL',
  defaultValue:
      'https://github.com/sfardiansyah/seikai/releases/latest/download/'
      'dictionary-manifest.json',
);

/// The file name a release is stored under; the version is made path-safe.
String dictionaryFileName(String version) =>
    'jmdict-${version.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_')}.sqlite';
