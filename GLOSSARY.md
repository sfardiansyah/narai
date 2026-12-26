# Flashcard

A Japanese vocabulary trainer for Indonesian speakers. Each word is reviewed as multiple-choice questions in six directions, and the choice itself grades the card.

The PRD calls an Entry a **Note** and a Gloss a **Meaning**; this repo keeps Entry and Gloss.

## Language

**Entry**:
A vocabulary item the user inserts — one Japanese word with its reading and a gloss.
_Avoid_: Note, vocab, word (when referring to the inserted item)

**Deck**:
A set of Entries the user studies together, with one Gloss Language.
_Avoid_: Collection, folder, list

**Card**:
One review direction over an Entry, pairing a prompt Face with an answer Face. A kanji Entry with a Reading has six Cards; a usually-kana or katakana Entry has two unless its kanji directions are enabled; an Entry without a separate Reading has two.
_Avoid_: Question, item, note

**Card Direction**:
The prompt Face and answer Face of a Card before it is stored and given an id.
_Avoid_: Pair, option, Card

**Entry With Cards**:
An Entry together with the Cards stored for it, as the deck lists them.
_Avoid_: Entry detail, row

**Face**:
One of the three things known about an Entry: its kanji spelling, its Reading, or its Gloss.
_Avoid_: Field, side

**Prompt Face**:
The Face shown as the question.
_Avoid_: Front, cue

**Answer Face**:
The Face the user must select from the options.
_Avoid_: Back, target, answer

**Decoy**:
A wrong option on a Card; never a valid alternative answer to its prompt.
_Avoid_: Distractor, wrong answer, foil

**Decoy Set**:
The three Decoys stored for one Answer Face. Every Card with that Answer Face shares the set.
_Avoid_: Options, choices

**Decoy Pool**:
A Decoy Set plus its status, source and prompt version, as stored for one Answer Face. Generation, upgrading and bad-decoy refills operate on the pool.
_Avoid_: Decoy bank, option list

**Gloss**:
An Entry's meaning, written in its Deck's Gloss Language. Typed by the user until the LLM slice fills it.
_Avoid_: Definition, translation

**Entry Check**:
An advisory check of an Entry's kanji, Reading and Gloss against the Dictionary Pack and, when a key exists, an LLM. It never blocks saving.
_Avoid_: Validation, lint

**Reading**:
The kana spelling of an Entry.
_Avoid_: Pronunciation, furigana (when referring to the value itself)

**Furigana**:
Kana shown above kanji to display the Reading.
_Avoid_: Ruby, annotation

**Romaji**:
The Reading in Latin letters. Derived for display, never stored or studied.
_Avoid_: Transliteration

**Grade**:
The outcome of a Review: again, hard, good, or easy.
_Avoid_: Rating, score, ease, quality

**Review**:
One presentation of a Card in a Review Session, ending in a Grade.
_Avoid_: Attempt, rep, answer

**Review Session**:
One sitting over the Cards available when it starts, shown until the queue empties. Cards that become available meanwhile wait for the next one.
_Avoid_: Study session, run, batch

**Candidate Pool**:
The fixed set of dictionary words from which dictionary-based Fallback Decoys are drawn.
_Avoid_: Pool, corpus

**Dictionary Word**:
A candidate word in the Dictionary Pack: its spelling, Reading, part of speech, JLPT Level, and short English definition.
_Avoid_: JMdict entry, lookup result

**Writing Type**:
How an Entry's spelling is normally written: kanji, usually kana, or katakana. The Dictionary Pack marks usually-kana words; a hand-typed word is guessed from its script. Usually-kana words get two Cards unless the user enables kanji directions.
_Avoid_: Script, character type

**Dictionary Pack**:
The offline SQLite reduction of JMdict. The user chooses the N5–N1 or the full pack on first launch and can switch in Settings. It is the source of readings and dictionary-based Decoys.
_Avoid_: Database, dictionary DB

**JLPT Level**:
The N5–N1 band a Dictionary Word is assigned to.
_Avoid_: Difficulty

**Gloss Language**:
The language a Deck's Glosses and gloss Decoys are written in. One per Deck, chosen when the Deck is created and never changed; a Card's options always share it.
_Avoid_: Locale (that is the UI language), translation

**Reviewable Entry**:
An Entry whose every existing Answer Face has a ready Decoy Pool with three valid Decoys. Only the Cards of a Reviewable Entry enter a Review Session.
_Avoid_: Ready, complete

**Model Pack**:
The downloaded on-device model weights and tokenizer. Deferred from v1; v1 uses a user's LLM API key and local Fallback Decoys instead.
_Avoid_: AI, LLM (when referring to the asset)

**Fallback Decoys**:
Decoys produced without an LLM: user-typed, from the Dictionary Pack, or from other Entries in the same Deck and Gloss Language. A Fallback pool is ready at save and may later be upgraded by an LLM.
_Avoid_: Temporary decoys, offline decoys

**Generation Job**:
Queued work that fills or upgrades a Decoy Pool. It retries with backoff and records its status.
_Avoid_: Task, background call

**LLM Provider**:
A user-supplied API key, model and base URL that the app calls directly. The key lives in secure storage, never in SQLite.
_Avoid_: AI service, backend

**AI Consent**:
The user's explicit permission for one LLM Provider to receive the word, Reading, Gloss, part of speech and same-Deck answers. Stored per provider, required before any data-bearing request, and revocable from the provider menu.
_Avoid_: Privacy setting, opt-in toggle
