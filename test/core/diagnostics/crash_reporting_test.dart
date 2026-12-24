import 'package:flutter_test/flutter_test.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:narai/core/diagnostics/crash_reporting.dart';

void main() {
  test('crash events carry no user, request or extra data', () {
    final event = SentryEvent(
      user: SentryUser(id: 'user-1', email: 'learner@example.com'),
      request: SentryRequest(
        url: 'https://api.deepseek.com/chat/completions',
        headers: {'authorization': 'Bearer sk-secret'},
        data: {'word': '猫'},
      ),
    );
    // ignore: deprecated_member_use
    event.extra = {'gloss': 'kucing'};
    event.breadcrumbs = [Breadcrumb(message: 'typed 猫')];

    final scrubbed = scrubCrashEvent(event, Hint());

    expect(scrubbed, isNotNull);
    expect(scrubbed!.user, isNull);
    expect(scrubbed.request, isNull);
    expect(scrubbed.breadcrumbs, isNull);
    // ignore: deprecated_member_use
    expect(scrubbed.extra, isNull);
  });

  test('crash events keep the exception type but never its text', () {
    final stackTrace = SentryStackTrace(frames: [SentryStackFrame()]);
    final event = SentryEvent(
      exceptions: [
        SentryException(
          type: 'SqliteException',
          value: 'disk full, parameters: ["kucing"]',
          stackTrace: stackTrace,
        ),
      ],
      contexts: Contexts()
        ..['flutter_error_details'] = {'information': 'Text("kucing")'},
    );

    final scrubbed = scrubCrashEvent(event, Hint())!;

    expect(scrubbed.exceptions!.single.type, 'SqliteException');
    expect(scrubbed.exceptions!.single.stackTrace, same(stackTrace));
    expect('${scrubbed.toJson()}', isNot(contains('kucing')));
  });
}
