# Narai audit: validated findings and fix plan

Date: 2026-12-20
Scope: whole repository, validated against source, tests, PRD and generated Android manifests.
Result: 20 findings reviewed — 15 confirmed, 4 need qualification, 1 rejected.
Implementation: 2026-12-22 — must-fix items #1, #2, #3, #5, #6, #7 fixed in `5a20edb`; confirmed defects/risks #8, #9, #10, #11, #12, #13, #14, #16, #17, #20 implemented in the working tree.

## Status summary

- **Rejected:** #4 (`POST_NOTIFICATIONS` manifest entry)
- **Confirmed must fix (implemented in `5a20edb`):** #1, #2, #3, #5, #6, #7
- **Confirmed real defects/risks (implemented):** #8, #9, #10, #11, #12, #13, #14, #16, #17, #20
- **Product decision required (open):** #15
- **Benchmark before changing (open):** #18
- **Missing MVP feature (open):** #19

## Must fix

1. **Disabled Card directions still appear in reviews** — **Fixed (`5a20edb`)**
   - **Paths:** `lib/features/review/data/study_repository.dart:40-110`, `lib/features/deck/data/deck_repository.dart:95-103`, `lib/features/note/data/entry_repository.dart:170-207`
   - **What this is:** Deck settings let the user turn Card directions off, but existing Cards are still stored.
   - **Problem:** Only new and edited Entries check `deck.isEnabled`. Due queries and due counts ignore the setting. Reviewed Cards whose direction disappears after an edit are kept and never filtered, and the unlock check still counts obsolete recognition Cards.
   - **Fix:** Filter review queries, counts and unlock checks by the Deck's enabled directions. Keep history by hiding disabled Cards instead of deleting reviewed ones. Add a regression test with existing Cards.
   - **Implemented:** Due Card queries, `dueCount`, `cardsForEntry` unlock checks and `BuildSession` counts filter on the Deck's enabled directions; reviewed Cards remain stored and hidden instead of deleted. Covered in `study_repository_test.dart`.
   - **If skipped:** The direction setting looks applied but does nothing for Cards the user already has.

2. **Restored backups lose the local retry queue** — **Fixed (`5a20edb`)**
   - **Paths:** `lib/features/settings/data/database_backup.dart:15-31,105-126`
   - **What this is:** `generation_jobs` (the saved queue that retries unfinished Decoy Pools) is left out of backups.
   - **Problem:** Local fill retries only read `generation_jobs`. After restore, a pending or failed pool has no local retry job. Manual Entry/Deck regeneration can recover some pools, and LLM upgrades can recover eligible fallback/kanji pools, but pending Reading pools and offline fallback pools have no automatic repair path.
   - **Fix:** Include `generation_jobs` in backup/restore order, or rebuild jobs for every non-ready pool during import. Update tests that currently expect the table to be excluded.
   - **Implemented:** `generation_jobs` is included in backup/restore. Older backups without the table still import and get retry jobs rebuilt for pending and failed pools. Covered in `database_backup_test.dart` and the device backup integration test.
   - **If skipped:** Restoring a backup can leave Cards stranded until the user manually regenerates them.

3. **Changing an LLM provider's endpoint keeps old AI consent** — **Fixed (`5a20edb`)**
   - **Paths:** `lib/features/llm/presentation/llm_provider_form_screen.dart:50-68,92-103,161-186`
   - **What this is:** AI consent (permission to send words and Glosses to one provider) is stored per provider row.
   - **Problem:** Editing a consented provider keeps `_consented = true`. If the user changes provider type or custom base URL and saves, the old consent remains. Returning from the form starts an AI upgrade immediately, so words and Glosses can go to a new host without a new notice.
   - **Fix:** Reset consent to false whenever provider type or effective base URL changes, and require confirmation on save or test. Add a widget/repository test for this path.
   - **Implemented:** Consent records the provider type and effective base URL; changing either resets it, and save/test confirm again before sending data. Label-only edits keep consent. Covered by widget tests in `llm_providers_screen_test.dart`.
   - **If skipped:** A privacy permission can be bypassed by editing a provider.

4. **REJECTED — Android 13+ notification permission is not missing**
   - **Evidence:** `flutter_local_notifications-22.3.3/android/src/main/AndroidManifest.xml:4` declares `android.permission.POST_NOTIFICATIONS`. Android manifest merging includes it in the app. The generated release manifest contains it at `build/app/intermediates/merged_manifests/release/processReleaseManifest/AndroidManifest.xml:48`.
   - **Action:** Do not implement the manifest change. Diagnose any real notification failure elsewhere.

5. **Turning on reminders with nothing due never asks permission** — **Fixed (`5a20edb`)**
   - **Paths:** `lib/features/settings/domain/reminder.dart:23-36`, `lib/features/deck/presentation/deck_settings_screen.dart:125-131`, `lib/main.dart:123-125`
   - **What this is:** Permission is requested only when Deck settings calls `sync` with `requestPermission: true`.
   - **Problem:** `sync` returns early when no Cards are due by the next reminder time, before `ensurePermission`. Creating a Deck and enabling reminders before adding words saves the setting without requesting permission. Later startup calls `sync` with `requestPermission: false` and schedules nothing unless the user reopens Deck settings while Cards are due.
   - **Fix:** Request permission when the user turns reminders on, regardless of the due count. Then schedule only if Cards are due. Add a fake-scheduler test for this order.
   - **Implemented:** `ReminderService.sync` requests/checks permission before counting due Cards, then schedules only when at least one is due. Covered with an ordered fake-scheduler test in `reminder_test.dart`.
   - **If skipped:** The reminder switch can be on while no reminder will ever fire.

6. **Manually editing a Decoy Pool can store a valid second answer** — **Fixed (`5a20edb`)**
   - **Paths:** `lib/features/decoy/domain/edit_decoy_pool.dart:15-27`
   - **What this is:** Saving a manually edited pool validates script, length and overlap, then writes it as `manual`.
   - **Problem:** It passes no forbidden-word guard. Editing the kanji pool for 至る can accept 到る; editing the Reading pool for 今日 can accept こんにち. The pool becomes ready and Review offers two correct answers.
   - **Fix:** Give `EditDecoyPool` the same Dictionary Pack guard as `FillDecoyPools` (same-reading headwords and other readings of the same spelling), and filter or reject those values before saving. Add tests for both cases.
   - **Implemented:** Shared `DecoyGuard` applies the Dictionary Pack forbidden-word guard to manual edits via `EditDecoyPool`, wired to `ReadingSource` in DI. Covered for 至る→到る and 今日→こんにち in `edit_decoy_pool_test.dart`.
   - **If skipped:** A core invariant is broken: a valid answer can be marked wrong.

7. **Editing Reading or kanji leaves prompt-dependent pools stale** — **Fixed (`5a20edb`)**
   - **Paths:** `lib/features/note/application/edit_entry.dart:88-94`, `lib/features/note/presentation/providers.dart:48-57`, `lib/features/decoy/domain/fill_decoy_pools.dart:155-215`
   - **What this is:** Editing an Entry regenerates only pools for answer sides whose own value changed.
   - **Problem:** Some pools depend on the prompt side. Gloss pools depend on Reading for homophones, Reading pools depend on the kanji's other readings, and kanji pools depend on Reading homophones. Example: Entry A has reading typo かえり and Gloss pulang; Entry B is 変える (かえる) with Gloss mengubah. Fixing A's Reading to かえる regenerates only A's Reading pool, leaving mengubah in A's Gloss pool. On A's Reading → Gloss card, both pulang and mengubah are valid.
   - **Fix:** When kanji or Reading changes, regenerate or revalidate every affected pool (kanji, Reading and Gloss), not just the matching answer side. Add an edit regression test.
   - **Implemented:** A kanji or Reading edit marks every answer face of the Entry stale so kanji, Reading and Gloss pools regenerate; covered in `edit_entry_test.dart` and the stale-Gloss regression in `fill_decoy_pools_test.dart`.
   - **If skipped:** Editing a word can create defensible wrong answers.

## Confirmed defects and risks

8. **Backup validation accepts wrong column types and bad enum values**
   - **Paths:** `lib/features/settings/data/database_backup.dart:129-149`, `lib/features/deck/data/deck_repository.dart:106-111`
   - **What this is:** Import checks only that each value is a string, number or boolean, not that it matches its column.
   - **Problem:** SQLite accepts mismatched types. A backup with `decks.meaning_lang = "fr"` imports successfully, then `GlossLanguage.values.byName` throws whenever the Deck list loads. Wrong-typed integer columns similarly break Drift reads.
   - **Fix:** Validate each column's expected type and allowed enum values before the transaction, or insert through typed Drift companions instead of raw SQL. Add tests for a bad enum and a wrong-typed integer.
   - **Implemented:** Import validates every row against Drift column types, nullability, enum values and JSON lists before the transaction; covered for a bad `meaning_lang` enum and a wrong-typed integer.
   - **If skipped:** A malformed backup reports success and then breaks the UI.

9. **LLM and dictionary HTTP calls have no response timeout**
   - **Paths:** `lib/features/llm/data/llm_adapters.dart:32-42`, `lib/features/dictionary/data/dictionary_downloader.dart:113-136,171-177`, `lib/features/dictionary/data/dictionary_service.dart:219-232`
   - **What this is:** `connectionTimeout` bounds only opening the connection, not waiting for the response or body.
   - **Problem:** A server that accepts a connection and then stalls hangs the call indefinitely. Suggest stays disabled, `UpgradeDecoyPools._running` never clears, and dictionary refresh keeps `_updating` true with a frozen progress bar.
   - **Fix:** Add request/response/stream timeouts, map them to normal network/download failures, and abort the client. Add stalled-transport and stalled-server tests.
   - **Implemented:** LLM, manifest and pack HTTP calls have request/response/stream timeouts that abort the client and map to network/download failures; stalled-header and stalled-body tests cover both.
   - **If skipped:** A bad network state requires killing the app.

10. **Reminder counts ignore review eligibility rules**
    - **Paths:** `lib/features/settings/domain/reminder.dart:31-35`, `lib/features/review/data/study_repository.dart:88-110`
    - **What this is:** `study.dueCount` counts raw due Cards with a ready pool.
    - **Problem:** It ignores enabled directions, unlock stability and daily limits. A locked Gloss → kanji Card can be counted while the Deck list and Review screen both report nothing is due.
    - **Fix:** Reuse the eligibility count used by the Deck list (`BuildSession.count` with `AppSettings` and the daily new allowance) for reminders, and pass settings into `ReminderService.sync`.
    - **Implemented:** Reminders use the shared eligible-Card count with enabled directions, unlock stability, daily review cap and new-Entry allowance; covered with locked, capped and fresh-Card tests.
    - **If skipped:** Reminders can point users to an empty session or show the wrong count.

11. **Every review says “Choose the correct meaning”**
    - **Paths:** `lib/features/review/presentation/review_screen.dart:392-398`, `lib/core/l10n/app_en.arb:44`
    - **What this is:** The instruction above the options is one fixed string.
    - **Problem:** Cards whose answer is a Reading or kanji still show the meaning instruction: four of the six directions.
    - **Fix:** Pick a localized prompt per answer side (“Choose the correct meaning / reading / kanji”), or use a neutral “Choose the correct answer”. Add tests for a non-meaning direction in both locales.
    - **Implemented:** The answer prompt follows the answer Face with English and Indonesian strings for meaning, reading and kanji; covered in both locales.
    - **If skipped:** Most directions show the wrong instruction.

12. **Katakana Reading decoys can contain hiragana っ**
    - **Paths:** `lib/features/decoy/domain/reading_mutator.dart:54-70`, `lib/features/decoy/domain/decoy_validator.dart:56-68`
    - **What this is:** The Reading mutator inserts small っ, and the validator only checks that text is kana of either script.
    - **Problem:** For katakana words the mutator inserts hiragana `っ`, and the validator accepts mixed script. Verified output: `パン -> [ハン, バン, っパン]`, `シソ -> [ジソ, シゾ, っシソ]`, `アニメ -> [アーニメ, アっニメ, アニっメ]`. Manual mixed-script readings pass too.
    - **Fix:** Use `っ` or `ッ` based on the word's script in the mutator, and reject mixed hiragana/katakana in the validator for Reading answers. Add katakana tests.
    - **Implemented:** Katakana mutations insert `ッ`; Reading validation requires the answer's script and rejects mixed kana, with mutator, validator and fill tests.
    - **If skipped:** Common katakana words get visibly wrong-script options.

13. **Suggest with AI shows an example sentence and translation, but Save drops them**
    - **Paths:** `lib/features/note/presentation/insert_screen.dart:243-255,270-283`, `lib/features/note/application/insert_entry.dart:37-75`, `lib/features/note/domain/entry.dart:15-17`
    - **What this is:** Accepting a suggestion copies only the Gloss and meaning Decoys.
    - **Problem:** The screen shows furigana, the example sentence and its translation, but Insert has no example fields and `InsertEntry` has no example parameters. Saved Entries have empty `exampleJa` and `exampleTr`. No later background example enrichment exists.
    - **Fix:** Keep the accepted example and translation, pass them through `InsertEntry` into `Entry`, and add a widget test that saves after accepting and checks the stored values.
    - **Implemented:** Accepting a suggestion keeps its example and translation through Save into the stored Entry; covered by widget and InsertEntry tests.
    - **If skipped:** Users see content from the AI result that is silently lost.

14. **Editing an Entry does not schedule the LLM Decoy upgrade**
    - **Paths:** `lib/features/note/presentation/providers.dart:48-74`, `lib/features/note/presentation/edit_entry_screen.dart:182-199`
    - **What this is:** Saving an edit or regenerating one pool runs only local filling; other callers also start the LLM upgrade.
    - **Problem:** If the old pool came from the LLM, local regeneration replaces it with fallback or pending Decoys and does not schedule an upgrade. It can still be upgraded later by another trigger or an existing timed retry, but not by the edit itself.
    - **Fix:** Call `unawaited(upgrade.run(now))` after local fill in both the edit callback and `_regeneratePool`, matching `DeckScreen`. Add a test with a fake upgrade client.
    - **Implemented:** Saving an edit and regenerating a pool both schedule the LLM upgrade; covered with a fake client in edit-screen widget tests.
    - **If skipped:** Editing a word can silently downgrade its Decoys until another trigger runs.

15. **PRODUCT DECISION — Editing a suspended leech leaves its lapse count over threshold**
    - **Paths:** `lib/features/review/data/review_repository.dart:42-46,174-177`
    - **What this is:** `unsuspendForEntry` clears only `suspended`; `lapses` remains at or above the threshold.
    - **Behavior:** After editing a leech (a Card suspended for too many lapses), the next wrong answer immediately suspends it again, and the same-session requeue logic skips it.
    - **Qualification:** The PRD says the user can unsuspend after editing, but does not say lapses must reset. If `lapses` is a lifetime count, this may be intentional.
    - **Decision needed:** Decide whether unsuspend means a clean retry. If yes, reset `lapses` when clearing suspension and test one wrong answer after an edit. If no, document the behavior.

16. **Restoring a backup can race a background LLM upgrade and overwrite restored pools**
    - **Paths:** `lib/features/settings/presentation/settings_screen.dart:127-138`, `lib/main.dart:81-94`, `lib/features/decoy/domain/upgrade_decoy_pools.dart:101-234`, `lib/features/decoy/data/decoy_repository.dart:33-80`
    - **What this is:** A network upgrade holds old Entry ids and pool sources while import replaces database rows.
    - **Problem:** Backups preserve numeric ids. A slow upgrade response can arrive after import; `savePool` finds the restored Entry with the same id and matching fallback/dictionary source, then saves old-word Decoys onto it. There is no target-pool-id, Entry-content or database-generation check. Confirmed by code path, not reproduced in a concurrency test.
    - **Fix:** Serialize import with background writes, or add a data-generation check so a job cannot save after the database was replaced. Stop or invalidate running jobs on import. Add a slow-client regression test.
    - **Implemented:** Import bumps the database generation; background fill/upgrade jobs stop and repository writes reject stale generations. Covered by a slow-client restore test.
    - **If skipped:** A restore can silently put wrong options on restored words.

17. **Restoring a backup does not resync the daily reminder**
    - **Paths:** `lib/features/settings/presentation/settings_screen.dart:127-138`
    - **What this is:** Import replaces settings and reloads the screen, but never calls the reminder service.
    - **Problem:** If the backup disables reminders or changes their time, the old scheduled notification stays until the next review, restart or settings save. If it enables reminders, none is scheduled until then.
    - **Fix:** After import, load the restored settings and call `reminderService.sync(...)`, or cancel when disabled. Add a fake reminder test for import.
    - **Implemented:** Settings import reloads the restored settings and syncs the reminder service; fake-scheduler tests cover both enabling and disabling reminders.
    - **If skipped:** A restored backup can leave ghost reminders at the wrong time.

18. **BENCHMARK — Deck list and Entry screen do extra queries that grow with the library**
    - **Paths:** `lib/features/deck/data/deck_repository.dart:67-82`, `lib/features/review/domain/build_session.dart:86-102,129-153`, `lib/features/note/data/entry_repository.dart:212-225`
    - **What this is:** Counting due Cards loads all due Cards and can call `cardsForEntry` once per Entry to test unlocking. The Entry screen selects every Card and pool across all Decks, then filters in memory. It loads failed jobs only, not all jobs.
    - **Problem:** Query count grows with the number of Entries. A 1,000-Entry Deck list can issue hundreds to about 1,000 extra queries plus all due rows. This is a code-level concern, not a measured slowdown.
    - **Fix:** Benchmark with about 1,000 Entries first. If slow, load sibling Cards once per count (or compute unlock in the due query) and scope Entry-screen Card/pool/job queries to the Deck's Entry ids.
    - **If skipped:** Startup and navigation may become sluggish as the collection grows.

19. **MISSING MVP FEATURE — “I guessed” exists in the data model but no UI calls it**
    - **Paths:** `lib/features/review/presentation/review_screen.dart:135-154,390-450`, `lib/features/review/domain/session.dart:161-189`
    - **What this is:** The PRD includes “I guessed” after a correct answer; `ReviewSession`, `SubmitAnswer` and `review_logs` already accept `guessed`.
    - **Problem:** The screen submits immediately and never passes `guessed: true`. After a correct choice only Undo and Next appear, so the stored flag is always false. This is a missing feature, not a regression.
    - **Fix:** Add an “I guessed” action after a correct answer that records the answer as Again (or amends the just-saved Review to guessed/Again and requeues it), then add a widget test.
    - **If skipped:** A required grading path is unreachable and its data is always empty.

20. **The “Suggestions” task route is dead**
    - **Paths:** `lib/features/llm/domain/llm.dart:2`, `lib/features/llm/presentation/llm_routes_screen.dart:51-59`, `lib/features/llm/presentation/labels.dart:4-9`
    - **What this is:** Task routing shows a row for `LlmTask.suggest`.
    - **Problem:** No request uses `LlmTask.suggest`; Suggest with AI uses `LlmTask.enrich`, so a provider/model chosen for Suggestions never applies.
    - **Fix:** Remove `suggest` and its labels/route row, or route the Suggest action through it if intended. Add a test that the displayed tasks match the tasks used.
    - **Implemented:** Removed the unused `suggest` task, labels and route row; a route-screen test checks the displayed tasks match `LlmTask.values`.
    - **If skipped:** Users can configure a setting that does nothing.

## Suggested implementation order

1. Fix the six must-fix items: #1, #2, #3, #5, #6, #7. — **Done (`5a20edb`)**
2. Decide #15 before touching lapse handling, and decide the intended behavior for the dead #20 route.
3. Fix backup safety items: #8, #16, #17.
4. Fix network and UX defects: #9, #10, #11, #12, #13, #14.
5. Benchmark #18 before optimizing it.
6. Track #19 as an MVP feature task.

## Verification already run

- `flutter test`: 341 passed.
- `flutter analyze`: no issues.
- Direct check of `ReadingMutator` + `DecoyValidator` against current code confirmed the katakana mixed-script output.
- Checked generated Android release manifest; `POST_NOTIFICATIONS` is present through plugin manifest merging, so finding #4 is rejected.

## Implementation verification (2026-12-22)

- Confirmed defects/risks implemented: `flutter test` 373 passed; `flutter analyze` no issues.
- Must-fix verification: `flutter test` 354 passed (13 new regression tests for must-fix items).
- Integration suite on Pixel 7 Pro (Android 17, wireless debugging): 6 passed, covering backup restore (including `generation_jobs`), insert flow, theme persistence, AI suggestion, review session and undo.
- Integration test fixes for current UI/backup shape committed in `fe70c55`; plan file committed in `6cf2cb4`.

## Not checked

- No iOS device run.
- No real notification, timezone or live LLM/dictionary-host test.
- No benchmark for finding #18.
- Slow-client backup restore regression test covers finding #16; no live network timeout test against a real provider.
