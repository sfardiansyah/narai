# PRD — AI Decoy Flashcard App (Flutter)

Dec 9, 2026 · @Syahrul Ardiansyah

## Overview

The app is a cross-platform Flutter flashcard app for Japanese vocabulary. Like Anki, it schedules reviews with spaced repetition (FSRS). Unlike Anki, every review is a 4-option multiple-choice question whose 3 wrong options (decoys) are generated with AI when the entry is added, in the style of JLPT questions.

**Problem.** Self-graded recall depends on the learner being honest, and typing answers is slow on a phone. The JLPT tests recognition among confusable options: similar-looking kanji, voiced vs unvoiced sounds, long vs short vowels. Apps that take decoys at random from the deck make questions too easy.

**Goals**

- Review each word in 6 directions across kanji, reading and meaning.
- Show decoys that are plausible, JLPT-style, and never a second correct answer.
- Show meanings in the learner's own language, not only English.
- Keep reviewing fully offline; use AI only when entries are added.
- Let users bring their own LLM API key from one of several providers.

**Success metrics (proposed targets)**

- At least 95% of decoy pools never get a "bad decoy" report.
- Decoys are ready within 10 s of saving an entry when online.
- AI cost stays under USD 1 per 10,000 words on the default provider.

## Users and scope

The main users are JLPT learners (N5 to N1) whose first language is not English, starting with Indonesian speakers. English speakers are a secondary audience.

**In scope for v1**

- Decks, notes, and 6 card directions per note
- JLPT-style decoys from local rules and LLMs
- FSRS scheduling with ratings based on response time
- Meanings in the deck's chosen language
- API keys for several LLM providers, brought by the user
- Offline reviews and a JMdict dictionary downloaded on first launch
- iOS and Android
- Public release on the App Store and Google Play

**Non-goals for v1**

- Accounts, cloud sync, a shared deck marketplace and hosted AI (an app-provided key, which needs a backend)
- Study languages other than Japanese
- Running the LLM on the device (deferred; API models chosen instead)
- Capturing words from other apps, Anki .apkg import, audio and text-to-speech (later phases)

## Core concepts

One note (a word) produces 6 cards (directions), and each card draws its options from one of 3 decoy pools on that note.

- **Deck:** a set of notes, with a meaning language (for example `id`) and the directions it uses.
- **Note:** one word with three fields (kanji, reading, meaning), plus part of speech and an example sentence.
- **Card:** one direction of a note, with its own SRS state.
- **Decoy pool:** 3 stored wrong options for one field of a note. Kanji and reading pools are the same in every language; meaning pools are stored per meaning language.

| # | Direction | Prompt (example) | Answer | Options from |
| --- | --- | --- | --- | --- |
| 1 | Kanji → reading | 経験 | けいけん | Reading pool |
| 2 | Kanji → meaning | 経験 | pengalaman | Meaning pool |
| 3 | Reading → meaning | けいけん | pengalaman | Meaning pool |
| 4 | Reading → kanji | けいけん | 経験 | Kanji pool |
| 5 | Meaning → kanji | pengalaman | 経験 | Kanji pool |
| 6 | Meaning → reading | pengalaman | けいけん | Reading pool |

**Words without kanji in normal use.** Each note has a `writing` type that decides how many cards it gets. JMdict detects it: words with no kanji form, or tagged as usually written in kana, get 2 cards instead of 6.

| Writing type | Examples | Cards | Pools |
| --- | --- | --- | --- |
| Kanji | 経験 | All 6 | Kanji, reading, meaning |
| Usually kana (no kanji form, or JMdict "uk" tag) | たくさん (沢山), よろしく | Reading → meaning, meaning → reading | Reading, meaning |
| Katakana | コンピューター, パン | Reading → meaning, meaning → reading | Reading (in katakana), meaning |

- The prompt always shows the word the way it is normally written, in hiragana or katakana.
- For usually-kana words that have a kanji form, the form is stored, and the user can turn on the kanji directions for that note (off by default).
- The user can change the detected type on the confirm screen.

## Entry creation pipeline

Saving a note never waits for the LLM. JMdict is searched locally while the user types. On the add screen, the AI runs only when the user asks for a suggested meaning. Decoy pools fill in later from a background queue.

&#91;embedded content: entry creation pipeline · 4 screen steps, 3 background steps\]

1. **Type:** the user types the word in kanji, kana or romaji. JMdict is searched locally 200 ms after typing stops (a debounce). There is no search while a Japanese IME is still composing, and results from out-of-date searches are discarded.
2. **Pick:** up to 10 candidates appear, each with kanji, reading, part of speech and English gloss. Exact matches come first, then common words. Picking one fills in the reading, part of speech and writing type.
   - With no match, the user enters the word manually. The reading is then required, and the writing type is guessed from the script.
3. **Meaning:** an empty field in the deck's language, with the English gloss shown as a hint. The user either types the meaning or taps **Suggest with AI**.
   - Suggest with AI checks the local result cache first. Only on a cache miss does it run Enrich, one LLM call returning the meaning, an example sentence with translation, and 5 meaning-decoy candidates. The suggested meaning is capped at two `;`-separated meanings and 48 characters; an oversized suggestion is rejected instead of truncated. Invalid decoy candidates are dropped individually.
4. **Decoys (optional):** a collapsed section where the user can type up to 3 meaning decoys.
5. **Save:** the note, its cards and a generation job are written at once.
6. **Background:** anything still missing (example sentence, decoys) is generated, validated and verified, and pools are set to `ready`. Notes added offline and failed jobs retry in batches.

Use cases: `SearchDictionary`, `SuggestMeaning` (Enrich), `AddNote`, `GenerateDecoys(noteId, fields, lang)`, `VerifyDecoys`.

**Dictionary download**

JMdict is not bundled in the app. On first launch the user chooses the N5–N1 or the full pack, and can switch later in Settings. The chosen pack is downloaded in the background, together with the question font (see Question font), which keeps the store download small and avoids storing the dictionary twice on Android.

- **What is downloaded:** a trimmed, read-only SQLite file holding only the fields the app uses: kanji forms, readings, part of speech, short English glosses, frequency tags and the "uk" tag. Other languages' glosses and cross-references are dropped. The FTS5 index is built in, and the file is compressed for download (estimated 12 to 25 MB).
- **How:** the file is downloaded in the background, straight into app storage. It shows progress, resumes after interruptions and can be retried. A version number and a SHA-256 checksum confirm the file is complete before use.
- **Before it finishes:** reviewing works as normal. New notes can be added by hand, with the reading required and the writing type guessed from the script. JMdict-based decoys are filled in once the dictionary is ready.
- **Updates:** the app checks a small version manifest and downloads a new dictionary only when the version changes. Notes keep their own copies of reading and meaning, so dictionary updates never change existing cards.
- **Attribution:** JMdict and font credits are shown in the About screen.

**Other entry rules**

- **Duplicates:** the app warns when a note with the same word and reading already exists in the deck.
- **Furigana:** example sentences show readings above the kanji. Enrich returns readings for the sentence, and a ruby-text widget renders them.

## Decoy generation

Each pool stores exactly 3 decoys, so every question shows 4 options. The generator produces 5 meaning candidates or per-position kanji candidates and keeps the best 3 after validation. If fewer than 3 survive, that pool stays pending or fails and is generated again. If the final kanji selection cannot cover every kanji position, the LLM upgrade fails and backs off rather than saving incomplete coverage.

| Pool | Source | JLPT-style patterns | Must never be |
| --- | --- | --- | --- |
| Reading | Local `ReadingMutator`, no AI | Voicing (けいけん / けいげん), long vs short vowel (こうこう / ここう), small っ, ゃゅょ, wrong on'yomi; for katakana words: ー, ッ, look-alikes シ/ツ and ソ/ン | The answer, or anything not in the word's own script (hiragana or katakana) |
| Kanji | Local look-alike kanji table, then LLM upgrade with alternatives per kanji position using local candidates as optional hints or generating its own; local look-alikes supplement LLM alternatives | Similar parts (経 / 軽 / 径), a same-reading kanji swapped in, made-up compounds like 表記 questions; final 3 decoys cover every kanji position and balance changes as evenly as practical | A real word with the same reading as the answer; kana changed; a final pool with an uncoverable kanji position |
| Meaning | LLM, written in the deck's language | Same part of speech, word form and length; same topic area; one or more `;`-separated senses within 48 characters, with optional short parenthetical context; decoys may have fewer senses than the answer | A synonym or another correct translation; more senses than the answer, or more than 48 characters |

**Validation (local).** Remove duplicates after normalizing, check the script, check length against the answer, and reject meaning decoys over 2 `;`-separated senses, more senses than the answer, or 48 characters. Never apply the meaning caps to a user-typed correct meaning. Use the full JMdict normal-form index to reject real same-Reading words and alternate spellings in the kanji pool. Search-only `sK` forms are not valid answers.

**Kanji LLM requests and assembly.** Requests ask for one alternative array per kanji position in order: 5 alternatives per position for 1 to 3 kanji, and 3 per position for longer entries. Kana is never sent as an editable position. Responses are assembled locally into complete spellings, preserving kana and other non-kanji characters; local look-alike alternatives are merged after the model's alternatives so they can fill missing positions or provide validation reserves. Selection is deterministic and prefers fewer total changes, then a more even spread across the final three decoys.

**Verification (LLM, meaning pool only).** Ask which options could also be a correct translation of the word. The model replies with indices only, and flagged options are dropped.

**Homophones.** Reading → meaning cards can have two right answers (かえる could be 帰る, 変える or 返る). These cards show the example sentence with the word blanked out, and meanings of known homophones are excluded from the pool.

**Without an API key.** Reading and kanji pools never need a key. Meaning decoys come from these sources, in order:

1. Decoys the user typed, saved as `source = manual`. AI never overwrites them; only regenerating that one pool in the note editor does, after a confirmation. A pool with no typed decoy left is no longer `manual`.
2. JMdict glosses, for meaning languages JMdict covers (English and a few European languages, not Indonesian). Candidates have the same part of speech and a similar frequency and gloss length, and share no content word with the answer's gloss.
3. Meanings from the user's other notes in the same language, filtered by part of speech.

A new Indonesian deck with few notes has little for source 3 to draw on, so its first cards may have weaker decoys until the user types some or adds a key.

**Precedence and status.** Sources rank manual first, then LLM, then fallback. Each pool is `pending`, `ready` or `failed`, and until it is ready its cards use the fallback sources. Each pool records the prompt version that produced it, so pools can be regenerated selectively after prompts improve; the current background decoy prompt version is `decoys-v7`. Any pool can be edited in the note editor, which makes it `manual`. When a key or consent is added later, the LLM upgrade regenerates `fallback` meaning pools and `fallback` or `dictionary` kanji pools; it never overwrites `manual` pools. Existing pools are not automatically backfilled or rewritten until that normal edit/regeneration flow.

**Bad decoy.** During review, the user can mark an option as a bad decoy. It is removed from the pool, and that pool is refilled back to 3.

## Multilingual meanings

Meanings and meaning decoys are generated directly in the deck's language. They are never translated from English, because translated decoys tend to collapse into synonyms of the answer.

- Each deck has a `meaningLang` that is separate from the app's UI language. Indonesian and English come first.
- JMdict's English gloss is used only inside the prompt, to pin down which sense of the word is meant.
- Meanings are 1 to 3 words, with any number of `;`-separated senses within 48 characters, and optional short parenthetical context. All 4 options share the answer's form; for example, Indonesian verbs keep the same affix style (*menyerah*, *memutuskan*, *melanjutkan*). Decoys may use fewer senses than the answer, never more.
- The example sentence comes with a translation into `meaningLang`.
- Changing a deck's language regenerates only its meaning pools. Kanji and reading pools stay as they are.

```json
{
  "meaning": "pengalaman",
  "meaning_decoys": ["ujian", "percobaan", "pemeriksaan", "latihan", "penelitian"],
  "example": {"ja": "仕事の経験があります。", "tr": "Saya punya pengalaman kerja."}
}
```

## Review and SRS

Reviews are scheduled with FSRS. The rating comes from whether the answer was correct and how fast it was compared with the user's own median time for that direction.

- Each review shows the answer and the 3 decoys, shuffled every time.
- The median is a rolling one over the last 50 correct answers per direction.

| Rating | When |
| --- | --- |
| Again | Wrong answer; the user taps "I guessed" after a correct one; or a very slow correct answer (over 3× the median and over 20 s) |
| Hard | Correct, slower than 1.5× the median but not very slow |
| Good | Correct, between 0.6× and 1.5× the median |
| Easy | Correct, faster than 0.6× the median; only for cards already in the review state, never on a new card's first review |

A very slow correct answer usually means the user eliminated options or guessed rather than recalled the word, so it counts as a lapse. How often this band fires is tracked in `review_logs`, so the 3× threshold can be tuned.

**Defaults before there is a median** (until a direction has 30 correct answers)

| Directions | Easy | Good | Hard | Again (very slow) |
| --- | --- | --- | --- | --- |
| Answer is a reading or kanji | ≤ 3 s | ≤ 7 s | ≤ 20 s | > 20 s |
| Answer is a meaning | ≤ 4 s | ≤ 9 s | ≤ 25 s | > 25 s |

**Timer rules**

- The timer starts once all 4 options are on screen.
- It pauses while the app is in the background.
- It caps at 60 s. A capped answer is treated as an interruption, not a lapse: it is rated Hard, not Again, and left out of the median.

**Scheduling rules**

- Each direction is scheduled independently: answering one direction of a note does not hide the others.
- Harder directions (meaning → kanji, meaning → reading) unlock only after the easier directions of that note reach a set stability.
- Every review is logged with its response time, chosen option, "I guessed" flag and rating, so the thresholds and FSRS parameters can be tuned later from real history.

**Review rounds and breaks**

Reviews are split into rounds of 7 cards by default. After each round, a recap screen appears, and the next round starts only when the user taps Next.

- Every answered card counts toward the round, including cards shown again after Again.
- Round size is adjustable in Settings.
- The recap shows correct answers out of the round size, average response time, and every card in the order it was shown during the round, whatever its rating. Each card shows its rating and the correct answer.
- The recap also shows how many cards are still due today.
- Buttons: **Next** starts the next round, and **Finish** ends the session.
- A break has no time limit. The response timer isn't running during the recap, so break time never affects ratings.
- The last round can be shorter. When no due cards remain, the final recap shows totals for the whole session.
- Directions remain independent across rounds.
- Every answer is saved as it happens, so closing the app mid-round loses nothing. The next launch starts a new round.

**Daily limits and other review rules**

- **Day boundary:** a study day starts at 4 AM local time (adjustable). Due dates and daily limits use this boundary, so late-night sessions count toward the right day.
- **Daily limits:** a "new notes per day" limit (each note adds up to 6 cards) and a daily review cap, both adjustable.
- **No undo:** an answer is final. A mis-tap is corrected by the card's next reviews.
- **Continue automatically (off by default):** a correct answer moves to the next card after 0.8 seconds. Wrong answers, and all answers with a screen reader, wait for Next.
- **Leeches:** a card with 8 lapses is flagged and suspended (threshold adjustable), and the user can unsuspend it after editing the note.
- **Editing a reviewed note:** SRS history is kept. If the meaning changes, only that note's meaning pool is regenerated.
- **Reminder:** an optional daily notification when cards are due.

## LLM providers and API keys

Users add their own API keys for one or more providers, and the app calls those providers directly from the device. DeepSeek is the default. v1, including the public release, has no app backend; a hosted AI option is a later phase.

| Provider type | API format | Notes |
| --- | --- | --- |
| DeepSeek (default) | OpenAI-compatible, base URL `https://api.deepseek.com` | Default model `deepseek-flash`. JSON mode also needs "JSON" in the prompt, and it can return empty content, so retry once |
| OpenAI | OpenAI API | User picks the model |
| Anthropic | Messages API | User picks the model; structured output through tool use or JSON instructions |
| Google Gemini | Gemini API | User picks the model |
| OpenAI-compatible (custom) | OpenAI-compatible, custom base URL | Covers OpenRouter, local servers and similar services |

**Key management**

- A Settings screen to add, edit, label and delete a provider entry: type, base URL (custom only), default model and API key.
- A "Test connection" button that sends a minimal request and shows the result.
- Keys live only in platform secure storage (Keychain on iOS, Keystore on Android) through `flutter_secure_storage`. They are never in SQLite, logs, backups or exports.

**Routing and fallback**

- Each task picks its own provider and model: "Enrich + meaning decoys" and "Verify". Verify can use a cheaper model.
- Providers are tried in the user's priority order. On an auth error, rate limit or 5xx, the next provider is tried. If none work, the job stays `pending` and retries with backoff.
- With no key at all, the app still works. Decoys come from local sources and from what the user types (see Decoy generation).

**Abstraction**

- Domain port: `LlmClient.complete(LlmRequest) → LlmResponse`, where the request has a system prompt, a user prompt, a JSON-mode flag and max tokens.
- Adapters in the data layer: `OpenAiCompatibleAdapter` (DeepSeek, OpenAI, custom), `AnthropicAdapter`, `GeminiAdapter`. Use cases depend only on the port and on prompt templates.

**Usage tracking**

- Each call records input, cached and output tokens, by provider and task.
- Settings shows estimated spend per provider.

**Spending cap**

- Each provider has a daily token or cost limit, so a retry-loop bug can't drain the user's balance. When the limit is reached, AI work stops until the next day and the user is told why; it resumes when the app is opened or a word is edited. Local decoys keep being made.
- When a key is added, the app suggests setting a spending limit on the provider's own dashboard as well.

## Token and cost efficiency

The pipeline sends the LLM only what local data can't handle, because output tokens are the main cost.

1. **Local first.** Readings come from rules; kanji decoys start from the look-alike table, checked against JMdict. The LLM handles enrichment, meaning decoys, kanji decoys and verification, using local kanji candidates as optional hints and merging local look-alike alternatives after the model's position-based response.
2. **One call per note.** Enrich runs only when the user taps Suggest with AI, and returns the meaning and meaning decoys together. Otherwise, meaning decoys are generated in background batches. Search-as-you-type uses local JMdict and costs no tokens.
3. **Tiny verifier replies.** The verifier returns indices only, for example `[2]`.
4. **Batching.** The background queue sends up to 10 notes per request, with an output ceiling of 3,200 tokens per note (at least 8,000, less where the provider allows less), and gets back a JSON object keyed by note id.
5. **Stable prompt prefix.** The static system prompt and examples come first, and per-note data comes last, so providers' prompt caching (automatic on DeepSeek) applies.
6. **Compact output.** Short keys, arrays instead of objects, no explanations, a bounded `max_tokens`, meanings of 1 to 3 words capped at 48 characters in total, and per-position kanji alternatives instead of full spellings. Thinking stays at the provider default to keep decoy quality, and its tokens count toward the ceiling.
7. **Result cache.** Results are cached by `(word, reading, lang)`, so the same word in another deck costs nothing.

## Architecture

The app uses clean architecture with feature-first folders. Dependencies point inward to a pure-Dart domain layer, so decoy sources and LLM providers can be swapped without touching review logic.

&#91;embedded content: clean architecture layers · dependencies point to Domain\]

```
lib/
  core/            # errors, Result type, DI, theme, router
  features/
    deck/          # domain / data / presentation
    note/          # notes and cards, AddNote, EditNote
    decoy/
      domain/      # DecoyGenerator, DecoyValidator, DecoyVerifier
      data/        # ReadingMutator, LookalikeKanjiGenerator, LlmMeaningGenerator
    review/
      domain/      # Scheduler, RatingPolicy, GetDueCards, SubmitAnswer
      data/        # FsrsScheduler
    dictionary/    # JMdict lookup
    llm/
      domain/      # LlmClient port, ProviderConfig
      data/        # provider adapters, secure key store, usage log
    settings/      # provider and key screens
```

| Concern | Choice |
| --- | --- |
| State and dependency injection | flutter\_riverpod |
| Local database | drift (SQLite) |
| Immutable models | freezed |
| Navigation | go\_router |
| HTTP | dio |
| API key storage | flutter\_secure\_storage |
| Scheduling | FSRS (Dart port) |
| Dictionary | JMdict as SQLite, N5–N1 or full, chosen and downloaded on first launch; question font Zen Old Mincho, downloaded with it |

## Data model

All data lives in a local SQLite database through Drift. API keys are the one exception and live in secure storage.

| Table | Key fields |
| --- | --- |
| `decks` | id, name, meaning\_lang, enabled\_directions, created\_at |
| `notes` | id, deck\_id, writing (kanji / usually\_kana / katakana), kanji (nullable), kanji\_enabled, reading, meaning, pos, example\_ja, example\_tr, created\_at |
| `cards` | id, note\_id, direction, buried\_until, unlocked, suspended |
| `review_states` | card\_id, due, stability, difficulty, reps, lapses, state |
| `review_sessions` | id, round\_size, started\_at, ended\_at |
| `review_logs` | id, card\_id, session\_id, round\_no, rating, correct, chosen\_option, response\_ms, guessed, reviewed\_at |
| `decoy_pools` | id, note\_id, field (kanji / reading / meaning), lang (meaning only), items (3), status, prompt\_version, source (manual / llm / local / fallback), updated\_at |
| `decoy_reports` | id, pool\_id, item, reported\_at |
| `generation_jobs` | id, note\_id, fields, attempts, next\_retry\_at, status |
| `decoy_cache` | word, reading, lang, payload |
| `llm_providers` | id, type, label, base\_url, default\_model, priority, enabled (the key sits in secure storage under this id) |
| `llm_usage` | id, provider\_id, task, input\_tokens, cached\_tokens, output\_tokens, created\_at |
| `jmdict` | Read-only dictionary data, downloaded on first launch, with an FTS5 index on kanji forms and readings, plus its version and checksum |

The round size setting (default 7) is stored in app settings.

## Non-functional requirements

- **Offline:** reviewing, browsing and adding notes all work without a network connection once the dictionary has been downloaded on first launch. AI jobs wait in the queue and retry with backoff.
- **Performance:** answering a review responds within 100 ms. Saving a note returns at once, and generation runs in the background.
- **Security:** API keys are kept only in secure storage and sent only over HTTPS. Keys and request headers are never logged.
- **Privacy:** the only data sent to a provider is the word, reading, meaning, part of speech and a few answers from the same deck. There are no analytics by default.
- **Platforms:** iOS and Android, from one Flutter codebase. The store download stays at about 15 MB or less, because the dictionary is downloaded separately and stored only once. Build size is checked with flutter build apk --analyze-size.
- **Testability:** the domain layer is pure Dart with unit tests. Provider adapters are tested against recorded responses.
- **Licensing:** JMdict is used under the EDRDG licence, which requires attribution in the app.

**Additional requirements**

- **Backup and export:** v1 can export and import the whole database to a file. Android Auto Backup and iCloud backup include the database, but never the API keys.
- **Japanese glyphs:** every widget that shows Japanese text sets `locale: Locale('ja')`, so kanji use Japanese glyph shapes even when the phone is set to another language.
- **Localization:** the UI uses Flutter's `gen-l10n` from the first screen, with Indonesian and English strings.
- **Schema migrations:** Drift schema versions and migration tests are set up from the first release.
- **Accessibility:** text scales with the system font size, and dark mode is supported (see Dark mode).
- **Crash reporting:** a crash reporter such as Sentry or Crashlytics, configured to collect no personal data.

**Question font**

Question prompts and answer options use a Mincho (明朝体) typeface, like JLPT question booklets. The rest of the UI uses the system font.

- **Default:** Zen Old Mincho (SIL Open Font License), a traditional book-style Mincho. The exact booklet font is not published and is most likely commercial, so it isn't used.
- **Setting:** question font can be Mincho (JLPT style), Gothic (system font) or a textbook style such as UD Digi Kyokasho. Some kana, such as き and さ, look different in Mincho than in handwriting, so switching helps learners.
- **Delivery:** one weight (Regular), limited to the JIS X 0208 character set, is downloaded together with JMdict on first launch. The system font is used until the download finishes.
- Question text also sets `locale: Locale('ja')`.

**Dark mode**

The app ships light and dark themes in v1, following the system setting by default.

- **Setting:** theme can be System (default), Light or Dark, and the choice is saved.
- **Themes:** Material 3 light and dark `ThemeData` built from one `ColorScheme.fromSeed`, so every screen gets both themes without per-screen colours.
- **Semantic colours:** correct and wrong answers, the four rating colours and the recap use named theme colours that meet WCAG AA contrast in both themes. Colour is never the only signal: icons or labels mark correct and wrong too.
- **Mincho in the dark:** the thin strokes of Mincho text blur on pure white over pure black, so dark mode uses off-white text on a dark grey background.
- **Platform details:** dark variants for the splash screen, and an Android themed (monochrome) icon.

## Public release

v1 is published on the App Store and Google Play with bring-your-own-key AI, so it needs no backend. Users without a key get the local decoy sources.

- **Privacy:** a privacy policy, the Play Store data safety form and App Store privacy labels. They state that words, meanings and example sentences are sent to the AI provider the user chose, and nothing else leaves the device.
- **AI consent:** a clear notice when the user adds a key, naming the provider that will receive data, and asking for consent before the first call.
- **Licences:** JMdict is under the EDRDG licence (CC BY-SA). The trimmed dictionary file is a derived work, so it is published under the same licence with attribution. The question fonts are under the SIL Open Font License, which allows redistribution with credit. The look-alike kanji data needs a compatible licence (open question).
- **Dictionary hosting:** the download host must handle every new install, so bandwidth cost and a fallback mirror are part of the plan.
- **Store listing:** screenshots in Indonesian and English, an age rating, and a description that makes clear AI features need the user's own key.
- **Beta:** TestFlight and Google Play internal testing before the public launch.
- **Later:** an optional hosted AI tier with an app-provided key. It needs a proxy backend with user accounts, quotas, abuse protection and billing.

## Milestones

Each phase produces a usable app. Because of the decoy interface, phases 2 to 4 don't touch the review logic.

1. **MVP:** decks, notes, 6 directions, and FSRS reviews with decoys taken from the same deck. Includes timing-based ratings, "I guessed", independent review directions, daily limits, the 4 AM day boundary, leech handling, and database export and import.
   - Done when: daily reviews work fully offline.
2. **Local decoys:** JMdict download on first launch, `ReadingMutator`, the look-alike kanji table, homophone checks, the "bad decoy" flow, search-as-you-type entry, manual decoys, and meaning fallbacks from JMdict and the user's own notes.
   - Done when: all three pools are filled without any API key.
3. **LLM decoys:** provider and key management (DeepSeek first, then OpenAI, Anthropic, Gemini and custom OpenAI-compatible), enrichment, meaning decoys, verifier, background queue, batching and the result cache.
   - Done when: a new note is ready within 10 s online.
4. **Multilingual:** `meaningLang` per deck, starting with Indonesian. This is followed by the public release: privacy forms, licences, the AI consent notice, and a TestFlight and Play internal-testing beta.
5. **Polish:** statistics, progressive unlocking of directions, FSRS optimization on the user's own history, Anki import, and backup and export.

**Next iteration: capture from other apps**

After v1, users will be able to add a Japanese word they find in a browser or any other app without retyping it.

- **Android:** long-pressing selected text shows **Add to \[app\]** in the selection toolbar, using the `PROCESS_TEXT` intent. A manifest intent filter and a small Kotlin handler in `MainActivity` pass the text to Flutter through a method channel.
- **iOS:** select text, tap Share, then choose the app, through a native Share Extension. The extension stays minimal and hands off to the main app, because extensions have tight memory limits. iOS doesn't let apps add items to the selection menu.
- **Share sheet on both platforms:** handled through a package such as `receive_sharing_intent`.
- **Prefilled add screen:** the shared text opens Add Entry with the JMdict search already running.
- **Deinflection:** conjugated forms such as 諦めた or 経験して are converted to dictionary forms before lookup, using Yomichan-style rules.
- **Longer selections:** a phrase or sentence lists the dictionary words it contains to pick from, and the sentence can be kept as the note's example.
- **Source:** the page URL is stored when the share provides one.
- **Inbox:** "Save to Inbox" stores just the word, sentence and URL without leaving the reading app. Inbox items are completed later in one go, with AI suggestions sent as a single batch.

## Open questions and risks

- [ ] Where does the look-alike kanji data come from, and under what licence?
- [ ] How good are Indonesian meaning decoys from cheaper models? A small test set of words is needed to compare providers.
- [ ] What stability threshold should unlock the harder directions?
- [ ] Should every reading → meaning card show the example sentence, or only homophones?
- [ ] Where should the JMdict download be hosted (for example GitHub Releases or a CDN), and how often should it be rebuilt from upstream JMdict?

**Risks**

- Multiple choice tests recognition, which is easier than recall, so retention may look better than it is. Mitigation: be strict with Easy ratings, offer the "I guessed" button, and consider a typed-answer mode later.
- Keys stored on the device could be exposed if the device is compromised. Each user's key stays on their own device, and the app suggests provider-side spending limits. A hosted AI tier would move keys to a proxy backend.
- Provider APIs change over time. Mitigation: the `LlmClient` port with one adapter per API format.
