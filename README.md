# Roblox Transfusion

[![The name in red bricks. Behind them a mech with a column of blood on its back, and the light of its lamp over the upper row.](site/public/card.png)](https://hortonsoftware.github.io/roblox-transfusion/)

Write a Roblox game in [Blood](https://github.com/anomalyco/blood). Its tests play it in a pretend Roblox, seconds after an edit. A
compiler turns it into Luau, and [gate](https://github.com/StephenSHorton/gate) delivers it into Studio.

**[See what it does, and play the gym in your browser](https://hortonsoftware.github.io/roblox-transfusion/)**

Unofficial: made by neither Roblox nor Anomaly. Early: tried in Roblox Studio with one and two players, never on a live server.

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

You write no networking, no saving and no code for sides. What a player drives answers at once, the server has the last word,
and the count is there again on the next server.

## What you need

Windows 10 or 11 on a processor with AVX2, [git](https://git-scm.com) and [Blood](https://github.com/anomalyco/blood), 0.0.25 or 0.0.26.
The commands here are a program in Blood, which Blood builds before it runs it. For that it needs Clang and Microsoft's C++ build tools,
and finds both where their installers put them:

```
winget install LLVM.LLVM
winget install Microsoft.VisualStudio.2022.BuildTools --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

The first command fetches Blood 0.0.25 and Luau, 127 MB, into `~/.cache/roblox-blood`. That is enough for `new`, `check`, `list` and
`quick`. `test` and `build` turn Blood into Luau. The compiler for that is built on your computer when you first ask for it: once, in
about a quarter of an hour, with 6 GB of memory and 5 GB of free disk.

To play a game in Roblox you also need Studio and [gate](https://github.com/StephenSHorton/gate).

## Try it

| | |
|---|---|
| Play the tests of a small game | `blood run -- quick hello` |
| Change something | `games/gym/mech.blood`, then `blood run -- quick gym "mech"` plays the tests with that word, seconds later |
| Begin a game of your own | `blood run -- begin ../harbour`: a git repo beside this one, in which all these commands work |
| Play the gym in Roblox | `blood run -- build gym`, then gate, into a place of your own: its number goes into `games/gym/default.project.json`, at `servePlaceIds` (`framework/GUIDE.md`, "Into Roblox"). Its sounds are not heard there: Roblox plays these recordings only in games that their owner has allowed |

`framework/GUIDE.md` is how a game is written. `framework/README.md` has every command. The gym is the exhibit: a mech, a training
kaiju, a hangar door, a shop, a briefing.

## What is where

| Folder | What it is |
|---|---|
| `games/` | `gym`, the exhibit; `hello`, the pattern for a new game |
| `framework/` | the words a game is written with, the pretend Roblox for its tests, and the side to the real one |
| `compiler/` | Blood to Luau. What it cannot translate it refuses, with the line and what to write instead |
| `command/` | the commands, written in Blood as well |
| `ground/` | what real Roblox did with all this by hand, before there was a framework: measurements |
| `site/` | the page, itself written in Blood; `docs/` is what it builds, served as it is |

## License

[MIT](LICENSE). What comes from others is named in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
