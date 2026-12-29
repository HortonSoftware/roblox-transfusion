// What the commands share: where things are, how a program is run, the copy of a game that Blood sees, and the call to the compiler.
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"

export const slash = (p: string) => p.replace(/\\/g, "/"), win = (p: string) => p.replace(/\//g, "\\"), full = (p: string) => slash(resolve(p))
export const here = slash(import.meta.dir), root = full(`${here}/../..`)
export const tools = slash(process.env.BLOOD_TOOLS ?? "C:/Users/Stephen/projects/roblox-blood-research/tools")
export const blood = `${tools}/blood/bin/blood.exe`, luau = `${tools}/luau/luau.exe`
export const read = (f: string) => readFileSync(f, "utf8").replace(/\r/g, "")
/// The games of this repo: folders in games/ with a package.blood.
export const games = () => readdirSync(`${root}/games`).filter(g => existsSync(`${root}/games/${g}/package.blood`)).sort()

/// What Blood and the compiler need to know, for one game.
export function env_for(cache: string) {
  for (const d of ["home", "tmp"]) mkdirSync(`${cache}/${d}`, { recursive: true })
  // Blood refuses a cache of its own inside a git checkout, but not one that is there because the app data are
  const env: Record<string, string | undefined> = { ...process.env, BLOOD_CACHE_DIR: undefined, LOCALAPPDATA: win(`${cache}/home`), BLOOD_JOBS: process.env.BLOOD_JOBS ?? "4", BLOOD_TOOLCHAIN: "local", BLOOD_OFFLINE: "1", NO_COLOR: "1", TMP: win(`${cache}/tmp`), TEMP: win(`${cache}/tmp`) }
  // Blood builds a program of its own for `quick`, and needs a clang for it: the one on the PATH, or zig's through the forwarders in tools/shim
  const vs = "C:/Program Files (x86)/Microsoft Visual Studio/2022/BuildTools/VC/Tools/MSVC", shim = existsSync(`${tools}/shim/clang.exe`) && !process.env.BLOOD_CC && !Bun.which("clang")
  if (shim) Object.assign(env, { BLOOD_CC: win(`${tools}/shim/clang.exe`), PATH: `${win(`${tools}/shim`)};${process.env.PATH}`, ZIG_GLOBAL_CACHE_DIR: win(`${cache}/zig`), ZIG_LOCAL_CACHE_DIR: win(`${cache}/zig`), ...(existsSync(vs) ? { VCToolsInstallDir: win(`${vs}/${readdirSync(vs).at(-1)}/`) } : {}) })
  return { env, clang: shim || !!process.env.BLOOD_CC || !!Bun.which("clang") }
}
export async function run(cmd: string[], cwd: string, env: Record<string, string | undefined> = process.env) {
  const r = Bun.spawn(cmd, { cwd, env, stdout: "pipe", stderr: "pipe" }), [a, b] = await Promise.all([new Response(r.stdout).text(), new Response(r.stderr).text()])
  return { ok: await r.exited === 0, out: (a + b).replace(/\r/g, "") }
}

/// Makes `to` hold the same .blood files as `from`, without the tests if so wanted, and touches only what differs.
function same(from: string, to: string, tests: boolean) {
  mkdirSync(to, { recursive: true })
  const now = readdirSync(from).filter(f => f.endsWith(".blood") && (tests || !f.endsWith("_tests.blood")))
  for (const f of readdirSync(to)) if (!now.includes(f)) rmSync(`${to}/${f}`)
  for (const f of now) { const t = readFileSync(`${from}/${f}`); if (!existsSync(`${to}/${f}`) || !readFileSync(`${to}/${f}`).equals(t)) writeFileSync(`${to}/${f}`, t) }
}
/// The names of a Blood workspace are one list, so two games with a `Door` each cannot stand in one. So every game is
/// checked in a workspace of its own: the framework and this game, in the same folders as here, so that messages name the
/// files that you edit.
export function workspace_of(name: string, cache: string, from = root) {
  const ws = `${cache}/ws`, members = ["framework/place", "framework/stage", ...(name === "framework" ? [] : [`games/${name}`])]
  // the framework's own tests have types of their own, and a game may use the same names
  for (const m of members) same(`${from}/${m}`, `${ws}/${m}`, name === "framework" || m.startsWith("games/"))
  const text = `Workspace { members: [${members.map(m => `"${m}"`).join(", ")}] }\n`
  if (!existsSync(`${ws}/workspace.blood`) || read(`${ws}/workspace.blood`) !== text) writeFileSync(`${ws}/workspace.blood`, text)
  return ws
}

/// Blood to Luau, the one place that calls the compiler: everything that the functions `roots` reach, as Luau modules in
/// `out`, with rt.luau beside them. What it could not translate is in `gaps`.
export async function to_luau(project: string, out: string, roots: string[], cache: string, env: Record<string, string | undefined>): Promise<{ ok: boolean; said: string; gaps: string[] }> {
  const printer = `${tools}/printer`, join = `${out}.join`
  for (const d of [join, out]) mkdirSync(d, { recursive: true })
  for (const f of readdirSync(out)) rmSync(`${out}/${f}`)
  const joined = await run([`${printer}/front.exe`, win(project), win(join), win(`${tools}/blood/share/blood/std-store`), win(blood), win(`${printer}/kept.txt`), win(`${out}/program.tree`), ...roots], project, env)
  if (!joined.ok) return { ok: false, said: joined.out, gaps: [] }
  cpSync(`${printer}/rt.luau`, `${out}/rt.luau`)
  const printed = await run([`${printer}/print.exe`, win(`${out}/program.tree`), win(out)], project, env)
  return { ok: printed.ok, said: printed.out, gaps: printed.out.split("\n").filter(l => /not printed/.test(l) && !/^0 /.test(l)) }
}

/// The same by the compiler of this repo, for Roblox: one file for each page of Blood, and `Vector3` is the engine's own.
export async function print_game(project: string, out: string, roots: string[]): Promise<{ ok: boolean; said: string }> {
  const r = await run(["bun", `${root}/compiler/blood2luau.ts`, project, out, "--native", "Vector3=Vector3", ...roots], root)
  return { ok: r.ok, said: r.out }
}
