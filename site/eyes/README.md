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
| `blood run -- drip --keep` | plays nothing: leaves the page up and says its address, for a browser of your own |

It needs Chrome (or Edge; the variable `CHROME` names another one) and what `blood run -- test` needs. The page is served on 127.0.0.1 as GitHub
Pages does it. Chrome has no window, no sound and a profile of its own, and only this one is ended.

It answers `ok` or `WRONG` for each look, and what is wrong below it. The exit code is 0, 1 when something is wrong with the page, and 2 when no
look could be played. Pictures land in `site/.cache/looks`, as `drip-phone-end.png`: look at them, no test sees whether something is beautiful.
Whatever the page itself complains of is wrong too, without a word of yours: errors and warnings in the console, files that do not come, and a page
that is wider than its window.

## A look

One file, `looks/NAME.blood`, and its line in `play` of `main.blood`. `yet.blood` is the smallest.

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
wrong as well: a click on something that is not there, JavaScript that throws. That is what the `?` behind every verb is for.

### See

| | |
|---|---|
| `let n: u64 = p.eval("document.images.length")?` | the value of any JavaScript. The type says what you take it for: `u64`, `f64`, `bool`, `str`, `Vec<f64>`, `Option<..>`. A promise is waited for |
| `let l: Line = p.eval("({ stops: 4, off: 0 })")?` | several values at once, into a struct: `@derive(std.Json)` above `priv struct Line { stops: u64, off: u64 }` |
| `p.eval<bool>("..")?` | the same inside another line, where no type stands |
| `p.run("document.querySelector('.floor').focus()")?` | JavaScript for what it does |
| `p.text(".x-shop .said")?` | the text of an element, as one sees it |
| `p.spot(".squeeze", 0.2, 0.5)?` | where in the window it is, `x` and `y`; the numbers say where in it, from 0 to 1. It is scrolled into the window first |

### Judge

| | |
|---|---|
| `p.until("scrollY > 100")?` | waits until it is true, 8 seconds at most |
| `p.until("scrollY > 100", 2000)?` | 2 seconds at most |
| `p.says("#gym", "all of it is in")?` | waits until the text of the element holds these words |
| `p.equal(n, 6, "how many pictures there are")` | notes `how many pictures there are is 5, not 6`. The first two have the same type |
| `p.wrong.push("the line ends ${eyes.num(miss)} px beside the arm")` | what you judged yourself. `eyes.num` writes 8 where Blood writes 8.0 |
| `eyes.say("4 ms of script")` | a line that is told and that nobody judges |

### Act

| | |
|---|---|
| `p.click(".buy")?`, `p.click(".bag", 0.3, 0.5)?` | a click, and on a phone a tap |
| `p.point(".seen a")?` | the mouse goes there |
| `p.key("Enter")?` | a key: a letter, `" "`, or `Enter`, `Tab`, `Escape`, `ArrowLeft`, `Home` .. |
| `p.down("w")?` .. `p.up("w")?` | holds it in between |
| `p.press(at)?` .. `p.drag(there)?` .. `p.let_go(there)?` | the mouse button or the finger, held; `at` comes from `p.spot(..)?`, and `eyes.Spot { x: at.x + 60.0, y: at.y }` is beside it |
| `p.scroll(0.0)?` | so many pixels below the top |
| `eyes.rest(900)` | waits 900 milliseconds. `until` is better where there is something to wait for |

### Pictures and measures

| | |
|---|---|
| `p.picture()?`, `p.picture("end")?` | the window |
| `p.picture("open", "#shop")?` | one element, whatever its size |
| `p.picture("bag", ".bag", 60.0)?` | with 60 pixels of room around it instead of 24 |
| `p.watch()?` .. `let b = p.busy()?` | how the time between them went: `b.fps`, `b.longest_ms`, `b.script_ms()` for one picture, `b.script` and `b.all` as shares of the time. `b.told()` is all of it in a line |

`p.kind == .Phone` (`.Desktop`, `.Calm`) says who is visiting, `p.name` which look it is. For everything else
`p.send("Input.insertText", "{\"text\":\"0\"}")?` gives any command of Chrome's DevTools protocol, with its parameters as JSON; what it answers
is a `std.json.Value`. `eyes.js(words)` writes a text as JavaScript does, with quotes, for the middle of an expression.

## From `site/looks/NAME.ts`

| TypeScript | Blood |
|---|---|
| `await p.until(..)` | `p.until(..)?` |
| `await p.eval<number>(js)` | `let n: f64 = p.eval(js)?`; `u64` when it is a count |
| `await p.eval(js)`, value unused | `p.run(js)?` |
| `const up = await p.down("w"); .. await up()` | `p.down("w")?` .. `p.up("w")?` |
| `const b = await p.busy(() => sleep(3000))` | `p.watch()?`, `eyes.rest(3000)`, `let b = p.busy()?` |
| `await p.move(sel)` | `p.point(sel)?` (`move` is a word of Blood) |
| `p.wrong.push(..)`, `console.log("       ..")` | `p.wrong.push(..)`, `eyes.say("..")` |
| `(x).toFixed(2)` | `std.text.fmt_f64_fixed(x, 2)` |
| `for (const [i, name] of names.entries())` | `for (i, name) in names` |
| `const high = () => p.eval(..)` | a function: `priv fn high(mut p: eyes.Page) -> f64 needs { eyes.Here } fails { eyes.Stop } { p.eval(..)? }` |

## What surprises

- **JavaScript inside a Blood text.** `'` inside `".."` needs nothing, so write `document.querySelector('.a')`. A longer piece goes between `"""`,
  which begins on the next line and may hold `"` as well. In both `$name` and `${..}` put in a Blood value, and a backslash is written twice: `/\\d+/`.
  JavaScript's own `` `${x}` `` would be read as Blood's: join with `+` there.
- **`[..]` is a list of fixed length** when nothing says otherwise, and has no `push` or `contains`. Write `let all: Vec<str> = [..]`.
- **A bare number needs a type somewhere**: `for i in 0u64..30`, `[(30.0f64, "1"), (65.0f64, "2")]`.
- **A selector that is not there ends JavaScript with an error**, and in `until` that counts as "not yet": good for something that is still to come,
  and the reason to read the line that it notes at the end.
- **A name twice in one namespace is refused**, also when both are `priv`: hence the namespace for each look.
- **The first `blood run` takes about a minute**, one after an edit less, and one without an edit starts at once.
- **A page without `<link rel="icon">` complains by itself**: Chrome asks for `favicon.ico`. The finished page has one.
- **Frame rates say little here.** Without a window and beside other work a page draws 40 pictures a second instead of 60. The script for one
  picture, `b.script_ms()`, is what a look can judge.

The kit is in `kit/`: `serve.blood` gives the page out, `chrome.blood` starts and ends Chrome and opens a page, `page.blood` speaks with it,
`verbs.blood` is what stands above. `blood test -k "every verb"` tries all of them on a page of its own, in Chrome.
