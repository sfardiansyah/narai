import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../features/settings/domain/settings.dart';

const minchoFontFamily = 'ZenOldMincho';
const textbookFontFamily = 'UDDigiKyokasho';
const questionFontFileName = 'zen-old-mincho.ttf';

/// Loads the downloaded Zen Old Mincho font into Flutter's font registry once
/// the Dictionary Pack install has placed it on disk.
class QuestionFontController extends ChangeNotifier {
  bool _minchoLoaded = false;

  bool get minchoLoaded => _minchoLoaded;

  Future<void> loadFromDirectory(Directory directory) async {
    if (_minchoLoaded) return;
    await loadFile(File('${directory.path}/$questionFontFileName'));
  }

  Future<void> loadFile(File file) async {
    if (_minchoLoaded || !await file.exists()) return;
    try {
      final bytes = await file.readAsBytes();
      if (!_isFont(bytes)) return;
      final loader = FontLoader(
        minchoFontFamily,
      )..addFont(Future.value(ByteData.sublistView(Uint8List.fromList(bytes))));
      await loader.load();
      _minchoLoaded = true;
      notifyListeners();
    } catch (_) {
      // A missing or broken font falls back to the system font.
    }
  }

  bool _isFont(List<int> bytes) {
    if (bytes.length < 4) return false;
    final otto = bytes[0] == 0x4f && bytes[1] == 0x54 && bytes[2] == 0x54;
    final ttf =
        bytes[0] == 0 && bytes[1] == 1 && bytes[2] == 0 && bytes[3] == 0;
    final trueType = bytes[0] == 0x74 && bytes[1] == 0x72 && bytes[2] == 0x75;
    final collection = bytes[0] == 0x74 && bytes[1] == 0x74 && bytes[2] == 0x63;
    return otto || ttf || trueType || collection;
  }

  /// The review question font family, or null for the system font.
  String? familyFor(QuestionFont setting) => switch (setting) {
    QuestionFont.mincho => _minchoLoaded ? minchoFontFamily : null,
    QuestionFont.gothic => null,
    // shortcut: no OFL textbook font is downloaded yet; uses an installed
    // textbook font if the device has one, else the system fallback. Upgrade
    // when a redistributable textbook font is added to the manifest.
    QuestionFont.textbook => textbookFontFamily,
  };
}
