# hello: a Roblox game in Blood, for agents

Blood is a new language and not in your training. Do not guess it from Rust or TypeScript.

1. **Before you write a line, read `lib/GUIDE.md` to its end.** It is short, and "Blood, where it surprises" at its end is what new
   writers get wrong. The words that a game is written with are in `lib/place`, the pretend Roblox for its tests in `lib/stage`.
   `games/gym`, from which the guide takes its examples, is in the framework's repo. That stands on this computer as well:
   `~/.cache/roblox-blood/repos/COMMIT`, with the first twelve digits of the framework's commit in `lib/from.txt`.
2. For the language itself: `~/.cache/roblox-blood/tools/blood-0.0.25/share/blood/skill/SKILL.md`, there since the first command on
   this computer, and what the library has: `std.sig` beside it (search it, it is long).

| While you work | |
|---|---|
| after an edit | `blood run -- check`, then `blood run -- quick "words"`: the tests with these words in their name |
| before you hand in | `blood run -- test` once, all tests as the Luau that Roblox gets. It also names what no test has seen |
| in Roblox | `blood run -- build`, then gate, into a copy of a place (`lib/GUIDE.md`, "Into Roblox"; gate has a skill, `roblox-gate`) |

- A test shows what the game decides. How it looks, sounds and feels you know only when you have seen it in the copy.
- Written by the build, never by hand: `games/*/build.blood`, `games/*/placed_tests.blood`, `games/*/.out`, `.cache`, `lib/from.txt`. And
  by gate: `games/*/place.txt`.
- `lib` came from other repos. It may be changed here: a newer version is joined with the changes. Commit a change there before you
  `take` a newer version, so that nothing of it can get lost.
