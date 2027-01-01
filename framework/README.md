# The framework

A game is a Roblox place and a few Blood files. How to write one: `GUIDE.md`. These are the commands, from the top of the
repo; `README.md` there says how `transfusion` comes onto a computer. With Blood and Clang of your own, `blood run -- quick gym` does
the same as `transfusion quick gym`, and so with every command.

| Command | What it does |
|---|---|
| `transfusion new mygame` | a new game in `games/mygame`: a small one that works, to be changed |
| `transfusion check gym` | writes the joining code (`games/gym/build.blood`), then Blood checks everything |
| `transfusion quick gym "door"` | plays the tests with these words in their name as Blood itself, a few seconds after an edit |
| `transfusion test gym "door"` | plays them as the Luau that Roblox gets, and explains a line that fails; without words all of them |
| `transfusion list gym` | what every function is, and what it changes |
| `transfusion fields gym` | what every kind of thing has, and what it costs to send |
| `transfusion release gym` | writes down what saves look like from now on |
| `transfusion diff gym ../old` | plays all tests on two versions and says where they first go another way. The old one is a folder: `git worktree add --detach ../old` makes it of the last commit |
| `transfusion build gym` | writes `games/gym/.out`, a project that gate delivers into Studio |
| `transfusion begin ../mygame` | a git repo of its own for a new game, with everything that it needs. Here it takes the last commit of this repo, in the repo of a game the framework of that game, and anywhere else the newest |
| `transfusion take doors ADDRESS v0.1.0` | in such a repo: a tool from another git repo, into `lib/doors`. `take doors` brings its newest version, `drop doors` takes it out, `take` brings the newest framework |

| Folder | What it is |
|---|---|
| `place/` | the words a game is written with, in Blood |
| `stage/` | a small simulation of Roblox, for tests |
| `engine/` | the side to the real Roblox, in Luau |
| `tools/` | what the commands read: Roblox's classes, and pieces of Luau. The commands are in `command/`, at the top |
| `repo/` | what a game's own repo begins with |

A second game is a folder beside `games/gym` with a `package.blood` of its own. The names of a Blood workspace are one
list, so two games with a `Door` each cannot be checked in one. The command therefore gives every game a workspace of its
own in `.cache/games/`, with the framework and this one game in it; the `workspace.blood` at the top is that of the commands. The tools that
the game's `package.blood` names are in it too: folders in `lib/`, beside `games/`.

## A game in a repo of its own

`begin` writes it. Its `lib` has `place`, `stage` and the guide, a folder for each tool, and `from.txt`, which says for each of them the git
address, the tag, the commit, and a number of what was laid there. All of that is committed with the game, and may be changed there.

The commands and the compiler are not in it. `transfusion` fetches the version of the framework that `lib/from.txt` names, once for a
computer, into `~/.cache/roblox-blood/repos`, and hands the words on to its command. `lib/start` is the same as a small program that
`blood run` builds. Whatever stands in that folder may be deleted at any time. `take` moves the framework's folders and the command together,
so the two always fit.

Another repo can have a version of the framework only when it is a commit that others can fetch, and `take` finds it by a tag with a number,
`v0.5.0`. How a release is made stands in `AGENTS.md` at the top.

## Finished programs

`programs.txt` at the top names the command and the compiler as they are attached to a release: the number of the sources that each was made
of, the address and the sha256. When the number is that of the sources beside it, the program is fetched. Otherwise it is built from them,
which needs Blood and Clang.

## In Roblox

`build` writes `games/GAME/.out`: the printed game, `engine/`, and what stands in ReplicatedStorage and StarterGui. The
project file beside it says where everything goes, and gate delivers it, from the game's folder: `gate push --copy ID` into a
copy of your own, `gate land` into the place. The build stops with a sentence, and the old `.out` stays, when something would
not load in Roblox or does not fit the place.

- **The real place as text.** `gate world tree --out place.txt` writes down what the units in git hold (gate 1.14 or newer).
  The build makes `placed_tests.blood` of it, with the text `PLACED` for the tests and for itself. The gym's tests play in it.
- **The way back to Blood.** `.out/maps` says for every printed file from which line of Blood its lines came. It does not go to
  Studio; gate reads it to name that line when somebody has edited a script there.
- **`gate test`** (gate 1.14 or newer) plays the tests like `transfusion test`. The command writes what came of each into the file that
  `GATE_TEST_REPORT` names.
- **A place to try it in.** `.out/plain.luau`, run whole in Studio's Edit mode, builds grey boxes from the text in
  `places_tests.blood`.
- **Named checks.** `transfusion build gym checks` puts `games/gym/checks.luau` in as well. It begins by itself when a copy
  plays, presses what a player would press, and says one line for each check, in the output and in
  `ReplicatedStorage.Blood.Checks.Lines` on the device. Never land such a build: build again without the word.
- **The engine without Studio.** After `transfusion build gym`, `blood run start.engine.main -- gym` lets three people loose
  in the game for ten minutes, through the server's side of `engine/` and on a stand-in for Roblox in plain Luau
  (`tools/roblox.luau`). Before that, `tools/hands.luau` tries what a device does with a player's hands: where they aim, and a button that
  stays down. It says what broke off, where the tables and the instances do not agree, and whether an ask that was only tried left
  something behind, also when it stopped in the middle. With `yard` two more servers run after that, and people sail from one to the
  other (`tools/sail.luau`): which teleports are asked for, what stands in MemoryStore, and what becomes of it when both fail. Whether
  it holds in Roblox, only Roblox says.
- **What a player keeps** stands in `PlayerGui.BloodKept`, which Roblox sends to that player and to nobody else. A group with
  `seen: "all"` stands on the `Player`, and so does a trip. What only the server may know, packs of things and groups with
  `hidden: true`, stands in `ServerStorage.BloodHidden`, and the copy of a pack that is open for somebody in their `BloodKept`.
- **Switches.** An attribute on `ReplicatedStorage.Blood` goes before the number in `engine/Settings.luau`, while it runs.
  Only `StepsASecond` and `RealSaves` are read once, at the start: with `RealSaves` a test in Studio uses a real data store, of its own.
- **How full a store is.** The attribute `Stores` there says how many things lie in each, for a game that asks with `asleep`. What is put
  away lies far below, and a device that loads the place in pieces may not have it.
- **New code in a running game.** A folder like `Blood.game`, put beside it, with an attribute `Files` that says how many
  files are in it. Both sides take it between two steps.
- **A look inside, only in Studio.** `Blood.Try:Invoke("cost")` on the server, `Blood.TryHere` on a device; also `"stopped"`.
- **A newer Roblox.** `blood run start.api.main` fetches Roblox's own list of its classes and writes `tools/api.txt` anew.
