# The compiler: Blood to Luau

| Command, from the top of the repo | What it does |
|---|---|
| `blood run start.printer.main -- PROJECT OUT ROOT..` | turns what the functions ROOT.. reach into Luau, in OUT |
| `blood run start.checks.main` | checks the compiler against Blood's own answers |
| `blood run start.checks.main -- only hard/odd refused` | plays only these groups of the checks, in seconds; without a group it says which there are |
| `blood run start.compiler.main` | brings the compiler into `compiler/bin`. The others do that by themselves when it is needed |

These are for work on the compiler, and need Blood and Clang. A game is printed by `transfusion test` and `transfusion build`, which bring
the compiler by themselves too; with Blood and Clang of your own, `blood run -- test` does the same.

The compiler has a number, made of everything that goes into it. `programs.txt` at the top names the one of the last release: with that
number it is fetched, and with any other it is built here. Either way it is kept in `~/.cache/roblox-blood/compiler`, where the last three
stay. Any other checkout of this repo on the same computer with the same sources takes it from there at once. The very first build takes
about a quarter of an hour, 6 GB of memory and 5 GB of free disk; after a change of the sources it is well under a minute. While the
sources in a checkout do not build, nothing can be printed from it: try a change of the compiler in a copy when others are working in the
same checkout.

## Blood to Luau

PROJECT is the folder with `workspace.blood` (or a single `package.blood`), and a ROOT is a full name such as `market.pick_up`.
Blood checks the project first. OUT then gets one `.luau` for each Blood file, a `.map` beside it and `rt.luau`, the runtime. Files
that need each other in a ring become one. Studio takes no script with more than 199,999 letters, so one that comes out longer than 195,000 is
cut: `build.luau` then fetches its functions out of `build_1.luau`, `build_2.luau` and so on, each with a map of its own. Only a file with the state
of a layer stays whole. Files that an earlier run wrote and this one does not are taken away; anything else in OUT stays.

A `.map` leads from a line of Luau back to Blood: `# game/door.blood`, then rows of Luau line and Blood line in that file, then the
next file. `# std` is Blood's own library, which has no lines to name: the one row under it, `3597 0`, says where it begins.
`tools.blood_line(MAP, LINE)` in `command/tools.blood` reads it.

| Exit code | What it means |
|---|---|
| 0 | everything is written, and Luau can load every file |
| 1 | the Blood code is refused: Blood found an error, or something in it cannot be printed. Nothing is written |
| 2 | the command was called wrong, or the compiler failed itself. Nothing is written |

What cannot be printed is named with its file, its line and what to write instead; `CANNOT.md` has the whole list. The flags:

| Flag | What it does |
|---|---|
| `--allow-gaps` | print the rest all the same: a function that cannot be printed stops the program when it is called, and says why |
| `--host SERVICE.op=LUAU` | the Luau that answers an operation of a service which no layer answers |
| `--native TYPE=LUAU` | a Blood struct that is a value of the engine, by its Luau type. If its parts are `x`, `y` and `z`, all `f32`, every other struct of just these three is printed as that value too, unless a part of it is lent `mut` somewhere, or the program fails with it |
| `--fast` | leave out the checks of whole numbers and of places in a list |
| `--names` | for tools: see below |
| `--cut N` | for the checks: no file longer than N letters, and no piece either, unless a single function is |
| `--tools DIR` | use another build than `compiler/bin` |
| `--tree FILE` | keep the typed tree |

## For tools: `--names`

With `--names` there is one more file, `names.luau`. It answers a table: under the full Blood name of every printed function, a
list of places, each `{ table, key }`. There is more than one place when a generic function was printed for several types. The
program calls its own functions through these tables, so a tool can call, wrap or replace any of them, whatever file they are in:

```lua
local names = require("./names")
for _, at in names["Stage.tick"] do
	local was = at[1][at[2]]
	at[1][at[2]] = function(...) print("tick") return was(...) end
end
```

An operation of a layer, a trait or an impl is `NAME.op`. A function that does nothing but add, take away or scale a vector of the
engine has no place: `a + b` stands where it is called. Do not ship what `--names` prints: it is a little slower.

## For tools: changes that go nowhere

A second name for something is a copy of it as soon as it is changed: after `let e = w.list[0]` and `e.hp -= 1` the list is as it was,
and Blood does not say so. `compiler/bin/print.exe TREE --lost`, with the tree that `--tree` keeps, names every such place and prints
no Luau. `transfusion test` asks for it.

## New checks

A set is a folder with one Blood file of functions `pub fn a1_words() -> str`. `blood run start.checks.main -- answers FOLDER` lets Blood
itself answer each of them and writes the answers into the file. `blood run start.checks.main -- judge FOLDER..` prints the functions, runs
the Luau and compares: right, refused in words, or wrong without a word. A set that stays gets its line in `command/checks.blood`.
After a change of the printer, sets that it has never seen say the most, best written by somebody who does not know what the printer
gets wrong.

Whether a fault that prints wrong Luau without a word has reached a game, a search through its Blood does not tell: one for the forms that
print wrong missed 6 of 16 known places. What tells is the Luau itself. Build the game with the compiler from before the mend and with the
one after it, keep `.cache/games/NAME/build/printed` of each, and read the difference. For four games that was 58 lines of about 63,000, and
none of them changed what a game does.

## What is in here

| Folder | What it is |
|---|---|
| `front/` | the join: has Blood check the project, and writes what the roots reach as one typed tree. Built from Blood's own compiler |
| `tree/` | the typed tree: the one thing both halves know |
| `luau/` | the printer: reads the tree, writes Luau |
| `runtime/rt.luau` | what the printed Luau needs when it runs |
| `checks/` | small programs with Blood's answers |

## What it needs, and where that comes from

To print a game, the finished compiler needs Blood 0.0.30 beside it, which is fetched. To build the compiler, your computer needs Blood,
Clang, and on Windows Microsoft's C++ build tools (`README.md` at the top, "Without our programs"). The rest comes by itself, and nothing is
installed:

| Where | What | From |
|---|---|---|
| `~/.cache/roblox-blood/tools` | Blood 0.0.30 and Luau 0.751, as released | GitHub |
| `~/.cache/roblox-blood/compiler` | the last three finished builds | a release of this repo, or `blood run start.compiler.main` |
| `.cache/ws` in this repo | Blood's own compiler, library and packages, for building the join. They must be of the same version as Blood itself: the commit of tag v0.0.30 (c28f090) | GitHub |
| the rest of `.cache` | what is made on the way. All of it can be thrown away | |

Blood refuses a cache inside a git checkout, unless it is where this user keeps their app data. `parts.env_for` in `command/parts.blood`
therefore gives it `.cache/home` as that place. Whatever else in this repo starts Blood can use the same function.

What a new version of Blood means is in `AGENTS.md` at the top, "A newer Blood".
