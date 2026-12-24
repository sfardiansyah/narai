# Narai

Japanese vocabulary flashcards for Indonesian speakers. Each word is reviewed as
multiple-choice questions, and the choice itself grades the card.

This is the insert flow: type a Japanese word, accept or edit the suggested
Reading, type the Gloss yourself, and the Entry materialises six Cards (two when
it has no Reading). JMdict supplies the Reading and part of speech; there is no
shipped Gloss pack. The app ships no dictionary: on first launch the user
chooses the N5–N1 or full JMdict Dictionary Pack, which downloads in the
background with progress, cancel and Range resume, and manual entry works while that download runs. The deck lists what has
been added; reviews are graded from correctness and response time and scheduled
with FSRS.

Decoys are generated when an Entry is saved: Readings by small sound changes,
kanji from a look-alike table, and meanings from other Entries in the Deck. With
the user's own LLM key, an LLM improves them in the background. A Card stays out
of the review queue until its Decoy Pool has three Decoys; three manual meaning
decoys make the meaning pool ready immediately.

The v1 direction is settled in the ADRs: Decoys come from local rules and the
user's own LLM key, with a local Fallback pool so review works offline
([ADR-0005](docs/adr/0005-cloud-llm-decoys-with-local-fallback.md)); the
Dictionary Pack downloads on first launch (issue #10); a Deck's Gloss Language
is fixed at creation
([ADR-0006](docs/adr/0006-deck-gloss-language-is-fixed-at-creation.md)); and
the code moves to feature-first folders
([ADR-0007](docs/adr/0007-feature-first-clean-architecture.md)).

The on-device plan is deferred, not deleted:
[docs/plans/on-device-decoy-pipeline.md](docs/plans/on-device-decoy-pipeline.md)
and the first model bake-off in
[docs/experiments/2026-12-08-on-device-model-bake-off.md](docs/experiments/2026-12-08-on-device-model-bake-off.md)
remain the evidence for not shipping a small model in v1.

## Run

```sh
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
flutter run
```

Debug and profile builds install as **Narai Dev**, with their own app ID and
data. Release builds install as **Narai** and use the production app ID, so
`flutter run --release` replaces the production app; use `flutter run` or
`flutter run --profile` for development.

## Sign Android releases

Android release builds need a private signing key and fail without one. Create
it once, outside the repo:

```sh
keytool -genkeypair -v -keystore ~/narai-release.jks -storetype PKCS12 \
  -alias narai -keyalg RSA -keysize 4096 -validity 10000
```

Then create `android/key.properties`, which git ignores:

```properties
storeFile=/absolute/path/to/narai-release.jks
storePassword=...
keyAlias=narai
keyPassword=...
```

PKCS12 keystores use the same password for both. Back up the keystore and its
password: without them no published install can be updated.

Version 0.1.0 was signed with a debug key, so its users must export a backup,
uninstall, install the new version and import the backup.

## Test the dictionary download on a device

Serve a locally built pack and point the app at its manifest:

```sh
dart run tool/build_dictionary.dart \
  --jmdict jmdict-eng.json --jlpt JLPT_vocab_ALL.json \
  --out /tmp/dictionary/pack-v1.sqlite \
  --manifest /tmp/dictionary/dictionary-manifest.json \
  --version local-v1 --url http://127.0.0.1:8000/pack-v1.sqlite \
  --font ZenOldMincho-Regular.ttf \
  --font-url http://127.0.0.1:8000/ZenOldMincho-Regular.ttf
(cd /tmp/dictionary && python3 -m http.server 8000)
adb reverse tcp:8000 tcp:8000
flutter run --profile \
  --dart-define=DICTIONARY_MANIFEST_URL=http://127.0.0.1:8000/dictionary-manifest.json
```

For the full pack, build with `--full` and also pass
`--dart-define=DICTIONARY_FULL_MANIFEST_URL=...`.

Debug and profile manifests allow cleartext for this local server; release
builds require HTTPS.

## Test

```sh
flutter test
```

## Privacy

AI features are opt-in per provider: adding a key shows a data-sharing notice,
and the choice is revocable from the provider menu. The About screen carries
the JMdict, JLPT and Zen Old Mincho credits. Release crash reporting uses Sentry
and stays off unless a DSN is supplied:

```sh
flutter build apk --dart-define=SENTRY_DSN=https://...
```

The policy and store-form answers live in
[docs/store](docs/store): [privacy policy](docs/store/privacy-policy.md),
[Play data safety](docs/store/play-data-safety.md) and
[App Store privacy labels](docs/store/app-store-privacy.md).

## Build the dictionary pack

The downloadable packs are generated, not hand-edited. The N5–N1 pack:

```sh
dart run tool/build_dictionary.dart \
  --jmdict jmdict-eng.json \
  --jlpt JLPT_vocab_ALL.json \
  --out jmdict-n5-n1.sqlite \
  --manifest dictionary-manifest.json \
  --version 2026-12-09 \
  --url https://github.com/sfardiansyah/narai/releases/download/dictionary-2026-12-09/jmdict-n5-n1.sqlite \
  --font ZenOldMincho-Regular.ttf \
  --font-url https://github.com/sfardiansyah/narai/releases/download/dictionary-2026-12-09/ZenOldMincho-Regular.ttf
```

The full JMdict pack needs `--full` and a version ending in `-full`. It is
published gzipped, so upload the `.sqlite.gz` file:

```sh
dart run tool/build_dictionary.dart --full \
  --jmdict jmdict-eng.json \
  --jlpt JLPT_vocab_ALL.json \
  --out jmdict-full.sqlite \
  --manifest dictionary-full-manifest.json \
  --version 2026-12-24-full \
  --url https://github.com/sfardiansyah/narai/releases/download/<tag>/jmdict-full.sqlite.gz \
  --font ZenOldMincho-Regular.ttf \
  --font-url https://github.com/sfardiansyah/narai/releases/download/<tag>/ZenOldMincho-Regular.ttf
```

The app reads both manifests from the **latest** release, so every release must
carry `dictionary-manifest.json` and `dictionary-full-manifest.json`; without
one, that choice fails to download. The pack sizes and word counts shown in the
app are text in `lib/core/l10n`; update them when a pack changes noticeably.

`--levels` narrows the pack for a fixture or a smaller build; without it the
script keeps N5–N1. The manifest holds the version, download URL, byte size and
SHA-256 the app checks before installing. An optional `font` entry carries the
same fields for the Zen Old Mincho question font; without it, or until its
download finishes, review falls back to the system font. Publish the manifest and pack as
GitHub Release assets; the app reads
`releases/latest/download/dictionary-manifest.json` by default, and
`--dart-define=DICTIONARY_MANIFEST_URL=...` points a build at a CDN or staging
manifest instead. Inputs are the JMdict and JLPT sources credited below.

## Dictionary data and licences

The downloaded Dictionary Pack is a modified, reduced subset of:

- **JMdict**, © Electronic Dictionary Research and Development Group (EDRDG),
  via [jmdict-simplified](https://github.com/scriptin/jmdict-simplified),
  licensed under
  [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
  Changes: reduced to the N5–N1 word list (N5–N1 pack only), readings and parts of speech
  normalised into the app's pack schema, short English definitions kept as
  insert hints, and JLPT levels joined in, plus a full-JMdict normal-form index
  used to reject same-Reading kanji Decoys (search-only forms excluded).
- **JLPT vocabulary lists** by Jonathan Waller
  ([tanos.co.uk](https://www.tanos.co.uk/jlpt/)), licensed under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), distributed as
  JSON by [Bluskyo/JLPT_Vocabulary](https://github.com/Bluskyo/JLPT_Vocabulary)
  (MIT).

The generated pack is distributed under the same CC BY-SA 4.0 terms as JMdict.
The app code is separate from that data licence. The in-app attribution screen
names both sources.
