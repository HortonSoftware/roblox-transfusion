// bun compiler/build.ts [OUT]   builds the compiler into OUT (compiler/bin): front.exe, which reads checked Blood, print.exe, which writes Luau,
// and beside them the runtime (rt.luau) and the list of library functions the runtime answers (kept.txt).
// The first build fetches the tools and compiles the parts of Blood's own compiler that the join uses. Later ones only what changed.
// A finished build is kept for the other checkouts on this computer (tools.ts), and blood2luau.ts starts this by itself when it has none.
import { copyFileSync, mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"
import { bin, blood, blood_env, cache, free_gb, here, is_built, keep_build, need_blood_sources, need_linker, need_tools, PROGRAMS, put, run, sources_say, Stop, win } from "./tools"

const out = resolve(process.argv[2] ?? bin).replace(/\\/g, "/"), from = performance.now(), took = () => `${((performance.now() - from) / 1000).toFixed(0)} s`
// One build at a time in this checkout. Whoever comes second waits, and mostly finds its work done.
const lock = `${cache}/building`, alive = (pid: number) => { try { process.kill(pid, 0); return true } catch { return false } }
const take = () => { try { writeFileSync(lock, `${process.pid}`, { flag: "wx" }); return true } catch { return false } }
mkdirSync(cache, { recursive: true })
let waited = false
while (!take()) {
  let owner = 0
  try { owner = +readFileSync(lock, "utf8") } catch { continue }
  if (owner && !alive(owner)) { rmSync(lock, { force: true }); continue }
  if (!waited) console.log("another build is running; waiting for it")
  waited = true
  await Bun.sleep(500)
}
process.on("exit", () => rmSync(lock, { force: true }))
if (waited && is_built(out)) process.exit(0)
try {
  if (free_gb() < 16) throw new Stop(`only ${free_gb().toFixed(1)} GB are free, and a first build may need 5`)
  mkdirSync(out, { recursive: true })
  const say = sources_say()
  await need_tools()
  const linker = await need_linker(), ws = await need_blood_sources(), env = { ...blood_env(), ...linker }
  const build = async (what: string, cwd: string, name: string, ...flags: string[]) => {
    const made = `${out}/${name}.${process.pid}.new.exe`
    const r = await run([blood, "build", what, ...flags, "-o", win(made)], cwd, env, 1_800_000)
    if (r.code !== 0) throw new Stop(`${what} does not build:\n${r.text.slice(0, 6000)}`)
    put(made, `${out}/${name}.exe`)
    rmSync(made.replace(/exe$/, "pdb"), { force: true })
    console.log(`${name}.exe (${took()})`)
  }
  for (const p of PROGRAMS) await build(p.what, p.name === "front" ? ws : here, p.name, ...p.flags)
  const kept = await run([`${out}/print.exe`, "--kept"], out)
  if (kept.code !== 0 || !kept.text.includes("std.")) throw new Stop(`print.exe --kept says: ${kept.text.slice(0, 500)}`)
  writeFileSync(`${out}/kept.txt`, kept.text.trimEnd() + "\n")
  copyFileSync(`${here}/runtime/rt.luau`, `${out}/rt.luau`)
  if (sources_say() !== say) throw new Stop("the sources changed while they were built; build again")
  writeFileSync(`${out}/built.txt`, say)
  keep_build(out)
  console.log(`the compiler is in ${out} (${took()})`)
} catch (e) {
  if (!(e instanceof Stop)) throw e
  console.error(e.message)
  process.exit(1)
}
