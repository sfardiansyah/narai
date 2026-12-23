import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:narai/core/database/database.dart';
import 'package:narai/core/di/providers.dart';
import 'package:narai/core/l10n/app_localizations.dart';
import 'package:narai/features/llm/data/llm_repository.dart';
import 'package:narai/features/llm/domain/llm.dart';
import 'package:narai/features/llm/presentation/llm_routes_screen.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  testWidgets('task routes show only the tasks requests use', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          llmRepositoryProvider.overrideWithValue(DriftLlmRepository(db)),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: const [Locale('id'), Locale('en')],
          home: const LlmRoutesScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(LlmTask.values, [LlmTask.decoys, LlmTask.verify, LlmTask.enrich]);
    expect(find.byType(ListTile), findsNWidgets(LlmTask.values.length));
    for (final label in ['Decoy generation', 'Verification', 'Enrichment']) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.text('Suggestions'), findsNothing);
  });
}
