import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/widgets/page_body.dart';

void main() {
  for (final (screen, content) in [(400.0, 400.0), (1100.0, 640.0)]) {
    testWidgets('content is $content wide on a $screen wide screen', (
      tester,
    ) async {
      tester.view.physicalSize = Size(screen, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            bottomNavigationBar: const PageBody(
              child: SizedBox(key: Key('bar'), height: 60),
            ),
            body: PageBody(child: ListView(key: const Key('list'))),
          ),
        ),
      );

      final list = tester.getRect(find.byKey(const Key('list')));
      expect(list.width, content);
      expect(list.center.dx, screen / 2);
      expect(list.height, 740);
      expect(tester.getSize(find.byKey(const Key('bar'))), Size(content, 60));
    });
  }
}
