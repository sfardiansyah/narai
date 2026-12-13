import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:seikai/core/l10n/app_localizations.dart';
import 'package:seikai/features/dictionary/domain/dictionary_status.dart';
import 'package:seikai/features/dictionary/presentation/attribution_screen.dart';
import 'package:seikai/features/deck/presentation/dictionary_banner.dart';

void main() {
  Widget app(Widget child) => MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    locale: const Locale('id'),
    home: Scaffold(body: child),
  );

  testWidgets('the download shows its size and can be cancelled', (
    tester,
  ) async {
    var cancelled = 0;
    await tester.pumpWidget(
      app(
        DictionaryDownloadBanner(
          status: const DictionaryDownloading(
            received: 1024 * 1024,
            total: 2 * 1024 * 1024,
          ),
          onRetry: () {},
          onCancel: () => cancelled++,
        ),
      ),
    );

    expect(find.textContaining('1.0 / 2.0 MB'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await tester.tap(find.byKey(const Key('dictionary.cancel')));
    expect(cancelled, 1);
  });

  testWidgets('a paused download offers to resume', (tester) async {
    var resumed = 0;
    await tester.pumpWidget(
      app(
        DictionaryDownloadBanner(
          status: const DictionaryUnavailable(DictionaryProblem.paused),
          onRetry: () => resumed++,
          onCancel: () {},
        ),
      ),
    );

    expect(find.text('Unduhan kamus dijeda.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dictionary.resume')));
    expect(resumed, 1);
  });

  testWidgets('a missing pack offers to download', (tester) async {
    var downloaded = 0;
    await tester.pumpWidget(
      app(
        DictionaryDownloadBanner(
          status: const DictionaryUnavailable(DictionaryProblem.notDownloaded),
          onRetry: () => downloaded++,
          onCancel: () {},
        ),
      ),
    );

    expect(find.text('Kamus belum diunduh.'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dictionary.download')));
    expect(downloaded, 1);
  });

  testWidgets('a ready pack shows no banner', (tester) async {
    await tester.pumpWidget(
      app(
        DictionaryDownloadBanner(
          status: const DictionaryReady('v1'),
          onRetry: () {},
          onCancel: () {},
        ),
      ),
    );

    expect(find.byType(ListTile), findsNothing);
  });

  testWidgets('the attribution names both data licences', (tester) async {
    await tester.pumpWidget(app(const AttributionScreen()));

    expect(find.textContaining('JMdict'), findsOneWidget);
    expect(find.textContaining('CC BY-SA 4.0'), findsWidgets);
    expect(find.textContaining('JLPT'), findsOneWidget);
    expect(find.textContaining('CC BY 4.0'), findsOneWidget);
    expect(find.textContaining('BIZ UDMincho'), findsOneWidget);
    expect(find.textContaining('SIL Open Font License'), findsOneWidget);
  });
}
