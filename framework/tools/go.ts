// The one command of this repo: `bun blood.ts WHAT GAME`. GAME is a folder in games/.
//   new harbour           a new game, games/harbour, as a copy of games/hello
//   check gym             writes the joining code, then Blood checks everything
//   list gym              what every function is, and what it changes
//   fields gym            what every kind of thing has, what it costs to send, and when a player feels it
//   quick gym ["words"]   plays the tests as Blood itself: those with the words in their name, or all. Two to seven seconds after an edit
//   test gym ["words"]    plays them as plain Luau, which is what Roblox gets: slower, and it has to pass before anything lands; a value in a line that fails says why it is so
//   diff gym OLD          plays all tests on two versions of the game, and says where and why they begin to differ; OLD is another folder of this repo
//   release gym           writes down what saves look like from now on, in saves.lock; a test run refuses what would lose any of it
//   build gym             writes games/gym/.out, a project that gate delivers into Studio
//   build gym checks      the same with games/gym/checks.luau in it, for a copy of the place: named checks while it plays
//   check framework, quick framework ["words"]   the framework by itself, with its own tests
// What is made on the way stands in .cache/games/GAME.
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { bin, blood_line, need_compiler, need_tools, Stop } from "../../compiler/tools"
import { blood, env_for, env_to_build, full, games, here, luau, root, run as start, slash, to_luau, win, workspace_of } from "./parts"
const [what = "", name = "", words = ""] = Bun.argv.slice(2), JOBS = 4, KNOWN = ["check", "list", "fields", "quick", "test", "diff", "release", "build"]
// What a command needs from outside. The compiler is asked for here, and not only where it is used, because its first build takes minutes and says so.
const have = async (need: () => Promise<void>) => { try { await need() } catch (e) { if (!(e instanceof Stop)) throw e; console.error(e.message); process.exit(1) } }
if (what === "new") { await have(need_tools); const why = (await import("./new")).make(name); if (why) console.error(why); process.exit(why ? 2 : 0) }
const itself = name === "framework" && ["check", "quick"].includes(what)
if (!KNOWN.includes(what) || !(games().includes(name) || itself)) { console.error(`bun blood.ts new|${KNOWN.join("|")} GAME\nthe games are: ${games().join(", ")}`); process.exit(2) }
if (what === "diff" && (!words || !existsSync(`${full(words)}/games/${name}`))) { console.error(`bun blood.ts diff ${name} OLD\nOLD is a folder with the old version of this repo; \`git worktree add --detach ../old\` makes one of the last commit`); process.exit(2) }
const cache = `${root}/.cache/games/${name}`, at = itself ? "framework/place" : `games/${name}`, game = `${root}/${at}`
const env = env_for(cache), run = (cmd: string[], cwd = root, with_env = env) => start(cmd, cwd, with_env)
const from = performance.now(), done = (code: number): never => { console.log(`(${((performance.now() - from) / 1000).toFixed(1)} s)`); process.exit(code) }
const need = async (cmd: string[], said = "", cwd = root) => { const r = await run(cmd, cwd); if (!r.ok) { console.log(said + r.out.trim()); done(1) } return r.out.trim() }
const weave = (g: string, extra: string[] = []) => need(["bun", `${here}/weave.ts`, g, ...extra], "the build stops here; nothing was written\n")
const check = (from = root, dir = cache) => run([blood, "check", "--all-errors"], workspace_of(name, dir, from))

// `root`: the folder of this repo that it is made from; `game`: the folder of the game in it
type Side = { name: string; root: string; game: string; dir: string }
// The game as it stands, in a copy in which every test is a function.
const copy = (s: Side) => need(["bun", `${here}/played.ts`, s.root, name, `${s.dir}/copy`])
/// What `make` makes of the copy stands until the Blood in it, the compiler or these tools change; until then it is not made again.
async function once(s: Side, file: string, make: () => Promise<string>): Promise<string> {
  const hash = new Bun.CryptoHasher("sha256"), mark = `${file}.made`
  for (const dir of [`${s.dir}/copy`, `${root}/compiler`, here]) for (const f of (readdirSync(dir, { recursive: true }) as string[]).map(slash).sort()) if (/\.(blood|ts|luau|txt|c)$/.test(f) && !/^(bin|checks)\//.test(f)) hash.update(f).update(readFileSync(`${dir}/${f}`))
  const now = hash.digest("hex"), was = existsSync(mark) && existsSync(file) ? readFileSync(mark, "utf8") : ""
  if (was.startsWith(now)) return was.slice(now.length + 1)
  rmSync(mark, { force: true })
  const said = await make(); writeFileSync(mark, `${now}\n${said}`); return said
}
// Blood to one Luau file: the copy is printed, and all of it is joined. Answers what `lost` says of it
const print = (s: Side) => once(s, `${s.dir}/played.luau`, async () => {
  const dir = `${s.dir}/printed`, tree = `${s.dir}/program.tree`, made = await to_luau(`${s.dir}/copy`, dir, tree, ["play.run_test", "play.test_names", "play.lines_of", "play.why_then", "play.fields", "play.scenes_of", "play.shape", "play.lost_from"])
  if (!made.ok) { const r = await check(s.root, s.dir); console.log(r.ok ? made.said : r.out.trim()); done(1) }
  await need(["bun", `${here}/play.ts`, dir, `${s.dir}/played.luau`, `${s.dir}/copy`])
  const said = await lost(s, tree); rmSync(tree); return said
})
// changes that go nowhere: `let k = p.kept; k.credits -= 5` changes a copy, and Blood does not say so
async function lost(s: Side, tree: string): Promise<string> {
  const said = (await run([`${bin}/print.exe`, win(tree), "--lost"])).out, out: string[] = [], files = readdirSync(`${s.dir}/copy/game`).filter(f => f.endsWith(".blood") && f !== "all_played.blood").map(f => [f, readFileSync(`${s.dir}/copy/game/${f}`, "utf8")] as const)
  if (!/names changed in place/.test(said)) { console.log(`the look for lost changes said nothing: ${said.slice(-300)}`); return done(1) }
  for (const m of said.matchAll(/^(LOST|ONLY LOOKED AT|UNUSED): (?:(\w+)\.)?(\w+) line (\d+): `(\w+)`$/gm)) { const [, how, ns, name, line, what] = m
    const file = files.find(([, t]) => ns && (new RegExp(`^(?:pub |priv )?fn ${ns}\\.${name}\\b`, "m").test(t) || (new RegExp(`^namespace ${ns}$`, "m").test(t) && new RegExp(`^(?:pub |priv )?fn ${name}\\b`, "m").test(t))))?.[0].replace("_played.", "_tests."); if (!file) continue
    const text = readFileSync(`${s.game}/${file}`, "utf8").split("\n")[+line - 1]?.trim() ?? ""
    out.push(`${at}/${file}:${line}: \`${what}\` is a copy, and what is changed in it goes nowhere${how === "LOST" ? "" : "; it is only looked at afterwards"}. Change the thing itself, without the name \`${what}\` in between; or write \`.clone()\`, use the copy, and nobody will ask\n    ${text}`) }
  return out.join("\n")
}
type Play = { which: number; seed: number; ms: number; ok: boolean; name: string; err: string; stand: string[]; lines: string[]; told?: string[]; whys: string[] }
// Luau opens no file whose path has a letter past ASCII, and a user's name may have one: so it starts beside the file
const played = (s: Side, ...args: string[]) => need([luau, "-O2", "played.luau", "-a", ...args], "", s.dir)
async function play(s: Side, words = "", record = false, asks: string[][] = []) {
  const parts = await Promise.all(Array.from({ length: JOBS }, (_, i) => run([luau, "-O2", "played.luau", "-a", `${i}`, `${JOBS}`, words, record ? "record" : "-", ...asks.flat()], s.dir)))
  const all: Play[] = []
  for (const r of parts) if (!r.ok) { console.log(`the plays of ${s.game} stopped: ${r.out.slice(-900)}`); done(1) }
  for (const r of parts) for (const part of r.out.split(/^@@ /m).slice(1)) { const [head, ...rest] = part.split("\n"), m = /^(\d+) (\d+) (\d+) (ok|FAIL) (.*)$/.exec(head)!, body = rest.join("\n"), cut = body.search(/^\?\? /m), before = cut < 0 ? body : body.slice(0, cut)
    all.push({ which: +m[1], seed: +m[2], ms: +m[3], ok: m[4] === "ok", name: m[5].replace(/^8 seeds: /, ""), err: (/^!! ([\s\S]*)/m.exec(before)?.[1] ?? "").split("\n").filter(l => !/^(~~|%%) /.test(l)).join("\n"), stand: before.split("\n").filter(l => l.startsWith("~~ ")).map(l => l.slice(3)), lines: before.split("\n").filter(l => /^\d+\t/.test(l)), told: /^## (\d+) (stage|none)$/m.exec(before)?.slice(1), whys: cut < 0 ? [] : body.slice(cut).split(/^\?\? /m).slice(1).map(w => w.trimEnd()) }) }
  for (const r of parts) for (const m of r.out.matchAll(/^%% (.*)$/gm)) seen.add(m[1])
  return all.sort((a, b) => a.which - b.which || a.seed - b.seed)
}
const seen = new Set<string>()
// what no test has seen of the game: each line is something that could be wrong without anybody hearing of it
async function unproven() {
  type Said = { text: string; at: string }
  const all = JSON.parse(await weave(game, ["prove"])) as { asks: { fn: string; at: string; name: string; many: boolean; says: Said[] }[]; rules: { fn: string; at: string }[]; scenes: { fn: string; at: string; name: string; beats: Said[] }[]; asked: { fn: string; at: string; name: string; many: boolean; says: Said[] }[] }, out: string[] = []
  const of = (what: string) => [...seen].filter(x => x.startsWith(what + " ")).map(x => x.slice(what.length + 1).split("\t")), like = (t: string) => new RegExp("^" + t.split(/\$\{[^}]*\}|\$\w+/).map(x => x.replace(/[.*+?^${}()|[\]\\]/g, "\\$&")).join(".*") + "$")
  const asked = of("ask"), told = of("said"), ran = new Set(of("rule").map(x => x[0])), came = of("beat")
  for (const a of [...all.asks, ...all.asked]) { const mine = (n: string) => n === a.name || (a.many && n.startsWith(a.name)); if (!asked.some(([n]) => mine(n))) out.push(`${at}/${a.at}: nobody ever got \`${a.fn}\``)
    for (const s of a.says) if (!told.some(([n, t]) => mine(n) && like(s.text).test(t))) out.push(`${at}/${s.at}: \`${a.fn}\` never refused with "${s.text}"`) }
  for (const r of all.rules) if (!ran.has(r.fn)) out.push(`${at}/${r.at}: \`${r.fn}\` never changed anything`)
  for (const s of all.scenes) for (const b of s.beats) if (!came.some(([n, t]) => n === s.fn && like(b.text).test(t))) out.push(`${at}/${b.at}: ${s.name} never came to "${b.text}"`)
  return out
}
// a line of the one big file back to the line of Blood
function blamer(s: Side) { const lines = readFileSync(`${s.dir}/played.luau`, "utf8").split("\n"), blocks: { at: number; name: string }[] = []
  lines.forEach((l, i) => { const m = /^do -- (\w+)$/.exec(l); if (m) blocks.push({ at: i + 1, name: m[1] }) })
  return (n: number) => { const b = blocks.filter(b => b.at < n).at(-1); if (!b) return ""
    const m = /^game\/(\w+\.blood):(\d+)$/.exec(blood_line(`${s.dir}/printed/${b.name}.map`, n - b.at) ?? ""), file = m?.[1].replace("_played.", "_tests.")
    return m && existsSync(`${s.game}/${file}`) ? `${at}/${file}:${m[2]}: ${readFileSync(`${s.game}/${file}`, "utf8").split("\n")[+m[2] - 1].trim()}` : `${b.name}: ${lines[n - 1].trim()}` } }
const indent = (t: string, by: string) => t.split("\n").join(`\n${by}`)

if (what === "list") { console.log(await weave(game, ["list"])); done(0) }
await have(["check", "quick"].includes(what) ? need_tools : need_compiler)
if (what === "build") { const { build } = await import("./build"); console.log(await weave(game)); done(await build(name, cache, words === "checks") ? 0 : 1) }
if (!itself) console.log(await weave(game))
if (what === "check") { const r = await check(); console.log(r.out.trim()); done(r.ok ? 0 : 1) }
if (what === "quick") {
  const native = await env_to_build(env)
  const play = async (engine: string, only: string) => { const r = await run([blood, "test", "--engine", engine, ...(only ? ["-k", only] : []), at], workspace_of(name, cache), native); return { ok: r.ok, out: r.out.trim().replace(/^query-v2.*\n/, "").replace(/ \(depth \d+, \w+\) \w+$/gm, "") } }
  const r = await play(native ? "native" : "vm", words), said = r.out.replace(/the VM stopped without a verdict \(trap 7\)/g, "too long for Blood's own machine"); console.log(said)
  if (!native && (said !== r.out || performance.now() - from > 20_000)) console.log("Blood's own machine played this, step by step. With zig and Microsoft's C++ build tools (README.md, \"What you need\") Blood builds the tests first, and they take seconds.")
  // A test that looks for the bad case by itself runs only in Blood's own machine.
  const left = [...r.out.matchAll(/^refused (.+): [^:]*require VM execution$/gm)].map(m => m[1]), rest = await Promise.all(left.map(t => play("vm", t)))
  for (const [k, one] of rest.entries()) console.log(`in Blood's own machine: ${one.ok ? "ok" : "FAILED"} ${left[k]}${one.ok ? "" : `\n${one.out}`}`)
  const else_fine = r.ok || left.length > 0 && r.out.includes(" failed=0 ") && r.out.includes(` refused=${left.length}`)
  done(else_fine && rest.every(one => one.ok) ? 0 : 1)
}
if (what === "fields") { const s = { name: "", root, game, dir: `${cache}/now` }; await copy(s); await print(s); console.log("Everybody who plays can read all of this, also what somebody keeps in their save.\n" + await played(s, "fields")); done(0) }
const lock = `${game}/saves.lock`, released = existsSync(lock) ? readFileSync(lock, "utf8").replace(/\r/g, "").split("\n").filter(l => l && !l.startsWith("#")).join("; ") : ""
if (what === "release") { const s = { name: "", root, game, dir: `${cache}/now` }; await copy(s); await print(s)
  if (released) { const gone = await played(s, "lost", released); if (gone) { console.log(`not released; players would lose something:\n${gone}`); done(1) } }
  const shape = await played(s, "shape"); writeFileSync(lock, `# What the saves of players look like. Written by \`release\`; a test run refuses what would lose any of it.\n${shape.replace(/; /g, "\n")}\n`); console.log(shape); done(0) }
if (what === "test") {
  const s = { name: "", root, game, dir: `${cache}/now` }; await copy(s)
  const nowhere = await print(s), gone = released ? await played(s, "lost", released) : ""; if (gone) { console.log(`${at}/saves.lock: players would lose something:\n  ${gone.split("\n").join("\n  ")}`); done(1) }
  if (nowhere) { console.log(nowhere); done(1) }
  const all = await play(s, words), blame = blamer(s), byName = Map.groupBy(all, p => p.name); let bad = 0
  for (const [name, runs] of byName) { const f = runs.find(p => !p.ok); console.log(`${`${Math.round(runs.reduce((n, p) => n + p.ms, 0))}`.padStart(6)} ms  ${f ? "FAIL" : "pass"}  ${name}${runs.length > 1 ? ` (${runs.length} seeds)` : ""}`); if (!f) continue
    bad++
    const [first, ...trace] = f.err.split("\n").map(l => l.replace(/^.*?played\.luau:/, "")), at = /^(\d+): ([\s\S]*)$/.exec(first), places = [...new Set([at?.[1], ...trace.map(l => /^(\d+)( |$)/.exec(l)?.[1])].filter(Boolean).map(n => blame(+n!)))].filter((p, i) => i === 0 || p.startsWith(`${at}/`))
    const more = trace.filter(l => !/^\d+( |$)|^\[C\]|^$/.test(l))
    console.log(`           ${runs.length > 1 ? `seed ${f.seed}: ` : ""}${(at?.[2] ?? first).replace(/^(?:trap: assertion_failed|assertion failed!)$/, "this did not hold")}${more.length ? indent("\n" + more.join("\n"), "           ") : ""}\n           ${places.join("\n           called from ")}${f.stand.map(l => `\n           ${l}`).join("")}`)
    // the values that the failed lines speak of: the same play once more, and they say why they are what they are
    const spoken = [...new Set(places.flatMap(p => [...p.matchAll(/\bs\.(?:num|get|text|spot)\("([\w.]+)"(?:, "([:\w]+)")?\)/g)].map(v => `${v[1]} ${v[2] ?? "Position"}`)))].map(x => [...x.split(" "), "1000000000"])
    if (spoken.length) for (const p of await play(s, name, false, spoken)) if (p.seed === f.seed && p.name === name) for (const w of p.whys) console.log(`           ${indent(w, "           ")}`) }
  if (!words && !bad) { const open = await unproven(); console.log(open.length ? `no test has seen this yet:\n  ${open.join("\n  ")}` : "the tests have seen every ask, every refusal, every rule and every beat") }
  console.log(`${byName.size} tests, ${bad} failed`); done(bad ? 1 : 0)
}
// two versions side by side
const sides = [{ name: "before", root: full(words), game: `${full(words)}/${at}`, dir: `${cache}/before` }, { name: "after", root, game, dir: `${cache}/now` }]
await weave(sides[0].game); await Promise.all(sides.map(copy)); await Promise.all(sides.map(print))
const [a, b] = await Promise.all(sides.map(s => play(s, "", true))), key = (p: Play) => `${p.name} ${p.seed}`, old = new Map(a.map(p => [key(p), p]))
// a play that says nothing must never count as a play that goes as before
for (const [s, all] of [[sides[0], a], [sides[1], b]] as const) for (const p of all) if (!p.told || +p.told[0] !== p.lines.length || (p.told[1] === "stage" && !p.lines.length)) { console.log(`${s.name}: "${p.name}", seed ${p.seed}, was not written down (${p.lines.length} lines of ${p.told?.[0] ?? "?"})${p.err ? `: ${p.err.split("\n")[0]}` : ""}`); done(1) }
const bare = new Set(b.filter(p => p.told![1] === "none").map(p => p.name)), written = b.filter(p => !bare.has(p.name)).length
type Fork = { play: Play; step: number; path: string; key: string; how: string }
const forks: Fork[] = [], gone = new Set(a.map(p => p.name)), fresh = new Set<string>(); let same = 0
for (const p of b) { gone.delete(p.name); const q = old.get(key(p)); if (!q) { fresh.add(p.name); continue }
  const i = p.lines.findIndex((l, i) => l !== q.lines[i]), at = i < 0 ? (q.lines.length > p.lines.length ? p.lines.length : -1) : i; if (at < 0) { same++; continue }
  const step = Math.min(...[p, q].map(x => +(x.lines[at]?.split("\t")[0] ?? 1e9))), here = [p, q].map(x => new Set(x.lines.filter(l => l.startsWith(`${step}\t`))))
  const apart = [...here[1]].filter(l => !here[0].has(l)).concat([...here[0]].filter(l => !here[1].has(l))).map(l => l.split("\t"))
  // a state says more than a place, and a place more than nothing
  const [, path, k, how] = apart.find(c => c[2] && !c[2].startsWith(":")) ?? apart.find(c => !c[2]) ?? apart[0]; forks.push({ play: p, step, path, key: k, how }) }
console.log(`${same - (b.length - written)} of ${written} plays go exactly as before (${b.reduce((n, p) => n + p.lines.length, 0)} changes compared)${fresh.size ? `; new: ${[...fresh].join("; ")}` : ""}${gone.size ? `; gone: ${[...gone].join("; ")}` : ""}`)
for (const [k, all] of Map.groupBy(forks, f => `${f.path.split(".").at(-1)}.${f.key}`)) { const f = all.sort((x, y) => x.step - y.step)[0]
  console.log(`\n${all.length} differ first in ${k.replace(/\.$/, "")}. Most quickly "${f.play.name}", after ${(f.step / 20).toFixed(2)} s:`)
  if (!f.key) console.log(`  ${f.path} ${f.how}`)
  else for (const s of sides) for (const p of await play(s, f.play.name, false, [[f.path.split(".").at(-1)!, f.key, `${f.step + 1}`]])) if (p.name === f.play.name && p.seed === f.play.seed) for (const w of p.whys) console.log(`  ${s.name.padEnd(6)}  ${indent(w, "          ")}`)
  const others = Map.groupBy(all.filter(x => x.play.name !== f.play.name), x => x.play.name); for (const [name, xs] of others) console.log(`  also "${name}", after ${(Math.min(...xs.map(x => x.step)) / 20).toFixed(2)} s`) }
done(0)
