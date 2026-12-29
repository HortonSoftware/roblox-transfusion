# The framework

A game is a Roblox place and a few Blood files. How to write one: `GUIDE.md`. From the top of the repo:

| Command | What it does |
|---|---|
| `bun blood.ts new harbour` | a new game in `games/harbour`: a small one that works, to be changed |
| `bun blood.ts check gym` | writes the joining code (`games/gym/build.blood`), then Blood checks everything |
| `bun blood.ts quick gym "door"` | plays the tests with these words in their name as Blood itself, a few seconds after an edit |
| `bun blood.ts test gym "door"` | plays them as the Luau that Roblox gets, and explains a line that fails; without words all of them |
| `bun blood.ts list gym` | what every function is, and what it changes |
| `bun blood.ts fields gym` | what every kind of thing has, and what it costs to send |
| `bun blood.ts release gym` | writes down what saves look like from now on |
| `bun blood.ts diff gym OLD` | plays all tests on two versions and says where they first go another way |
| `bun blood.ts build gym` | writes `games/gym/.out`, a project that gate delivers into Studio |

| Folder | What it is |
|---|---|
| `place/` | the words a game is written with, in Blood |
| `stage/` | a pretend Roblox, for tests |
| `engine/` | the side to the real Roblox, in Luau |
| `tools/` | the commands |

A second game is a folder beside `games/gym` with a `package.blood` of its own. The names of a Blood workspace are one
list, so two games with a `Door` each cannot be checked in one. The command therefore gives every game a workspace of its
own in `.cache/games/`, with the framework and this one game in it; there is no `workspace.blood` at the top.
