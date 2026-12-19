# Model bake-off: Qwen3 0.6B vs EmbeddingGemma 2

**Date**: 2026-12-08
**Status**: partial; decoy rerun pending
**Related**: [On-device Entry Checks and Decoys](../plans/on-device-decoy-pipeline.md)

## Setup

- **Device:** Pixel 7 Pro (12 GB RAM, Tensor G2), Android.
- **Backend:** CPU. The catalog has no NPU build for Tensor G2.
- **App:** Flutter 3.50.2 / Dart 3.14.2, debug build.
- **Runtime:** `flutter_edge_ai` 2.8.0, `flutter_edge_ai_litertlm` 1.23.1.
- **Text model:** Qwen3 0.6B, `dynamic-int4`, 345 MB `.litertlm`.
- **Embedding model:** EmbeddingGemma 2 Text 270M, 165 MB, 768 dimensions.
- **Harness:** the debug-only bake-off screen, since removed from the app with
  its native runtime dependencies. The screen installed the models, ran the
  cases, and showed raw output and latency.

The screen was run on the Pixel. Both models downloaded and loaded. Qwen3
reported structured-output support (`structuredOutputSupport.isSupported`).

## Validation cases

Prompt: one combined JSON object with `reading_ok`, `meaning_ok`, and `note`.
The model was told to judge the reading and meaning independently.

| Case | Reading | Meaning | Expected | Observed | Result |
|---|---|---|---|---|---|
| 高校生 | こうこうせい | siswa SMA | both ok | both true | PASS |
| 高校生 | こうこうせい | mahasiswa | reading ok, meaning wrong | reading false, meaning false | FAIL (reading conflated) |
| 高校生 | こうこせい | siswa SMA | reading wrong, meaning ok | reading false, meaning false | FAIL (meaning conflated) |
| 猫 | ねこ | kucing | both ok | both true | PASS |
| 猫 | ねこ | anjing | reading ok, meaning wrong | reading false, meaning false | FAIL (reading conflated) |
| 友達 | ともだち | teman | both ok | both true | PASS |
| 友達 | ともだち | musuh | reading ok, meaning wrong | reading false, meaning false | FAIL (reading conflated) |
| ここ | ここ | di sini | both ok | both true | PASS |
| はし | はし | jembatan | both ok | both true | PASS |
| タピオカ | タピオカ | minuman boba | both ok | both true | PASS (note echoed the meaning, not “tidak dapat diverifikasi”) |
| 学校 | がっこう | school | both ok | both true | PASS |
| 学校 | がっこう | hospital | reading ok, meaning wrong | reading true, meaning true | FAIL (missed wrong English meaning) |

Latency: **5.4–9.8 s per case** on CPU. A second run produced the same
patterns and similar latency.

### What this means

- The 0.6B model **does not separate the two judgments**. A wrong meaning
  flips `reading_ok` to false, and a wrong reading flips `meaning_ok` to false.
  The combined two-boolean prompt is too hard for this model.
- It **missed a clearly wrong English meaning** (`学校 = hospital`).
- All valid cases passed, but that is not enough for the advisory check to be
  useful.

## Decoy cases

Prompt: one JSON object with three arrays of three strings (`meaning`,
`reading`, `kanji`). Three cases were run: the three `高校生` validation cases.

| Case | Shape check | Latency | Raw output |
|---|---|---|---|
| 高校生 / siswa SMA | FAIL | 6486 ms | `{"meaning": ["...", "...", "..."], ...}` |
| 高校生 / mahasiswa | FAIL | 7840 ms | same template |
| 高校生 / こうこせい / siswa SMA | FAIL | 7388 ms | same template |

The model echoed the JSON template instead of generating options. This run did
**not** use schema-constrained decoding.

A schema-constrained version (`ResponseFormat.jsonSchema`) was added afterwards
and the debug APK rebuilt, but the phone disconnected before the decoy cases
could be rerun. **The decoy result is therefore inconclusive, not a verdict on
the model.**

## Embedding cases

The embedding model compared the target Gloss with four candidates using
cosine similarity and `TaskType.sentenceSimilarity`.

| Target | Candidates (score) | Latency |
|---|---|---|
| 高校生 / siswa SMA | siswa SMA 1.000 · siswa SMP 0.957 · mahasiswa 0.924 · sekolah menengah atas 0.923 | 748 ms |
| 猫 / kucing | kucing 1.000 · anjing 0.905 · hewan 0.886 · burung 0.884 | 775 ms |
| 友達 / teman | teman 1.000 · keluarga 0.870 · musuh 0.866 · guru 0.861 | 671 ms |

The correct Gloss always ranks first. The margins are small, especially for
`高校生` (0.043 over `siswa SMP`), so a fixed “wrong meaning” threshold would be
fragile. The embedding arm is usable for ranking and for narrowing candidates;
it needs calibration before it can be a hard gate.

## Findings

1. **Qwen3 0.6B is not sufficient for the combined validation prompt.** It
   conflates reading and meaning and misses some wrong meanings. Do not build
   production Entry Checks on this prompt/model.
2. **Decoys are unproven.** The pre-schema run failed because of the prompt
   format. Rerun with schema-constrained decoding before judging.
3. **Embeddings rank correctly but the margins are tight.** They are better
   suited to ranking/retrieval than to a binary valid/invalid gate.
4. **Latency fits the workable budget.** 5–10 s per LLM case and under 1 s per
   embedding case on the Pixel 7 Pro CPU. The 30 s p95 bar is not threatened by
   the model alone; the queue and fallback still need measuring.

## Next steps

1. Reconnect the device and rerun the decoy cases with
   `ResponseFormat.jsonSchema`.
2. Split validation into independent reading and meaning checks, or replace the
   meaning check with dictionary + embedding similarity.
3. Test Qwen3 1.7B (GGUF via `flutter_edge_ai_llama`) as the quality step-up.
4. Expand the case set to ~50 Entries, including names/slang, kana-only words,
   homographs, and English Glosses.
5. Measure peak memory and thermal behaviour on the reference device; repeat on
   an actual 8 GB device before claiming the floor.

## Caveats

- One device, CPU only, one prompt version, no few-shot examples.
- Small case set: 12 validation, 3 decoy, 3 embedding.
- The decoy run predates the schema constraint.
- The phone disconnected before the rerun.
- No repeated trials for latency variance.

## Reproduce

The debug-only harness and its native runtime dependencies were removed from
the app. Rerunning these cases requires restoring the spike screen and
dependencies in a branch.
