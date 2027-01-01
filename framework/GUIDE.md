# Writing a game here

A game is a Roblox place and a few Blood files. **A thing is an instance with a tag; its struct says what it carries. A function says what it is by what it takes.** Nothing is registered anywhere, and you write no networking and no saving, and nowhere whether a line runs for the player or on the server. The examples are from `games/gym`, which only the framework's own repo has: in yours, write the name of your game where a command says `gym`.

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

In an ask, one thing taken alone (`mech: Mech`) is the one whose prompt was used, else the one the player sits in. Without one the ask is refused before your code runs. A thing can have several prompts; each says in `Asks` what it is for. An ask may also take one name from a list, like `item: Item` in `shop.buy`. Whoever takes one mech may take all of them too, without `mut`: `others: Things<Mech>` shows them as they stood before, this one among them.

**An ask first refuses, then does.** Say no with `fail because("Taken")`, in words for the player. Its button and its prompt show those words, the button fades, and nobody can press them, for as long as it would refuse, so no rule is written twice. A player's device sends the name, and where its stick points: at most all the way, whatever it says. Refuse where nothing would happen, or the button is bright and does nothing.

`Things<T>`: `each { mut m => .. }`, `near(point, studs) { mut m => .. }`, `any`, `none`, `count`, `first`, `nearest`, `all()`, `wake(n) { mut m => .. }` (bring in what was put away), `home()` (as the builder left it). All but `all` and `home` skip what is put away.

Nothing waits: keep a `Moment` or a `Phase` and look at its age. What is not in a field of a thing is gone after the step.

**Rules hear of each other through moments.** One marks `k.died.mark(step)`, any other asks `k.died.just(step)`, or of all of them, `crawlers.just(step) { c => c.squashed }` (how many, also those put away since). Every rule sees it in one step and no more, whichever runs first. There is nothing to connect and nothing to let go of.

**The order of the rules** stands in `games/gym/order.txt`; the build adds a new one at the end and says which others touch the same things. A rule, a scene or a screen that stops with a mistake is undone and left out, a rule only for the thing at which it stopped, and the game goes on without it. It is tried again after 5, 10, 20 and 40 seconds, then every minute. Each stop counts in Roblox's Error Report (Creator Dashboard, Monitoring).

## Where a value lives decides who has it

- On the **mech**: it stays with the mech. The next pilot finds it as it is, and who drives feels a change at once.
- On the **pilot**: it goes with the player from mech to mech, and is gone when they leave the game. A long wait there ends when somebody leaves and comes back.
- In the pilot's **`Kept`**: it is saved. A `Moment` there too: a wait in `Kept` is not cut short by leaving and coming back. It reaches the pilot's own device and no other. What all may see goes into a group of its own, `@Cell(saved: 1, seen: "all")`; the build refuses an ask, a screen or a rule that would look for more on a device.
- On the **mission**: one for everybody.

A player feels at once what happens to their own pilot and to the mech they sit in: their device works those two out ahead. What is in `Kept`, and everything else, they see when the server has done it, a moment later. You never ask where you are. Everybody can read what stands on an instance, so only what is in `Kept` is secret.

**What people use with their own hands and walk through, a door or a lever, says `@Thing(near: 24)`.** Then the devices of all players within 24 studs work it out ahead as well, its rules and its asks: the leaf moves as soon as they use the prompt, and nobody bumps into one that is long open on the server. The studs count from where the thing stands now, so say more than it moves. Leave it away from what runs after people: what others do a device hears late, so it would be wrong all the time. A thing with a `Seat` cannot have it, and what somebody drives they feel at once anyway. Roblox loads on a device only what is near its player, and a rule that runs ahead there does not see the rest: a door would not know that its breaker, far away, is off. Write `:ModelStreamingMode="Persistent"` on the breaker in the place, and every device has it at all times.

## Adding a control: a horn

1. `games/gym/mech.blood`: the field `honked: Moment` in `Mech`, and

       /// Everybody hears it. Once in two seconds.
       pub fn horn(by: Pilot, mut mech: Mech, step: Step) fails { No } {
           mech.honked.again(step, 2.0)?
       }
2. `games/gym/places_tests.blood`: what presses it, under `Drive` beside `Punch`:

       Horn InputAction
         Key InputBinding :KeyCode="H"

   `E`, and `ButtonX` on a gamepad, belong to the prompts; the test of the place says when two things share a key.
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
| something to buy | a name in `Item`, its title and its price. Card, rule and save follow. Ask with `by.kept.owns.has(.Power)` |
| something else a player keeps | a field in `Kept` (`pilot.blood`) |
| somebody who cannot walk, runs, or dies | a field `humanoid: Humanoid` in the pilot is the one in their figure: a rule sets `p.humanoid.walk_speed` to 0, 16 or 24 from all that slows them, and their own device feels it at once. `p.humanoid.health` is 0 from a death until they come back |
| another name or another meaning for something saved | raise `saved:`, and mend old saves in `pilot.upgrade`. `games/gym/saves.lock` holds what players have in their saves; a test run refuses what would lose any of it, also what `upgrade` forgets |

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

- **Do:** `s.walk(p, point)`, `s.push(p, direction)`, `s.press(p, "punch")`, `s.use(p, "Door")` and `s.click(p, "Skip")` (both answer why not, `""` when it was done; of several prompts on one thing name the ask, `s.use(p, "Door", "Ring")`; on a card also what the card shows, `s.click(p, "Buy", "Coolant")`), `s.leave(p)`, `s.run_until(10.0) { s => .. }`.
- A prompt is "Too far away" in a test beyond 12 studs from its thing, whatever the place or `PROMPT_REACH` says. So a longer reach shows only in Studio.
- **Look:** `s.reads(p, "Radio")`, `s.sees(p)` (the shot of a film), `s.num("Ada", "Credits")`, `s.text("Door", "Leaf")`, `s.get("Crawler1", "Here") == .Flag(false)`, `s.spot("Kaiju")`.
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

**Wild players.** `s.wild(30.0)` lets everybody do whatever the place and their screens offer. A new prompt, key or button takes part by itself. Nobody says what should come of it; the laws say what must not. `wild_tests.blood` has three of them on a bad line, and three with a cheat among them.

**While you work:** `transfusion quick gym "words"` plays the tests with these words in their name as Blood itself. With Clang on the computer that takes three to thirteen seconds after an edit. Without it they play in Blood's own machine: a small game's in as many seconds, one of the gym's in ten or more, and one that takes longer than 30 seconds is stopped there and belongs to `test`. `test` plays the Luau that Roblox gets: it takes ten to twenty seconds for one, and it explains a failed line as above.

On a busy computer sound tests run into these 30 seconds as well, so look first whether a test failed with a wrong value or only ran out of time; `BLOOD_TEST_TIMEOUT_MS=120000` in front of the command, in Bash, gives each two minutes.

**A test can pass in `quick` and fail in `test`.** A number in Luau is exact only up to 2^53, a `u64` in Blood goes further. Dice of a test's own did that, `dice * 1103515245`; `dice * 48271 % 2147483647` stays small enough, and so must every product on the way. After a change of a rule, `transfusion test gym "words"` with the tests that touch it shows such a thing before the whole run does.

**Before you hand in:** `transfusion test gym` without words plays everything and ends with what no test has seen: an ask nobody got, a refusal nobody heard, a rule that never changed anything, a beat no scene came to. `transfusion diff gym ../old` plays every test on the old version, a folder that `git worktree add --detach ../old` makes of the last commit, and on the new one, and says where they first go another way, and why. "exactly as before" is what a clean-up must say.

## A repo of its own, and tools of others

`transfusion begin mygame` makes a git repo for a game: `games/mygame`, and in `lib` what it is written with. Every command works there, and the name of its only game may be left out: `transfusion quick "lamp"`. With Blood and Clang of your own, `blood run -- quick` does the same as `transfusion quick`, and so with every command. `transfusion take` brings a newer framework from a tag with a number, like `v0.5.0`.

`transfusion take doors ADDRESS v0.1.0` lays the tool `doors` into `lib/doors`, with the tools that it needs, from the git repo at that address; your own git fetches it, so a private repo will do. The game names it in its `package.blood`. Later `take doors` brings the newest version, and `drop doors` takes it out.

What stands in `lib` you may change. Commit it: a newer version is then joined with your changes, and where both have changed the same lines, both stand there, and you are told the file and the line.

A repo gives a tool by having it in its own `lib`: a folder with a `package.blood` and a namespace of the same name. Commit it, and give the commit a tag, `v0.1.0`. Its `_tests.blood` files stay there.

## Into Roblox

[gate](https://github.com/HortonSoftware/gate) delivers a game like any other of your places; its README says how to get it. Once for a new game, here `mygame`:

1. **A place.** In Studio: Baseplate, then File, Save to Roblox. On Workspace set `AuthorityMode` to `Server` by hand. The number of the place goes into `games/mygame/default.project.json`, at `servePlaceIds`, once the build in step 2 has written that file.
2. **gate.** `transfusion build mygame`, then `gate serve add games/mygame/default.project.json`.
3. **A copy to try it in.** In `games/mygame`: `gate copy new --id mygame`, then `gate studio up mygame --wait`. It is a hidden Studio with the game in it, for you and your agents.
4. **The things.** Build them in the copy and give them their tags and attributes. Or run `.out/plain.luau` there: it builds everything `places_tests.blood` names out of grey boxes, so that the game runs before anything looks good. `gate world add Workspace.Lamp` keeps a thing in git.
5. **The real place in your tests** (gate 1.14 or newer). In the game's folder, `gate world tree --out place.txt` writes down what stands in git, one instance a line, and once more after every `gate world pull`. The tests and the build know that text as `PLACED`. Put it where your own lines stood, in `places_tests.blood`: `pub fn mygame() -> str { "$PLACED\n$SCREENS" }`. What belongs to ReplicatedStorage and StarterGui, here `SCREENS`, you go on writing yourself, because the build makes it from these lines. From now on a build stops when a thing in the real place lacks something that the code needs, and says which line of `place.txt` that is; you change it in your copy, never in the text. Of the parts inside a thing gate names only those that hold something or have a tag or an attribute: give one to the leaf of a door, so that it stops people in your tests too. Of the parts in a Folder that one can bump into it names the first of each name, and counts the rest: those that have to stop people in your tests need a tag or an attribute as well.

When a script plays in the copy and uses a prompt, it has to stand well inside the reach and turn the camera to it: Roblox takes only a prompt that is on the screen.

After every change: `transfusion build mygame`, then `gate push --copy mygame` in its folder. Into the place itself: commit, then `gate land`, the first time `gate land --init`. The place has to be open in Studio for that.

**Many things of one kind, most of them put away, can cost more than the whole game, and no test shows it.** For each kind the build writes a quick `store` into `.out/Blood/game/rows.luau`, but only when every value of it is a plain one: a number, a text, a flag, a vector, a player, a name out of a list. With one field that is not, like `Vec<Who>` or an enum that carries something, the kind has no `store` there, and to save one thing the game looks through all of them, in every step. In one game 640 sleeping fighters took 91 ms of each step on the server, and 2.6 ms once that field was a number (v0.3.0). So look for `store` in that file before you build on a large pool, and measure the pool asleep in Studio.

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
- To see something else in a test: `std.test.fail_msg("${x}")`.
