# The visitor

It opens the finished page in Chrome and tries it the way a visitor does: it clicks, types, waits for what should happen, measures, and takes
pictures. Every exhibit has a look of its own in `looks/`. A look plays three times: in a desktop window, on a phone, and for somebody who wants
no motion.

| In this folder, `site/eyes` | |
|---|---|
| `blood run -- drip` | plays `looks/drip.blood` on the page that `blood run start.page.main -- --only drip` built |
| `blood run -- drip --desktop` | only there; also `--phone`, `--calm` |
| `blood run -- drip,yet` | both, on a page that was built with both |
| `blood run -- drip --in ../../docs` | on a finished page that lies elsewhere |
| `blood run -- all` | every look, on `docs/` |
| `blood run -- drip --keep` | plays it, and leaves the page up for a browser of your own: it says the address |

It needs Chrome (or Edge; the variable `CHROME` names another one) and what `blood run -- test` needs. The page is served on 127.0.0.1 as GitHub
Pages does it. Chrome has no window, no sound and a profile of its own, and only this one is ended. It ends too when somebody ends the program; then
its profile stays in `site/.cache/chrome` and can be deleted.

It answers `ok` or `WRONG` for each look, and below it what is wrong. The exit code is 0 when all is well, 1 when something is wrong, and 2 when no
look could be played. Pictures land in `site/.cache/looks`, as `drip-phone-end.png`: look at them, no test sees whether something is beautiful.
Whatever the page itself complains of is wrong too, without a word of yours: errors and warnings in the console, files that do not come, and a page
that is wider than its window.

## A look

One file, `looks/NAME.blood`. `yet.blood` is a small one. A new one also gets a line in `play` and a name in `all_looks` in `main.blood`.

```blood
/// Buys the boost, and sees that the shop says so.
namespace look.shop

pub fn play(mut p: eyes.Page) needs { eyes.Here } fails { eyes.Stop } {
    p.until("document.querySelector('.x-shop canvas').width > 100")?
    p.click(".x-shop .buy")?
    p.says(".x-shop .said", "bought")?
    p.picture("", "#shop")?
}
```

Each look has a namespace of its own, so its helpers may be called what they like: `priv fn holds(mut p: eyes.Page, when: str) ..`, with the same
`needs` and `fails`. The page is there already, loaded and scrolled to the exhibit.

**What does not hold is noted, and the look goes on**: `until`, `says`, `equal` and `p.wrong.push(..)`. **What cannot be done ends the look**, and is
wrong as well: a click on something that is not there, JavaScript that throws. That is what the `?` behind a verb is for.

### See

| | |
|---|---|
| `let n: u64 = p.eval("document.images.length")?` | the value of any JavaScript; a promise is waited for. The type says what you take it for: `u64`, `f64`, `bool`, `str`, `Vec<f64>`, `Option<str>` |
| `p.eval<bool>("..")?` | the same in the middle of a line, where no other type stands |
| `let l: Line = p.eval("({ stops: 4, off: 0 })")?` | several values at once: `priv struct Line { stops: u64, off: u64 }` with `@derive(std.Json)` above it. What it does not name is left out |
| `p.run("document.querySelector('.floor').focus()")?` | JavaScript for what it does |
| `p.text(".x-shop .said")?` | the text of an element, as one sees it |
| `let high = p.height("#shop")?` | how high it stands, in whole pixels: an exhibit neither grows nor shrinks while one plays with it |
| `p.spot(".squeeze", 0.2, 0.5)?` | where in the window it is, `x` and `y`; the numbers say where in it, from 0 to 1. It is scrolled into the window first |
| `let told: Story = eyes.data("site/data/story.json")?` | a JSON file of the repo, into a struct with `@derive(std.Json)` |
| `eyes.file("games/gym/shop.blood")?` | any other file of the repo, as text |

### Judge

| | |
|---|---|
| `p.until("scrollY > 100")?` | waits until it is true, 8 seconds at most |
| `p.until("scrollY > 100", 2000)?` | 2 seconds at most |
| `p.says("#gym", "all of it is in")?` | waits until the text of the element holds these words |
| `p.equal(n, 6, "how many pictures there are")` | notes `how many pictures there are is 5, not 6`. No `?` |
| `p.equal<Vec<str>>([a, b], ["at once", far], "her side")` | two lists, whose type has to stand there |
| `p.wrong.push("the line ends ${eyes.num(miss)} px beside the arm")` | what you judged yourself. `eyes.num` writes 8 where Blood writes 8.0 |
| `eyes.stop<()>("the round never began")?` | ends the look here, and says why |
| `eyes.say("4 ms of script")` | a line that is told and that nobody judges |

### Act

| | |
|---|---|
| `p.click(".buy")?`, `p.click(".bag", 0.3, 0.5)?` | a click, and on a phone a tap |
| `p.point(".seen a")?` | the mouse goes there |
| `p.key("Enter")?` | a key: a letter, `" "`, or `Enter`, `Tab`, `Escape`, `ArrowLeft`, `Home` .. |
| `p.down("w")?` .. `p.up("w")?` | holds it in between |
| `p.press(at)?` .. `p.drag(there)?` .. `p.let_go(there)?` | the mouse button or the finger, held. `at` comes from `p.spot(..)?`, and `eyes.Spot { x: at.x + 60.0, y: at.y }` is beside it |
| `p.scroll(0.0)?` | so many pixels below the top |
| `eyes.rest(900)` | waits 900 milliseconds. `until` is better where there is something to wait for |

### Pictures and measures

| | |
|---|---|
| `p.picture()?`, `p.picture("end")?` | the window |
| `p.picture("open", "#shop")?` | one element, whatever its size |
| `p.picture("bag", ".bag", 60.0)?` | with 60 pixels of room around it instead of 24 |
| `p.watch()?` .. `let b = p.busy()?` | how the time between them went: `b.fps`, `b.longest_ms`, `b.script_ms()` for one picture, `b.script` and `b.all` as shares of the time. `b.told()` says it in a line |

`p.kind == .Phone` (`.Desktop`, `.Calm`) says who is visiting, `p.name` which look it is. For everything else
`p.send("Input.insertText", "{\"text\":\"0\"}")?` gives any command of Chrome's DevTools protocol, with its parameters as JSON. It answers a
`std.json.Value`: `eyes.words(shot, "data")` is the text in it at `data`, or at `a.b.c`. `eyes.js(words)` writes a text as JavaScript does, with
its quotes, for the middle of an expression.

### Does it see anything?

Break a copy of the finished page and play the look there, with `--in`. It has to answer `WRONG`, and to say what you broke. Two easy ways:

- **a word**: put one of the same length in its place, in `index.html` and in the program, `assets/app.*.wasm`. The program keeps the text that
  came with the page, and brings its own where something changes.
- **a style** at the end of `assets/site.*.css`: `#wild:has(#wild-tab-1[aria-selected=true]) { padding-bottom: 199px }` makes one tab higher than the
  others.

## From `site/looks/NAME.ts`

| TypeScript | Blood |
|---|---|
| `await p.until(..)` | `p.until(..)?` |
| `await p.eval<number>(js)` | `let n: f64 = p.eval(js)?`, or `u64` when it is a count |
| `await p.eval(js)`, its value unused | `p.run(js)?` |
| `const high = () => p.eval(..)` | a function: `priv fn high(mut p: eyes.Page) -> f64 needs { eyes.Here } fails { eyes.Stop } { p.eval(..)? }`, called `high(mut p)?` |
| `const up = await p.down("w"); .. await up()` | `p.down("w")?` .. `p.up("w")?` |
| `const b = await p.busy(() => sleep(3000))` | `p.watch()?`, `eyes.rest(3000)`, `let b = p.busy()?` |
| `await p.move(sel)` | `p.point(sel)?`; `move` is a word of Blood |
| `console.log("       ..")` | `eyes.say("..")` |
| `JSON.stringify(text)` | `eyes.js(text)` |
| `JSON.parse(await Bun.file(..).text())` | `eyes.data(..)?` |
| `x.toFixed(2)` | `std.text.fmt_f64_fixed(x, 2)` |
| `for (const [i, name] of names.entries())` | `for i in 0..names.len()`, with `names[i]` |
| `performance.now()` | `std.sys.Clock.now()`, in billionths of a second |
| `(await Bun.file(..).text()).split(/\r?\n/)` | `for l in eyes.file(..)?.split("\n") { lines.push(l.trim().clone()) }` |
| `new Set<string>()` | `let seen: Vec<str> = []`, and `if !seen.contains(x) { seen.push(x) }` |

`fresh` and `newer` stand in the same exhibit: `look.newer.sends(..)`, `kept(..)` and `shown(..)` are for both.

## What surprises

- **JavaScript inside a Blood text.** `'` needs nothing inside `".."`, so write `document.querySelector('.a')`. A longer piece goes between `"""`; it
  begins on the next line and may hold `"` as well. `$name` and `${..}` put in a Blood value, in both. A dollar of JavaScript's own before a name
  or a brace is `$$`, and a backslash is written twice: `/\\d+ credits$/`.
- **`[..]` is a list of fixed length** when nothing says otherwise, without `push` and `contains`. Write `let all: Vec<str> = [..]`.
- **A bare number needs a type somewhere**: `for i in 1u64..10`, `[(30.0f64, "1"), (65.0f64, "2")]`.
- **A row of mixed values**, like `[4.65, "Ben punches"]` in `site/data/wild.json`, is no tuple for Blood's JSON. Take it as `Vec<std.json.Value>`,
  with `row[0].as_f64() ?? 0.0` and `row[1].as_str() ?? ""`.
- **A selector that is not there** makes JavaScript throw. In `until` that counts as "not yet": good for something that is still to come, and the
  reason to read the selector first when a line "never came true".
- **A function that is handed a block** has to be told at every call what the block may fail with. Hence `watch` and `busy` instead of one verb around
  a block; a helper of your own is easier as a function, too.
- **The first `blood run` takes about a minute**, one after an edit less, and one without an edit starts at once.
- **The number of pictures a second says little.** Without a window and beside other work a page draws 40 where it draws 60 for a visitor.
  `b.script_ms()`, the script for one picture, is what a look can judge.
- **Beside much other work the page is slow, and your clicks come late.** What has to happen within half a second belongs into one piece of
  JavaScript that the page runs by itself: in `lamp.blood` it gives the second press, the one that comes too soon.

The kit is in `kit/`: `serve.blood` gives the page out, `chrome.blood` starts and ends Chrome and opens a page, `page.blood` speaks with it,
`verbs.blood` is what stands above. `blood test -k "every verb"` tries all of them in Chrome, on a page of its own.
