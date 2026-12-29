// `bun blood.ts new NAME`: a new game, as a copy of games/hello under a name of its own. So the pattern is a game too, and is
// checked and played like every other.
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs"
import { root } from "./parts"

/// What the build writes by itself, or what belongs to one place only.
const NOT_COPIED = ["build.blood", "order.txt", "saves.lock", "default.project.json"]
/// Names that the workspace of a game uses already.
const TAKEN = ["framework", "place", "stage", "play", "game", "border", "test", "tests"]

/// Answers why it could not be made, or nothing.
export function make(name: string): string {
  if (!/^[a-z][a-z0-9_]{1,23}$/.test(name)) return "bun blood.ts new NAME: a name in small letters, two to 24 of them, like `harbour` or `lava_run`"
  if (TAKEN.includes(name)) return `\`${name}\` is a word of the framework; take another name`
  const from = `${root}/games/hello`, to = `${root}/games/${name}`
  if (existsSync(to)) return `games/${name} is there already`
  mkdirSync(to)
  for (const f of readdirSync(from, { withFileTypes: true })) {
    if (!f.isFile() || NOT_COPIED.includes(f.name)) continue
    const text = readFileSync(`${from}/${f.name}`, "utf8").replace(/\bhello\b/g, name).replace(/\bHELLO\b/g, name.toUpperCase())
    writeFileSync(`${to}/${f.name}`, text)
  }
  const checked = Bun.spawnSync(["bun", `${root}/blood.ts`, "check", name], { stdout: "inherit", stderr: "inherit" })
  if (checked.exitCode !== 0) return `games/${name} is made, but Blood refuses it; most likely it does not like the name`
  console.log(`
games/${name} is a game: a lamp that players switch, and a count that is saved.
  bun blood.ts quick ${name}    plays its tests, seconds after an edit
  bun blood.ts build ${name}    makes it into a project for Studio
Begin with games/${name}/lamp.blood. How everything is written: framework/GUIDE.md`)
  return ""
}
