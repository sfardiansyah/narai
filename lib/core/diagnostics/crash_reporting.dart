import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Set with `--dart-define=SENTRY_DSN=...`; reporting stays off when empty.
const _dsn = String.fromEnvironment('SENTRY_DSN');

/// Starts Sentry with no user identity, request payloads or screen capture.
Future<void> startCrashReporting() async {
  if (_dsn.isEmpty || !kReleaseMode) return;
  try {
    await SentryFlutter.init((options) {
      options.dsn = _dsn;
      options.sendDefaultPii = false;
      options.enableAutoSessionTracking = false;
      options.attachScreenshot = false;
      options.attachViewHierarchy = false;
      options.beforeSend = scrubCrashEvent;
    });
  } catch (_) {
    // Crash reporting is best effort and must never block startup.
  }
}

/// Drops the fields that could carry words, keys or identity.
SentryEvent? scrubCrashEvent(SentryEvent event, Hint hint) {
  event
    ..user = null
    ..request = null
    ..breadcrumbs = null
    // ignore: deprecated_member_use
    ..extra = null;
  // Flutter's error details can quote the widget text on screen.
  event.contexts.remove('flutter_error_details');
  for (final exception in event.exceptions ?? const <SentryException>[]) {
    // SQLite and format errors quote the values they failed on.
    exception.value = null;
  }
  return event;
}
