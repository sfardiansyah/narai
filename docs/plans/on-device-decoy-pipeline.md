# On-device Entry Checks and Decoys

**Status**: superseded for v1; kept as a deferred on-device research track
**Date**: 2026-12-08
**Reconciled**: 2026-12-09 (see ADR-0005, ADR-0006, ADR-0007)

## Goal

A learner inserts a Japanese word with a Reading and a Gloss in Indonesian or
English. The app checks the Entry on-device and generates three Decoys for
every Answer Face, so the Entry can enter the review queue without a network
call.

## Decisions

- **On-device only.** Entry Checks and Decoy generation run on the phone. No
  vocabulary leaves the device.
- **Android-first.** iOS builds, but model features are unsupported until an
  iOS device is available.
- **Model-enabled floor:** Android 11+ (minSdk 30), arm64, 8 GB+ RAM. The Pixel
  7 Pro is the reference device. Below 8 GB the app uses Fallback Decoys only.
  The 8 GB gate is a policy derived from the reference device, not yet verified
  on actual 8 GB hardware.
- **One Gloss per Entry.** Its Gloss Language is `id` or `en`. Decks may mix
  languages; the UI locale is independent.
- **Entry Check is advisory.** Save always succeeds. Unknown words, names and
  slang are allowed. The check can suggest a correction but cannot block.
- **Generation is asynchronous.** Save the Entry, enqueue generation, show
  “Preparing”, and let the rest of the app stay usable.
- **Reviewable Entry:** every existing Answer Face has a Decoy Set with three
  valid Decoys. An Entry without a Reading has two Answer Faces.
- **Fallback Decoys:** model-free, deterministic/dictionary-based Decoys used
  before the Model Pack downloads, on below-floor devices, or when generation
  fails. They are never auto-replaced; the user can explicitly regenerate.
- **Decoys freeze when the Entry becomes Reviewable.** Regeneration is explicit
  per Entry, keeps historical Reviews and the schedule, and records provenance
  in `decoys.source` (`model:<version>`, `dictionary`, `deterministic`).
- **Model Pack updates never auto-regenerate.** Show an “Upgrade decoys”
  action instead.
- **English prefill** uses the first JMdict English sense and is treated as
  source data, not machine-translated data. The `reviewed` flag remains
  specific to the machine-translated Indonesian pack.
- **Hard invariant:** a deterministic normalization + character/token overlap
  guard decides whether a Decoy is a valid alternative answer. Model checks can
  reject more candidates but can never be the sole approval.

## Flow

1. User enters kanji, Reading, Gloss, and Gloss Language.
2. On Save, the dictionary check runs immediately. The model check runs with a
   short, cancellable sheet. If it does not finish, the Entry saves as
   `unchecked`.
3. The Entry is written; generation is queued.
4. A single worker generates Decoy Sets. Pending work survives restarts; three
   automatic retries, then `failed` with manual retry.
5. When every existing Answer Face has a valid Decoy Set, the Entry becomes
   Reviewable.
6. Fallback Decoys keep the app usable while the Model Pack is unavailable.
   Unknown words wait for the model because the dictionary cannot produce
   meaning/kanji Decoys for them.
7. The user can regenerate Decoys per Entry, including after Reviews exist.

## Model candidates

| Model | Size | Role | Notes |
|---|---|---|---|
| Qwen3 0.6B | 345 MB `.litertlm` | First working model | Apache 2.0, 100+ languages, documented on Android CPU |
| Qwen3 1.7B | ~1.1 GB GGUF Q4 | Quality step-up | Better multilingual scores than 0.6B |
| Qwen3.5 0.8B | ~350 MB quantized | Candidate | 201 languages; runtime/build availability unproven |
| Gemma 3 1B | 584 MB | Comparison | Android CPU/GPU marked stale in the catalog |
| Gemma 4 E2B | 2.6 GB | Quality ceiling | Verified on Android; heavy for an 8 GB floor |
| EmbeddingGemma 2 Text 270M | 165 MB | Embedding arm | 768D, 100+ languages, verified on Android CPU |
| Ruri v3 30m | ~40 MB | Existing | Japanese-only; keep until the bake-off decides |

Runtime: `flutter_edge_ai` + `flutter_edge_ai_litertlm` for catalog models and
`flutter_edge_ai_llama` for GGUF. Models are downloaded on first use, never
bundled.

## Milestones

| # | Deliverable | Exit criteria |
|---|---|---|
| 0 | Bake-off: generative vs embeddings on the same cases | Picks a design; catches the seeded errors; zero valid-alternative Decoys; gives a latency estimate |
| 1 | Runtime spike on the reference device | Model loads, JSON parses, no OOM, p95 generation ≤30 s, fallback instant |
| 2 | Insert flow: language selector, Entry Check, async generation, retry, fallback | Save works offline; Entry reaches review only with valid Decoy Sets |
| 3 | English data in the Dictionary Pack | English Entries validate and get English meaning Decoys |
| 4 | Guards and tests | Decoy invariants hold; provenance recorded; golden-set regression |

Proposed M0 bar: catch ≥90% of seeded reading/meaning errors, flag ≤10% of
valid unknown words, zero valid-alternative Decoys, p95 ≤30 s.

## Known risks

- The 8 GB floor is not verified on real 8 GB hardware.
- iOS is buildable but unsupported.
- Small-model Indonesian quality is unknown until the bake-off.
- Fallback Decoys are lower quality, and unknown words can never become
  Reviewable on below-floor devices.
- Model licensing and runtime availability may eliminate a candidate.

## Current state

- Superseded for v1; the reconciliation above lists the decisions.
- ADR-0001 is amended to “frozen when the pool is ready”; ADR-0002 is
  superseded by ADR-0005.
- The debug-only bake-off and embedding-spike screens and their native model
  dependencies were removed from the app; the experiment results remain below.
- Qwen3 0.6B and EmbeddingGemma 2 load and run on the Pixel 7 Pro; the results
  still stand as the reason v1 does not ship them.

The measured results are in
[the 2026-12-08 bake-off note](../experiments/2026-12-08-on-device-model-bake-off.md).

## Reconciliation (2026-12-09)

This on-device plan is superseded for v1. The decisions taken are:

- Decoy generation runs in the user's cloud LLM (bring your own key) with local
  Fallback Decoys. See [ADR-0005](../adr/0005-cloud-llm-decoys-with-local-fallback.md).
- The Dictionary Pack is downloaded on first launch, not bundled. See issue #10.
- A Deck's Gloss Language is chosen at creation and cannot be changed. See
  [ADR-0006](../adr/0006-deck-gloss-language-is-fixed-at-creation.md).
- The app starts with no Decks and no Cards; the user creates a Deck first.
- The code moves to feature-first folders. See
  [ADR-0007](../adr/0007-feature-first-clean-architecture.md).
- Reading and most kanji Decoys stay local. Only meaning Decoys and
  kanji-table misses call the LLM.
- The reviewed Indonesian Gloss pack is removed. Glosses are typed by the user
  until the LLM slice; JMdict stays the reference for readings and parts of
  speech.
- Qwen3 0.6B is not used in v1; the bake-off is the evidence.
- This document stays as the deferred research track, not the v1 plan.
