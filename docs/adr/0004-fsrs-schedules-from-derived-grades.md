# FSRS schedules from grades derived from correctness and response time

**Status**: accepted

Cards are scheduled with FSRS using its default weights and per-card state in the local database. The four FSRS ratings are not chosen by the user; they are derived from whether the choice was correct and how long it took — a correct choice is "easy", "good", or "hard" by response time, anything slower than the hard threshold is "again", and a wrong one is "again" with a same-session requeue at the end of the current Round and once more in a later Round. A wrong Card stays due on its current day until that later-Round revisit happens, so ending the session early still offers it in the next session; the revisit sets the next-day due date even when answered correctly. Those retries update its FSRS memory state. Raw response time is stored with every Review so thresholds can be retuned without rewriting history.

Alternative: SM-2, rejected because it has no natural four-grade model and because FSRS is what Anki itself moved to. Per-user weight optimisation is deferred; it needs a review history the app will not have at launch.

**Implementation note (2026-12-09).** Issue #8 replaced the walking-skeleton `FixedScheduler` with an FSRS scheduler. The rating policy ships fixed per-direction defaults first (the PRD's pre-median table) and switches to rolling medians after 30 correct answers per direction.
