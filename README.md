# Roblox games in Blood

Write a Roblox game in [Blood](https://github.com/anomalyco/blood). Its tests play it in a pretend Roblox, seconds after an edit. A
compiler turns it into Luau, and gate delivers it into Studio.

This is the heart of a whole game, a lamp that players switch and a count that is saved (`games/hello`):

```blood
@derive(Thing)
pub struct Lamp { body: Body, bulb: PointLight, lit: bool, switched: Moment }

namespace lamp

/// On or off, twice a second at most.
pub fn switch(mut by: Person, mut lamp: Lamp, step: Step) fails { No } {
    lamp.switched.again(step, 0.5)?
    lamp.lit = !lamp.lit
    by.kept.presses += 1
}
```

You write no networking, no saving and no code for sides. The player's own device answers at once, the server has the last word,
and the count is there again on the next server.

## What you need

Windows 10 or 11 on a processor with AVX2, [git](https://git-scm.com) and [bun](https://bun.sh). The first command fetches Blood and
Luau, 127 MB, into `~/.cache/roblox-blood`. Nothing is installed. That is enough for `new`, `check`, `list` and `quick`; only long
tests, like some of the gym, are too much for `quick` without the two tools below.

`test` and `build` turn Blood into Luau. The compiler for that is built on your computer when you first ask for it: once, in about a
quarter of an hour, with 6 GB of memory and 2 GB of disk. It needs zig 0.17 and Microsoft's C++ build tools, and then a new terminal:

```
winget install zig.zig --version 0.17.0
winget install Microsoft.VisualStudio.2022.BuildTools --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

To play a game in Roblox you also need Studio and [gate](https://github.com/StephenSHorton/gate).

## Try it

| | |
|---|---|
| Play the tests of a small game | `bun blood.ts quick hello` |
| Change something | `games/gym/mech.blood`, then `bun blood.ts quick gym "mech"` plays the tests with that word, seconds later |
| Begin a game of your own | `bun blood.ts new harbour` |
| Play the gym in Roblox | `bun blood.ts build gym`, then gate, into a place of your own (`framework/GUIDE.md`, "Into Roblox"): a mech, a training kaiju, a hangar door, a shop, a briefing |

`framework/GUIDE.md` is how a game is written. `framework/README.md` has every command.

## What is where

| Folder | What it is |
|---|---|
| `games/` | `gym`, the exhibit; `hello`, the pattern for a new game |
| `framework/` | the words a game is written with, the pretend Roblox for its tests, and the side to the real one |
| `compiler/` | Blood to Luau. What it cannot translate it refuses, with the line and what to write instead |
| `ground/` | what real Roblox did with all this by hand, before there was a framework: measurements |

The research behind it, with every decision and its evidence, is a repo of its own that is not public: `roblox-blood-research`,
`design/final/DESIGN.md`.
