# The compiler: Blood to Luau

| Command, from the top of the repo | What it does |
|---|---|
| `bun compiler/build.ts` | builds the compiler into `compiler/bin`. The first build takes minutes and a few GB, a later one well under a minute |
| `bun compiler/blood2luau.ts PROJECT OUT ROOT..` | turns what the functions ROOT.. reach into Luau, in OUT |
| `bun compiler/checks/run.ts` | checks the build in `compiler/bin` against Blood's own answers |

## Blood to Luau

PROJECT is the folder with `workspace.blood` (or a single `package.blood`), and a ROOT is a full name such as `market.pick_up`.
Blood checks the project first. OUT then gets one `.luau` for each Blood file, a `.map` beside it (rows of Luau line and Blood
line) and `rt.luau`, the runtime. Files that an earlier run wrote and this one does not are taken away; anything else in OUT stays.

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
| `--native TYPE=LUAU` | a Blood struct that is a value of the engine, by its Luau type |
| `--fast` | leave out the checks of whole numbers and of places in a list |
| `--names` | for tools: see below |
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

An operation of a layer, a trait or an impl is `NAME.op`. Do not ship what `--names` prints: it is a little slower.

## What is in here

| Folder | What it is |
|---|---|
| `front/` | the join: has Blood check the project, and writes what the roots reach as one typed tree. Built from Blood's own compiler |
| `tree/` | the typed tree: the one thing both halves know |
| `luau/` | the printer: reads the tree, writes Luau |
| `runtime/rt.luau` | what the printed Luau needs when it runs |
| `shim/forward.c` | a C compiler and a linker under the names Blood looks for; both are zig's |
| `checks/` | small programs with Blood's answers |

## What it needs, and where that comes from

On the computer: bun, zig 0.17, and Microsoft's C++ build tools. Everything else is put into `.cache` at the top of this repo by the
build, once, and nothing is installed:

| In `.cache` | From |
|---|---|
| `tools/blood` | Blood 0.0.25, as released. Copied from `../roblox-blood-research/tools` if that is there, else fetched |
| `tools/luau` | Luau 0.751, the same way |
| `ws` | Blood's own compiler, library and packages, at the commit of tag v0.0.25 (427981f). The join must be of the same version as `blood.exe` |
| `home`, `zig`, `front`, `checks`, `making` | what gets built and checked. All of it can be thrown away |

Blood refuses a cache inside a git checkout, unless it is where this user keeps their app data. `blood_env()` in `tools.ts` therefore
gives it `.cache/home` as that place. Any other tool in this repo that starts `blood.exe` can use the same function.

A new version of Blood means: the two releases and the commit in `tools.ts`, a build, and `checks/run.ts`.
