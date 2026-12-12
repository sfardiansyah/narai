import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:seikai/features/dictionary/domain/dictionary.dart';
import 'package:seikai/core/database/database.dart';
import 'package:seikai/main.dart';

void main() {
  testWidgets('a failed startup shows retry and recovers', (tester) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('en')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);

    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    var attempts = 0;

    await tester.pumpWidget(
      StartupApp(
        open: () async {
          attempts++;
          if (attempts == 1) throw StateError('no storage');
          return (
            db: db,
            reading: const _EmptyReadingSource(),
            dictionary: null,
            reminders: null,
          );
        },
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Could not load the card.'), findsOneWidget);

    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('Decks'), findsOneWidget);
  });
}

class _EmptyReadingSource implements ReadingSource {
  const _EmptyReadingSource();

  @override
  Future<List<DictionaryWord>> search(String text) async => const [];

  @override
  Future<List<DictionaryWord>> homophones(String reading) async => const [];
}
