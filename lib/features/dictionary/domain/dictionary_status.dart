import 'dart:async';

import 'dictionary_release.dart';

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

/// The chosen pack is not installed; a previously installed one keeps serving
/// lookups. [problem] tells the UI whether to download, resume or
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

  /// The pack the user chose, or null before the first choice.
  DictionaryPack? get pack;

  /// The pack serving lookups now; differs from [pack] during a switch.
  DictionaryPack? get installedPack;

  /// Saves the choice, stops a download of the other pack and starts this one
  /// in the background. Throws when the choice cannot be saved.
  void choose(DictionaryPack pack);

  /// Does nothing until a pack is chosen.
  Future<void> refresh();

  void cancel();
}
