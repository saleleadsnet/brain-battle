# Puzzle content (authoring sources)

The app ships only `app/assets/puzzles/bank_v1.json`. It is produced at authoring time, never at runtime (no AI, no network):

| Category | Source |
|---|---|
| Logical Reasoning | hand-written in `logic_v1.json` |
| Number Logic, Odd-One-Out | deterministic template generators in `app/tool/generate_bank.dart` |
| Memory, Reaction | parameter sets from the same generator (grid/sequence, display times, delays) |

```bash
cd app
dart run tool/generate_bank.dart   # rewrites assets/puzzles/bank_v1.json (same output every run)
dart run tool/validate_bank.dart   # the GDD §3 validator; CI fails on any issue
```

Puzzle IDs are permanent. Edits bump `rev`. Every item needs human review before release (TEST_PLAN §8); the Phase 1 bank was drafted by Claude and is awaiting that review.
