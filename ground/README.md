# Step one: does the ground hold?

The framework wants to leave a lot to Roblox's Server Authority: one function runs on the server and on the player's device, the
device runs ahead, and Roblox puts it back when it was wrong. This folder tries that by hand, in plain Luau, without compiler and
framework, before anything is built on it. `src/ground/init.luau` is the trial, `results/` holds every run,
`bun save.ts LOG NAME` takes the newest run out of the log of a Claude Code session and prints it as a table.

All runs: 29 December 2026, real Roblox (a hidden copy of the place "Blood Proof"), `AuthorityMode = Server`, the step at 60 Hz,
one player in one Studio process (two in the last part), on a busy PC. The slow lines are Studio's own imitation, with Roblox's presets: "4G" is 100 ms
there and back with up to 50 ms jitter and half a percent lost, "3G" is 330 ms with up to 160 ms jitter. **Not tried here: a real
phone, a real server.**

## What was asked, and what came out

**A device guessed wrong, and nothing changed on the server. Does it come back?** Not by itself. A boost that the server refuses
leaves the machine 28 studs away from the truth, for good. Two rules cure it:

1. When the server refuses something, it writes one harmless attribute on the machine in the same step. The device is right again
   0.2 s after the press on 4G, 0.5 s on 3G; place and values come back in the same frame.
2. Once a second the server writes that attribute without a reason. That brings back what only the device had wrong (0.4 s on 4G,
   0.7 s on 3G), for about ten steps played again each second.

The write works on the machine's `Model`, on the root part of its assembly, on the character's root part, on the value itself, and
as a nudge of the place. It does not work on a part that is not the root of its assembly, nor as a nudge of the speed.

**What does a device guess at all?** Of parts that hang together Roblox marks only the root part and the `Model` as `Predicted`; all
other parts say `None`, also a machine's own body when the driver's seat is the root. So a rule must ask about `AssemblyRootPart`.

**How far does the machine jump in honest driving?** With turns and boosts, 12 seconds a run:

| Line | Runs | Put back | Farthest jump | Jumps over 2 studs |
|---|---|---|---|---|
| none | 1 of 6 s | 0 | 0 | 0 |
| 4G, without rule 2 | 1 | 0 | 0 | 0 |
| 4G, with both rules | 1 | 13 | 0.1 studs | 0 |
| 3G, without rule 2 | 4 | 4 to 12 | 0.8 to 1.1 | 0 |
| 3G, with both rules | 5 | 16 to 26 | 0.8 to 4.3 | 0 to 2, all in a boost |
| 3G, Roblox's own character walking | 2 | 4 and 7 | 0.5 and 0.9 | 0 |

A jump is two to three steps of late input: 1 stud at walking speed, 4 in a boost at 90 studs a second. Roblox's own character
does the same on the same line, so our part adds nothing. The bar was "nothing seen jumps more than a stud or two": it holds on 4G,
and on 3G for everything but a boost.

**A crowd of 200 awake.** The step costs the server 0.4 to 1.7 ms. When the crowd bumps into the machine, it goes wrong: 182 times put back
in 12 s, jumps up to 14 studs, 30 frames a second. When it does not bump into it: 60 frames, 46 times put back, two jumps over a stud.

**A big thing that the server drives rams the machine at 60 studs a second** (4G, 11 s):

| | Put back | Farthest | Over 1 stud |
|---|---|---|---|
| the device only shows it | 74 | 3.0 | 15 |
| the device guesses its body, not its rule | 97 | 2.5 | 15 |
| **the device runs its rule ahead too** | 22 | 0.9 | 0 |
| they do not bump | 104 | 0.0 | 0 |

So: **what a device guesses may only bump into what it guesses too, with its rule.** This is where one language on both sides pays: the
kaiju's rule is there already.

**Does part of a step come later than the rest?** Yes, now and then: with 20 values written in every step, about 1 frame in 1,000 shows
some of them one or two steps older than the others; with 200 crawlers in the air 1 frame in 12, up to five steps. A device may not
assume that what it does not guess arrives whole.

**Health, seat and place after a wreck** come back in the same or the next few frames (0.56 s on 4G, 0.86 to 0.91 s on 3G after the order was sent).

**Two players on one server, who run at each other** (two machines with a pilot each, 11 s a run, the worse of the two devices):

| | Put back | Steps played again | Farthest | Over 1 stud |
|---|---|---|---|---|
| no delay, they bump, Roblox guesses the other one | 123 | 530 | 3.3 | 13 |
| 4G, they bump, Roblox guesses the other one | 203 | 2,348 | 6.8 | 18 |
| 4G, they bump, the other one is only shown | 72 | 838 | 3.0 | 6 |
| 4G, they go through each other, Roblox guesses the other one | 187 | 2,162 | 0.2 (once 3.0, when the PC stood still for 98 ms) | 0 (1) |
| **4G, they go through each other, the other one is only shown** | 12 | 138 | 0.4 | 0 |

What one player alone does not show: Roblox guesses every loose part near a player by itself, also the machine of another player,
whose keys it does not know. That costs a device fifteen times the steps and is wrong more often. So everything that a device does not
run ahead with its rule gets `PredictionMode.Off`. It has to be set on the parts: on the `Model` alone it changes nothing for the part
that carries the rest (the seat stayed `Predicted`).

Moving many parts at once with `workspace:BulkMoveTo` works inside a step, on the server and on a device, for fast and for loose parts.

## Verdict

The ground holds, on three conditions that the framework must keep by itself, so that nobody who writes a game has to know them: the two
rules above; that a device guesses only what it runs ahead with its rule; and that what it guesses only bumps into what it guesses too. Two
players' machines therefore go through each other. Open: a real phone.
