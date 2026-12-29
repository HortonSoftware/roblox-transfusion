// bun compiler/checks/judge.ts FOLDER.. [--tools DIR]   prints FOLDER/NAME.blood (NAME is the folder's own name), runs every function of it as Luau, and holds
// the answer against Blood's, which stands in the file's last test (answers.ts writes it). A function is right, refused in words, or wrong without a word.
// FOLDER/native.luau, where there is one, plays the engine: its first line holds the `--native` flags, and all of it goes ahead of the printed file.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"
import { bin, cache, here, luau, run } from "../tools"

export type Row = { name: string; blood: string; luau: string; how: "right" | "refused" | "WRONG" | "not loaded" }
export const judge = async (folder: string, tools = bin): Promise<Row[]> => {
  const dir = resolve(folder).replace(/\\/g, "/"), unit = dir.split("/").pop()!, out = `${cache}/checks/${unit}`
  const src = readFileSync(`${dir}/${unit}.blood`, "utf8").replace(/\r/g, ""), names = [...src.slice(src.search(/^test "/m)).matchAll(/([a-z]\d_\w+)\(\)/g)].map(m => m[1])
  const line = JSON.parse(`"${[...src.matchAll(/== "((?:[^"\\]|\\.)*)"(?= ?[}\n])/g)].pop()![1]}"`) as string
  const answers = line.replace(/; $/, "").split("; ").map((s, i) => s.startsWith(`${names[i]}: `) ? s.slice(names[i].length + 2) : s)
  if (names.length !== answers.length) throw new Error(`${unit}: ${names.length} functions and ${answers.length} answers`)
  const engine = existsSync(`${dir}/native.luau`) ? readFileSync(`${dir}/native.luau`, "utf8").replace(/\r/g, "") : ""
  mkdirSync(out, { recursive: true })
  const made = await run(["bun", `${here}/blood2luau.ts`, dir, out, "--allow-gaps", "--tools", tools, ...(engine ? engine.split("\n")[0].split(" ") : []), ...names.map(n => `${unit}.${n}`)], cache)
  if (made.code !== 0) return names.map((name, i) => ({ name: `${unit}.${name}`, blood: answers[i], luau: made.text.split("\n")[0], how: "not loaded" }))
  if (engine) writeFileSync(`${out}/${unit}.luau`, engine + readFileSync(`${out}/${unit}.luau`, "utf8"))
  writeFileSync(`${out}/run.luau`, `local m = require("./${unit}")\nfor k, f in m do if string.match(k, "^%l%d_") then local fine, said = pcall(f) print(k .. ": " .. (fine and tostring(said) or ("STOPS " .. tostring(said)))) end end`)
  const text = (await run([luau, "-O2", "run.luau"], out)).text, said = new Map<string, string>()
  for (const l of text.split("\n")) { const m = /^([a-z]\d_\w+): (.*)$/.exec(l); if (m) said.set(m[1], m[2]) }
  return names.map((name, i) => {
    const got = said.get(name) ?? (said.size ? "nothing" : text.split("\n")[0])
    return { name: `${unit}.${name}`, blood: answers[i], luau: got.replace(/^STOPS .*?: /, "stops: "), how: got === answers[i] ? "right" : /not printed from Blood/.test(got) ? "refused" : said.size ? "WRONG" : "not loaded" }
  })
}
export const tell = (what: string, rows: Row[], all = false) => {
  const n = (how: Row["how"]) => rows.filter(r => r.how === how).length
  console.log(`${rows.length} ${what}: ${n("right")} right, ${n("refused")} refused in words, ${n("not loaded") ? `${n("not loaded")} in a file that does not load, ` : ""}${n("WRONG")} WRONG WITHOUT A WORD`)
  for (const r of rows) if (r.how === "WRONG" || r.how === "not loaded" || (all && r.how === "refused")) console.log(`    ${r.name}: Blood ${r.blood.slice(0, 160)} | Luau ${r.luau.slice(0, 160)}`)
  return n("WRONG") + n("not loaded")
}
if (import.meta.main) {
  const args = process.argv.slice(2), t = args.indexOf("--tools"), tools = t >= 0 ? resolve(args.splice(t, 2)[1]).replace(/\\/g, "/") : bin
  if (!args.length || args.some(f => !existsSync(f))) { console.error("bun compiler/checks/judge.ts FOLDER.. [--tools DIR]"); process.exit(2) }
  let bad = 0
  for (const f of args) bad += tell(`functions of ${f.replace(/\\/g, "/").split("/").pop()}`, await judge(f, tools), true)
  process.exit(bad ? 1 : 0)
}
