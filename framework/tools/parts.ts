// What the commands share: where things are, how a program is run, the copy of a game that Blood sees, and the call to the compiler.
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync, statSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"
import { need_linker, Stop } from "../../compiler/tools"

export { blood, luau } from "../../compiler/tools"
export const slash = (p: string) => p.replace(/\\/g, "/"), win = (p: string) => p.replace(/\//g, "\\"), full = (p: string) => slash(resolve(p))
export const here = slash(import.meta.dir), root = full(`${here}/../..`)
export const read = (f: string) => readFileSync(f, "utf8").replace(/\r/g, "")
/// The games of this repo: folders in games/ with a package.blood.
export const games = () => readdirSync(`${root}/games`).filter(g => existsSync(`${root}/games/${g}/package.blood`)).sort()

/// What Blood and the compiler need to know, for one game.
export function env_for(cache: string): Record<string, string | undefined> {
  for (const d of ["home", "tmp"]) mkdirSync(`${cache}/${d}`, { recursive: true })
  // Blood refuses a cache of its own inside a git checkout, but not one that is there because the app data are
  return { ...process.env, BLOOD_CACHE_DIR: undefined, LOCALAPPDATA: win(`${cache}/home`), BLOOD_JOBS: process.env.BLOOD_JOBS ?? "4", BLOOD_TOOLCHAIN: "local", BLOOD_OFFLINE: "1", NO_COLOR: "1", TMP: win(`${cache}/tmp`), TEMP: win(`${cache}/tmp`) }
}
/// The same for a program that Blood builds: it needs a C compiler and a linker, those on the PATH or zig's. Nothing when this
/// computer has none; then Blood's own machine plays the tests, and nobody has to install anything.
export async function env_to_build(env: Record<string, string | undefined>): Promise<Record<string, string | undefined> | undefined> {
  if (env.BLOOD_CC || Bun.which("clang")) return env
  try { return { ...env, ...await need_linker() } } catch (e) { if (e instanceof Stop) return undefined; throw e }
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

/// Blood to Luau by the compiler of this repo: everything that the functions `roots` reach, one file for each page of Blood, in `out`.
/// Beside them stands names.luau, every printed function by its Blood name: the tests are played through it. `tree` gets the typed tree.
export async function to_luau(project: string, out: string, tree: string, roots: string[]): Promise<{ ok: boolean; said: string }> {
  const r = await run(["bun", `${root}/compiler/blood2luau.ts`, project, out, "--names", "--tree", tree, ...roots], root)
  return { ok: r.ok, said: r.out }
}

/// All printed files of `dir` as the beginning of one Luau file, in which `need("door")` gives what door.luau gives. One file, because
/// Luau's own `require` finds nothing in a folder whose path has a letter past ASCII. `do -- door` stands in front of the first line of
/// a module, so that a line of this file leads back to one of door.luau.
export function in_one(dir: string): string[] {
  const out = ["local make, made = {}, {}", "local function need(name: string) if made[name] == nil then made[name] = make[name]() end return made[name] end"]
  for (const n of readdirSync(dir).filter(f => f.endsWith(".luau")).map(f => f.slice(0, -5)).sort()) out.push(`make[${JSON.stringify(n)}] = function()`, `do -- ${n}`, read(`${dir}/${n}.luau`).replace(/^--!.*$/gm, "").replace(/^export type/gm, "type").replace(/require\("\.\/(\w+)"\)/g, (_, m) => `need("${m}")`), "end end")
  return out
}

/// The same for Roblox: `Vector3` is the engine's own.
export async function print_game(project: string, out: string, roots: string[]): Promise<{ ok: boolean; said: string }> {
  const r = await run(["bun", `${root}/compiler/blood2luau.ts`, project, out, "--native", "Vector3=Vector3", ...roots], root)
  return { ok: r.ok, said: r.out }
}
