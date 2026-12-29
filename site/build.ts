// bun site/build.ts                     the whole site, into docs/, where GitHub Pages takes it from
// bun site/build.ts --only shop,boost   a page with these bands and nothing else, into site/.cache/dev/shop,boost/dist. Much quicker
// bun site/build.ts --only shop --dev   quicker still: the islands are hardly optimised, and count as little slower than they are
//   more: --out FOLDER instead of docs/   --check  what Blood has to say about it, without building
//
// Everything is fetched once and then kept in site/.cache: blood-web at a pinned commit. Blood itself and its linkers come from
// compiler/tools.ts, as for a game.
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { relative, resolve } from "node:path"
import { gzipSync } from "node:zlib"
import { blood, need_linker, need_tools, run, Stop, win } from "../compiler/tools"
import { BANDS, MODULES, SITE, type Band, type Island } from "./bands"
import { samples } from "./samples"

const BLOOD_WEB = { url: "https://github.com/anomalyco/blood-web.git", commit: "49f7dca595840836a4edbdd2894113de9f5e3cd0" }
const site = import.meta.dir.replace(/\\/g, "/"), repo = resolve(site, "..").replace(/\\/g, "/"), cache = `${site}/.cache`, web = `${cache}/blood-web`
const args = process.argv.slice(2), given = (flag: string) => { const i = args.indexOf(flag); return i < 0 ? undefined : args[i + 1] }
const only = given("--only")?.split(","), dev = args.includes("--dev"), checking = args.includes("--check")

const cap = (s: string) => s[0].toUpperCase() + s.slice(1)
const read = (f: string) => readFileSync(f, "utf8").replace(/\r/g, "")
/** A text of Blood. */
export const text = (s: string) => `"${s.replace(/\\/g, "\\\\").replace(/"/g, '\\"').replace(/\$/g, "$$$$").replace(/\t/g, "\\t").replace(/\n/g, "\\n")}"`

/** Writes only what differs, so that Blood sees at once what is new. */
const put = (file: string, now: string | Uint8Array) => {
  const bytes = Buffer.from(now as string)
  if (existsSync(file) && readFileSync(file).equals(bytes)) return
  mkdirSync(resolve(file, ".."), { recursive: true })
  writeFileSync(file, bytes)
}
/** Makes `to` hold the .blood files of `from`, without the tests, and those of `more`, and nothing else. */
const same = (from: string, to: string, more: Record<string, string> = {}, wanted = (_: string) => true, edit = (_: string, s: string) => s) => {
  mkdirSync(to, { recursive: true })
  const now = existsSync(from) ? readdirSync(from).filter(f => f.endsWith(".blood") && !f.endsWith("_tests.blood") && !(f in more) && wanted(f)) : []
  for (const f of readdirSync(to)) if (!now.includes(f) && !(f in more)) rmSync(`${to}/${f}`, { recursive: true })
  for (const f of now) put(`${to}/${f}`, edit(f, read(`${from}/${f}`)))
  for (const [f, s] of Object.entries(more)) put(`${to}/${f}`, s)
}

const steps: [string, number][] = []
const step = async <T>(name: string, work: () => T | Promise<T>): Promise<T> => {
  const t = performance.now(), made = await work()
  steps.push([name, (performance.now() - t) / 1000])
  console.log(`${steps.at(-1)![1].toFixed(1).padStart(6)} s  ${name}`)
  return made
}

/** The register of islands: what blood-web's script calls, and to whom it goes. */
const register = (names: string[]) => {
  const S = (n: string) => `${cap(n)}State`, M = (n: string) => `${cap(n)}Msg`
  const each = (line: (n: string) => string) => names.map(n => `        ${line(n)}`).join("\n")
  const pass = (verb: string, params: string, call: (n: string) => string) => `priv fn slot_${verb}(move slot: Slot, ${params}mut out: [u8]) -> (Slot, u32) {
    match slot {
${each(n => `.${cap(n)}(h) => { let h = h; let n = ${call(n)}; (Slot.${cap(n)}(move h), n) }`)}
    }
}
`
  const door = (name: string, params: string, text: string, call: string) => `
@export("bw_${name}")
pub fn bw_${name}(handle: u64, ${params}mut out: [u8]) -> u32 {
    let .Some(slot) = std.hot.try_box_take<Slot>(handle) else { return 0u32 }
${text}    let (next, n) = slot_${name}(move slot, ${call}mut out)
    let _ = std.hot.try_box_put<Slot>(handle, move next)
    n
}
`
  return `/// Written by build.ts from bands.ts: every island of this file, and the functions that js/blood-dom.js calls.
namespace site

pub enum Slot {
${names.map(n => `    ${cap(n)}(web.IslandHost<${S(n)}, ${M(n)}>)`).join("\n")}
}

priv fn open_slot(entry: str, init: str) -> Slot {
${names.slice(1).map(n => `    if entry == "${n}" { return Slot.${cap(n)}(web.IslandHost.new<${S(n)}, ${M(n)}>(${n}_new(init))) }`).join("\n")}
    Slot.${cap(names[0])}(web.IslandHost.new<${S(names[0])}, ${M(names[0])}>(${names[0]}_new(init)))
}

priv fn host_notify<S: std.Storable, M: std.Storable>(
    mut h: web.IslandHost<S, M>, kind: u32, req_id: u32, payload: str,
    notify: fn(mut S, u32, u32, str, mut web.Cmds<M>) -> bool, on: fn(mut S, move M, web.Event, mut web.Cmds<M>) -> bool, draw: fn(S, mut web.View<M>) -> (),
    mut out: [u8],
) -> u32 {
    h.cmds.clear()
    let dirty = notify(mut h.state, kind, req_id, payload, mut h.cmds)
    h.settle(dirty, on, draw, mut out)
}

${pass("mount", "", n => `h.mount_with(${n}_init, ${n}_draw, mut out)`)}
${pass("resume", "", n => `h.resume_with(${n}_init, ${n}_draw, mut out)`)}
${pass("event", "at: u32, payload: str, ", n => `h.dispatch(at, payload, ${n}_on, ${n}_draw, mut out)`)}
${pass("notify", "kind: u32, req_id: u32, payload: str, ", n => `host_notify<${S(n)}, ${M(n)}>(mut h, kind, req_id, payload, ${n}_notify, ${n}_on, ${n}_draw, mut out)`)}
${pass("flush", "", () => "h.flush(mut out)")}
@export("bw_open_entry")
pub fn bw_open_entry(entry_bytes: [u8], state_bytes: [u8]) -> u64 {
    std.hot.box_new<Slot>(open_slot(std.text.from_utf8_lossy(entry_bytes), std.text.from_utf8_lossy(state_bytes)))
}

@export("bw_close")
pub fn bw_close(handle: u64) -> u32 { if std.hot.try_box_drop<Slot>(handle) { 1u32 } else { 0u32 } }
${door("mount", "", "", "")}${door("resume", "", "", "")}${door("event", "at: u32, payload: [u8], ", "    let said = std.text.from_utf8_lossy(payload)\n", "at, said, ")}${door("notify", "kind: u32, req_id: u32, payload: [u8], ", "    let said = std.text.from_utf8_lossy(payload)\n", "kind, req_id, said, ")}${door("flush", "", "", "")}
/// Blood builds only what its root reaches, so the root names every door, behind a flag that nobody gives.
@export("bw_root")
pub fn root(flag: u32) -> u32 {
    if flag == 0x4257_4f50u32 {
        let empty: [u8; 1] = [0u8]
        let scratch: [u8; 256] = [0u8; 256]
        let h = bw_open_entry(empty, empty)
        let _ = bw_mount(h, mut scratch)
        let _ = bw_resume(h, mut scratch)
        let _ = bw_event(h, 0u32, empty, mut scratch)
        let _ = bw_notify(h, 5u32, 1u32, empty, mut scratch)
        let _ = bw_flush(h, mut scratch)
        let _ = bw_close(h)
    }
    0x4257_4f50u32
}
`
}

/** The program that draws the first picture of every band, with the same functions as the browser. The page needs no script to be read. */
const writer = (bands: Band[], islands: Island[]) => {
  const island = (i: Island, cls: string) => `v.island_of<web.NoMsg, site.${cap(i.name)}State, site.${cap(i.name)}Msg>(web.IslandSpec { name: "${i.name}", entry: "${i.name}", src: "/@${i.module ?? "app"}.wasm", trigger: .${i.on ?? "Visible"}, class_name: "${cls}" }, site.${i.name}_new, site.${i.name}_draw)`
  const frame = (b: Band) => {
    const still = b.as === "still"
    return `v.section { v =>
        v.id("${b.name}"); v.class("band")
        v.div { v => v.class("rail"); site.${b.name}_rail(mut v) }
        v.div { v => v.class("body x-${b.name}"); ${still ? `site.${b.name}_body(mut v)` : `${island(b, "")}`} }
    }`
  }
  const own = new Set(bands.map(b => b.name))
  const pieces = [
    ...bands.map(b => ({ name: b.name, body: b.as === "bare" || b.as === "sheet" ? island(b, `x-${b.name}`) : frame(b) })),
    ...islands.filter(i => !own.has(i.name)).map(i => ({ name: i.name, body: island(i, `x-${i.name}`) })),
  ]
  return `/// Written by build.ts from bands.ts.
namespace bands

${pieces.map(p => `priv fn ${p.name}(mut v: web.View<web.NoMsg>) {\n    ${p.body}\n}\n`).join("\n")}
priv fn write(to: str, name: str, draw: fn(mut web.View<web.NoMsg>) -> ()) -> () needs { std.sys.Fs } fails { std.sys.IoError } {
    let v = web.View.new<web.NoMsg>()
    draw(mut v)
    let out = std.bytes.Bytes.new()
    out.push_str(v.render_html(.Static))
    std.sys.Fs.write("$to/$name.html", out.into_vec())?
}

pub fn main() -> u8 {
    provide { std.sys.Host } {
        let to = std.os.args()[0]
        try {
${pieces.map(p => `            write(to, "${p.name}", ${p.name})?`).join("\n")}
            0u8
        } catch { e => { std.sys.Stdio.eprintln("bands: $e"); 1u8 } }
    }
}
`
}

const dep = (name: string, caps?: string) => `Dep { name: "${name}"${caps === undefined ? "" : `, caps: [${caps}]`} }`

async function main() {
  await need_tools()
  const linker = await need_linker(["wasm-ld"])

  await step("blood-web, at the pinned commit", async () => {
    const git = async (...a: string[]) => { const r = await run(["git", "-c", "core.autocrlf=false", ...a], web); if (r.code !== 0) throw new Stop(`git ${a.join(" ")}\n${r.text}`); return r.text.trim() }
    if (existsSync(`${web}/.git`) && await git("rev-parse", "HEAD") === BLOOD_WEB.commit) return
    rmSync(web, { recursive: true, force: true })
    mkdirSync(web, { recursive: true })
    await git("init", "-q")
    await git("fetch", "-q", "--depth", "1", BLOOD_WEB.url, BLOOD_WEB.commit)
    await git("checkout", "-q", "FETCH_HEAD")
  })

  for (const n of only ?? []) if (!BANDS.some(b => b.name === n)) throw new Stop(`there is no band "${n}" in bands.ts, only ${BANDS.map(b => b.name).join(", ")}`)
  const bands = BANDS.filter(b => !only || only.includes(b.name))
  // A page with a few bands has a place of its own, so that several people can build at once.
  const at = only ? `${cache}/dev/${only.join(",")}` : `${cache}/all`
  const islands = bands.flatMap(b => [...(b.as === "still" ? [] : [b as Island]), ...(b.also ?? [])])
  const cut = samples(repo, bands.flatMap(b => [b.name, ...(b.also ?? []).map(i => i.name)])), data = readdirSync(`${site}/data`).filter(f => f.endsWith(".json")).map(f => [f.slice(0, -5), JSON.stringify(JSON.parse(read(`${site}/data/${f}`)))])
  const pieces = `${at}/bands`
  mkdirSync(pieces, { recursive: true })

  /** Blood, in one workspace. Each has a cache of its own: two that share one get in each other's way. */
  const in_blood = async (ws: string, ...a: string[]) => {
    const own = `${ws}/..`
    for (const d of ["home", "tmp"]) mkdirSync(`${own}/${d}`, { recursive: true })
    const env = { ...linker, BLOOD_CACHE_DIR: undefined, LOCALAPPDATA: win(`${own}/home`), TMP: win(`${own}/tmp`), TEMP: win(`${own}/tmp`), TMPDIR: win(`${own}/tmp`), BLOOD_TOOLCHAIN: "local", BLOOD_OFFLINE: "1", BLOOD_CALLS: "off", NO_COLOR: "1", BLOOD_JOBS: process.env.BLOOD_JOBS ?? "4" }
    const r = await run([blood, "--db", win(`${own}/db`), ...a], ws, env, 600_000)
    if (r.code !== 0) throw new Stop(`${r.text.trim()}\n\nblood ${a.join(" ")}: ${r.code}\nThe files named above are copies: ${relative(repo, ws).replace(/\\/g, "/")}/site is site/app, and the rest stands where it is called so.`)
    return r.text.trim()
  }
  const members = (ws: string, names: string[]) => put(`${ws}/workspace.blood`, `Workspace { members: [${names.map(n => `"${n}"`).join(", ")}] }\n`)
  const library = (ws: string, name: string) => { if (!existsSync(`${ws}/${name}`)) cpSync(`${web}/pkg/${name}`, `${ws}/${name}`, { recursive: true, filter: f => !f.endsWith("_tests.blood") }) }

  const modules = Object.keys(MODULES).filter(m => islands.some(i => (i.module ?? "app") === m) || bands.some(b => b.as === "still" && (b.module ?? "app") === m))
  for (const m of modules) {
    const { game, arena, edit = [] } = MODULES[m], ws = `${at}/${m}/ws`
    const mine = islands.filter(i => (i.module ?? "app") === m), here = bands.filter(b => (b.module ?? "app") === m), names = [...new Set([...mine.map(i => i.name), ...here.map(b => b.name)])]
    const plays = here.some(b => b.as !== "still") || mine.length > 0
    library(ws, "web")
    for (const p of ["place", "stage"]) same(`${repo}/framework/${p}`, `${ws}/${p}`)
    // A game keeps the text of its place beside its tests; an island that plays it needs that too.
    const places = `${repo}/games/${game}/places_tests.blood`
    same(`${repo}/games/${game}`, `${ws}/${game}`, existsSync(places) ? { "places.blood": read(places) } : {}, undefined, (f, s) => {
      for (const e of edit.filter(e => e.file === f)) { if (!s.includes(e.from)) throw new Stop(`games/${game}/${f} has no \`${e.from}\` any more, which the module ${m} wants to change`); s = s.replace(e.from, e.to) }
      return s
    })
    same(`${site}/press`, `${ws}/press`)
    if (arena) same(`${site}/arena`, `${ws}/arena`)
    // Of the bands only those that are asked for, so that somebody else's half-written one does not stop this build. What is not a band is shared.
    const all = new Set(BANDS.flatMap(b => [b.name, ...(b.also ?? []).map(i => i.name)]))
    same(`${site}/app`, `${ws}/site`, {
      ...(mine.length ? { "slots.blood": register(mine.map(i => i.name)) } : {}),
      "samples.blood": `/// Written by build.ts: code of this repo that the page shows, cut out of the files it stands in, and what lies in data/.\nnamespace site\n\n${Object.entries(cut).map(([n, s]) => `/// ${s.file}:${s.line}\npub const ${n.toUpperCase()}: str = ${text(s.text)}`).join("\n")}\n\n${data.map(([n, s]) => `pub const DATA_${n.toUpperCase()}: str = ${text(s)}`).join("\n")}\n`,
      "package.blood": `Package {\n    name: "site", src: ".", entry: "site.root", caps: [], test_caps: []\n    deps: [${[dep("web", ""), dep("place"), dep("stage"), dep(game), dep("press"), ...(arena ? [dep("arena")] : [])].join(", ")}]\n    ffi: Ffi { symbols: ["bw_*"] }\n}\n`,
    }, f => { const n = f.replace(/(_\w+)?\.blood$/, ""); return f === "cast.blood" ? !!arena : !all.has(n) || names.includes(n) })
    same("", `${ws}/bands`, {
      "main.blood": writer(here, mine),
      "package.blood": `Package {\n    name: "bands", src: ".", entry: "bands.main", caps: [.Fs, .Stdio, .Env], test_caps: []\n    deps: [${[dep("web", ""), dep("site", "")].join(", ")}]\n}\n`,
    })
    members(ws, ["web", "place", "stage", game, "press", ...(arena ? ["arena"] : []), "site", "bands"])
    if (checking) { await step(`${m}: check`, () => in_blood(ws, "check", "--all-errors")); continue }
    if (plays) await step(`${m}.wasm, the islands ${mine.map(i => i.name).join(" ")}`, () => in_blood(ws, "build", "site.root", "-o", win(`${at}/${m}.wasm`), "--emit", "cdylib", "--target", "wasm32-unknown-unknown", "--opt", dev ? "1" : "z"))
    // This program runs once and only here, so it is not optimised: a third of the time, and the same pages.
    await step(`${m}: the first pictures`, async () => {
      await in_blood(ws, "build", "bands.main", "-o", win(`${at}/${m}-bands.exe`), "--opt", "0")
      const r = await run([win(`${at}/${m}-bands.exe`), pieces], ws)
      if (r.code !== 0) throw new Stop(`the first pictures of ${m} cannot be drawn (${r.code}): ${r.text}`)
    })
  }

  const ws = `${at}/pages/ws`, dist = resolve(given("--out") ?? (only ? `${at}/dist` : `${repo}/docs`)).replace(/\\/g, "/")
  library(ws, "web"); library(ws, "web_build")
  same(`${site}/pages`, `${ws}/pages`)
  members(ws, ["web", "web_build", "pages"])
  if (checking) { await step("pages: check", () => in_blood(ws, "check", "--all-errors")); return }
  await step("the pages", async () => {
    const exe = win(`${at}/pages.exe`)
    await in_blood(ws, "build", "pages.main", "-o", exe, "--opt", "0")
    // styles/NAME.css belongs to the band NAME; the others are everybody's, in the order of their names.
    const sheets = readdirSync(`${site}/styles`).filter(f => f.endsWith(".css")).sort(), of_band = new Set(BANDS.flatMap(b => [b.name, ...(b.also ?? []).map(i => i.name)]))
    const wanted = [...sheets.filter(f => !of_band.has(f.slice(0, -4))), ...islands.concat(bands).map(i => `${i.name}.css`).filter((f, i, a) => sheets.includes(f) && a.indexOf(f) === i)]
    put(`${at}/plan.txt`, [
      `out ${dist}`, `base /${SITE.base}`, `origin ${SITE.origin}`, `repo ${SITE.repo}`, `public ${site}/public`, `js ${web}/js`,
      ...wanted.map(f => `css ${site}/styles/${f}`), ...modules.filter(m => existsSync(`${at}/${m}.wasm`)).map(m => `wasm ${m} ${at}/${m}.wasm`),
      ...bands.flatMap(b => [`${b.as === "sheet" ? "sheet" : "piece"} ${pieces}/${b.name}.html`, ...(b.also ?? []).map(i => `also ${pieces}/${i.name}.html`)]),
    ].join("\n") + "\n")
    rmSync(dist, { recursive: true, force: true })
    const r = await run([exe, win(`${at}/plan.txt`)], ws)
    if (r.code !== 0) throw new Stop(`the pages cannot be written (${r.code}): ${r.text}`)
  })

  const files = (dir: string): string[] => readdirSync(dir, { withFileTypes: true }).flatMap(f => f.isDirectory() ? files(`${dir}/${f.name}`) : [`${dir}/${f.name}`])
  let raw = 0, small = 0
  console.log("")
  for (const f of files(dist)) {
    const bytes = readFileSync(f), z = bytes.length ? gzipSync(bytes, { level: 9 }).length : 0
    raw += bytes.length; small += z
    if (bytes.length > 20_000 || /\.(html|css|wasm|js)$/.test(f)) console.log(`${String(bytes.length).padStart(9)} ${String(z).padStart(8)} gzip  ${relative(dist, f).replace(/\\/g, "/")}`)
  }
  console.log(`${String(raw).padStart(9)} ${String(small).padStart(8)} gzip  in all, in ${relative(repo, dist).replace(/\\/g, "/")}\n${steps.reduce((a, [, s]) => a + s, 0).toFixed(1)} s`)
}

try { await main() } catch (e) { if (!(e instanceof Stop)) throw e; console.error(`\n${e.message}`); process.exit(1) }
