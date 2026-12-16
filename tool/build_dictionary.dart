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
///   --url https://github.com/sfardiansyah/seikai/releases/download/.../jmdict-n5-n1.sqlite \
///   --font BIZUDMincho-Regular.ttf \
///   --font-url https://github.com/sfardiansyah/seikai/releases/download/.../BIZUDMincho-Regular.ttf
/// ```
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
      '[--levels 5,4,3,2,1] [--manifest <path> --version <v> --url <url> '
      '[--font <ttf> --font-url <url>]]',
    );
    exit(64);
  }
  if (levels != null && levels.any((level) => level < 1 || level > 5)) {
    stderr.writeln('JLPT levels must be between 1 and 5.');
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
    version: version ?? 'dev',
  );
  stdout.writeln('Wrote $count words to $output');

  if (manifest != null) {
    final pack = File(output);
    final digest = await sha256.bind(pack.openRead()).first;
    final data = <String, Object?>{
      'version': version,
      'url': url,
      'sha256': digest.toString(),
      'size': await pack.length(),
      if (font != null && fontUrl != null)
        'font': {
          'url': fontUrl,
          'sha256': (await sha256.bind(File(font).openRead()).first)
              .toString(),
          'size': await File(font).length(),
        },
    };
    await File(manifest)
        .writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    stdout.writeln('Wrote manifest to $manifest');
  }
}
