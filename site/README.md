# The page

<https://hortonsoftware.github.io/roblox-transfusion/>, written in Blood with blood-web. Every exhibit is an island of WebAssembly, and
in most of them the gym really runs: the same `games/gym/*.blood`, in the small simulation of Roblox that also plays the tests. `docs/` is what
this folder builds, and GitHub serves it as it is.

| From the top of the repo | |
|---|---|
| `blood run start.page.main` | builds the page into `docs/` |
| `blood run start.page.main -- --only shop,why --dev` | only these exhibits, fast, into `site/.cache/dev` |
| `blood run -- shop`, in `site/eyes` | plays the exhibit like a visitor, on a desktop, on a phone and for somebody who wants no motion, and takes pictures. It needs Chrome |
| `blood run -- shop --keep`, in `site/eyes` | the same, and leaves the page up for a browser of your own: it prints the address |

It fetches blood-web at one commit, and needs Blood and Clang (`README.md` at the top, "Without our programs"). On a Mac it also takes
`brew install llvm lld`, because Apple's own Clang makes no WebAssembly.

| Where | What |
|---|---|
| `command/page_bands.blood` at the top | the exhibits in their order, and the games they run |
| `app/NAME.blood`, `styles/NAME.css`, `samples/NAME.json`, `eyes/looks/NAME.blood` | one exhibit: the island, its styles, the code it shows (cut out of the repo's files, so it cannot get old), and the visitor who tries it |
| `app/kit.blood` | what every exhibit is made of: words, tabs, code, and `Sheet`, a canvas with the page's one dot screen. `shop` is the pattern for a new one |
| `app/cast.blood`, `app/motion.blood` | the running gym as a picture; springs and cameras |
| `arena/` | the gym as a page needs it: one step, one press, what everybody sees |
| `press/fight.blood`, `app/gym.blood` | the end of the page: a fight as one sees it, with its camera and all that flies, and the hands that play it |
| `press/` | a small renderer in three inks: paper, black and red. Mech and kaiju are the game's own, out of `games/gym/shapes`; the hall in `press/models.blood` is the page's. In `press/shots`, `blood run -- mech` draws one of its pictures to look at, into `.cache/stills`, and `blood bench` says how long that takes |
| `eyes/` | the visitor who tries every exhibit in Chrome; its README has all it can do |
| `data/` | what the commands of this repo said, word for word |

Three things stand here that a program made, and that nobody changes by hand:

| | |
|---|---|
| `public/roblox/cockpit.webp` and the others from Roblox | `blood run eyes.pictures.main -- C:/shots/cockpit.jpg` in `eyes`, with a screenshot of that name |
| `public/name.png` and `public/name-phone.png`, the name until its bricks move | `blood run -- name name-phone` in `press/shots`, then copy both from `.cache/stills` |
| `public/card.png`, the picture of a shared link | `blood run -- card` in `press/shots`, then at the top `blood run start.card.main -- site/.cache/stills/card.png` |

Two games cannot be in one WebAssembly file, because all public names of a Blood workspace are one list. So there are three files: the
gym, the gym with one number changed (for the exhibit that swaps code in a running game), and `games/hello`.

## Its words

People skim this page, and land on any section first. So:

- Every section can be read alone. It says again, in three words, what the demo game or the robot is.
- No made-up people. The visitor is "you", the others are Player1, Player2 and Player3. "her" and "his" need somebody to belong to.
- A word of Blood or of this framework (struct, state, `WALK`) is explained where it stands, or a plain one takes its place.
- One thing has one name on the whole page: "the demo game", "a small simulation of Roblox", "gate, the tool that copies your code into Studio".
- Where something is to be pressed, its name stands there in quotes, exactly as on the button.
- What a sentence claims is so in the code beside it, and numbers come from `data/`.
