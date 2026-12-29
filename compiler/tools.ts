// Where everything is, and how the tools from outside get here. Nothing is installed. What every checkout of this repo can use is
// kept once on this computer: Blood and Luau as released, and the last finished builds of the compiler.
import { copyFileSync, cpSync, existsSync, mkdirSync, readdirSync, readFileSync, renameSync, rmSync, statfsSync, statSync, utimesSync, writeFileSync } from "node:fs"
import { homedir } from "node:os"
import { resolve } from "node:path"

const slash = (p: string) => p.replace(/\\/g, "/")
export const win = (p: string) => resolve(p).replace(/\//g, "\\")
export const here = slash(import.meta.dir)
export const repo = slash(resolve(here, ".."))
export const cache = `${repo}/.cache`
export const bin = `${here}/bin`
export const shared = slash(process.env.ROBLOX_BLOOD_SHARED ?? `${homedir()}/.cache/roblox-blood`)
export const tools = `${shared}/tools`
export const blood = `${tools}/blood-0.0.25/bin/blood.exe`
export const std_store = `${tools}/blood-0.0.25/share/blood/std-store`
export const luau = `${tools}/luau-0.751/luau.exe`
export const luau_compile = `${tools}/luau-0.751/luau-compile.exe`
export const luau_analyze = `${tools}/luau-0.751/luau-analyze.exe`

// Blood 0.0.25 and Luau 0.751 as they were released, and Blood's own sources of the same version.
const RELEASED = {
  "blood-0.0.25": { url: "https://github.com/anomalyco/blood/releases/download/v0.0.25/blood-0.0.25-windows-x86_64.zip", sha: "5a1b0c39c73243f5371d05e60f9f9880255f1d8e3b5069a86c4c77f4bf81b914", has: "bin/blood.exe" },
  "luau-0.751": { url: "https://github.com/luau-lang/luau/releases/download/0.751/luau-windows.zip", sha: "07381c4c45006cbf4e26082729163ad89a7dea41430430c5dbb1322ab99e1752", has: "luau.exe" },
}
const BLOOD_SOURCES = "427981f4d5a53da52eaa1f70b75170bd23c2de46" // tag v0.0.25
const PARTS = ["std", "compiler", "pkg/core", "pkg/binfmt", "pkg/diff", "pkg/verify"]
/** The two programs of the compiler, and how Blood builds them. */
export const PROGRAMS = [{ what: "luau.main", name: "print", flags: ["--dev"] }, { what: "front.main", name: "front", flags: ["--dev", "--opt", "2"] }]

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
export const blood_env = (jobs = +(process.env.BLOOD_JOBS ?? 4)) => {
  for (const d of ["home", "tmp"]) mkdirSync(`${cache}/${d}`, { recursive: true })
  return { BLOOD_CACHE_DIR: undefined, LOCALAPPDATA: win(`${cache}/home`), BLOOD_TOOLCHAIN: "local", BLOOD_OFFLINE: "1", BLOOD_JOBS: String(jobs), BLOOD_CACHE_MAX_GB: "4", NO_COLOR: "1", TMP: win(`${cache}/tmp`), TEMP: win(`${cache}/tmp`), TMPDIR: win(`${cache}/tmp`) }
}

export const free_gb = () => { const s = statfsSync(repo); return (s.bavail * s.bsize) / 2 ** 30 }

const TAR = "C:\\Windows\\System32\\tar.exe" // opens zip and tar.gz
const unpack = async (url: string, sha: string | undefined, to: string, ...only: string[]) => {
  console.log(`fetching ${url}`)
  const gone = (e: Error) => { throw new Stop(`cannot fetch ${url}: ${e.message}\nIt is fetched once and then kept, so only a first run needs the internet.`) }
  const got = await fetch(url).catch(gone)
  if (!got.ok) throw new Stop(`${url} answers ${got.status}`)
  const bytes = new Uint8Array(await got.arrayBuffer().catch(gone))
  const is = new Bun.CryptoHasher("sha256").update(bytes).digest("hex")
  if (sha && is !== sha) throw new Stop(`${url} is not the file it was: sha256 ${is}`)
  mkdirSync(to, { recursive: true })
  const packed = `${to}.${url.endsWith(".zip") ? "zip" : "tar.gz"}`
  writeFileSync(packed, bytes)
  const r = await run([TAR, "-xf", win(packed), "-C", win(to), ...only], to)
  rmSync(packed)
  if (r.code !== 0) throw new Stop(`cannot unpack ${url}: ${r.text.slice(0, 500)}`)
}

/** Blood and Luau themselves, as they were released, once for this computer. */
export const need_tools = async () => {
  if (process.platform !== "win32") throw new Stop("this runs on Windows only so far: Blood and Luau are fetched for Windows, and the compiler is built for it")
  for (const [name, r] of Object.entries(RELEASED)) {
    if (existsSync(`${tools}/${name}/${r.has}`)) continue
    const making = `${tools}/${name}.${process.pid}.new`
    rmSync(making, { recursive: true, force: true })
    mkdirSync(tools, { recursive: true })
    await unpack(r.url, r.sha, making)
    // A release may hold everything in one folder of its own.
    const inside = existsSync(`${making}/${r.has}`) ? making : `${making}/${readdirSync(making)[0]}`
    if (!existsSync(`${inside}/${r.has}`)) throw new Stop(`${name} has no ${r.has}`)
    // Another process may have been quicker.
    try { renameSync(inside, `${tools}/${name}`) } catch (e) { if (!existsSync(`${tools}/${name}/${r.has}`)) throw e }
    rmSync(making, { recursive: true, force: true })
  }
  // Both ask for the runtime of Microsoft's C++, and without it they stop and say nothing.
  const lacks = ["vcruntime140.dll", "vcruntime140_1.dll", "msvcp140.dll"].some(f => !existsSync(`C:\\Windows\\System32\\${f}`))
  if (lacks && (await run([luau, "--help"], tools)).code !== 0) throw new Stop("Blood and Luau need the runtime of Microsoft's C++, and this Windows does not have it:\n    winget install Microsoft.VCRedist.2015+.x64\n    or https://aka.ms/vc14/vc_redist.x64.exe")
}

/** The workspace the join is built in: Blood's own compiler and library, unchanged, with our `tree` and `front` beside them. */
export const need_blood_sources = async () => {
  const ws = `${cache}/ws`
  if (!existsSync(`${ws}/${BLOOD_SOURCES}`)) {
    const making = `${cache}/ws.new`, root = `blood-${BLOOD_SOURCES}`
    for (const old of [making, ws]) rmSync(old, { recursive: true, force: true })
    await unpack(`https://codeload.github.com/anomalyco/blood/tar.gz/${BLOOD_SOURCES}`, undefined, making, ...PARTS.map(p => `${root}/${p}`))
    renameSync(`${making}/${root}`, ws)
    rmSync(making, { recursive: true, force: true })
    writeFileSync(`${ws}/workspace.blood`, `Workspace {\n    members: [${[...PARTS, "tree", "front"].map(p => `"${p}"`).join(", ")}]\n}\n`)
    writeFileSync(`${ws}/${BLOOD_SOURCES}`, "")
  }
  for (const own of ["tree", "front"]) {
    rmSync(`${ws}/${own}`, { recursive: true, force: true })
    cpSync(`${here}/${own}`, `${ws}/${own}`, { recursive: true })
  }
  return ws
}

/** Microsoft's own part of a program for Windows: the folder of the C++ build tools, when there is one and a Windows SDK beside it. */
const visual_c = async () => {
  if (!process.env.WindowsSdkDir && !existsSync("C:\\Program Files (x86)\\Windows Kits\\10\\Lib")) return undefined
  if (process.env.VCToolsInstallDir) return process.env.VCToolsInstallDir
  const where = "C:\\Program Files (x86)\\Microsoft Visual Studio\\Installer\\vswhere.exe"
  const vs = existsSync(where) ? (await run([where, "-products", "*", "-latest", "-requires", "Microsoft.VisualStudio.Component.VC.Tools.x86.x64", "-property", "installationPath"], cache)).text.trim() : ""
  const all = vs && existsSync(`${vs}/VC/Tools/MSVC`) ? readdirSync(`${vs}/VC/Tools/MSVC`).sort() : []
  return all.length ? win(`${vs}/VC/Tools/MSVC/${all.at(-1)}`) + "\\" : undefined
}

/** A C compiler and a linker under the names Blood looks for. Both are zig's: shim/forward.c hands the call on. `more` names further
 * tools of zig's; the website wants `wasm-ld`. */
export const need_linker = async (more: string[] = []) => {
  mkdirSync(cache, { recursive: true })
  const zig = Bun.which("zig"), vc = await visual_c(), to = `${cache}/shim`, lacks: string[] = []
  if (!zig) lacks.push("zig 0.17, on the PATH:\n    winget install zig.zig --version 0.17.0\n    or https://ziglang.org/download")
  if (!vc) lacks.push(`Microsoft's C++ build tools with the Windows SDK:\n    winget install Microsoft.VisualStudio.2022.BuildTools --override "--wait --passive --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"\n    or https://visualstudio.microsoft.com/visual-cpp-build-tools, workload "Desktop development with C++"`)
  if (!zig || !vc) throw new Stop(`the compiler from Blood to Luau is built on your computer, once, and this is missing for it:\n${lacks.map(l => `  ${l}`).join("\n")}\nThen open a new terminal and run the same command again.`)
  const zig_env = { ZIG_GLOBAL_CACHE_DIR: win(`${cache}/zig`), ZIG_LOCAL_CACHE_DIR: win(`${cache}/zig`) }
  mkdirSync(to, { recursive: true })
  const wanted = ["clang", "lld-link", ...more].filter(tool => !existsSync(`${to}/${tool}.exe`))
  if (wanted.length) console.error("zig gets ready for this checkout, once: that takes a minute or more")
  for (const tool of wanted) {
    const r = await run([zig, "cc", "-O2", "-s", `-DTOOL=L"${tool}"`, `-DZIG_EXE=L"${win(zig).replace(/\\/g, "\\\\")}"`, `${here}/shim/forward.c`, "-o", `${to}/${tool}.exe`], cache, zig_env)
    if (r.code !== 0) throw new Stop(`cannot build the shim for ${tool} with ${zig} (zig 0.17 is what it is made for): ${r.text.slice(0, 1500)}`)
  }
  return { ...zig_env, BLOOD_CC: win(`${to}/clang.exe`), ...(more.includes("wasm-ld") ? { BLOOD_WASM_LD: win(`${to}/wasm-ld.exe`) } : {}), VCToolsInstallDir: vc, PATH: `${win(to)};${process.env.PATH}` }
}

/** The place in Blood that a line of printed Luau came from, `game/door.blood:12`, by the .map beside the Luau file. */
export const blood_line = (map: string, line: number) => {
  let file = "", at = ""
  for (const row of existsSync(map) ? readFileSync(map, "utf8").split("\n") : []) {
    if (row.startsWith("# ")) { file = row.slice(2).trim(); continue }
    if (!row) continue
    const [luau, blood] = row.split(" ").map(Number)
    if (!(luau <= line)) break
    at = `${file}:${blood}`
  }
  return at || undefined
}

/** Puts a new file where an old one may be in use: Windows does not write over a program that runs, but lets it be renamed. */
export const put = (made: string, at: string) => {
  try { renameSync(made, at) } catch {
    renameSync(at, `${at}.${Date.now()}.old`)
    renameSync(made, at)
  }
}

/** Everything a build is made of, as one number: our sources, the version of Blood, and how it is built. Line ends do not count. */
export const sources_say = () => {
  const h = new Bun.CryptoHasher("sha256").update(JSON.stringify([RELEASED["blood-0.0.25"].sha, BLOOD_SOURCES, PARTS, PROGRAMS]))
  for (const d of ["front", "luau", "tree", "runtime", "shim"]) for (const f of readdirSync(`${here}/${d}`).sort()) h.update(`${d}/${f}\n`).update(readFileSync(`${here}/${d}/${f}`, "utf8").replace(/\r\n/g, "\n"))
  return h.digest("hex").slice(0, 16)
}

// built.txt comes last: where it stands, the others are whole.
const BUILD = ["print.exe", "front.exe", "kept.txt", "rt.luau", "built.txt"]
export const is_built = (dir: string, say = sources_say()) => BUILD.every(f => existsSync(`${dir}/${f}`)) && readFileSync(`${dir}/built.txt`, "utf8").trim() === say
const builds = `${shared}/compiler`

/** Puts a finished build into the folder `to`, which has no built.txt while that goes on. Two may do this at once. */
export const bring = (from: string, to: string) => {
  mkdirSync(to, { recursive: true })
  rmSync(`${to}/built.txt`, { force: true })
  for (const f of readdirSync(to)) if (f.endsWith(".old")) try { rmSync(`${to}/${f}`) } catch {}
  for (const f of BUILD) {
    const now = readFileSync(`${from}/${f}`), made = `${to}/${f}.${process.pid}.new`, there = () => { try { return readFileSync(`${to}/${f}`).equals(now) } catch { return false } }
    if (there()) continue
    writeFileSync(made, now)
    try { put(made, `${to}/${f}`) } catch (e) { if (!there()) throw e; rmSync(made, { force: true }) }
  }
}

/** Keeps a finished build for every checkout of this computer, under the number of its sources. The last three stay. */
export const keep_build = (from: string) => {
  const say = readFileSync(`${from}/built.txt`, "utf8").trim(), at = `${builds}/${say}`, making = `${at}.${process.pid}.new`
  if (!is_built(at, say)) {
    rmSync(at, { recursive: true, force: true })
    mkdirSync(making, { recursive: true })
    for (const f of BUILD) copyFileSync(`${from}/${f}`, `${making}/${f}`)
    try { renameSync(making, at) } catch { rmSync(making, { recursive: true, force: true }) }
  }
  const all = readdirSync(builds).filter(d => /^[0-9a-f]{16}$/.test(d) && existsSync(`${builds}/${d}/built.txt`)).map(d => ({ d, used: d === say ? Infinity : statSync(`${builds}/${d}/built.txt`).mtimeMs })).sort((a, b) => b.used - a.used)
  for (const { d } of all.slice(3)) try { rmSync(`${builds}/${d}`, { recursive: true, force: true }) } catch {}
}

/** Sees to it that compiler/bin is the build of the sources beside it: as it is, else from this computer's finished builds, else built now. */
export const need_compiler = async () => {
  mkdirSync(cache, { recursive: true })
  await need_tools()
  const say = sources_say(), kept = `${builds}/${say}`
  if (is_built(bin, say)) return
  if (is_built(kept, say)) {
    bring(kept, bin)
    // Used today, so not the next one to go.
    try { utimesSync(`${kept}/built.txt`, new Date(), new Date()) } catch {}
    return
  }
  console.error("The compiler from Blood to Luau is built now, out of its sources. The first time on a computer that takes about a quarter of an hour, later ones well under a minute.")
  const made = Bun.spawn(["bun", `${here}/build.ts`], { stdout: 2, stderr: 2 })
  if (await made.exited !== 0 || !is_built(bin, say)) throw new Stop("the compiler does not build")
}
