# hello: a Roblox game in Blood, for agents

Blood is a new language and not in your training. Do not guess it from Rust or TypeScript.

1. **Before you write a line, read `lib/GUIDE.md`.** Its beginning says what to read first and what when a game needs it, and
   "Blood, where it surprises" at its end is what new writers get wrong. The words that a game is written with are in `lib/place`, the small simulation of Roblox for its tests in `lib/stage`.
   `games/gym` and `games/yard`, from which the guide takes its examples, are in the framework's repo. That stands on this computer as well:
   `~/.cache/roblox-blood/repos/COMMIT`, with the first twelve digits of the framework's commit in `lib/from.txt`.
2. For the language itself: `~/.cache/roblox-blood/tools/blood-0.0.30/share/blood/skill/SKILL.md` (on a Mac `share/skill/SKILL.md` in the same
   folder), there since the first command on this computer, and what the library has: `std.sig` beside it (search it, it is long).

`transfusion` is the program that starts the commands; `README.md` says how it comes onto a computer. A shell that was open before that
does not know the word yet. On a Mac: `~/.local/share/roblox-transfusion/transfusion`, in Git Bash:
`"$LOCALAPPDATA/Programs/roblox-transfusion/transfusion.exe"`, in PowerShell:
`& "$env:LOCALAPPDATA\Programs\roblox-transfusion\transfusion.exe"`. With Blood and Clang of your own, `blood run -- quick` does the same as
`transfusion quick`, and so with every command.

| While you work | |
|---|---|
| after an edit | `transfusion check`, then `transfusion quick "words"`: the tests with these words in their name |
| before you hand in | `transfusion test` once, all tests as the Luau that Roblox gets. It also names what no test has seen |
| in Roblox | `transfusion build`, then gate, into a copy of a place (`lib/GUIDE.md`, "Into Roblox"; gate has a skill, `roblox-gate`) |

- A test shows what the game decides. How it looks, sounds and feels you know only when you have seen it in the copy.
- Written by the build, never by hand: `games/*/build.blood`, `games/*/placed_tests.blood`, `games/*/.out`, `.cache`, `lib/from.txt`. And
  by gate: `games/*/place.txt`.
- When two branches clash in `games/*/build.blood`, do not join it by hand: take either side whole, and `transfusion build` writes it anew.
  Then play the tests. One that fails may still expect what the other branch has changed.
- `lib` came from other repos. It may be changed here: a newer version is joined with the changes. Commit a change there before you
  `take` a newer version, so that nothing of it can get lost.
