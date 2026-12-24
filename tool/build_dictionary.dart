import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'dictionary_builder.dart';

/// Builds the dictionary pack from JMdict and the JLPT vocabulary list, and
/// optionally writes the release manifest the app checks on launch.
///
/// ```sh
/// dart run tool/build_dictionary.dart \
///   --jmdict jmdict-eng.json \
///   --jlpt JLPT_vocab_ALL.json \
///   --out jmdict-n5-n1.sqlite \
///   --manifest dictionary-manifest.json \
///   --version 2026-12-09 \
///   --url https://github.com/sfardiansyah/narai/releases/download/.../jmdict-n5-n1.sqlite \
///   --font ZenOldMincho-Regular.ttf \
///   --font-url https://github.com/sfardiansyah/narai/releases/download/.../ZenOldMincho-Regular.ttf
/// ```
///
/// `--full` keeps every JMdict word and also writes `<out>.gz`, which is the
/// file its manifest describes and the one to publish. Its `--version` must
/// end in `-full`.
///
/// Sources:
/// - https://github.com/scriptin/jmdict-simplified (JMdict, CC BY-SA 4.0)
/// - https://github.com/Bluskyo/JLPT_Vocabulary (tanos JLPT lists, CC BY)
Future<void> main(List<String> arguments) async {
  String? jmdict;
  String? jlpt;
  String? version;
  String? manifest;
  String? url;
  String? font;
  String? fontUrl;
  var output = 'jmdict-n5-n1.sqlite';
  Set<int>? levels;
  var full = false;

  for (var i = 0; i < arguments.length; i++) {
    switch (arguments[i]) {
      case '--jmdict':
        jmdict = arguments[++i];
      case '--jlpt':
        jlpt = arguments[++i];
      case '--out':
        output = arguments[++i];
      case '--levels':
        levels = {
          for (final level in arguments[++i].split(','))
            int.parse(level.trim()),
        };
      case '--full':
        full = true;
      case '--version':
        version = arguments[++i];
      case '--manifest':
        manifest = arguments[++i];
      case '--url':
        url = arguments[++i];
      case '--font':
        font = arguments[++i];
      case '--font-url':
        fontUrl = arguments[++i];
      default:
        stderr.writeln('Unknown argument: ${arguments[i]}');
        exit(64);
    }
  }

  if (jmdict == null || jlpt == null) {
    stderr.writeln(
      'Usage: dart run tool/build_dictionary.dart '
      '--jmdict <jmdict.json> --jlpt <jlpt.json> [--out <path>] '
      '[--full | --levels 5,4,3,2,1] [--manifest <path> --version <v> --url <url> '
      '[--font <ttf> --font-url <url>]]',
    );
    exit(64);
  }
  if (levels != null && levels.any((level) => level < 1 || level > 5)) {
    stderr.writeln('JLPT levels must be between 1 and 5.');
    exit(64);
  }
  if (full && levels != null) {
    stderr.writeln('--full and --levels cannot be combined.');
    exit(64);
  }
  // The app tells the two packs apart by this suffix.
  if (version != null && version.endsWith('-full') != full) {
    stderr.writeln('A --version ends in -full exactly when --full is given.');
    exit(64);
  }
  if (manifest != null && (version == null || url == null)) {
    stderr.writeln('--manifest also needs --version and --url.');
    exit(64);
  }
  if ((font == null) != (fontUrl == null)) {
    stderr.writeln('--font and --font-url must be given together.');
    exit(64);
  }

  final count = await const DictionaryBuilder().build(
    jmdictJson: File(jmdict),
    jlptJson: File(jlpt),
    output: File(output),
    levels: levels,
    version: version ?? (full ? 'dev-full' : 'dev'),
    full: full,
  );
  stdout.writeln('Wrote $count words to $output');

  var pack = File(output);
  final unpackedSize = await pack.length();
  if (full) {
    pack = File('$output.gz');
    await File(output)
        .openRead()
        .transform(GZipCodec(level: 9).encoder)
        .pipe(pack.openWrite());
    stdout.writeln('Compressed to ${pack.path}');
  }

  if (manifest != null) {
    final digest = await sha256.bind(pack.openRead()).first;
    final data = <String, Object?>{
      'version': version,
      'url': url,
      'sha256': digest.toString(),
      'size': await pack.length(),
      if (full) 'unpackedSize': unpackedSize,
      if (font != null && fontUrl != null)
        'font': {
          'url': fontUrl,
          'sha256': (await sha256.bind(File(font).openRead()).first).toString(),
          'size': await File(font).length(),
        },
    };
    await File(manifest)
        .writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    stdout.writeln('Wrote manifest to $manifest');
  }
}
