# Writing a game here

A game is a Roblox place and a few Blood files. **A thing is an instance with a tag; its struct says what it carries. A function says what it is by what it takes.** Nothing is registered anywhere, and you write no networking and no saving, and nowhere whether a line runs for the player or on the server. The examples are from `games/gym` and `games/yard`, which only the framework's own repo has: in yours, write the name of your game where a command says `gym`.

Read to the end of "Adding other things", then "Tests" and "Blood, where it surprises". The rest is for when your game needs it: a section each for things with a state of their own in a bag, for lines, aiming and many things, for what moves only for the eye, for tools, scenes, ways round walls and trips to another place, and for the way into Roblox.

## One thing

In the place, which a test reads as text: one instance a line, children two spaces deeper. `games/gym/place.txt` is the gym, as gate wrote it down; the made-up places of the tests stand in `games/gym/places_tests.blood`.

    Door Model #Door @0,3,-20 Stay=3
      Hinge HingeConstraint
      Prompt ProximityPrompt :ActionText="Open" Asks="Open"

`#Door` is the tag, `@` where it stands, `Stay=3` an attribute, `:ActionText=` a property. In the code (`games/gym/door.blood`):

    @derive(Copy, Word) pub enum Leaf { Closed, Opening, Open, Closing }

    @derive(Thing)
    pub struct Door { body: Body, hinge: Hinge, leaf: Phase<Leaf>, stay: f64 = 3.0 }

The field `stay` is the attribute `Stay`. The type of a field says what it is:

| Type | What it is | What you do with it |
|---|---|---|
| `bool` `u32` `f64` `str` `Vector3` | one attribute | a text has 50 letters at most |
| a list of names, `Item` | one name out of the list | `@derive(Copy, Eq, Word, Cell)` in front of the enum |
| `Phase<Leaf>` | one name, and since when | `.go(.Open, step)`, `.is(.Open)`, `.age(step)`, `.now` in a `match` |
| `Set<Item>` | several names | `.has(x)`, `.add(x)`, `.remove(x)`; in Properties `Owns = "Power, Coolant"` |
| `Counts<Ore>` | how many of each name | `.of(.Iron)`, `.add(.Iron, 3)`, `.take(.Iron, 5)?` refuses with "2 more Iron" and takes none; in Properties `Ore = "Iron 12, Gold 3"` |
| `Moment` | when it last happened | `m.boosted.again(step, 3.0)?` happens now, or refuses with "Ready in 2"; `p.kept.gift.today(step)?` once a day, from midnight in UTC, or "Ready in 5 h"; `.mark(step)`; `.ago(step)` seconds; `.left(step, 3.0)` whole seconds until it may happen again, 0 when it may; `.just(step)`: it happened in the step before |
| `Who` | a player | `.is_some()`, `.is_none()`, `Who.none()`. `Vec<Who>` holds several, and keeps those who left: who fought tonight. Not on a pilot or a mech |
| `Body` | where it is and how it moves | `.at`, `.facing` (which way it looks), `.vel` (which way and how fast it goes), `.run(dir, speed)` (along the ground, however high `dir` points), `.fly(dir, speed)`, `.stop()`, `.stopped()`, `.near(point, studs)`, `.here` (false: put away), `.part_of(kaiju.body)` (stands inside its model, like a plate of its armour) |
| `Home` | where the builder put it, and which way it faced there | `.at`, `.facing`. Write it behind the `Body`; the place fills it in and your rules read it: a door turns in its frame, a lift comes back to its floor |
| `Seat` | a seat with the field's name | `.who` sits in it. A thing may have several; who sits in the first one drives |
| `Hinge` | a hinge with the field's name | `.target_angle` |
| `packs.Pack<Gear>` | things that each have a state of their own, in a bag or a crate | see "Things that each have a state of their own" |
| `ways.Way` | a way round walls, for a thing that the server moves | `g.body.run(g.way.to(point, g.body), 14.0)` in every step in which it should walk; `.there()` within 3 studs of the point, `.lost()` there is no way, or it does not get on. See "Ways" |
| `ways.Landing` | on the pilot: to a far place in the same map | `.go(point, step)` loads it on their device and then puts them there; `.free()?` refuses while they are on the way; `.on_way()`. See "Ways" |
| `trips.Trip` | on the pilot, as `trip`: to another place of the same game | `.go(Port.Island, lead, "Dawn", step)`; `.free()?` refuses while they are on the way; `.words()` for the screen. See "Trips" |
| any class of Roblox: `SpotLight`, `AudioPlayer` .. | the child with the field's name | its properties: `m.lamp.brightness = 8.0`, `m.motor.playback_speed = 1.5`. With `@Thing(optional: true)` in front of the field the child may be missing, and then nothing comes of it |

`transfusion fields gym` prints every thing with its attributes, what they may hold and who has them when.

## What a function takes says what it is

The build looks at every `pub fn` behind the line `namespace ..`. `transfusion list gym` says what it understood.

| Its head | What it is |
|---|---|
| `fn boost(by: Pilot, mut mech: Mech, step: Step) fails { No }` | **an ask**: something a player can want, called `Boost` (`go_home` is `GoHome`). A key, a prompt or a button in the place asks for it by that name |
| `fn swing(mut door: Door, pilots: Things<Pilot>, step: Step)` | **a rule**: runs by itself in every step, once for each door. Do not call it |
| `fn burn(mut body: Body, mut heat: Heat, step: Step)` | **a rule for parts**: runs once for everything that has a field of each of these types, whatever kind it is |
| `fn listen(mut ears: Ears, body: Body, all: Every<Noise>, step: Step)` | the same rule, and it sees **every** `Noise` there is, whatever has it: `for one in all.rows { .. one.body.at .. one.part.reach .. }`. They are copies, as they were before the rule began, also of what is put away (`one.body.here` is false) |
| `fn bucket(crane: Crane, mut joints: Joints, mut swing: Swing, frame: Frame)` | **a rule that only draws**: it bends the joints of a thing, on every device for itself, before each picture. See "What moves only for the eye" |
| `fn harbour(mut s: Story<World>, step: Step) fails { Later }` | **a scene** of the story |
| `fn show(mut hud: Hud, me: Pilot, ..)` | **a screen** of one player, filled in from nothing in every step |
| `fn one_seat(p: Pilot, mechs: Things<Mech>) -> Law` | **a law**: what must hold after every step of every test, for each pilot. `must(so, "what is wrong otherwise")`. It only looks. With parts, `(ears: Ears, body: Body)`, for each thing that has them |
| `fn grow(nest: Nest) -> Vec<Crawler>` | what a procedural model grows in Studio |
| a plain `fn`, without `pub` | your own helper in this file |
| `pub fn Kaiju.stun(mut k: Kaiju, seconds: f64, step: Step)` **above** the line `namespace` | a helper for every file: `k.stun(4.0, step)` |

What stands behind `namespace mech` other files reach by its name: `mech.REACH`, `mech.BOOST_FOR`.

After the first one, take whatever you need, in any order: `mut mechs: Things<Mech>` is all of them, `mission: Mission` is the only one there is (its struct says `@Thing(one: true)`), `step: Step` is the time and what players hold (`step.push(who)`, `step.holds(who, Ask.Boost)`). `mut` when you change it.

In an ask, one thing taken alone (`mech: Mech`) is the one whose prompt was used, else the one the player sits in. Without one the ask is refused before your code runs. A thing can have several prompts; each says in `Asks` what it is for. An ask may also take one name from a list, like `item: Item` in `shop.buy`, or a `pick: packs.Pick`, which says one thing in a bag. Whoever takes one mech may take all of them too, without `mut`: `others: Things<Mech>` shows them as they stood before, this one among them.

**An ask first refuses, then does.** Say no with `fail because("Taken")`, in words for the player. Its button and its prompt show those words, the button fades, and nobody can press them, for as long as it would refuse, so no rule is written twice. A player's device sends the name, where its stick points (at most all the way, whatever it says) and where they aim, and nothing else counts. Refuse where nothing would happen, or the button is bright and does nothing.

`Things<T>`: `each { mut m => .. }`, `near(point, studs) { mut m => .. }`, `around(point, studs) { m => .. }` (the same, only to look at), `any`, `none`, `count`, `first`, `nearest(point, { m => .. })`, `nearest_within(point, studs, { m => .. })`, `all()`, `wake(n) { mut m => .. }` (bring in what was put away), `asleep()` (how many there are to wake), `home()` (as the builder left it). All but `all`, `asleep` and `home` skip what is put away.

Nothing waits: keep a `Moment` or a `Phase` and look at its age. What is not in a field of a thing is gone after the step.

**Rules hear of each other through moments.** One marks `k.died.mark(step)`, any other asks `k.died.just(step)`, or of all of them, `crawlers.just(step) { c => c.squashed }` (how many, also those put away since). Every rule sees it in one step and no more, whichever runs first. There is nothing to connect and nothing to let go of.

**The order of the rules** stands in `games/gym/order.txt`; the build adds a new one at the end and says which others touch the same things. A rule, a scene or a screen that stops with a mistake is undone and left out, a rule only for the thing at which it stopped, and the game goes on without it. It is tried again after 5, 10, 20 and 40 seconds, then every minute. Each stop counts in Roblox's Error Report (Creator Dashboard, Monitoring).

## Where a value lives decides who has it

- On the **mech**: it stays with the mech. The next pilot finds it as it is, and who drives feels a change at once.
- On the **pilot**: it goes with the player from mech to mech, and is gone when they leave the game. A long wait there ends when somebody leaves and comes back.
- In the pilot's **`Kept`**: it is saved. A `Moment` there too: a wait in `Kept` is not cut short by leaving and coming back. It reaches the pilot's own device and no other. What all may see goes into a group of its own, `@Cell(saved: 1, seen: "all")`; the build refuses an ask, a screen or a rule that would look for more on a device.
- On the **mission**: one for everybody.

A player feels at once what happens to their own pilot and to the mech they sit in: their device works those two out ahead. What is in `Kept`, and everything else, they see when the server has done it, a moment later. You never ask where you are. Everybody can read what stands on an instance. Secret are only these: what is in `Kept`, which that player can read, a pack in a thing, which those can read for whom it is open, and a group with `@Cell(hidden: true)`, which nobody can but the server.

**What people use with their own hands and walk through, a door or a lever, says `@Thing(near: 24)`.** Then the devices of all players within 24 studs work it out ahead as well, its rules and its asks: the leaf moves as soon as they use the prompt, and nobody bumps into one that is long open on the server. The studs count from where the thing stands now, so say more than it moves. Leave it away from what runs after people: what others do a device hears late, so it would be wrong all the time. A thing with a `Seat` cannot have it, and what somebody drives they feel at once anyway. Roblox loads on a device only what is near its player, and a rule that runs ahead there does not see the rest: a door would not know that its breaker, far away, is off. Write `:ModelStreamingMode="Persistent"` on the breaker in the place, and every device has it at all times.

**What a player can carry.** Roblox takes 64 attributes of 1,024 bytes together on an instance that a device works out ahead. A player has three of them: the figure has what stands on the pilot, the player instance has what all may see of `Kept`, and a trip, and a box that only they get has the rest of `Kept`. `transfusion fields` shows how full each is, and the build refuses what would be too much. Roblox's script `Animate` keeps 13 attributes more on the figure. When yours may not fit beside them the build says so at its end: then put a `LocalScript` of your own called `Animate` into `StarterPlayer.StarterCharacterScripts`, and Roblox leaves its own away.

## Things that each have a state of their own

`Set` and `Counts` know only how many. A rifle with 17 rounds left and a quarter worn is a thing of its own, and lies in a `packs.Pack`:

    @derive(Copy, Eq, Word, Cell) pub enum Make { Rifle, Magazine, Bandage }
    /// One thing in a bag or a crate. Any struct of plain fields will do.
    @derive(Cell) pub struct Gear { make: Make, rounds: u32, worn: f64 }

    @derive(Cell) @Cell(saved: 1) pub struct Kept { credits: u32, bag: packs.Pack<Gear> }
    @derive(Thing) pub struct Crate { body: Body, loot: packs.Pack<Gear> }

| You write | What it does |
|---|---|
| `p.add(gear, size, room, step)?` | a new thing, in the first place where it fits; gives its number. Refuses with "No room" |
| `p.all()`, `p.is_empty()` | a copy of everything in it: `one.it` is the gear, `one.no` its number, `one.x`, `one.y`, `one.size` where it lies |
| `p.find(pick)?` | a copy of the one that somebody picked. Refuses with "It is gone" |
| `p.change(no) { mut g => g.rounds -= 1 }?` | changes one |
| `p.give(pick, mut other, room)?` | moves one. It first looks whether both sides can, so a refusal has moved nothing |
| `p.give_all(mut other, room)` | as many as fit, for a death or "take all" |
| `p.lay(pick, room)?` | puts it elsewhere in the same pack, or turns it |
| `p.split(no, room, step) { mut rest, mut part => .. }?` | makes two of one: half the rounds, a sight taken off |
| `p.remove(no)?` | used up; gives back what it was |
| `p.open(who)`, `p.is_open(who)`, `p.shut { who => .. }` | who may look in; `shut` closes it for those for whom the block says yes |

`size` and `room` are both a `packs.Size { wide: 5, high: 2 }`. The room `packs.Size {}` is a plain list without places. A thing keeps the size with which it was added. **Move with `give`, never with `add` and `remove`:** that would be another thing with another number, and after a crash it could be there twice.

### Which one: an ask with a pick

An ask can have a `pick: packs.Pick` behind the things it is about. A button on the screen says which:

    /// Out of the crate, into my bag.
    pub fn take(mut by: Pilot, mut crate: Crate, pick: packs.Pick) fails { No } {
        if !crate.loot.is_open(by.who) { fail because("Look in first") }
        crate.loot.give(pick, mut by.kept.bag, BAG)?
    }

    pub fn show(mut bag: Bag, me: Pilot, crates: Things<Crate>) {
        let .Some(crate) = crates.first({ c => c.loot.is_open(me.who) }) else { return }
        for one in crate.loot.all() {
            bag.loot.card { mut c => c.name.text = name_of(one.it.make); c.take.asks_for(Ask.Take, one.pick()) }
        }
    }

`one.pick()` also says about which crate it is. `.to(x, y)` adds a place, `.turned()` turns it a quarter round, and `one.pick().into(crate.loot)` is for the other way: a thing of my bag, about that crate. An ask with a pick comes from buttons only, not from a key or a prompt. The button gets its reason or its grey like any other. Write the name of the ask out in `asks_for(Ask.Take, ..)`: the build reads there which asks go by a pick, also those without a `pick` of their own, such as `asks_for(Ask.TakeAll, one.pick())`.

**Such an ask is about whatever thing in reach the device says**, and not about the seat in which the player sits. When it has to be their own, ask for that: `if turret.seat.who != by.who { fail because("Not yours") }`. Of an ask without a pick no device can say what it is about.

`games/yard` has all of it: `crate.blood`, and the screen in `bag.blood`.

### Who has what is in it

- **A pack in `Kept`** goes to its owner, as all of `Kept` does.
- **A pack of a thing** is on the server alone. On a device it is empty, until the server has opened it there with `open`. Then that player's device has a copy of the whole pack, and every change of it, until `shut`. Nobody else has anything. `is_open` tells a screen. In Studio you find the contents in `ServerStorage.BloodHidden`, under the number that the thing has as `ThingId`, and the copies in the player's `PlayerGui.BloodKept`.
- So write a rule that shuts it for who went away: `crate.loot.shut { who => pilots.none({ p => p.who == who && p.body.near(at, 12.0) }) }`.
- That a crate stands there, and its model, everybody sees.
- `@Cell(hidden: true)` over a group does the same for plain fields, without `open`: only the server ever has them.
- **A rule that runs ahead must not go by any of this.** On a device the crate is empty and the hidden group blank, so the rule would decide otherwise there, in every step. The build refuses it: with `@Thing(near: ..)` on the crate also for `crate.loot.is_empty()`. Write what all may see into a field of its own, `crate.full`, in the ask that changes the pack, or leave `near` away. To `open`, `shut` and `add`, and to write a hidden field, is fine.

The server checks a pick: a number that is not in this pack is "It is gone", a place outside or on something else is "No room there", and it is about a thing in reach. Whether the crate is open for them is for your ask to say; the build refuses an ask that takes out of the pack of a thing and does not ask `is_open`, also when a helper does the taking: `crate.empty_into(mut by.kept.bag)`. It does not see through a helper that is given the pack alone, `empty(mut crate.loot)`, nor whether you asked about the right one of two.

### Several rooms

A belt, a bag and pockets are three packs in `Kept`, each with its own room, and `one.pick()` names one thing in all of them. Which one it lies in, `find` tells, and where it shall go is the ask: `ToBelt`, `ToBag`.

    pub fn to_belt(mut by: Pilot, pick: packs.Pick) fails { No } {
        if (try by.kept.bag.find(pick)) is .Ok(_) { by.kept.bag.give(pick, mut by.kept.belt, BELT)? } else { by.kept.belt.lay(pick, BELT)? }
    }

Packs do not go into packs. Fittings are fields of the gun; one that is taken off becomes a thing by `split`.

### Saves

- Two players between whose saves something went, in whatever way, are written in the same step. So when a server dies, a rifle that somebody gave away is with one of them and not with both or none. Two entries of a data store cannot be written as one: when one of the two fails and the server dies in the seconds before it is tried again, a thing can still be there twice or be lost. The same goes for what `split` made of it: the half that was given away is written together with the rest.
- What lies in a crate or on the ground is not saved. It goes with the server. So what went from one to the other **through a crate** can be with nobody after a crash: the first was written after they put it in, and the second not yet since they took it out. That is at most the half minute between two saves. It is never there twice.
- Rounds that are poured together leave no number behind. Let a magazine be a thing.
- `saves.lock` names what is in a pack. Fields and lists may grow. `upgrade` mends one with `old.each_in("Bag") { mut one => one.put("Worn", .Num(0.0)) }`, and `one.vals = []` takes the thing away.
- A text that players typed belongs into a pack only after it was filtered.
- The text of a place cannot fill a pack. A rule does, as `crate.fill` in the yard.

### What it costs

- A thing with three fields has about 30 letters, and with the numbers of a real server 40 to 50. **Every change sends the whole pack again**, to its owner, or to each who looks in: a bag of 40 is about 2 KB. A big stash is better a pack of its own than part of the bag, and nobody needs a pack open who does not look at it.
- 400 things are the most, then it says "Full". Such a pack is read in about 2 milliseconds and one more goes in in about 6, in plain Luau on a busy Mac; a hundred take about a quarter or less. So do not go through a big one in every step; `is_empty` reads nothing.
- **A screen reads the pack again in every step**, and every button asks whether it can be pressed. In the same plain Luau a screen with a bag of 30 and a crate of 31 takes about 0.9 ms a step and each answer for a button 0.4 ms; with a bag of 300 it is 5 ms and 4 ms. A phone is slower. So leave `show` at once while the screen is closed, and split what has hundreds of things into several packs, of which one is shown.
- Buttons in sight get a new answer about four times a second, as long as all answers together take no more than about 2 ms of a frame; beyond that they take turns. The 122 buttons of the screen above take about half a second. Until then a button looks as before, and the server says no anyway.
- A thing that was split off keeps the number of its whole beside it until the server ends, about 50 letters. A save does not have it.
- A crate that nobody has open sends nothing.

## Adding a control: a horn

1. `games/gym/mech.blood`: the field `honked: Moment` in `Mech`, and

       /// Everybody hears it. Once in two seconds.
       pub fn horn(by: Pilot, mut mech: Mech, step: Step) fails { No } {
           mech.honked.again(step, 2.0)?
       }
2. `games/gym/places_tests.blood`: what presses it, under `Drive` beside `Punch`:

       Horn InputAction
         Key InputBinding :KeyCode="H"

   `Drive` is an `InputContext` in the folder `Inputs` under ReplicatedStorage. A key that stands anywhere else nobody would hear, and the build says so.
   `E`, and `ButtonX` on a gamepad, belong to the prompts; the test of the place says when two things share a key.
   A script of your own that fires a key's `Script` fires the one in `ReplicatedStorage.BloodKeys` as well: presses are counted there, and one that is
   not counted never reaches the server, which no test shows. Each action has a context of its own there, all with the name `Drive`. So look through
   `BloodKeys:GetChildren()` for the one that holds `Horn`; `FindFirstChild("Drive")` may find another key's.
   for fingers a button on the screen, `Horn TextButton Asks="Horn"` under `Hud`, which needs no code;
   and its sound, under `Cues`, `Mech`: `Honked AudioPlayer`. A `Moment` plays the cue `<Tag>.<Field>` for everybody when it happens, a `Phase` plays `<Tag>.<State>` (`Kaiju.Roaring`); a pilot's tag is `Player`. A cue can be a sound, particles, a `ModuleScript`, or a folder with several of them. A `ModuleScript` returns a function, which gets the thing and the text of the moment; what stands above that function runs once on each player's device, as soon as they come in, perhaps before they have a figure or a screen. How far a sound carries, an `AudioEmitter` inside it says (`DistanceAttenuationMode` and `DistanceAttenuationBounds`, in `models/Cues.model.json`), and with `Varies=0.1` it is up to a tenth higher or lower each time, so that it does not tire the ear.

   A client script of your own that listens to the attribute of a `Moment` instead (`GetAttributeChangedSignal`) also hears it when the thing comes into the world: then the time of "never" is written there, -1000000000. Let it pass over values below 0, or a new thing can play the effect though nobody has done anything. (In `Kept` a time below 0 can be a real one, from before this server began.)
3. The gym is where people try things, and `games/gym/place.txt` says what stands there: a stand is `#Exhibit` with what one needs to try it inside it, and what is inside goes back as it was when nobody is near, or when somebody asks for it (`Put back`, in `stand.blood`). `MechSpot` has a mech and a kaiju, so a horn can be tried there already. A new kind of thing needs a stand of its own. Its `Sign` lists the keys by itself while it is empty, and keeps the words you give it. A stand stands where its prompt is: a prompt further than 14 studs from the middle of its thing does nothing, and the output says so. `StarterPlayer Credits=500` says what a visitor starts with. A test sends curious players through the gym and names what nobody could try.

   The 14 count for the player too: whoever stands further from the middle sees the prompt when its own `MaxActivationDistance` reaches that far, and using it does nothing. For a very large thing the number can be raised, `PROMPT_REACH` in `place/things.blood`, which is in `lib` in a repo of your own; the output goes on naming 14.
4. A test in `games/gym/play_tests.blood`, or in a file of your own that begins with `namespace play`.

A new file for a new feature is welcome: start it with `namespace` and a name of its own. All files see each other; nothing is imported.

## Adding other things

| You want | You write |
|---|---|
| a new kind of thing | a struct with `@derive(Thing)`, and its lines in the place |
| something that several kinds have, like a heat or a life | a struct with `@derive(Cell)`, `Heat { lit: Moment, burnt: Moment }`, a field `heat: Heat` in each kind, and a rule for parts. Two of them in one thing need `@Cell(under: true)` at the struct: then `left: Heat` stands at `LeftLit`, and `right: Heat` at `RightLit` |
| a line on the screen | a field `shield: TextLabel` in `Hud`, `hud.shield.text = ..` in its `show`, and `Shield TextLabel` in the place. What you do not fill in is empty. Two things on one screen need two names, a label and a button too |
| a screen that is only open sometimes | a field `@Screen(at: ":Enabled") open: bool`, as in `shop.blood`. While it is closed nobody can click or read what is on it: a test reads `""` |
| a list on the screen | `Cards<Good>` and `shop.goods.card { mut c => .. }` for each row; the card is laid out once in the place |
| something that must never happen | a law, on the page it is about |
| things that fall, drop or come in numbers | a store in the place, `Here=false` or grown, `wake(1)` to bring one in and `asleep()` to refuse when it is empty. See "Many things" |
| who is near, for many that ask | `nearest_within(point, studs, ..)` and `around(point, studs) ..` |
| somebody who sees | `step.clear(eye, other.body.at, [me, other.body])`, see "What stands between" |
| a shot of a player | `step.shot(step.aim(by.who), far, [by.body])`, see "Where a player aims" |
| somebody who finds the way round walls | a field `way: ways.Way`, see "Ways" |
| something to buy | a name in `Item`, its title and its price. Card, rule and save follow. Ask with `by.kept.owns.has(.Power)` |
| something else a player keeps | a field in `Kept` (`pilot.blood`) |
| somebody who cannot walk, runs, or dies | a field `humanoid: Humanoid` in the pilot is the one in their figure: a rule sets `p.humanoid.walk_speed` to 0, 16 or 24 from all that slows them, and their own device feels it at once. `p.humanoid.health` is 0 from a death until they come back |
| another name or another meaning for something saved | raise `saved:`, and mend old saves in `pilot.upgrade`. `games/gym/saves.lock` holds what players have in their saves; a test run refuses what would lose any of it, also what `upgrade` forgets |

## What stands between

A line goes straight from one point to another, and a step says what it meets. In any ask, rule, screen or drawing rule:

| You write | What it is |
|---|---|
| `step.clear(from, to, past)` | nothing is in the way |
| `step.meets(from, to, past)` | what it meets first, an `Option<lines.Met>`: `met.at`, the point; `met.side`, where the side looks to that it met; `met.part`, the name of the part, `"Head"`; `met.made`, what it is made of, `"Concrete"` |
| `met.on(body)` | that part belongs to this one. A plate that somebody wears is a thing of its own: then it is the plate, not who wears it |
| `step.every(0.2, body)` | true in one step out of so many seconds, and for each thing in another one. Ask it first in a rule that looks around: 60 guards then do not all look in the same step |

`past` is who the line goes through, with all that stands in their model. It may be left out. Somebody's own body belongs in there, and so does what they sit in.

A dummy that turns to whoever it can see (`games/yard/dummy.blood`):

    pub fn look(mut d: Dummy, pilots: Things<Pilot>, step: Step) {
        if !step.every(0.2, d.body) { return }
        let (body, eye) = (d.body, d.body.at.add(EYES))
        let seen = pilots.nearest_within(eye, FAR, { p => step.clear(eye, p.body.at, [body, p.body]) })
        ..
    }

For the shot of a player there is `step.shot`, in the next section: it is a `step.meets` that also knows where they aim and what they saw.

- **Lines see the place as it stood when the step began.** What a rule moves, wakes or puts away in this step, they see in the next one.
- **A line meets every part, also one that nobody bumps into.** Glass, smoke and trigger boxes need `:CanCollide=false :CanQuery=false`. Roblox heeds the second only with the first. Water is never met. And if your game has collision groups of its own: in Roblox a line goes through the parts of a group that does not collide with `Default`; a test knows nothing of groups and meets them.
- **A line that begins inside a part does not meet that part.** So a shot begins at the eyes and not at the muzzle, which may stand in a wall.
- **Write what was met onto whoever was hit, not onto the shooter.** The shooter's own device sees the others a little late and would often write another point than the server; it would be put right at every shot. A tracer is drawn by a rule with `frame: Frame`, which asks for a line of its own.
- **A figure has a `Head` and limbs,** and its trunk may be called `HumanoidRootPart`. Name what counts more, and let all else be the body. What somebody wears is never met, so a big hat makes nobody a bigger target; for that the framework turns `CanCollide` and `CanQuery` off on it, in a game that asks for lines.
- **No device says what it hit.** The server casts its own line. A line with an end that is no number counts as met where it begins, by nothing, so whoever forges one sees nobody and hits nobody. One of more than 15,000 studs is cut there.
- **First what costs nothing, the line last:** `step.every`, then who is near, then `step.clear`. In Studio `Try:Invoke("cost")` says under `lines` how many there are in a step, beside the time that a step takes.
- Of a part whose name has a dot in it, `met.part` is what stands behind the last dot.

In a test the parts of the place are boxes. A part is there only when the place gives it a `:Size`, so give a guard a `Head` and a trunk with sizes, or no line meets him; players have both by themselves. What is upright or turned to the sides is met where Roblox meets it, a slanted part is the smallest box around it, and a thing that tilts stays upright. A plate that is a thing of its own goes, turns and is put away with who wears it, until a rule moves or turns the plate itself; but only for lines: its own `body` is carried along in a test and does not turn, and its `here` stays true, as in Roblox. Balls, wedges, meshes and terrain have no shape of their own there. `:Material` is `"Plastic"` unless the place says another.

## Where a player aims

`step.aim(who)` says how a player aims in this step, in any ask, rule, screen or drawing rule, also while no key is down. You send nothing and ask nobody: it travels like the stick.

| You write | What it is |
|---|---|
| `aim.from` `aim.way` | their eyes, and the direction, one stud long. `way` is zero when nobody aims, also for who has no figure, and on a device for everybody but its own player |
| `aim.off(point)` | by how many studs the line misses a point. Behind them it is the distance to their eyes; when nobody aims it is endless |
| `step.shot(aim, far, past)` | what a shot so many studs far meets first, **as the shooter saw it**: an `Option<lines.Met>`. It goes through the shooter and through the bodies in `past`, such as what they sit in |
| `step.seen(aim, body)` | this body where the one who aims saw it, for what is no line: a blast, a cone |
| `aim.late` | how old their picture was, in seconds, 0.25 at most |

A gun that fires once for each press, and goes on while it is held (`games/yard/rifle.blood`):

    pub fn fire(mut by: Pilot, mut runners: Things<Runner>, step: Step) fails { No } {
        if by.rounds == 0 { fail because("Empty") }
        round(mut by, mut runners, step)                                             // the first one
    }
    pub fn burst(mut p: Pilot, mut runners: Things<Runner>, step: Step) {            // a rule: all others
        if p.rounds > 0 && step.holds(p.who, Ask.Fire) { round(mut p, mut runners, step) }
    }
    fn round(mut p: Pilot, mut runners: Things<Runner>, step: Step) {
        if p.shot.ago(step) < 0.1 { return }
        p.shot.mark(step); p.rounds -= 1
        let .Some(met) = step.shot(step.aim(p.who), 300.0, [p.body]) else { return }
        runners.each { mut r => if met.on(r.body) { r.hurt(10.0, step) } }
    }

- **What they point at.** With a mouse it is what lies under the pointer, on any side of the figure, so a camera that looks down from above does as well. With the mouse held in the middle (first person, shift lock), with a gamepad and with fingers it is what lies in the middle of the screen, because there one turns the camera; what stands between the camera and the figure is passed over then. So show a cross there. What stands fast (`Anchored`) and is more than half see-through is never what they point at, such as a roof that your game hides on their device. The way goes from their eyes to that point, 1.5 studs above the middle of the figure, whatever the camera does: a wall right in front of the figure is hit. During a film the aim stays as it was.
- From above with a gamepad or with fingers the middle of the screen is the figure itself, and nothing good comes of it: there let your game aim by the stick, `let aim = step.aim(who); aim.way = step.push(who).unit()`.
- **A button on the screen holds.** One whose ask has an `InputAction` is down from finger down to finger up, and with two fingers, or two buttons for the same ask, until the last one is up. So `step.holds` is the same for a key and for a finger.
- **Others are seen a little late.** A device shows other players and everything that it does not run ahead as they were a moment ago. So on the server `shot` and `seen` put them back to where they stood in the shooter's picture, a quarter of a second at most. Who has just gone behind a wall can therefore still be hit. Walls count as they are now, and so do what is `near`, what the shooter sits in, and whoever was put away meanwhile or is suddenly somewhere else: who comes back at the other end of the map is not hit by a shot at the place where they fell. What hangs on the body of something goes back with that; what only stands in its model and moves by itself goes back on its own way. What is put away now is passed over by `each`, whatever the picture showed.
- **A guard who notices that he is aimed at** asks where he is now: `pilots.any({ p => p.body.near(g.body.at, 80.0) && step.aim(p.who).off(g.body.at) < 3.0 })`. First `near`, which costs less.
- **Where others see a gun point** is a field like any other, `p.look = step.aim(p.who).way`. Everybody is sent it, so write it ten times a second and not in every step.
- The server believes a device only the direction and how old its picture is, within that limit. From where somebody shoots it knows itself. How often, how far and how wide one may shoot is for your asks to say; whoever lets a program aim looks like a good player.
- A game that writes `.aim(` nowhere pays nothing for any of this.

In a test nobody aims until they are told to. `s.aim(ada, "Runner")` follows it as Ada's own screen shows it, and `s.aim_at(ada, point)` is a point:

    s.aim(ada, "Runner"); s.run(0.5)
    s.hold(ada, "fire"); s.run(0.5); s.let_go(ada, "fire")

On `Net.bad()` a picture is older than 0.25 seconds, so a shot at somebody who runs goes behind them. That is no fault of the test. `games/yard/range_tests.blood` has more.

## Many things

Hundreds of crates, a store of dropped things, sixty guards that look for the nearest player: you write them as you write one.

    /// The one within 150 studs that is closest, however many there are
    let .Some(p) = pilots.nearest_within(g.body.at, 150.0, { p => p.humanoid.health > 0.0 }) else { g.body.stop(); return }

    /// Everyone within so many studs, only to look at. `near` is for changing them, and wants `mut`
    pilots.around(g.body.at, 150.0) { p => if p.loud { heard += 1 } }

- `near`, `around` and `nearest_within` look only at what stands around the spot. `nearest` has no limit: where nobody fits it looks at all of them, so in a rule that runs for many things take `nearest_within`.
- **Nothing new is made while the game runs.** What falls, drops or comes in waves lies in the place from the start, put away with `Here=false`, or is grown there by a `ProceduralModel`. `wake(1) { mut d => .. }` brings in the first one. It sets nothing back: give every field its value there. `d.body.here = false` puts it away again.
- **A store can be empty.** `drops.asleep()` is how many still lie in it, and an ask refuses in place of losing something (`games/yard/drops.blood`):

      pub fn drop(by: Pilot, mut drops: Things<Drop>, step: Step) fails { No } {
          if drops.asleep() == 0 { fail because("Too much lies around") }
          drops.wake(1) { mut d => d.body.at = by.body.at; d.what = .Magazine; d.until = step.now + 60.0 }
      }

  Every device knows that number from the server. A big place loads in pieces, and a player far from the store has not loaded what lies in it: what somebody lets fall near them comes to their device when it is woken.
- **A shot that hits at once is no thing.** It is a `Moment` on whoever shoots and a line with `step.shot`; a cue draws it. Only what flies slowly, like a grenade, comes out of a store.
- **A list may be long**, some hundreds of names, and a name may carry one of another list: `enum Ware { Magazine, Scrap(Metal) }` stands on a thing as `What = ScrapTin`, and so does `Scrap { of: Metal }`. A `Set` or `Counts` of such a list looks at every name whenever something is put in or taken out, so it belongs on a player and not on each of many things.
- One rule that takes all guards, `mut guards: Things<Guard>`, costs less than one that takes a guard and `others: Things<Guard>`: for that the step makes a copy of all of them.
- Height does not count when the framework sorts things by where they stand. In a tower where a hundred things stand over each other, `near` is right and not faster.

## What moves only for the eye

How a leg swings is no state of the game: every device can work it out by itself, for each picture, and nobody else needs to hear of it. A rule with `frame: Frame` in its head, in place of `step: Step`, does that.

    namespace looks

    /// What hangs under the crane swings after it. No other rule knows of it.
    pub struct Swing { by: f64 = 0.0, speed: f64 = 0.0, was: Option<Vector3> = .None }

    pub fn bucket(crane: Crane, mut joints: Joints, mut swing: Swing, frame: Frame) {
        swing.after(crane.body.at, frame.dt)                 // a helper of your own
        joints.set("Bucket", Joint { nod: swing.by })
    }

- It runs for each crane that is not put away and stands within 300 studs of the camera, never on the server, and in no order that you would have to think of, as long as each joint belongs to one rule: of two that bend the same one, you see only the later. It takes what a rule takes, but only to look at: as the last step left it, and bodies where this picture shows them. What the game should know of, a hit or a step on the floor, belongs into a rule with `step: Step`.
- `frame.step` has gone on to this picture, so `mech.swung.ago(frame.step)` runs smoothly; `.just(..)` belongs to steps, and a picture can miss one. `frame.dt` is the time since it ran last (60 times a second, also where a slow device makes fewer pictures), `frame.me` who looks, `frame.eye` where their camera is.
- **`mut joints: Joints`** are the joints of this thing. `joints.set("Head", Joint { nod: 0.2 })` bends the `AnimationConstraint` or `Motor6D` with this name, and it stays so until it is set again. `nod`, `spin` and `lean` turn it around its X, Y and Z, in radians; `shift` moves it, in studs; `Joint {}` is how the builder left it. All of it is measured from the way the thing itself stands: for an arm that points at something, take the angle of `crane.body.facing` off. Where an `Animator` plays as well, a joint that you bend is yours, and `Joint {}` gives it back.
- **`mut swing: Swing`** is what the rule remembers: any struct of your own that is no part of a thing. There is one for each crane, on this device alone. It begins with the values that its fields have, or with a `fn Swing.new() -> Swing`, and anew with new code. In the first picture of a crane nothing was before, so `was` begins as `.None`: a `Vector3 {}` would say that the crane came from the middle of the world in a sixtieth of a second. While it is too far away the rule does not run, so `was` is old when it comes back.
- In the place a joint is a line in its thing, `Bucket AnimationConstraint` below `Crane Model #Crane @20,3,0`. What hangs on it is not anchored, is `Massless` and collides with nothing. The server knows nothing of a bent arm: a hit counts where the arm was built, and an arm with a weight would pull at the machine on one device alone, which the server then puts right all the time.
- In a test nothing is drawn until you ask for it: `s.draw(ada, 1.0)` is a second like `s.run(1.0)` in which Ada's device draws, and `s.joint(ada, "Crane", "Bucket").nod` is what was set last. Where the place names joints in the crane, asking for another one fails the test.

## Tools: something finished, for any game

A tool is a folder in `lib` with a package of its own, and one plural word is the name of all of it: `lib/doors`, `namespace doors`. A game takes it with a word in its package.blood, `deps: [Dep { name: "place" }, Dep { name: "doors" }]`. From then on its things, asks, rules, scenes, screens and laws are there as if the game had them in a file of its own, and `list` names them.

- In the place its things have their tag, `Gate Model #Door`, and its asks begin with its name: `Asks="DoorsOpen"`. As with your own, each of them wants a prompt, a key or a button there.
- In your code its types have its name in front: `fn guard(mut doors: Things<doors.Door>, step: Step)`. A `Door` of your own can stand beside them, with another tag: `@Thing(tag: "Plank", many: "planks")`.
- **A tool does not know what a player is in your game.** What it needs of one is a part, and you give your player a field for it: `keys: doors.Keys`, in `Kept` when it shall be saved (and old saves are mended in your `upgrade`, also for the tool). Its attributes stand under the name of the field, `KeysRing`. When a part is missing, the build says which line to write, and then the first line that stands above the part in the tool.

To write one, put everything below `namespace doors`:

    @derive(Thing) pub struct Door { body: Body, hinge: Hinge, leaf: Phase<Leaf>, lock: str, creak: Noise }
    @derive(Cell) pub struct Keys { ring: str }

    /// Open.
    pub fn open(by: Keys, mut door: Door, step: Step) fails { No } {
        if door.lock != "" && by.ring != door.lock { fail because("You need the ${door.lock}") }
        door.leaf.go(.Opening, step)
    }

- `by` is a part of whoever asks, and more of them may stand beside it: `open(by: Body, mut keys: Keys, ..)`. In `fn show(mut panel: Panel, me: Choices)` it is a part of whoever looks.
- A scene is written for any world: `pub fn knock<W: Place + std.Storable>(mut s: Story<W>, step: Step) fails { Later }`. It plays where a place has `Knock Configuration #Scene`, and a scene of a game can call it: `doors.knock(mut s, step)?`. The buttons of its questions begin with the tool's name as well, `DoorsWayIn`.
- Of a class of Roblox it writes down what it touches: `@derive(Cell) @Cell(class: "SpotLight") pub struct SpotLight { brightness: f64 }`. For a game the build does that.
- What a screen of it looks like stands in its own `models`, `lib/doors/models/Panel.model.json`. A game has it from there until it makes one of this name itself.
- Its tests stand in a game that takes it, where there is a place to play in. Those in the folder of the tool are not played with a game.
- Tools do not name each other. What two of them share, like `Noise`, stands in a third one without a `namespace`, with `@Cell(under: true)`, and the package.blood of both names it: `doors` makes noises, `ears` hears them, and the game's own drum is heard too.

## A scene

One function from top to bottom. It runs from its top in every step. What is behind it is passed over and gives the answer it gave then, so it reads like something that waits, goes on after new code, and can begin anywhere.

    @derive(Copy, Eq, Word, Cell) pub enum Leg { Arrive, Bridge, Docks }
    @derive(Copy, Eq, Word, Cell) pub enum Road { Bridge, Docks }

    pub fn convoy(mut s: Story<World>, step: Step) fails { Later } {
        match s.chapter(Leg.Arrive) {                                                // the chapter it is in; the first one when it begins
            .Arrive => {
                s.until("somebody gets in") { w => w.mechs.any { m => m.seat.who.is_some() } }?   // stays here until it is so
                let new = s.note("who is new") { w => [p.who for p in w.pilots.all() if p.kept.missions == 0] }
                s.film(new) { mut s =>                                               // only their cameras; only they can skip it
                    s.look("Harbour")                                                // the part `Shots.Harbour`
                    s.say("Radar is dead.", 3.0)?                                    // on the radio, for three seconds
                }?
                let road: Road = s.choose("Bridge or docks?", 20.0)?                 // the buttons ask for `RoadBridge` and `RoadDocks`
                s.go(if road == .Bridge { Leg.Bridge } else { Leg.Docks })?
            }
            .Bridge => {
                for wave in 1u32..4u32 {
                    s.once("a wave comes") { mut w => w.crawlers.wake(wave * 10) { _ => } }       // happens once
                    let won = s.within("the wave is dead", 30.0) { w => w.crawlers.none { _ => true } }?   // thirty seconds at most
                    if !won { s.retry()? }                                           // the chapter from its beginning
                }
                s.again()?                                                           // the whole scene from its beginning
            }
            .Docks => ..
        }
    }

- **The world is handed out inside a beat and nowhere else**: `w.mechs`, `w.pilots`, `w.mission`, whatever the game has. What you want to look at in an `if`, a `match` or a `for`, get from a beat first: `let won = s.note("we won") { w => .. }`. Then it does not change its mind while the scene waits.
- A beat's text is its name, and what a person reads in Properties. Each has its own; in a loop it is counted by itself. The build refuses what would go wrong here and says what to write.
- `s.wait("a while", 2.0)?` lets time pass. `s.both({ mut s => try cut(mut s) }, { mut s => try hold(mut s) })?` plays two strands beside each other and goes on when both are over. A part of a scene is a plain `fn part(mut s: Story<World>, ..) fails { Later }`, called with `part(mut s)?`.
- What a beat does is a plain helper on the world: `fn World.begin(mut w: World, step: Step) { w.crawlers.home(); .. }`.
- In the place a scene is a line, `Convoy Configuration #Scene`. In Properties `Waits` says at which beat it stands. Type a chapter into `Chapter` and it begins there; type a beat into `Hurry` and it plays on to it without waiting.
- `s.choose` asks everybody who is here. When only some may answer: an ask for each answer that refuses the others, a field on the pilot for what they said, and a beat that waits with `s.within`. A small scene to begin with is `games/gym/briefing.blood`: a film for who stands at the desk, a question to everybody, an answer, and from the beginning again.
- What outlives an evening is a field in `Kept` that a beat writes: which film one has seen, which chapter one has reached.
- A second scene runs beside it on its own clock.

## Ways

    @derive(Thing)
    pub struct Guard { body: Body, home: Home, way: ways.Way, duty: Phase<Duty>, ears: Ears }

    /// Runs to what it heard, looks around there for a while, and goes home.
    pub fn search(mut g: Guard, step: Step) {
        let (to, speed) = if g.duty.is(.Searching) { (g.ears.heard, 14.0) } else { (g.home.at, 7.0) }
        g.body.run(g.way.to(to, g.body), speed)
        if g.duty.is(.Searching) && (g.way.there() || g.way.lost()) && g.duty.age(step) > 5.0 { g.duty.go(.Watching, step) }
    }

`to` says which way to go now. Nothing waits for it: the framework asks Roblox between two steps, and until the answer is there `to` says nowhere, and they stand. That is all a rule has to know. A whole example is `games/yard/guard.blood`.

- **The point may move**, `g.way.to(pilot.body.at, g.body)`. They go on along the old way until there is a newer one, and from its end straight after the point, so who runs faster than somebody walks catches them. That is for a point that moves by less than 4 studs in a step: one farther off is another goal, and at the end of the old way they stand until the new one is there. Whoever sees the pilot with nothing between them runs straight, `g.body.run(pilot.body.at.sub(g.body.at), 14.0)`, and costs no search.
- Who comes no nearer for a second asks again: a door has shut. `lost()` says that there is no way, or that they have walked on one spot for four seconds: a step is too high, somebody stands in the door. It is tried again after five seconds, or when the point is another one. So call `to` only while they shall walk, and not for somebody who waits with the speed 0.
- Four searches run at the same time, and who has waited longest comes first; each thing asks twice a second at most. So a hundred who all set out at once do it one after the other. `WaysAtOnce` in `Settings.luau` is the number.
- **Roblox searches 3,000 studs in a straight line at most, and gives up sooner on a big open map.** Then the thing is lost. Let whoever goes far go from post to post: posts are things in the place, and the rule takes the next one when it is `there()`.
- The size of a thing is measured from its parts that one can bump into. A gap has to be 4 studs wide at least, more for a wide thing, and 5 high. Nobody jumps or climbs. **A thing here has no legs, so steps may stop it: lay an invisible ramp over them.** (Not tried in Roblox yet.)
- **A door that they may open** has an anchored part around it with `:CanCollide=false` and a `PathfindingModifier :PassThrough=true` in it. Then the way goes through the shut door, and a rule of yours opens it for whoever stands there. Without it a shut door is a wall. Things that have a `Way` are in nobody's way either, also while they stand at their post: two who meet in a narrow passage are for your rules.
- **No device gets to know where they want to go**, or a cheat could see where somebody was heard. That holds for what stands in a `Way`. A field of your own that says the same, like `heard`, goes into a group that is hidden as well: `@derive(Copy, Cell) @Cell(hidden: true) pub struct Ears { heard: Vector3 }`. In a test a device reads such a field as blank.
- A `Way` is a field of the thing itself, not of a group in it, and not on a pilot, beside a `Seat` or with `near`: the build says so.
- Only the framework builds a `Way`, and so a `Landing` and a `Trip`. Your code reads and sets their fields, and cannot take them apart in a `match` or a `let`: `match g.way.going {`, not `match g.way {`. A test that needs an empty one writes `Cell.blank<ways.Way>()`.

**To a far place.** Roblox loads on a device what is near its player. Whoever a rule puts 800 studs away finds no floor there on their device. `landing: ways.Landing` on the pilot loads it first:

    /// Through it, as soon as the other side is there.
    pub fn enter(mut by: Pilot, gate: Gate, step: Step) fails { No } {
        by.landing.free()?                                   // "On the way already"
        by.landing.go(gate.leads, step)
    }

It takes five seconds at most; then they are put there all the same. Roblox promises nothing about what is loaded by then, so set `StreamingIntegrityMode` of Workspace to `PauseOutsideLoadedArea`: it stops the picture, and nobody falls. While `by.landing.on_way()` a screen can darken and a rule can hold them still. On their own device that begins at once when the gate has `@Thing(near: 24)`, as in `games/yard/gate.blood`. `LandingAsked` and `LandingLanded` are moments and can have cues. Who dies on the way does not land, and neither does who gets into something, or it would go with them: then the landing is over, and they may ask again. Who sits in it already is for your ask to refuse, or nothing comes of it and they read no reason.

**Nobody else gets to know where they land**, not even their own device: `LandingToAt` is hidden like a `Way`. That they are on the way all can see. But `leads` on the gate is an attribute like any other, and all can read it: a place that nobody shall know before belongs into a group that is hidden, or is chosen by the ask.

**In a test** a search takes a tenth of a second, and `s.ways_take = 2.0` lets it take longer: then you see who freezes. People and things are points there, and a floor knows no stairs: a point more than 6 studs up or down is `lost()`. Gaps are as in Roblox, 4 studs. With `:StreamingTargetRadius=100` on Workspace a device has only what is near, and `s.get_on(ada, "FarGate", ":Position") is .Unset` says that it is not loaded. In Roblox a search does find the way up a flight of stairs, but a body that is one block stops at the first step of 1 stud: give who climbs stairs a ramp there that nobody sees, or legs of your own.

## Trips

A game can have several places: a town, and an island for raids. All of them run the same code and share one save. What is in `Kept` goes along. What stands on the pilot and is not in it stays behind, as when they leave the game.

The places stand in the text of every place, under ReplicatedStorage. The first one is home, where everybody goes who cannot stay elsewhere:

    Ports Folder
      Town Configuration Place=101
      Island Configuration Place=102 Seats=48 Open=90

`Place` is the number that Roblox gave the place. With `Seats` it is played in raids: whoever goes there gets a seat in a server of its own, no more than so many, and for `Open` seconds others come into the same one. Without `Seats` any public server will do.

The pilot gets one field, and it has to have this name: `trip: trips.Trip`. A ferry that takes everybody on it (`games/yard/ferry.blood`):

    @derive(Copy, Eq, Word, Cell) pub enum Port { Town, Island }
    @derive(Thing) pub struct Ferry { body: Body, to: Port, by: Who, left: Moment }

    namespace ferry

    /// Cast off.
    pub fn sail(by: Pilot, mut ferry: Ferry, step: Step) fails { No } {
        by.trip.free()?                                      // "On the way already"
        ferry.left.again(step, 5.0)?
        ferry.by = by.who
    }
    /// Everybody on it goes, and they stay together.
    pub fn depart(ferry: Ferry, mut pilots: Things<Pilot>, step: Step) {
        if ferry.left.just(step) { pilots.near(ferry.body.at, 12.0) { mut p => p.trip.go(ferry.to, ferry.by, "Dawn", step) } }
    }
    /// Back to the island that one dropped out of.
    pub fn go_back(mut by: Pilot, step: Step) fails { No } { by.trip.back(step)? }

| You write | What it does |
|---|---|
| `p.trip.go(Port.Island, lead, "Dawn", step)` | sets out. Who goes in the same step, to the same port, with the same `lead` and for the same reason goes together, into one raid. Alone: `p.who` as `lead`. Nothing happens to somebody who is on the way already |
| `p.trip.came(Port.Island)`, `.why`, `.lead` | over there: they came by a trip, for what, and with whom. The same `lead` is the same squad |
| `p.trip.back(step)?` | into the raid where they are still expected, after they dropped out |
| `p.trip.end(step)` | nobody expects them there any longer: they died, or got out, and `back` refuses. Before they are gone it also calls the trip off |
| `p.trip.leg` | a `Phase`: `Still`, `Asked`, `Stayed` (they could not go), `Came`, `Cut` (expected in a raid that runs), `Over` (it ended without them), `Lost` (its server died) |
| `p.trip.words()` | a line for the screen: "Going to Island", "Could not go. Try again", "You are still expected in Island" |

- **What happens.** `go` only writes `Asked`, and they play on, and can be hit, until there is a seat for the whole group. Then they are taken out of the place, what they keep is written together with a ticket, and when that is written Roblox takes them over. They read "Going to Island" meanwhile.
- **A group is never split.** More people than `Seats` stay where they are, as `Stayed`. So the ferry of a raid takes no more than that.
- **Who could not go comes in again** at the spawn, with a new figure and with what they keep. What stood on them only is gone. A failed teleport is tried four times first. In a raid that they wanted to leave they are expected as before: `Stayed` for six seconds, then `Came`.
- **A device hears of a trip after the server.** `trip` stands on the player and not on the figure, which has no room for two texts, so nobody feels it at once: at a key that calls `go` or `back`, play a sound if it should answer in the same moment.
- **Everybody can read `why` and `lead`.** `why` has 50 letters at most.
- **`Lost` is not `Over`,** so that a game can give a bag back to one and not to the other. Whoever waits in another place reads `Lost` one to two minutes after the server died, and who comes in later 40 seconds after that. Until then they are `Cut`, and when they go back they find no raid there and are taken home. **`Lost` can be wrong in one case:** a raid that ended while MemoryStore did not answer for the whole half minute in which its server closed. So give back only what it would not hurt to give twice, or write down in `Kept` what a raid has paid out.
- **`end` takes the ticket, not the way.** While a raid is open, for `Open` seconds, a plain `go` can lead somebody who died in it into the same one again. From inside a raid `go` always leads into another one. When nobody shall come back, keep `died: Moment` in `Kept` and let the ask of the ferry refuse for `Open` seconds: it outlives the trip.
- **Somebody alone has no way back.** Roblox closes an empty server, and then the raid is over.
- **When a raid ends,** send everybody home with `go` and call `end` for who died there. Who just leaves is `Cut` until the raid is over.

**In Studio a trip is pretended:** two seconds `Asked`, then `Stayed`, and the output says so. So it is in a copy of the place whose number is none of the ports. The real way can only be tried in a published game for tests.

**Nothing rests on a secret.** A raid lets in only who has a ticket for it in their save, which only servers read and write; anybody else is taken home. The name of the raid stands on no instance and in no output. Roblox hands it to a player's device after a failed teleport, and it opens nothing there. In the settings of the game set "Access Control for Places" to "Secure within universe only" all the same.

What goes wrong, and what comes of it:

| What | What comes of it |
|---|---|
| MemoryStore does not answer | nobody leaves for a raid; trips to a place without `Seats` go on. Nobody is called `Lost` meanwhile, nor before the raid had time to say again that it runs |
| the data store does not answer | that one is not teleported, and comes in again when it does |
| the server dies on the way | the save is the last one written, up to 30 seconds old, or the one with the ticket; then they are `Cut` and can follow |
| the squad is torn apart | who is left has a seat, and can follow with `back` |

It costs 222 of the 1,024 bytes that the player instance may send, and none on the figure. A raid asks MemoryStore 4 times a minute, and three times more for each player who is `Cut`. A game without the field asks nothing and pays nothing.

### A second place

- `place_island.txt` beside `place.txt` is the text that `gate world tree` writes of it, and it is `PLACED_ISLAND` in the tests. It is called like its port, `Island`; any other `place_old.txt` in the folder is yours, and the build leaves it alone. `places_tests.blood` has a function for it, `pub fn island() -> str`, as it has one for the first place. Both need the same `Ports`.
- The build holds each of the texts against the code. What nobody asks for in one place is well when somebody does in another.
- Each place has a project file of its own, `island.project.json` beside `default.project.json`: another `servePlaceIds`, and its own `gate.world` if its world is in git. Both deliver the same `.out`.
- Publish all places from one commit, because they share a save. A place with an older `saved:` refuses a newer save.

### Trips in a test

A `Tour` has all the places, each with as many servers as are needed, one data store, and the teleports between them:

    test "who drops out gets back into the same raid" (seed: u64) {
        let w = Tour.open<World>([("Town", yard()), ("Island", island())], Net.bad(), seed)
        let (ada, ben) = (w.join("Ada"), w.join("Ben"))      // in the first place
        w.run(2.0)
        for who in [ada, ben] { assert w.on(who, { mut s, p => s.walk(p, Vector3.new(-16.0, 3.0, 4.0)) }) }
        assert w.on(ada, { mut s, p => s.use(p, "Ferry") }) == ""
        assert w.run_until(30.0) { w => w.plays(ben) && w.place(ben) == "Island" && w.server(ben) == w.server(ada) }
        let raid = w.server(ada)
        w.leave(ben); w.run(5.0); let _ = w.join("Ben"); w.run(3.0)
        w.on(ben, { mut s, p => s.press(p, "GoBack") })
        assert w.run_until(30.0) { w => w.server(ben) == raid }
    }

- `w.on(ada, { mut s, p => .. })` hands out the server where she is, a `Stage` like any other, and her number there. Inside `run_until`, where nothing may be changed, it is `w.at(ada)`.
- `w.place(ada)`, `w.server(ada)`, and `w.plays(ada)`: she is in and can do something.
- **Bend it:** `w.flights = .Fails`, `.Bounces` (fails a moment later) or `.Silent`; `w.store` and `w.memory` are the two stores; `w.crash(w.server(ada))` is a server that dies.
- **Always checked, without a word in the test:** no save is open in two servers, nobody is teleported before their save is written, and the name of a raid is on nothing that a device gets.

Leave `place/` (the framework), `stage/` (a small simulation of Roblox for tests), both in `framework/`, and `games/gym/build.blood` (written by the build) alone.

## Tests

A test plays like a person, by the names in the place. Ada and Ben are made-up players: `join` takes any name.

    test "the horn is heard by everybody, once in two seconds" {
        let s = Stage.open<World>(town(), Net.bad(), 1)        // or Net.good(); gym() and harbour_place() are the other places
        let ada = piloting(mut s, "Ada", "MechA")              // joined, walked there, got in
        let ben = s.join("Ben")
        s.run(1.0)                                             // seconds; a save takes about half of one to open
        s.press(ada, "horn"); s.run(1.0); s.press(ada, "horn"); s.run(0.5)
        assert s.heard(ada, "Mech.Honked") == 1 && s.heard(ben, "Mech.Honked") == 1
    }

- **Do:** `s.walk(p, point)`, `s.push(p, direction)`, `s.press(p, "punch")`, `s.use(p, "Door")` and `s.click(p, "Skip")` (both answer why not, `""` when it was done; of several prompts on one thing name the ask, `s.use(p, "Door", "Ring")`; on a card also what the card shows, `s.click(p, "Buy", "Coolant")`), `s.leave(p)`, `s.run_until(10.0) { s => .. }`. What stays down: `s.hold(p, "fire")` until `s.let_go(p, "fire")`. To aim: `s.aim(p, "Kaiju")` and `s.aim_at(p, point)`. On the card of a thing in a bag: `s.click(p, "Take", "Rifle 17")`.
- **Look:** `s.reads(p, "Radio")`, `s.sees(p)` (the shot of a film), `s.num("Ada", "Credits")`, `s.text("Door", "Leaf")`, `s.get("Crawler1", "Here") == .Flag(false)`, `s.spot("Kaiju")`. `s.pack("Workspace.Crate1", "Loot")` is what lies in a pack, as `packs.Loose`: `one.num("Rounds")`, `one.get("Make")`, `one.x`; and `s.knows(p, "Workspace.Crate1", "Loot")`, whether that device has it.
- A prompt is "Too far away" in a test beyond 12 studs from its thing, whatever the place or `PROMPT_REACH` says. So a longer reach shows only in Studio.
- **Walls:** a part with a size, `Leaf Part @0,3,-30 :Size=5,8,0.4`, stops people, unless it says `:CanCollide=false`; whoever comes at a slant goes on along it. Inside a thing it goes, turns and is put away with it, so `assert !s.walk(p, point)` says that a locked door keeps them out. Whoever moves here, a person or a thing, is only a point three studs up, with no width or height: they get through any gap and under whatever hangs higher. So take ways in your tests that are wide enough in Roblox too.
- **Bend:** `s.set("Kaiju", "Health", .Num(10.0))` like a hand in Properties, `s.shelve("Ada", ..)` for an old save, `s.next_server(60.0)` for another server a minute later, `s.crash(60.0)` for one that dies, `s.store = .Fails` or `.Lies` for a bad data store, `s.forge(p, "BuyPower", "")` for a cheat, `s.swap()` for new code in the running game.
- What somebody asks for reaches the server and the screen some tenths of a second later: `s.run(0.5)` before you look. A name that is not in the place fails the test and says which there are. With `(seed: u64)` behind its name a test plays eight times with other bad luck on the line.
- "Not now" from the first thing somebody does after `s.join` mostly means that they are not in the game yet. Half a second was too short for that in one test; a whole one, as above, was enough.
- When a test on a bad line fails with your change and passes without it, that can be the luck of one seed. Play this one test over some dozens of seeds on both versions, and count. In one game both failed equally often over 40 seeds: the test had allowed too little time, and the change was sound.
- When a whole run does not start, look for a helper in your tests that is called like something the build writes. That stopped a run with v0.1.0; whether it still does, nobody has tried.

**A failed line explains itself.** For each `s.num`, `s.get`, `s.text` or `s.spot` in it you read what the value is, since when, who made it so, and what that took. It also says at which beat every scene waits:

    games/gym/play_tests.blood:112: assert s.num("MechA", "Health") == 100.0
    Workspace.Mission.FirstContact waits at "it is half dead"
    MechA.Health = 75 since 13.6 s (was 100): kaiju.hunt
      Kaiju.Mood = "Charging" since 12.85 s (was "Roaring"): kaiju.hunt
        MechA.Seat:Occupant = Ada since 1.7 s (was nobody): Ada asked for Board

**Wild players.** `s.wild(30.0)` lets everybody do whatever the place and their screens offer. A new prompt, key or button takes part by itself. Nobody says what should come of it; the laws say what must not. The stage itself looks after every step that no thing is in two packs and none lies on another, and a cheat also picks things that they do not have. `wild_tests.blood` has three of them on a bad line, and three with a cheat among them.

**While you work:** `transfusion quick gym "words"` plays the tests with these words in their name as Blood itself. With Clang on the computer that takes three to thirteen seconds after an edit. Without it they play in Blood's own machine: a small game's in as many seconds, one of the gym's in ten or more, and one that takes longer than 30 seconds is stopped there and belongs to `test`. `test` plays the Luau that Roblox gets: it takes ten to twenty seconds for one, and it explains a failed line as above.

On a busy computer sound tests run into these 30 seconds as well, so look first whether a test failed with a wrong value or only ran out of time; `BLOOD_TEST_TIMEOUT_MS=120000` in front of the command, in Bash, gives each two minutes.

**A test can pass in `quick` and fail in `test`.** A number in Luau is exact only up to 2^53, a `u64` in Blood goes further. Dice of a test's own did that, `dice * 1103515245`; `dice * 48271 % 2147483647` stays small enough, and so must every product on the way. After a change of a rule, `transfusion test gym "words"` with the tests that touch it shows such a thing before the whole run does.

**Before you hand in:** `transfusion test gym` without words plays everything and ends with what no test has seen: an ask nobody got, a refusal nobody heard, a rule that never changed anything, a beat no scene came to. `transfusion diff gym ../old` plays every test on the old version, a folder that `git worktree add --detach ../old` makes of the last commit, and on the new one, and says where they first go another way, and why. "exactly as before" is what a clean-up must say.

## A repo of its own, and tools of others

`transfusion begin mygame` makes a git repo for a game: `games/mygame`, and in `lib` what it is written with. Every command works there, and the name of its only game may be left out: `transfusion quick "lamp"`. With Blood and Clang of your own, `blood run -- quick` does the same as `transfusion quick`, and so with every command. `transfusion take` brings a newer framework from a tag with a number, like `v0.5.0`. The repo of a game is the same on Windows and on a Mac with Apple's chip, and may go from one to the other. One that was begun before the framework ran on a Mac says there that it runs on Windows only: `transfusion take` brings a version that runs on both.

`transfusion take doors ADDRESS v0.1.0` lays the tool `doors` into `lib/doors`, with the tools that it needs, from the git repo at that address; your own git fetches it, so a private repo will do. The game names it in its `package.blood`. Later `take doors` brings the newest version, and `drop doors` takes it out.

What stands in `lib` you may change. Commit it: a newer version is then joined with your changes, and where both have changed the same lines, both stand there, and you are told the file and the line.

A repo gives a tool by having it in its own `lib`: a folder with a `package.blood` and a namespace of the same name. Commit it, and give the commit a tag, `v0.1.0`. Its `_tests.blood` files stay there.

## Into Roblox

[gate](https://github.com/HortonSoftware/gate) delivers a game like any other of your places; its README says how to get it. Once for a new game, here `mygame`:

1. **A place.** In Studio: Baseplate, then File, Save to Roblox. On Workspace set `AuthorityMode` to `Server` by hand. The number of the place goes into `games/mygame/default.project.json`, at `servePlaceIds`, once the build in step 2 has written that file.
2. **gate.** `transfusion build mygame`, then `gate serve add games/mygame/default.project.json`.
3. **A copy to try it in.** In `games/mygame`: `gate copy new --id mygame`, then `gate studio up mygame --wait`. It is a hidden Studio with the game in it, for you and your agents.
4. **The things.** Build them in the copy and give them their tags and attributes. Or run `.out/plain.luau` there: it builds everything `places_tests.blood` names out of grey boxes, so that the game runs before anything looks good. `gate world add Workspace.Lamp` keeps a thing in git. What moves in your game stands still in that grey place until you untick `Anchored` on its `Root`. And the `Root` is a box around everything, so a line meets it before a head inside it: untick `CanCollide` and `CanQuery` on it to try shots at a head.
5. **The real place in your tests** (gate 1.14 or newer). In the game's folder, `gate world tree --out place.txt` writes down what stands in git, one instance a line, and once more after every `gate world pull`. The tests and the build know that text as `PLACED`. Put it where your own lines stood, in `places_tests.blood`: `pub fn mygame() -> str { "$PLACED\n$SCREENS" }`. What belongs to ReplicatedStorage and StarterGui, here `SCREENS`, you go on writing yourself, because the build makes it from these lines. From now on a build stops when a thing in the real place lacks something that the code needs, and says which line of `place.txt` that is; you change it in your copy, never in the text. Of the parts inside a thing gate names only those that hold something or have a tag or an attribute: give one to the leaf of a door, so that it stops people in your tests too. Of the parts in a Folder that one can bump into it names the first of each name, and counts the rest: those that have to stop people in your tests need a tag or an attribute as well. The text may have 15,000,000 letters, which is some 170,000 parts. For a game with several places see "A second place".

When a script plays in the copy and uses a prompt, it has to stand well inside the reach and turn the camera to it: Roblox takes only a prompt that is on the screen.

After every change: `transfusion build mygame`, then `gate push --copy mygame` in its folder. Into the place itself: commit, then `gate land`, the first time `gate land --init`. The place has to be open in Studio for that.

**Look at what a large store of things costs before you build on it, for no test shows it.** For each kind the build writes a quick `store` into `.out/Blood/game/rows.luau`, but only when every value of it is a plain one: a number, a text, a flag, a vector, a player, a name out of a list, also one that carries another name. With a field like `Vec<Who>` the kind has no `store` there, and then the game compares every value of it with what stood there before. In one game 640 sleeping fighters took 91 ms of each step on the server in that way, and 2.6 ms once that field was a number (v0.3.0). Since then whoever sleeps and is stored is passed over, which makes the first number smaller; nobody has measured that game again. So look for `store` in that file, and measure in Studio.

No test needs Studio. From gate 1.14 on, `gate test` in the game's folder plays them all, like `transfusion test`, and with `--json` it says what came of each. And when somebody has edited a script in Studio, gate names the line of Blood that it was made from: write the edit there.

What a screen, a key or a sound looks like stands in `games/mygame/models/`: `Hud.model.json`, `Inputs.model.json`, `Cues.model.json`. While a file is missing, the build takes that of a tool when it fits, or makes a plain one from the text of the place.

In Studio saves stay in the memory of the server, so a test never touches a player's data. To try the real way there, give `ReplicatedStorage.Blood` the attribute `RealSaves`, ticked, before you press Play: they go to a data store for tests, `PlayersInStudio`, and never to that of your players. Studio needs "Enable Studio Access to API Services" for it (File, Experience Settings, Security). That opens the data stores to everything in Studio, so Roblox advises to do it in a game for tests and not in the live one.

## Blood, where it surprises

- `let` can be changed. A parameter only with `mut`, and the call says so too.
- **A copy is a copy:** `let k = p.kept; k.credits = 5` changes nothing. Write `p.kept.credits = 5`. A test run names such lines.
- `20.0` is an `f64`, `3` a whole number; alone in a `let` it needs its type, `let far: f64 = 0.0`; `n.to_f64()`, `x.to_u32()`. A whole number does not go below 0: that stops. The parts of a `Vector3` are `f32`: `v.y.to_f64()`.
- A closure in the head of an `if`, `while` or `match` needs parentheses: `if mechs.any({ m => m.health > 0.0 }) {`. A beat that waits stands on a `let` line of its own.
- `if x is .Some(m) { .. }` binds `m`; or `let .Some(m) = x else { return }` on a line of its own. Put the next question into an `if` of its own, not behind `&&`. There is no `is not`: `!(x is .Unset)`.
- `match` names every case; the build does not let `_ =>` stand for names of a list, so that a new name is asked about. Text: `"${m.health.ceil().to_u32()} left"`. `if` and `match` are values. Two types cannot have the same name anywhere in the project, and the framework has some too (`Log`, `Key`, `Part`); one below a line `namespace` may, `shed.Log` for all others.
- A number that is only nearly right: `std.test.assert_close("how far", far, 7.9, 0.01)`, for words in a text `std.test.assert_contains("why", s.why("MechA", "Health"), "Hurt")`. Both say what was there instead. Give each check of a test words of its own: `test` names the line that failed, and `quick` only the test and these words. To see something else in a test: `std.test.fail_msg("${x}")`.
- In order of something: `let by_age = all.clone().sorted_by_key({ x => x.age })`, or `all.sort_by_key { x => x.age }` where it stands.
