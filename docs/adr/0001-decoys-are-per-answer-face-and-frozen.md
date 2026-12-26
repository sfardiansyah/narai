# Decoys are keyed by answer face and frozen when the pool is ready

**Status**: accepted; amended 2026-12-09

An Entry has up to six Cards (six when it has a Reading, two otherwise) but only three Answer Faces (kanji, Reading, Gloss), so Decoys are stored per Answer Face, not per Card: `kanji→gloss` and `reading→gloss` share one Decoy Pool. A pool is written when the Entry is saved and then frozen. It may start as a Fallback Decoy set and be upgraded by an explicit Generation Job; once the pool is `ready`, only an explicit regenerate or a bad-decoy refill changes it.

Each Answer Face has its own selection strategy: Reading Decoys come from homophones and other readings of the same kanji, kanji Decoys from a look-alike kanji table or the Candidate Pool filtered by a different spelling, and Gloss Decoys from the user's other Entries or the LLM. See ADR-0005.

Invariant: a Decoy is never also a valid answer to its prompt. The guard compares words after removing Indonesian affixes: a Decoy is rejected when every word of one meaning is in the other. Sharing a prefix or only some words is allowed.

Consequences: improving a generator later does not update Decks already built; a "regenerate" action is the upgrade path, and it must be explicit because it changes the options of cards already in rotation. An LLM upgrade of a Fallback pool is that explicit action, recorded with its prompt version.
