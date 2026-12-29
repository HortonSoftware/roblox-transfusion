// Where everything is, and how the tools from outside get here: into .cache of this repo, once. Nothing is installed.
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, statfsSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"

const slash = (p: string) => p.replace(/\\/g, "/")
export const win = (p: string) => resolve(p).replace(/\//g, "\\")
export const here = slash(import.meta.dir)
export const repo = slash(resolve(here, ".."))
export const cache = `${repo}/.cache`
export const bin = `${here}/bin`
export const tools = `${cache}/tools`
export const blood = `${tools}/blood/bin/blood.exe`
export const std_store = `${tools}/blood/share/blood/std-store`
export const luau = `${tools}/luau/luau.exe`
export const luau_compile = `${tools}/luau/luau-compile.exe`
export const luau_analyze = `${tools}/luau/luau-analyze.exe`

// Blood 0.0.25 and Luau 0.751 as they were released, and Blood's own sources of the same version.
const RELEASED = {
  blood: { url: "https://github.com/anomalyco/blood/releases/download/v0.0.25/blood-0.0.25-windows-x86_64.zip", sha: "5a1b0c39c73243f5371d05e60f9f9880255f1d8e3b5069a86c4c77f4bf81b914", has: "bin/blood.exe" },
  luau: { url: "https://github.com/luau-lang/luau/releases/download/0.751/luau-windows.zip", sha: "07381c4c45006cbf4e26082729163ad89a7dea41430430c5dbb1322ab99e1752", has: "luau.exe" },
}
const BLOOD_SOURCES = "427981f4d5a53da52eaa1f70b75170bd23c2de46" // tag v0.0.25

export class Stop extends Error {}

/** Runs a program and gives back its exit code and everything it said. */
export const run = async (cmd: string[], cwd: string, env: Record<string, string | undefined> = {}, timeout = 110_000) => {
  const all = Object.fromEntries(Object.entries({ ...process.env, ...env }).filter(([, v]) => v !== undefined)) as Record<string, string>
  const p = Bun.spawn(cmd, { cwd, env: all, stdout: "pipe", stderr: "pipe", timeout })
  const [out, err] = await Promise.all([new Response(p.stdout).text(), new Response(p.stderr).text()])
  const code = await p.exited
  return { code, text: (out + err).replace(/\r/g, "") }
}

/** What Blood needs to know: its cache stays in this repo, and it fetches nothing. Blood refuses a BLOOD_CACHE_DIR inside a git
 * checkout, but not one that lies there because this user keeps their app data there, as long as it is outside of the project. */
export const blood_env = (jobs = 4) => {
  for (const d of ["home", "tmp"]) mkdirSync(`${cache}/${d}`, { recursive: true })
  return { BLOOD_CACHE_DIR: undefined, LOCALAPPDATA: win(`${cache}/home`), BLOOD_TOOLCHAIN: "local", BLOOD_OFFLINE: "1", BLOOD_JOBS: String(jobs), BLOOD_CACHE_MAX_GB: "4", NO_COLOR: "1", TMP: win(`${cache}/tmp`), TEMP: win(`${cache}/tmp`), TMPDIR: win(`${cache}/tmp`) }
}

export const free_gb = () => { const s = statfsSync(repo); return (s.bavail * s.bsize) / 2 ** 30 }

const TAR = "C:\\Windows\\System32\\tar.exe" // opens zip and tar.gz
const unpack = async (url: string, sha: string | undefined, to: string, ...only: string[]) => {
  console.log(`fetching ${url}`)
  const got = await fetch(url)
  if (!got.ok) throw new Stop(`${url} answers ${got.status}`)
  const bytes = new Uint8Array(await got.arrayBuffer())
  const is = new Bun.CryptoHasher("sha256").update(bytes).digest("hex")
  if (sha && is !== sha) throw new Stop(`${url} is not the file it was: sha256 ${is}`)
  mkdirSync(to, { recursive: true })
  const packed = `${to}.${url.endsWith(".zip") ? "zip" : "tar.gz"}`
  writeFileSync(packed, bytes)
  const r = await run([TAR, "-xf", win(packed), "-C", win(to), ...only], cache)
  rmSync(packed)
  if (r.code !== 0) throw new Stop(`cannot unpack ${url}: ${r.text.slice(0, 500)}`)
}

/** Blood and Luau themselves: from the research folder next to this repo if they are there, else as released. */
export const need_tools = async () => {
  for (const [name, r] of Object.entries(RELEASED)) {
    if (existsSync(`${tools}/${name}/${r.has}`)) continue
    const beside = `${repo}/../roblox-blood-research/tools/${name}`, making = `${tools}/${name}.new`
    rmSync(making, { recursive: true, force: true })
    mkdirSync(tools, { recursive: true })
    if (existsSync(`${beside}/${r.has}`)) cpSync(beside, making, { recursive: true })
    else await unpack(r.url, r.sha, making)
    // A release may hold everything in one folder of its own.
    const inside = existsSync(`${making}/${r.has}`) ? making : `${making}/${readdirSync(making)[0]}`
    if (!existsSync(`${inside}/${r.has}`)) throw new Stop(`${name} has no ${r.has}`)
    renameSync(inside, `${tools}/${name}`)
    rmSync(making, { recursive: true, force: true })
  }
}

/** The workspace the join is built in: Blood's own compiler and library, unchanged, with our `tree` and `front` beside them. */
export const need_blood_sources = async () => {
  const ws = `${cache}/ws`, parts = ["std", "compiler", "pkg/core", "pkg/binfmt", "pkg/diff", "pkg/verify"]
  if (!existsSync(`${ws}/${BLOOD_SOURCES}`)) {
    const making = `${cache}/ws.new`, root = `blood-${BLOOD_SOURCES}`
    for (const old of [making, ws]) rmSync(old, { recursive: true, force: true })
    await unpack(`https://codeload.github.com/anomalyco/blood/tar.gz/${BLOOD_SOURCES}`, undefined, making, ...parts.map(p => `${root}/${p}`))
    renameSync(`${making}/${root}`, ws)
    rmSync(making, { recursive: true, force: true })
    writeFileSync(`${ws}/workspace.blood`, `Workspace {\n    members: [${[...parts, "tree", "front"].map(p => `"${p}"`).join(", ")}]\n}\n`)
    writeFileSync(`${ws}/${BLOOD_SOURCES}`, "")
  }
  for (const own of ["tree", "front"]) {
    rmSync(`${ws}/${own}`, { recursive: true, force: true })
    cpSync(`${here}/${own}`, `${ws}/${own}`, { recursive: true })
  }
  return ws
}

/** A C compiler and a linker under the names Blood looks for. Both are zig's: shim/forward.c hands the call on. */
export const need_linker = async () => {
  const zig = Bun.which("zig"), to = `${cache}/shim`
  if (!zig) throw new Stop("the build needs zig 0.17 on the PATH (winget install zig.zig)")
  const zig_env = { ZIG_GLOBAL_CACHE_DIR: win(`${cache}/zig`), ZIG_LOCAL_CACHE_DIR: win(`${cache}/zig`) }
  mkdirSync(to, { recursive: true })
  for (const tool of ["clang", "lld-link"]) {
    if (existsSync(`${to}/${tool}.exe`)) continue
    const r = await run([zig, "cc", "-O2", "-s", `-DTOOL=L"${tool}"`, `-DZIG_EXE=L"${win(zig).replace(/\\/g, "\\\\")}"`, `${here}/shim/forward.c`, "-o", `${to}/${tool}.exe`], cache, zig_env)
    if (r.code !== 0) throw new Stop(`cannot build the shim for ${tool}: ${r.text.slice(0, 1500)}`)
  }
  let vc = process.env.VCToolsInstallDir
  if (!vc) {
    const where = "C:\\Program Files (x86)\\Microsoft Visual Studio\\Installer\\vswhere.exe"
    const vs = existsSync(where) ? (await run([where, "-products", "*", "-latest", "-property", "installationPath"], cache)).text.trim() : ""
    const all = vs && existsSync(`${vs}/VC/Tools/MSVC`) ? readdirSync(`${vs}/VC/Tools/MSVC`).sort() : []
    if (!all.length) throw new Stop("the build needs Microsoft's C++ build tools (Visual Studio Build Tools, workload C++)")
    vc = win(`${vs}/VC/Tools/MSVC/${all.at(-1)}`) + "\\"
  }
  return { ...zig_env, BLOOD_CC: win(`${to}/clang.exe`), VCToolsInstallDir: vc, PATH: `${win(to)};${process.env.PATH}` }
}

/** Puts a new file where an old one may be in use: Windows does not write over a program that runs, but lets it be renamed. */
export const put = (made: string, at: string) => {
  try { renameSync(made, at) } catch {
    renameSync(at, `${at}.${Date.now()}.old`)
    renameSync(made, at)
  }
}

/** The files the compiler is made of, as one number, to tell whether a build is that of the sources beside it. */
export const sources_say = () => {
  const h = new Bun.CryptoHasher("sha256")
  for (const d of ["front", "luau", "tree", "runtime"]) for (const f of readdirSync(`${here}/${d}`).sort()) h.update(`${d}/${f}\n`).update(readFileSync(`${here}/${d}/${f}`))
  return h.digest("hex").slice(0, 16)
}
