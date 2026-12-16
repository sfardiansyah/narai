import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/core/theme/question_font.dart';
import 'package:seikai/features/settings/domain/settings.dart';

void main() {
  test('the system font is used until Mincho is downloaded', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_font');
    addTearDown(() => directory.delete(recursive: true));
    final controller = QuestionFontController();
    addTearDown(controller.dispose);

    await controller.loadFromDirectory(directory);

    expect(controller.minchoLoaded, isFalse);
    expect(controller.familyFor(QuestionFont.mincho), isNull);
    expect(controller.familyFor(QuestionFont.gothic), isNull);
    expect(controller.familyFor(QuestionFont.textbook), isNotEmpty);
  });

  test('a broken font file falls back without throwing', () async {
    final directory = await Directory.systemTemp.createTemp('seikai_font');
    addTearDown(() => directory.delete(recursive: true));
    await File('${directory.path}/$questionFontFileName')
        .writeAsBytes([1, 2, 3]);
    final controller = QuestionFontController();
    addTearDown(controller.dispose);

    await controller.loadFromDirectory(directory);

    expect(controller.minchoLoaded, isFalse);
    expect(controller.familyFor(QuestionFont.mincho), isNull);
  });
}
