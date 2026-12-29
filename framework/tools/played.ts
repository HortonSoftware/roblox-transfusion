// bun played.ts REPO GAME COPY [names]: a copy of the framework and one game in which every test of the game is a function, so that plain
// Luau can play it. In the copy the game is always called `game`. Root: play.run_test. `names`: only the copy, without the tests.
import { cpSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, writeFileSync } from "node:fs"
const [repo, name, copy, only] = Bun.argv.slice(2)
rmSync(copy, { recursive: true, force: true })
for (const [from, to] of [["framework/place", "place"], ["framework/stage", "stage"], [`games/${name}`, "game"]]) {
  mkdirSync(`${copy}/${to}`, { recursive: true })
  for (const f of readdirSync(`${repo}/${from}`)) if (f.endsWith(".blood") && (to === "game" || !f.endsWith("_tests.blood"))) cpSync(`${repo}/${from}/${f}`, `${copy}/${to}/${f}`)
}
// The printer writes `struct Mech` and `namespace mech` into two files that differ only in capitals; Windows keeps one of them.
const pages = readdirSync(`${copy}/game`).filter(f => f.endsWith(".blood")), read = (f: string) => readFileSync(`${copy}/game/${f}`, "utf8").replace(/\r/g, "")
const kinds = new Set(pages.flatMap(f => [...read(f).matchAll(/^(?:@[^\n]*?)?\s*pub (?:struct|enum) (\w+)/gm)].map(m => m[1].toLowerCase()))), inside = new Map<string, Set<string>>()
for (const f of pages) { const t = read(f), ns = /^namespace (\w+)$/m.exec(t)?.[1]
  if (ns && kinds.has(ns.replace(/_/g, ""))) for (const m of t.slice(t.indexOf(`namespace ${ns}`)).matchAll(/^(?:pub )?(?:fn|const) (\w+)/gm)) { if (!inside.has(ns)) inside.set(ns, new Set()); inside.get(ns)!.add(m[1]) } }
for (const f of pages) { let t = read(f)
  for (const [ns, names] of inside) t = t.replace(new RegExp(`^namespace ${ns}$`, "m"), `namespace ${ns}_rules`).replace(new RegExp(`([^\\w.])${ns}\\.(\\w+)\\b(\\(?)`, "g"), (m, a, n, call) => names.has(n) && (call || /^[A-Z][A-Z0-9_]*$/.test(n)) ? `${a}${ns}_rules.${n}${call}` : m)
  writeFileSync(`${copy}/game/${f}`, t) }
if (only === "names") process.exit(0)
// two names of one page that differ only in capitals would be one file on Windows, and one of them would be gone
for (const part of ["place", "stage", "game"]) for (const f of readdirSync(`${copy}/${part}`).filter(f => f.endsWith(".blood"))) {
  const t = readFileSync(`${copy}/${part}/${f}`, "utf8").replace(/\r/g, ""), ns = /^namespace (\w+)$/m.exec(t), top = ns ? t.slice(0, ns.index) : t, was = new Map<string, string>()
  for (const n of [...[...top.matchAll(/^(?:@[^\n]*?\s)?(?:pub |priv )?(?:linear )?(?:struct|enum|trait|const|fn|layer) (\w+)(?!\.)\b/gm)].map(m => m[1]), ...(ns ? [ns[1]] : [])]) { const old = was.get(n.toLowerCase()); if (old && old !== n) { console.error(`${part}/${f}: \`${old}\` and \`${n}\` differ only in capitals, and today's printer would lose one of them on Windows; rename one`); process.exit(1) } was.set(n.toLowerCase(), n) } }
const names: { name: string; seeds: boolean }[] = []
for (const f of readdirSync(`${copy}/game`).filter(f => f.endsWith("_tests.blood")).sort()) {
  const t = readFileSync(`${copy}/game/${f}`, "utf8").replace(/\r/g, "").replace(/^test "([^"]+)"(?: \((seed: u64)\))? \{/gm, (_, name, seeds) => { names.push({ name, seeds: !!seeds }); return `fn test_${names.length}(${seeds ? "seed" : "_seed"}: u64) needs { std.test.Asserts } {` })
  writeFileSync(`${copy}/game/${f}`, t); renameSync(`${copy}/game/${f}`, `${copy}/game/${f.replace("_tests.", "_played.")}`)
}
writeFileSync(`${copy}/game/all_played.blood`, `namespace play
pub fn run_test(which: u32, seed: u64) { provide { Loud } { played(which, seed) } }
fn played(which: u32, seed: u64) needs { std.test.Asserts } {
    match which {
${names.map((_, i) => `        ${i + 1} => test_${i + 1}(seed)`).join("\n")}
        _ => {}
    }
}
pub fn test_names() -> Vec<str> { [${names.map(n => JSON.stringify((n.seeds ? "8 seeds: " : "") + n.name)).join(", ")}] }
/// Everything that changed in a play, and why a value was what it was after so many steps: for the comparison of two versions.
pub fn lines_of(s: Stage<World>) -> Vec<str> { s.lines() }
pub fn why_then(s: Stage<World>, thing: str, key: str, steps: u64) -> str { s.why_then(thing, key, steps) }
pub fn fields() -> str { field_table<World>() }
/// What players have in their saves with this version, and what of a released one would be lost.
pub fn shape() -> str { save_shape<World>() }
pub fn lost_from(released: str) -> Vec<str> { let out = lost_saves<World>(released); for one in left_over<World>(released) { out.push(one.clone()) }; out }
pub fn scenes_of(s: Stage<World>) -> Vec<str> { s.scenes() }
layer Loud: std.test.Asserts { fn check(_site: u64, ok: bool) { holds(ok) } }
fn holds(ok: bool) requires ok {}
`)
writeFileSync(`${copy}/game/package.blood`, 'Package { name: "game", caps: [], deps: [Dep { name: "place" }, Dep { name: "stage" }] }\n')
writeFileSync(`${copy}/workspace.blood`, 'Workspace { members: ["place", "stage", "game"] }\n')
console.log(`${names.length} tests`)
