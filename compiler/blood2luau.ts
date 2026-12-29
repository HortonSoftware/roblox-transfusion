// bun compiler/blood2luau.ts PROJECT OUT ROOT..   turns the Blood that each ROOT reaches into Luau.
//   PROJECT  the folder with workspace.blood (or one package.blood)
//   OUT      gets one .luau for each Blood file, a .map beside it (Luau line, Blood line) and rt.luau. Files of an earlier run that are no longer part of it go.
//   ROOT     the full name of a function, such as market.pick_up. Only what the roots reach is checked for Luau and printed.
// Flags, anywhere:
//   --allow-gaps          print what can be printed: a function that cannot stops the program when it is called, and says why
//   --fast                leave out the checks of whole numbers and of places in a list
//   --native TYPE=LUAU    a Blood struct that is a value of the engine, by its Luau type
//   --host SERVICE.op=X   the Luau that answers an operation of a service that no layer answers
//   --names               also write names.luau: every printed function by its full Blood name, for tools (README.md)
//   --tools DIR           another build than compiler/bin
//   --tree FILE           keep the typed tree
// Exit code: 0, all of it is written. 1, the Blood code is refused, and nothing is written. 2, the compiler was called wrong or failed itself.
import { copyFileSync, existsSync, mkdirSync, mkdtempSync, readdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"
import { instead } from "./advice"
import { bin, blood, blood_env, cache, luau_compile, run, sources_say, std_store, win } from "./tools"

const stop = (code: number, ...said: string[]): never => { console.error(said.join("\n")); process.exit(code) }
const args = process.argv.slice(2), plain: string[] = [], pass: string[] = []
let gaps_are_fine = false, tools = bin, keep = ""
for (let i = 0; i < args.length; i++) {
  const a = args[i]
  if (a === "--allow-gaps") gaps_are_fine = true
  else if (a === "--fast" || a === "--careful" || a === "--unchecked" || a === "--names") pass.push(a)
  else if (a === "--native" || a === "--host") pass.push(a, args[++i] ?? "")
  else if (a === "--tools") tools = resolve(args[++i] ?? "").replace(/\\/g, "/")
  else if (a === "--tree") keep = resolve(args[++i] ?? "")
  else if (a.startsWith("--")) stop(2, `I do not know ${a}`)
  else plain.push(a)
}
const [given, to, ...roots] = plain
if (!given || !to || !roots.length) stop(2, "bun compiler/blood2luau.ts PROJECT OUT ROOT..   (the first lines of the file say more)")
const project = resolve(given).replace(/\\/g, "/"), out = resolve(to).replace(/\\/g, "/")
if (!existsSync(`${project}/workspace.blood`) && !existsSync(`${project}/package.blood`)) stop(2, `${project} has no workspace.blood and no package.blood`)
if (!existsSync(`${tools}/front.exe`) || !existsSync(`${tools}/print.exe`) || !existsSync(blood)) stop(2, "the compiler is not built: bun compiler/build.ts")
if (tools === bin && existsSync(`${bin}/built.txt`) && readFileSync(`${bin}/built.txt`, "utf8") !== sources_say()) console.error("compiler/bin is not the build of the sources beside it: bun compiler/build.ts")

// Everything is made in a folder of its own, and moved to OUT when it is whole.
mkdirSync(`${cache}/making`, { recursive: true })
const making = mkdtempSync(`${cache}/making/p`).replace(/\\/g, "/"), tree = `${making}/program.tree`, db = `${cache}/front`
process.on("exit", () => { try { rmSync(making, { recursive: true, force: true }) } catch {} })
mkdirSync(db, { recursive: true })
const env = blood_env()

// Blood checks the project, and the join writes down what the roots reach.
const joined = await run([`${tools}/front.exe`, win(project), win(db), win(std_store), win(blood), win(`${tools}/kept.txt`), win(tree), ...roots], project, env)
if (joined.code !== 0 || !existsSync(tree)) stop(/rejected|error|no definition|not find/i.test(joined.text) ? 1 : 2, joined.text.trim() || `front.exe stopped with exit code ${joined.code}`)
if (keep) copyFileSync(tree, keep)

const printed = await run([`${tools}/print.exe`, win(tree), win(making), ...pass], project, env)
if (printed.code !== 0) stop(2, `print.exe stopped with exit code ${printed.code}: ${printed.text.slice(0, 2000)}`)
copyFileSync(`${tools}/rt.luau`, `${making}/rt.luau`)

// What could not be printed, each at its line, with what to write instead. Paths are those that Blood itself says: from the project on.
const gaps: string[] = [], seen = new Set<string>()
for (const line of printed.text.split("\n")) {
  // Whoever uses a constant that is not printed stops with it: what counts is why the constant is not.
  const l = line.replace(/^not printed: (?:.*? \([^()]*:\d+\): a constant that is not printed: )+/, "not printed: "), m = /^not printed: (.*?) \(([^()]*):(\d+)\): (.*?)(?: \[asked for by (.*?) \(([^()]*):(\d+)\)\])?$/.exec(l)
  if (!m) { if (l.startsWith("not printed: ")) gaps.push(l); continue }
  const [, name, path, at_line, why, by, by_path, by_line] = m, at = by ? `${by_path}:${by_line}` : `${path}:${at_line}`, says = `${at}: ${by ? `${name}, which ${by} asks for, cannot be printed` : `${name} cannot be printed`}: ${why}`
  if (seen.has(says)) continue
  seen.add(says)
  gaps.push(`${says}\n    Instead: ${instead(why, by ? name : "")}.`)
}
if (gaps.length && !gaps_are_fine) stop(1, ...gaps, `${gaps.length} ${gaps.length === 1 ? "thing" : "things"} cannot be printed, so nothing is written to ${to}.`)

// Luau must be able to load every file: here that is an error, in Studio it would be a surprise.
const made = readdirSync(making).filter(f => f.endsWith(".luau")).sort()
const loads = await run([luau_compile, "--null", "-O2", ...made], making)
if (loads.code !== 0) {
  let limits = 0
  const lines = loads.text.split("\n").filter(l => /\(\d+,\d+\): /.test(l)).map(l => {
    const m = /^(?:\.[\\/])?(\w+)\.luau\((\d+),\d+\): (.*)$/.exec(l.trim())
    if (!m) return l
    const full = /Out of (local |upvalue )?registers/.test(m[3])
    const map = existsSync(`${making}/${m[1]}.map`) ? readFileSync(`${making}/${m[1]}.map`, "utf8").trim().split("\n").map(r => r.split(" ").map(Number)) : [], from = map.filter(([at]) => at <= +m[2]).at(-1)?.[1]
    if (full) limits++
    return `${m[1]}.luau:${m[2]}${from ? ` (from line ${from} of the Blood)` : ""}: ${m[3]}${full ? "\n    Instead: Luau allows a function 200 names at a time, so cut this one in two." : ""}`
  })
  const aside = `${cache}/unloaded`
  rmSync(aside, { recursive: true, force: true })
  mkdirSync(aside, { recursive: true })
  for (const f of made) copyFileSync(`${making}/${f}`, `${aside}/${f}`)
  stop(1, ...(lines.length ? lines : [loads.text.slice(0, 2000)]), `Luau cannot load this, so nothing is written to ${to}. ${limits && limits === lines.length ? "" : "That is a mistake in the compiler. "}What it made is in ${aside}.`)
}

// Whole. Take away what an earlier run left here and this one no longer has, and put the rest in place.
mkdirSync(out, { recursive: true })
const now = new Set(readdirSync(making).filter(f => /\.(luau|map)$/.test(f)))
for (const f of readdirSync(out)) {
  if (!f.endsWith(".luau") || now.has(f)) continue
  if (!readFileSync(`${out}/${f}`, "utf8").slice(0, 200).includes("-- Written by the Blood back end")) continue
  for (const old of [f, f.replace(/luau$/, "map")]) rmSync(`${out}/${old}`, { force: true })
}
for (const f of now) {
  const text = readFileSync(`${making}/${f}`)
  // A file that stays as it was keeps its time, so that nothing which watches the folder moves for it.
  if (existsSync(`${out}/${f}`) && readFileSync(`${out}/${f}`).equals(text)) continue
  writeFileSync(`${out}/${f}.new`, text)
  renameSync(`${out}/${f}.new`, `${out}/${f}`)
}
if (gaps.length) console.log([...gaps, `${gaps.length} not printed: whoever calls one of them stops there.`].join("\n"))
console.log(`${made.length} files in ${to}`)
