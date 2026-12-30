# Roblox Transfusion: Roblox games in Blood, for agents

Blood is a new language and not in your training. Do not guess it from Rust or TypeScript.

1. **Before you write a line of a game, read `framework/GUIDE.md` to its end.** It is short, and "Blood, where it surprises" at its
   end is what new writers get wrong. `games/hello` is the smallest whole game, `games/gym` has most of what the guide tells of.
2. For the language itself: `~/.cache/roblox-blood/tools/blood-0.0.25/share/blood/skill/SKILL.md`, there since the first `blood run`
   on this computer, and what the library has: `std.sig` beside it (search it, it is long).

| While you work | |
|---|---|
| after an edit | `blood run -- check GAME`, then `blood run -- quick GAME "words"`: the tests with these words in their name |
| before you hand in | `blood run -- test GAME` once, all tests as the Luau that Roblox gets. It also names what no test has seen |
| in Roblox | `blood run -- build GAME`, then gate brings it into a copy of a place (`framework/GUIDE.md`, "Into Roblox"; gate has a skill of its own, `roblox-gate`) |

- A test shows what the game decides. How it looks, sounds and feels you know only when you have seen it in the copy.
- A new feature gets a stand in the gym, where a visitor can try it, and a test that plays like a visitor.
- When the compiler refuses a line, write what it says instead. If a line comes out as Luau that does something else than the Blood,
  that is the worst fault there is here: make the smallest function that shows it, and put it among `compiler/checks`.
- Written by the build, never by hand: `games/*/build.blood`, `games/*/placed_tests.blood`, `games/*/.out`, `.cache`. And by gate:
  `games/*/place.txt` and `games/*/gate-uploads.json`. Never land a build made with `checks`.
- Whoever changes `framework/` or `compiler/` plays the gym's tests; `blood run start.checks.main` checks the compiler, and
  `blood run start.checks.main -- only hard/odd` plays one group of these checks, in seconds.
- `framework/repo`, `command/fetch.blood` and `command/sys.blood` go into the repos of games as they are; those two may use nothing else
  of the command. Such a repo gets a newer framework from a tag with a number, `v0.5.0`.
- The commands are Blood too, in `command/`, and so is all that builds and tries the page. Never node, npm or bun.
