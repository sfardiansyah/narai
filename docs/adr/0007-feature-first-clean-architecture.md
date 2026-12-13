# Feature-first clean architecture

**Status**: accepted 2026-12-09

The app moves from flat `domain/ application/ infrastructure/ presentation/` folders to feature-first folders under `lib/features/`, with cross-cutting code in `lib/core/`. Dependencies still point inward to each feature's pure-Dart domain.

```
lib/
  core/        database/ (Drift schema and migrations), diagnostics/, di/, l10n/, router/, theme/, widgets/
  features/
    deck/      domain/ data/ presentation/
    note/      domain/ (Entry, Face, Card) application/ data/ presentation/
    decoy/     domain/ (Decoy Pool, generators, validators) data/ presentation/
    review/    domain/ (Grade, Review, Scheduler, RatingPolicy) data/ presentation/
    dictionary/ domain/ data/ presentation/
    llm/       domain/ (LlmClient port) data/ (adapters, secure keys) presentation/
    settings/  domain/ data/ presentation/
```

## Rules

- A feature owns its domain, data and presentation. It may import another feature's `domain`, never its `data` or `presentation`.
- The Drift `AppDatabase` and all table definitions live in `core/database`; feature `data/` layers hold repositories and adapters over it. This keeps one database and one migration history without splitting Drift.
- Use cases live in the owning feature (`note/application`, `review/domain`).
- UI providers live beside their feature; app-wide overrides stay in `core/di`.

## Consequences

- The move is mechanical: no behaviour changes, tests stay green.
- New code lands in `features/`; the old flat folders are removed in one commit.
- Tests mirror the feature tree.
