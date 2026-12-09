# Seikai

Japanese vocabulary flashcards for Indonesian speakers. Each word is reviewed as
multiple-choice questions, and the choice itself grades the card.

This is the insert flow: type a Japanese word, accept or edit the suggested
Reading, type the Gloss yourself, and the Entry materialises six Cards (two when
it has no Reading). JMdict supplies the Reading and part of speech; there is no
shipped Gloss pack. The deck lists what has been added; reviews are graded from
correctness and response time and scheduled with FSRS.

Decoy generation is the next product slice, so newly inserted Cards stay out
of the review queue until they have a Decoy Set.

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

## Test

```sh
flutter test
```

## Rebuild the dictionary pack

The packaged N5–N4 pack is generated, not hand-edited:

```sh
dart run tool/build_dictionary.dart \
  --jmdict jmdict-eng.json \
  --jlpt JLPT_vocab_ALL.json \
  --out assets/dictionary/core.sqlite
```

Inputs are the JMdict and JLPT sources credited below. The script keeps only
the levels passed with `--levels` (default `5,4`). Glosses are not part of the
pack; the user types them, and AI suggestions arrive with the LLM slice.

## Dictionary data and licences

The packaged `assets/dictionary/core.sqlite` is a modified, reduced subset of:

- **JMdict**, © Electronic Dictionary Research and Development Group (EDRDG),
  via [jmdict-simplified](https://github.com/scriptin/jmdict-simplified),
  licensed under
  [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/).
  Changes: reduced to the N5–N4 word list, readings and parts of speech
  normalised into the app's pack schema, and JLPT levels joined in.
- **JLPT vocabulary lists** by Jonathan Waller
  ([tanos.co.uk](https://www.tanos.co.uk/jlpt/)), licensed under
  [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), distributed as
  JSON by [Bluskyo/JLPT_Vocabulary](https://github.com/Bluskyo/JLPT_Vocabulary)
  (MIT).

The generated pack is distributed under the same CC BY-SA 4.0 terms as JMdict.
The app code is separate from that data licence.
