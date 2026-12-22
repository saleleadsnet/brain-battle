# Brain Battle – Plan for the real online puzzles

Status: plan only. **No real puzzle has been written, and none may ever be put in this repository, a pull request, a CI artifact or the app.** The 30 puzzles in `firebase/functions/testdata` are public test data for emulators and the development project.
The production project stays without puzzles (players get the offline Daily) until the owner approves a pool.

## 1. How many
One day uses 5 puzzles, one per category. The server always takes the least recently used one of the day's difficulty.

| Stage | Per category | Total | Days before a repeat |
|---|---|---|---|
| Minimum to open online play | 15 (5 per difficulty) | 75 | about two weeks |
| **Recommended for launch** | **60 (20 per difficulty)** | **300** | about two months |
| Afterwards | 5 a month | 25 a month | grows |

Repeats matter because the answers of a played day can be shared. More puzzles are the best protection. Do 25 first, review them completely, then continue in batches of 25.

## 2. Where they live
| Thing | Place |
|---|---|
| Working file | `firebase/functions/private/pool.json` on the owner's computer (ignored by Git; the import refuses other places inside the repository) |
| Review sheet | the same private folder |
| Backup | an encrypted copy outside the repository, e.g. a private cloud folder of the owner plus an external disk, after every batch |
| Server | puzzle and answer in two separate collections (`competitivePuzzles`, `puzzleAnswers`); players can read neither |

If puzzles or answers ever get out, they are burnt: remove them and write new ones. Deleting a commit is not enough.
CI searches every version of every file for competitive puzzles, and every APK, and fails if it finds one.

## 3. Format
One JSON file, `{"bankVersion": "c1.0.0", "puzzles": [...]}`. Example with an invented, public puzzle:
```json
{"id": "cnum-000001", "category": "number_logic", "pool": "…", "difficulty": 1,
 "locale": "en", "status": "draft", "prompt": "EXAMPLE ONLY: 1, 2, 3, ?", "content": {"type": "sequence"},
 "answerFormat": "mcq", "options": ["3", "4", "5", "6"], "accepted": ["4"],
 "explanation": "Each number is one more.", "timeLimitMs": 45000, "parMs": 10000, "rev": 1}
```
`pool` is always the word `competitive`. It is left out here because CI refuses any file that contains such a puzzle.

| Category | Id | Content types | What makes it harder |
|---|---|---|---|
| Memory | `cmem-000001` | `memory_grid`, `memory_sequence` | more tiles or symbols, shorter display |
| Number logic | `cnum-…` | `sequence`, `operator`, `chain` | more steps, less obvious rule |
| Odd one out | `codd-…` | `odd_one_out` (3×3 or 4×4) | smaller difference, bigger grid |
| Logic | `clog-…` | `text` | more statements to combine |
| Reaction | `crea-…` | `reaction` (always 800 / 250 ms) | varied delays |

Rules: ids are never reused; a change raises `rev`; new `bankVersion` for every import; answer and explanation in every puzzle; a puzzle must differ from every public Daily and Practice puzzle.

**Timing:** the par time is what a careful adult needs in about the faster half of tries, the limit is three to five times that. Start with the values of the public bank for the same type and correct them after the test play.

## 4. Steps for each batch
1. **Write** 25 puzzles as `draft`, 5 per category. Claude can draft on the owner's computer, only when the owner asks for it.
2. **Automatic check:** `npm run import-pool -- --project <dev-project-id> --file private/pool.json --drafts`. It checks format, ids, options, timing and duplicates, also against the public banks, and uploads nothing.
3. **Solve blind:** someone who has not seen the answers solves every puzzle with a clock. A different answer means the puzzle is unclear.
4. **Review** each puzzle with the sheet below. Changed puzzles go back to step 2.
5. **Owner approves** the batch; only then `status` becomes `approved`.
6. **Back up,** then import to production. This needs `--production <project-id>` as well and is not part of Phase 3.

| Review question | |
|---|---|
| Correct | Is the accepted answer right, worked out again from zero? |
| One answer | Could a clever player defend another option or another rule? If yes, reject |
| Fair | No special knowledge, slang, culture, religion or wordplay that needs perfect English; readable on a small phone; not only by colour |
| Difficulty | Does the blind solving time fit the label? |
| Timing | Did the solver finish in the limit, and only the quick ones under par? |
| New | Not in the public banks, not a known puzzle from a book or website |
| Explanation | Would a player who got it wrong understand it? |

## 5. Owner decisions before starting
Who writes and who solves blind, how many for launch (recommended: 300), and where the backup is kept (DECISIONS Q10).
