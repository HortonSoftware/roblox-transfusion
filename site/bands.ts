// What the page is made of, from top to bottom. build.ts writes the registers of islands and the frame of every band from this list,
// so a new exhibit is a line here, a file app/NAME.blood and, if it needs one, a sheet styles/NAME.css.

export const SITE = {
  base: "roblox-transfusion",
  origin: "https://stephenshorton.github.io",
  repo: "https://github.com/StephenSHorton/roblox-transfusion",
}

/// One WebAssembly file each. All public names of a Blood workspace are one list, so two games cannot stand in one of them:
/// `game` is the folder of the one that plays there, `arena` says whether the functions of arena/ are wanted, and `edit` changes
/// lines of the copy, for new code that comes into a running game.
export const MODULES: Record<string, { game: string; arena?: boolean; edit?: { file: string; from: string; to: string }[] }> = {
  app: { game: "gym", arena: true },
  lamp: { game: "hello" },
  fresh: { game: "gym", arena: true, edit: [{ file: "mech.blood", from: "const WALK: f64 = 24.0", to: "const WALK: f64 = 48.0" }] },
}

export interface Island {
  /// The file app/NAME.blood, and what its functions begin with: NAME_new, NAME_init, NAME_draw, NAME_on, NAME_notify, with NameState and NameMsg.
  name: string
  /// Which file it lives in. Without a word: app.
  module?: string
  /// When it wakes. Without a word: shortly before it comes into view.
  on?: "Load" | "Idle" | "Visible" | "Interact" | "Manual"
}
export interface Band extends Island {
  /// band: a column of words, NAME_rail, and beside it the island. still: the same, and NAME_body instead of an island. bare: the island and
  /// nothing around it. sheet: bare too, but over the whole page and before everything else.
  as?: "band" | "still" | "bare" | "sheet"
  /// Islands of other files that belong into the same body.
  also?: Island[]
}

export const BANDS: Band[] = [
  { name: "drip", as: "sheet", on: "Load" }, // the bag, and the line that runs down past every exhibit to the mech at the end
  { name: "hero", as: "bare", on: "Load" },
  { name: "inside", as: "still" }, // what is in the bag: everything, a line each
  { name: "thing" }, // a thing is a struct
  { name: "lamp", module: "lamp" }, // a whole game
  { name: "shop" }, // asks that say no
  { name: "boost" }, // felt at once
  { name: "saves" }, // saves that hold
  { name: "scenes" }, // scenes, top to bottom
  { name: "fresh", also: [{ name: "newer", module: "fresh" }] }, // new code, same game: a second file takes the game over
  { name: "wild" }, // tests that play
  { name: "why" }, // why it is wrong
  { name: "refused" }, // no, write this instead
  { name: "luau" }, // Luau you can read
  { name: "yet", as: "still" }, // not yet
  { name: "gym", as: "bare" }, // into Roblox: the mech is full, get in
]
