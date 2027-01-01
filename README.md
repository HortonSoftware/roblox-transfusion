# Roblox Transfusion

[![The name in red bricks. Behind them a mech with a column of blood on its back, and the light of its lamp over the upper row.](site/public/card.png)](https://hortonsoftware.github.io/roblox-transfusion/)

A free framework for writing Roblox games in [Blood](https://github.com/anomalyco/blood), a new programming language. Tests play your game in
a small simulation of Roblox, seconds after an edit. A compiler turns it into Luau, and [gate](https://github.com/HortonSoftware/gate), a separate
tool, copies it into Studio.

**[See what it does, and play the demo game in your browser](https://hortonsoftware.github.io/roblox-transfusion/)**

Unofficial: not made by Roblox, nor by Anomaly, who make Blood. Early: games made with it ran only in Roblox Studio so far, with one player
and with two, never on a live server.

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

You write no networking and no saving, and nowhere whether a line runs for the player or on the server. What a player drives answers at
once, the server has the last word, and the count is still there on the next server.

## Begin a game

On Windows, in PowerShell:

```
irm https://hortonsoftware.github.io/roblox-transfusion/install.ps1 | iex
transfusion begin mygame
```

On a Mac, in Terminal:

```
curl -fsSL https://hortonsoftware.github.io/roblox-transfusion/install.sh | sh -s begin mygame
```

This puts one program, `transfusion`, into your user's own folder and on your PATH (what it does:
[on Windows](site/public/install.ps1), [on a Mac](site/public/install.sh)). With [Rokit](https://github.com/rojo-rbx/rokit),
`rokit add --global HortonSoftware/roblox-transfusion transfusion` brings it too. Then `begin` makes `mygame`: a git repo with a small
game that works and all that it is written with. In it:

| | |
|---|---|
| play its tests | `transfusion quick` |
| change something | `games/mygame/lamp.blood`, then `transfusion quick` again, or `transfusion quick "lamp"` for the tests with that word |
| play them as the Luau that Roblox gets | `transfusion test` |
| make a project for Studio | `transfusion build`, then [gate](https://github.com/HortonSoftware/gate) (`lib/GUIDE.md`, "Into Roblox") |
| get a newer framework | `transfusion take` |

`lib/GUIDE.md` is how a game is written.

## What it needs

One of these, and to play a game in Roblox also Studio and [gate](https://github.com/HortonSoftware/gate):

- **Windows** 10 or 11 on a processor with AVX2, and [git](https://git-scm.com) (`winget install Git.Git`). Where Windows lacks Microsoft's
  C++ runtime, the install line says so: `winget install Microsoft.VCRedist.2015+.x64`. The programs are not signed: where Smart App Control
  is on, Windows blocks them.
- **A Mac** with Apple's chip and macOS 26 or newer, for which Luau is built, and git (`xcode-select --install`, which brings Clang as well).
  The programs are not signed by a developer that Apple knows: macOS lets them start when the line above has fetched them, and blocks a zip
  that you fetched with your browser.

The first game fetches Blood 0.0.30, Luau, the framework and its programs into `~/.cache/roblox-blood`: about 150 MB on Windows, and 175 MB on a
Mac. Nothing else is installed. To be rid of it all, delete that folder and the one of the program, and take the latter out of your PATH: on Windows
`%LOCALAPPDATA%\Programs\roblox-transfusion`, on a Mac `~/.local/share/roblox-transfusion`, which stands in `~/.zshenv`.

## Look at the demo game

It is called `gym`: a mech (a big robot that a player drives) against a kaiju (a giant monster), with a door, a shop, and a cutscene with
a vote. It is in this repo, and `transfusion` works in a clone too:

```
git clone https://github.com/HortonSoftware/roblox-transfusion
cd roblox-transfusion
transfusion quick gym "door"
```

If it says that it has to be built from its sources, `main` is ahead of the last release: `git checkout` the newest tag.

Change something in `games/gym/door.blood` and play it again. To play the gym in Roblox: `transfusion build gym`, then gate, into a place of
your own. Its number goes into `games/gym/default.project.json`, at `servePlaceIds` (`framework/GUIDE.md`, "Into Roblox"). Without Blood, write
`transfusion` there in place of `blood run --`, at `land`. The gym's sounds are not heard in your place: Roblox plays these recordings only in
games that their owner has allowed.

`framework/README.md` has every command.

## Without our programs

With Blood and Clang on your computer, `blood run -- quick` does the same as `transfusion quick`, and so with every other command, in a clone
and in the repo of a game. In a clone, `blood run -- begin ../mygame` begins a game beside it. It takes
[Blood](https://github.com/anomalyco/blood) 0.0.25 or newer, tried up to 0.0.30, and Clang. On a Mac `xcode-select --install` brings Clang. On Windows
it takes Microsoft's C++ build tools too, and Blood finds both where their installers put them:

```
winget install LLVM.LLVM
winget install Microsoft.VisualStudio.2022.BuildTools --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
```

Whoever changes `command/`, `start/` or `compiler/` needs them as well. The finished programs belong to the sources of a release
(`programs.txt`); from any other sources they are built on your computer when they are needed. For the compiler that takes, the first time,
about a quarter of an hour, 6 GB of memory and 5 GB of free disk.

With Clang, `quick` is also faster: it plays the tests as a program. Without it, those that you name by a word are played in Blood's own
machine, and all of them as Luau.

## What is where

| Folder | What it is |
|---|---|
| `games/` | `gym`, the demo game; `yard`, where each newer part has a small example; `hello`, the pattern for a new game |
| `framework/` | the words a game is written with, the small simulation of Roblox for its tests, and the side to the real Roblox |
| `compiler/` | Blood to Luau. What it cannot translate it refuses, with the line and what to write instead |
| `command/` | the commands, and `transfusion` itself, written in Blood as well |
| `ground/` | what real Roblox did with all this by hand, before there was a framework: measurements |
| `site/` | the page, itself written in Blood; `docs/` is what it builds, served as it is |

## License

[MIT](LICENSE). What comes from others is named in [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).
