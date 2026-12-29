# Roblox games in Blood

Write a Roblox game in Blood. Its tests play it in a pretend Roblox, seconds after an edit. A compiler turns it into Luau, and
gate delivers it into Studio.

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

## Try it

| | |
|---|---|
| Play the gym | open the place "Blood Proof" in Studio and press Play: a mech, a training kaiju, a hangar door, a shop, a briefing |
| Change something | `games/gym/mech.blood`, then `bun blood.ts quick gym "mech"` plays the tests with that word, seconds later |
| See it in Roblox | `bun blood.ts build gym`, then gate (`framework/GUIDE.md`, "Into Roblox") |
| Begin a game of your own | `bun blood.ts new harbour` |

`framework/GUIDE.md` is how a game is written. `framework/README.md` has every command.

## What is where

| Folder | What it is |
|---|---|
| `games/` | `gym`, the exhibit; `hello`, the pattern for a new game |
| `framework/` | the words a game is written with, the pretend Roblox for its tests, and the side to the real one |
| `compiler/` | Blood to Luau. What it cannot translate it refuses, with the line and what to write instead |
| `ground/` | what real Roblox did with all this by hand, before there was a framework: measurements |

The research behind it, with every decision and its evidence: `../roblox-blood-research/design/final/DESIGN.md`.
