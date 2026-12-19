# Kanji look-alike Decoy fixes

**Status**: implemented 2026-12-19; Dictionary Pack release pending
**Date**: 2026-12-19
**Related**: [ADR-0005](../adr/0005-cloud-llm-decoys-with-local-fallback.md)

## Goal

Offline kanji Decoys must never offer a second correct answer, and the
look-alike table must produce enough valid candidates to make supported
single-kanji Entries reviewable without a key. The LLM upgrade must use the
same correctness guard as the offline path.

## Findings

1. **The homophone guard checks the trimmed pack, not full JMdict.**
   `SqliteDictionarySource.homophones` queries the JLPT-trimmed `words` table.
   The released `v0.1.0-beta` pack therefore misses real same-Reading words and
   alternate spellings. Examples caught by a full-JMdict audit:

   - Valid alternate spellings: `至る → 到る`, `暗い → 闇い`,
     `蒸気 → 蒸汽`, `少々 → 小々`, `少女 → 小女` (`しょうじょ`).
   - Different real homophones: `反映 → 反英`, `支店 → 支点`,
     `気圧 → 汽圧`, `人生 → 人性`.
   - Existing tests currently expect `到る` as a valid `至る` Decoy.

   JMdict forms tagged `sK` (search-only) are not normal spellings and should
   not be treated as valid answers.

2. **Most table keys cannot fill a three-Decoy pool offline.**
   157 of 170 keys have fewer than three validator-shaped variants. For
   example, `人` produces only `入` and `八`, leaving a new single-kanji Entry
   `pending` without an LLM.

3. **The table contains dead variants and has no table-wide lint test.**
   `昨` maps to itself, and `口 → ロ`, `力 → カ`, `刀 → カ` insert kana into
   kanji positions, so the validator always rejects them. Tests cover a few
   examples but not the whole table.

## Plan

### 1. Guard against full-JMdict forms

- Extend the Dictionary Pack with a compact `forms(headword, reading)` table
  built from the full JMdict input, not only JLPT-kept words. Index `reading`.
- Keep every form that is a normal spelling, including rare `rK` forms; exclude
  search-only `sK` forms.
- Build `forms` regardless of `--levels` so validation is not narrowed by a
  smaller dictionary pack.
- Make `SqliteDictionarySource.homophones` query `forms` so both
  `FillDecoyPools` and `UpgradeDecoyPools` reject any real same-Reading
  headword. Search and insert suggestions continue to use the trimmed `words`
  table.
- Update the pack completeness check to require the `forms` table. Publish a
  new pack version and manifest so existing installs replace an old pack rather
  than querying a missing table. Kanji pools continue to wait while the
  dictionary is unavailable.
- Update builder, pack, and fixture tests to prove that:
  - a form outside the trimmed JLPT levels still blocks a Decoy;
  - an alternate spelling in the same JMdict entry is rejected;
  - a different real word sharing the Reading is rejected;
  - a search-only `sK` form does not block a candidate.
- Update Decoy tests that expect `到る` to be accepted; add explicit regression
  cases using the real pack fixture, including `至る → 到る` and a different
  homophone such as `反映 → 反英`.

### 2. Fix the table and lock its invariants

- Remove the `昨 → 昨` self-mapping.
- Remove the kana variants `口 → ロ` and `力/刀 → カ`, or replace them with
  kanji-only look-alikes.
- Add a table-wide test (`kanji_look_alikes_test.dart`) asserting:
  - no key maps to itself;
  - no key has duplicate variants;
  - every generated candidate passes the kanji shape check for a one-character
    answer.
- Update the table comment to describe the full-JMdict guard and the
  search-only exception.

### 3. Close single-kanji coverage

- Bring every supported table key to at least three validator-shaped variants,
  starting with the high-frequency single-kanji keys.
- Audit entries after homophone rejection; a key expected to work offline should
  still fill three Decoys when one candidate is a real same-Reading word.
- Remove keys from the offline table if we are not willing to curate enough
  valid variants; unmatched keys continue through the LLM upgrade path.
- Measure coverage in the table test: number of keys with at least three
  validator-shaped candidates before and after the change.

### 4. Verify the pipeline end to end

- Offline `FillDecoyPools` rejects every real same-Reading word from full
  JMdict and fills from remaining valid look-alikes.
- `UpgradeDecoyPools` applies the same guard before replacing an offline pool
  with LLM candidates.
- Missing or old packs surface as dictionary-not-ready and retry; they never
  bypass validation.
- Run `flutter analyze` and the dictionary, decoy, and full test suites.

## Acceptance criteria

- No look-alike candidate that is a real same-Reading word or non-search-only
  JMdict spelling can be stored as a Decoy.
- `至る → 到る`, `暗い → 闇い`, `蒸気 → 蒸汽`, `少々 → 小々`,
  `少女 → 小女`, `反映 → 反英`, `支店 → 支点`, `気圧 → 汽圧`, and
  `人生 → 人性` are rejected by the real dictionary guard.
- Search-only `sK` forms are excluded from the validity guard.
- The table has no self-mappings, duplicates, or kana-only variants.
- Every supported single-kanji table key produces at least three
  validator-shaped candidates.
- A new Dictionary Pack version is published and old packs are replaced.

## Out of scope

- Native-speaker semantic review of every visual pairing.
- Web lookup or provider tool calling in LLM kanji generation.
- Changing the LLM prompt beyond keeping the existing local-candidate hints.
