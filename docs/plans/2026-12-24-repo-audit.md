# Narai repo audit

Date: 2026-12-24
Scope: whole repository at `c1b22c6`.
Status: all 20 findings are fixed in code as of `0679e37`; see [Resolution](#resolution) for
what is still open. The findings below describe the code as audited.
Earlier audit (2026-12-20): implemented and removed; last version at `0679e37:docs/plans/narai-audit-validation-plan.md`.

**Assumed load:** one person per phone, up to about 1,000 words, no server.
Version 0.1.0 is public, so real users may have real data.

**Verdict at audit time:** well tested and cleanly built, but not ready for the next release.
Fix 1 first, then 2, 3 and 4.

**Evidence:** findings marked "Reproduced" were run in a scratch copy, and
finding 1 was confirmed from the code and the release tag. The rest come from
reading the code and, where linked, official docs.

## Resolution

| Findings | Fixed in |
|---|---|
| 1–8 | `492e25b` |
| 9–17 | `e608b0b` (the token limits in 11 were raised in `492e25b`) |
| 18, 19 | `294ec61` |
| 20 | `0679e37` |

`0679e37` also fixes two problems found while reviewing 18 and 19: a double tap
on Next could submit a card twice, and old decoys could be saved back after an edit.

At `0679e37`, `flutter test` passes (435 tests) and `flutter analyze` is clean. The
fixes were not tried on a phone or against live AI services.

**Still open:**

- **Finding 7:** back up the release key and its password. Tell 0.1.0 users to
  export, uninstall, install the new version and import.
- **Finding 20:** build and publish a new dictionary pack; downloads stay the same size until then.
- **iOS privacy policy:** it says uninstalling removes all data, but API keys can
  stay in the Keychain. Correct it before an iOS release.
- **Not rechecked:** unused database columns.
- **From the earlier audit, missing MVP feature (#19):** the PRD's "I guessed" action
  after a correct answer. The review code accepts `guessed`, but no screen sends it.
- **From the earlier audit, benchmark first (#18):** the deck list runs one query per
  entry to count due cards, and the entry list loads cards from every deck. Measure
  with about 1,000 entries before changing it.
- **Not reproduced:** a double tap on the next-round button may briefly show the
  finished screen.

## Must fix

1. **Backups stop working after an app update** (`lib/features/settings/data/database_backup.dart:89`)
   - **What this is:** Users can save their data to a file and load it back later.
   - **Problem:** Import only accepts a file with the exact same database version. The public 0.1.0 writes version 6, and `main` is version 7. The next release will refuse every 0.1.0 backup.
   - **Confirmed:** by the version check, the `0.1.0` tag's schema version, and the existing test that refuses a mismatched version.
   - **Fix:** Accept older versions and fill in missing columns with their defaults. From 6 to 7 that is only `cards.revisit_pending = 0`. Add a test with a version 6 file.
   - **If we skip it:** Someone who changes phones after an update loses all words and history.

2. **Review becomes extremely slow in a big deck** (`lib/features/review/domain/build_session.dart:61`, `lib/features/review/data/study_repository.dart:65`)
   - **What this is:** The app looks for the next card to show.
   - **Problem:** It picks one random card, checks it, and tries again if it is not allowed. Each try sorts all due cards again. After the daily limit of 20 new words, every unseen card is rejected this way.
   - **Reproduced:** one search on a desktop, with every word unseen and the new-word limit reached:

     | Words | Time |
     |---|---|
     | 250 | 2.1 s |
     | 500 | 6.4 s |
     | 1,000 | 22.4 s |

   - **Fix:** Load the due cards once with `dueCards`, shuffle them, and return the first allowed one. Reuse the caches that `count` already has.
   - **If we skip it:** Users who add many words see the app freeze between cards.

3. **Loading a backup leaves old words on screen, and editing one can damage the new data** (`lib/features/settings/presentation/settings_screen.dart:137`)
   - **What this is:** After import, the app refreshes the settings and the deck list.
   - **Problem:** It does not refresh `entriesProvider`, `deckProvider` or the AI provider lists. A deck opened earlier still shows its old words. Entry numbers are reused, so saving an edit to old word 5 can overwrite restored word 5.
   - **Reproduced:** after importing an empty backup, the database had 0 entries and `entriesProvider` still returned 1. The overwrite follows from the code; it was not run.
   - **Fix:** Also invalidate `entriesProvider`, `deckProvider`, `llmProvidersProvider`, `llmRoutesProvider` and `providerUsageProvider`.
   - **If we skip it:** A restore looks broken, and one edit can silently replace a good word.

4. **"Regenerate decoys" can remove cards from review** (`lib/features/decoy/domain/fill_decoy_pools.dart:115`, `:179`)
   - **What this is:** This action makes new wrong options for one word or a whole deck.
   - **Problem:** It throws away the old options before it has new ones. Meaning options made by AI are also lost when the deck has too few other words. Manual sets are kept.
   - **Reproduced:** with no dictionary available, a word with three ready sets ended with three empty, pending ones.
   - **Fix:** On regenerate, if the new attempt has fewer than three options and the old set is ready, keep the old set. Edited words must still drop outdated options.
   - **If we skip it:** One tap can make a whole deck unreviewable.

5. **A fixed "problem card" is blocked again after a correct answer** (`lib/features/review/data/review_repository.dart:46`, `:175`)
   - **What this is:** A card answered wrong 8 times is paused until the user edits the word.
   - **Problem:** Editing removes the pause but keeps the count at 8. The next answer checks `lapses >= 8` and pauses it again, even if the answer is correct. The earlier audit (#15) left this open as a product choice, but only mentioned wrong answers.
   - **Reproduced:** a card with 8 lapses, unsuspended and then answered correctly, was suspended again.
   - **Fix:** Pause only when this answer is wrong. Also set `lapses` to 0 in `unsuspendForEntry` if an edit should give a fresh start.
   - **If we skip it:** Editing a problem word gives the user exactly one more try.

6. **Turning on a card direction does nothing for existing words** (`lib/features/deck/data/deck_repository.dart:95`, `lib/features/note/application/insert_entry.dart:81`)
   - **What this is:** Each deck can switch question types on and off, such as kanji → meaning.
   - **Problem:** A new word only gets cards for the types that are on at that moment. Turning on more later creates no cards.
   - **Reproduced:** a word added with one direction on still had 1 card after all six were enabled.
   - **Fix:** Always create all cards for a word. Review already hides disabled types. Add the missing cards for existing words when deck settings are saved.
   - **If we skip it:** The switch looks on, but those questions never appear.

7. **The public app is signed with a debug key** (`android/app/build.gradle.kts`, release block)
   - **What this is:** Android uses a signing key to decide whether an update is genuine.
   - **Problem:** The 0.1.0 build config uses the debug key from one computer. A build from another computer cannot update the app, and Google Play rejects debug-signed apps.
   - **Fix:** Create a release key, keep it out of git and back it up. Existing users must export, reinstall and import, so ship finding 1 first.
   - **If we skip it:** Losing that computer means no user can update without uninstalling.

8. **Some AI defaults no longer match the services** (`lib/features/llm/domain/llm.dart:25`, `:33`; `lib/features/llm/data/llm_adapters.dart:168`, `:246`)
   - **What this is:** The app suggests a model name for each AI service.
   - **Problem:** Anthropic retired Claude 3.5 Haiku on 2026-02-19, so that default should fail. Google now sends `gemini-2.5-flash` requests to another model. The app also always sends `temperature: 0`, which Claude 4.7 and later reject, and `max_tokens`, which some OpenAI reasoning models reject.
   - **Fix:** Update the two default names. Stop sending `temperature` to Anthropic, and use `max_completion_tokens` for OpenAI only.
   - **If we skip it:** A new Anthropic user pastes a valid key and gets an error.
   - **Sources:** [Anthropic](https://platform.claude.com/docs/en/about-claude/model-deprecations), [Gemini](https://aistudio.google.com/docs/deprecations), [OpenAI](https://developers.openai.com/api/reference/resources/chat).

## Should fix

9. **A rejected decoy edit is dropped without a message** (`lib/features/decoy/domain/edit_decoy_pool.dart:31`, `lib/features/note/presentation/edit_entry_screen.dart:211`)
   - **What this is:** Users can type their own wrong options.
   - **Problem:** Options that are too close to the answer are removed silently. The set drops below three, the card leaves review, and the screen closes as if all was well.
   - **Reproduced:** changing one option to "kucingan" for "kucing" left two options, a pending set and no retry job.
   - **Fix:** Return the rejected options, and keep the screen open with a message.
   - **If we skip it:** Cards vanish and users do not know why.

10. **Daily reminders can stop for good** (`lib/features/settings/domain/reminder.dart:46`)
    - **What this is:** The app plans a daily notification when cards are due.
    - **Problem:** It only looks at the next reminder time. If nothing is due by 08:00 tomorrow but cards are due that evening, it plans nothing. It checks again only when the app is used.
    - **Fix:** Try the next several days and schedule the first one that has due cards.
    - **If we skip it:** The reminder fails for the people who need it: those who stopped opening the app.

11. **The AI safety check can be skipped silently** (`lib/features/decoy/domain/upgrade_decoy_pools.dart:343`, `lib/features/llm/domain/llm_service.dart:183`)
    - **What this is:** A second AI call checks that no wrong option is actually correct.
    - **Problem:** It allows only 300 tokens (small pieces of text) for up to 20 words. DeepSeek, the default service, now "thinks" first by default, and that can use up the limit. An empty or cut-off reply is treated as "no problems". The connection test allows only 16 tokens, so a good key can look broken. Not tested against a live service.
    - **Fix:** Raise both limits. `enrich.dart` already uses 4096 for this reason.
    - **If we skip it:** Users can be marked wrong for a correct answer.
    - **Source:** [DeepSeek](https://api-docs.deepseek.com/quick_start/pricing).

12. **The deck list shows too many due cards** (`lib/features/deck/data/deck_repository.dart:76`, `lib/features/review/domain/session.dart:486`)
    - **What this is:** The deck list and the reminder both show how many cards are due.
    - **Problem:** They ignore how many new words are still allowed today.
    - **Reproduced:** with 100 new words, the list said 200 and the session said 40.
    - **Fix:** Pass the remaining allowance as `newEntryLimit` in both places. `ReviewSession` already does this.
    - **If we skip it:** The count looks impossible and never matches the session.

13. **The daily cost limit can be wrong or never trigger** (`lib/features/llm/domain/llm.dart:307`)
    - **What this is:** Users can set a daily limit in dollars.
    - **Problem:** Custom services have a price of 0, so their limit never triggers. Other services use one fixed price, even if the user picks a more expensive model. DeepSeek output is set at $0.42 per million tokens, but its page now says $0.60 to $1.20.
    - **Fix:** Hide the dollar limit for custom services and keep the token limit. Update the prices, and label the cost as an estimate for the default model.
    - **If we skip it:** Users trust a spending limit that does not protect them.

14. **Crash reports can contain the user's words** (`lib/core/diagnostics/crash_reporting.dart:25`)
    - **What this is:** Release builds can send crash reports to Sentry. The privacy policy says they never contain words or meanings.
    - **Problem:** The cleanup keeps the error text. SQLite error text includes the saved values, so a "disk full" error while saving decoys can send them.
    - **Fix:** Clear each exception's `value` in `scrubCrashEvent`, keeping its type and stack trace. Extend the existing test.
    - **If we skip it:** The app can break its own privacy promise.

15. **AI work can run twice and cost twice** (`lib/main.dart:76`, `lib/core/di/providers.dart:90`)
    - **What this is:** A background job asks the AI for better decoys.
    - **Problem:** The app creates two copies of this job, each with its own "already running" flag. Adding a word during startup work can send the same batch twice.
    - **Reproduced:** two copies made 4 calls for one word; one copy made 2.
    - **Fix:** Create it once in `openAppServices` and pass that copy to the provider.
    - **If we skip it:** Users sometimes pay double.

16. **API keys can be sent without encryption** (`lib/features/llm/data/llm_adapters.dart:134`)
    - **What this is:** Users can enter their own AI service address.
    - **Problem:** An `http://` address is accepted, so the key and words travel as readable text. The privacy policy promises HTTPS.
    - **Fix:** When saving, require `https://`, except for localhost and private network addresses. Correct the policy for that exception.
    - **If we skip it:** One typing mistake can expose a paid key on public Wi-Fi.

17. **Saving a word gets slower as the deck grows** (`lib/features/note/presentation/providers.dart:29`)
    - **What this is:** After each save, the app retries every unfinished decoy set, and the user waits for it.
    - **Problem:** Many kanji are not in the small look-alike table, so without an AI key those sets never finish.
    - **Reproduced:** the retry took 0.6 s with 250 unfinished words, 0.8 s with 500 and 1.3 s with 1,000, on a desktop. A phone will likely be slower.
    - **Fix:** Retry only meaning sets in the same deck, since a new word can only help those. Do not make the save wait for it.
    - **If we skip it:** Adding words becomes annoying for the most active users.

## Nice to have

18. **A fast double tap on an answer shows an error** (`lib/features/review/presentation/review_screen.dart:276`)
    - **What this is:** Answer buttons should lock while an answer is saved.
    - **Problem:** `submitting` is always `false`, so a second tap reaches the session, which throws. The user sees a loading error, though the answer was saved.
    - **Fix:** Ignore taps while a save is running.
    - **If we skip it:** Users sometimes see a false error.

19. **Regenerating one decoy set erases typing in the others** (`lib/features/note/presentation/edit_entry_screen.dart:247`)
    - **What this is:** The edit screen has a regenerate button for each answer type.
    - **Problem:** It reloads all the decoy fields. Unsaved meaning options disappear when you regenerate the kanji ones.
    - **Fix:** Reload only the set that was regenerated.
    - **If we skip it:** Users sometimes type the same thing twice.

20. **Unused code and outdated docs** (`tool/dictionary_builder.dart:167`, `lib/features/review/domain/session.dart:515`, `lib/features/review/data/study_repository.dart:91`, `README.md`)
    - **What this is:** Some code is only used by tests, and the README describes an older version.
    - **Problem:** The dictionary includes a `words_fts` search index that the app never uses, inside a 25 MB download. `studyDayEnd` and `StudyRepository.dueCount` have no app callers. The README says decoy generation is still to come.
    - **Fix:** Delete all three with their tests, and update the README.
    - **If we skip it:** Downloads stay larger than needed, and new developers get wrong information.

Three smaller ones were left out: unused database columns, unscoped entry-list
queries, and an iOS uninstall detail in the privacy policy.

**Lean:** about -45 lines, -0 dependencies possible.

## Verification at audit time

- `flutter test`: 409 passed.
- `flutter analyze`: no issues.
- Reproductions ran in a scratch copy with throwaway tests that are not in this repo.

## Not checked

- **Devices:** the app was not run on a phone, so timings are from a desktop. Integration tests, real notifications and iOS builds were not run.
- **AI services:** no live AI calls. Findings 8 and 11 rely on official docs and the code.
- **Release signing:** the 0.1.0 build config was read, but the APK's signature was not inspected.
- **Code only skimmed or skipped:** theme and layout code, translations, generated files, and the AI routing screen.
