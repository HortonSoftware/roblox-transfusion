# Roblox Transfusion: Roblox games in Blood, for agents

Blood is a new language and not in your training. Do not guess it from Rust or TypeScript.

1. **Before you write a line of a game, read `framework/GUIDE.md`.** Its beginning says what to read first and what when a game needs it, and
   "Blood, where it surprises" at its end is what new writers get wrong. `games/hello` is the smallest whole game. `games/gym` has most of what
   the guide tells of, and `games/yard` the rest: shots, bags, many things, ways round walls and trips to another place.
2. For the language itself: `~/.cache/roblox-blood/tools/blood-0.0.30/share/blood/skill/SKILL.md` (on a Mac `share/skill/SKILL.md` in the
   same folder), there since the first `transfusion check` on this computer, and what the library has: `std.sig` beside it (search it, it is long).

`transfusion` is the program that starts the commands; `README.md` says how it comes onto a computer. A shell that was open before that
does not know the word yet. On a Mac: `~/.local/share/roblox-transfusion/transfusion`, in Git Bash:
`"$LOCALAPPDATA/Programs/roblox-transfusion/transfusion.exe"`, in PowerShell:
`& "$env:LOCALAPPDATA\Programs\roblox-transfusion\transfusion.exe"`. With Blood and Clang of your own, `blood run -- quick` does the same as
`transfusion quick`, and so with every command.

| While you work | |
|---|---|
| after an edit | `transfusion check GAME`, then `transfusion quick GAME "words"`: the tests with these words in their name |
| before you hand in | `transfusion test GAME` once, all tests as the Luau that Roblox gets. It also names what no test has seen |
| in Roblox | `transfusion build GAME`, then gate brings it into a copy of a place (`framework/GUIDE.md`, "Into Roblox"; gate has a skill of its own, `roblox-gate`) |

- A test shows what the game decides. How it looks, sounds and feels you know only when you have seen it in the copy.
- A new feature gets a stand in the gym, where a visitor can try it, and a test that plays like a visitor.
- When the compiler refuses a line, write what it says instead. If a line comes out as Luau that does something else than the Blood,
  that is the worst fault there is here: make the smallest function that shows it, and put it among `compiler/checks`.
- Written by the build, never by hand: `games/*/build.blood`, `games/*/placed_tests.blood`, `games/*/.out`, `.cache`. And by gate:
  `games/*/place.txt` and `games/*/gate-uploads.json`. Never land a build made with `checks`.
- Whoever changes `framework/` or `compiler/` plays the tests of the gym and of the yard; `blood run start.checks.main` checks the compiler, and
  `blood run start.checks.main -- only hard/odd` plays one group of these checks, in seconds.
- Whoever changes `command/`, `start/` or `compiler/` needs Blood and Clang (`README.md`, "Without our programs"). From then until the
  next release the programs are built from these sources instead of fetched. That happens by itself.
- `framework/repo`, `command/fetch.blood` and `command/sys.blood` go into the repos of games as they are; those two may use nothing else
  of the command. Such a repo gets a newer framework from a tag with a number, `v0.5.0`.
- The commands are Blood too, in `command/`, and so is all that builds and tries the page. Never node, npm or bun. The two exceptions are
  `site/public/install.ps1` and `install.sh`, which run where there is nothing yet.
- Every command works on Windows and on a Mac. What differs is asked for with `sys.on_windows()`, and a test that needs a program of the
  computer names one for each. Whoever has only one of the two says so when handing in.

## A newer Blood

Blood has a new version every few days, and no promise yet that old code still fits. Every release of the framework goes with the newest
one that passes all checks. A game stays on the version that it has until `transfusion take`.

1. `BLOOD` in `command/sys.blood`, `BLOOD_SHA` and the one for a Mac in `command/tools.blood` (GitHub shows them beside the files), and `BLOOD_SOURCES` in
   `command/compiler.blood`: the commit of the tag.
2. `blood run -- check gym`, then `blood run start.compiler.main`. What no longer fits stands in `framework/` or `compiler/front`. What a
   game has to change as well goes into the notes of the release.
3. `blood test command` names every text that still tells of the version before. `site/eyes` has its own `workspace.blood`, and
   `blood pkg update` there; the notices of Blood go into `site/public/licences-of-blood.txt`.
4. Every check of a release, `blood run start.checks.main` among them: it holds the printed Luau against the answers of Blood. What it calls
   refused and printed before is mostly a function of the library that Blood has written anew in a way that Luau has not. It gets a line of its
   own in `compiler/luau/swaps.blood`, and what stands there in `compiler/runtime/rt.luau`.
5. "The compiler does not trust its own reading" means that Blood's graph has something that the tree does not say. `compiler/bin/print.exe TREE --doubts`
   lists every such place, with the tree that `--tree` keeps. Find in Blood's sources what writes it, teach `compiler/luau/account.blood` exactly that
   form and no more, and give it a check (`doubts` in `command/checks_calls.blood`). `print.exe TREE --break 1 400` puts mistakes into a tree and
   counts how many are noticed: with the same program it may not be fewer than before.

## A release

**The programs are built on our own computers, one with Windows and one Mac with Apple's chip, with `blood run start.release.main -- v0.5.0`,
and attached to the release as files. GitHub builds nothing: no workflows.** In this order:

1. Commit everything, and run every check once on that commit: `blood check --all-errors`, `blood test`, `blood run -- quick framework`,
   `blood run -- test gym`, `blood run -- test yard`, `blood run -- test hello`, and when `compiler/` has changed since the last release, `blood run start.checks.main`.
2. `blood run start.release.main -- v0.5.0`. It refuses while something is not committed. It builds `transfusion`, the command and the
   compiler, packs them with their licenses into three zips in `.cache/release/v0.5.0`, and writes `programs.txt`: for the command and
   the compiler, where the zip will be, its sha256, and the number of the sources that it was made of. Commit `programs.txt`.
3. Bring that commit to the other computer and run the same there: it leaves the rows that are there. Commit `programs.txt`, and nothing
   after it. Then bring the three zips of the first computer into `.cache/release/v0.5.0` of this one. Without those for a Mac, everybody there
   builds the programs themselves, and the install line finds nothing. Whoever builds once more on one of the two gets other files, also from the
   same sources: then its three zips belong to the new rows, and those from before to none.
4. Push `main`. No tag yet: `take` and `begin` go by the tag, and would send people to programs that are not there.
5. `gh release create v0.5.0 .cache/release/v0.5.0/*.zip --target COMMIT --title v0.5.0 --notes "what is new"`, with the full number of the
   last commit of step 3 (`git rev-parse HEAD`). GitHub makes the tag once the files are there. Neither a draft nor a prerelease: the install line
   fetches the latest release.
6. The page last: `blood run start.page.main`, then `blood run -- all` in `site/eyes`, commit `docs/`, push.
