import 'dart:async';

/// Download state of the Dictionary Pack, exposed to the UI.
sealed class DictionaryStatus {
  const DictionaryStatus();
}

/// The manifest is being fetched.
class DictionaryChecking extends DictionaryStatus {
  const DictionaryChecking();
}

/// A pack is downloading in the background.
class DictionaryDownloading extends DictionaryStatus {
  const DictionaryDownloading({required this.received, required this.total});

  final int received;
  final int total;

  double get fraction => total <= 0 ? 0 : received / total;
}

/// A verified pack is open and lookups work.
class DictionaryReady extends DictionaryStatus {
  const DictionaryReady(this.version);

  final String version;
}

enum DictionaryProblem { notDownloaded, paused, failed }

/// No pack is available; [problem] tells the UI whether to download, resume or
/// retry.
class DictionaryUnavailable extends DictionaryStatus {
  const DictionaryUnavailable(this.problem);

  final DictionaryProblem problem;
}

/// The download controls the deck screen needs without depending on the
/// dictionary feature's data layer (ADR-0007).
abstract interface class DictionaryDownloads {
  DictionaryStatus get status;

  /// Emits every status change; the latest value is also [status].
  Stream<DictionaryStatus> get changes;

  Future<void> refresh();

  void cancel();
}
