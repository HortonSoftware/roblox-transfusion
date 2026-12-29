// bun compiler/build.ts [OUT]   builds the compiler into OUT (compiler/bin): front.exe, which reads checked Blood, print.exe, which writes Luau,
// and beside them the runtime (rt.luau) and the list of library functions the runtime answers (kept.txt).
// The first build fetches the tools and compiles the parts of Blood's own compiler that the join uses. Later ones only what changed.
import { copyFileSync, mkdirSync, rmSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"
import { bin, blood, blood_env, cache, free_gb, here, need_blood_sources, need_linker, need_tools, put, run, sources_say, Stop, win } from "./tools"

const out = resolve(process.argv[2] ?? bin).replace(/\\/g, "/"), from = performance.now(), took = () => `${((performance.now() - from) / 1000).toFixed(0)} s`
try {
  if (free_gb() < 16) throw new Stop(`only ${free_gb().toFixed(1)} GB are free, and a first build may need 5`)
  mkdirSync(cache, { recursive: true })
  mkdirSync(out, { recursive: true })
  await need_tools()
  const linker = await need_linker(), ws = await need_blood_sources(), env = { ...blood_env(), ...linker }
  const build = async (what: string, cwd: string, name: string, ...flags: string[]) => {
    const made = `${out}/${name}.${process.pid}.new.exe`
    const r = await run([blood, "build", what, "--dev", ...flags, "-o", win(made)], cwd, env, 900_000)
    if (r.code !== 0) throw new Stop(`${what} does not build:\n${r.text.slice(0, 6000)}`)
    put(made, `${out}/${name}.exe`)
    rmSync(made.replace(/exe$/, "pdb"), { force: true })
    console.log(`${name}.exe (${took()})`)
  }
  await build("luau.main", here, "print")
  await build("front.main", ws, "front", "--opt", "2")
  const kept = await run([`${out}/print.exe`, "--kept"], out)
  if (kept.code !== 0 || !kept.text.includes("std.")) throw new Stop(`print.exe --kept says: ${kept.text.slice(0, 500)}`)
  writeFileSync(`${out}/kept.txt`, kept.text.trimEnd() + "\n")
  copyFileSync(`${here}/runtime/rt.luau`, `${out}/rt.luau`)
  writeFileSync(`${out}/built.txt`, sources_say())
  console.log(`the compiler is in ${out} (${took()})`)
} catch (e) {
  if (!(e instanceof Stop)) throw e
  console.error(e.message)
  process.exit(1)
}
