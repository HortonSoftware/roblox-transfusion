// bun compiler/checks/answers.ts FOLDER   asks Blood itself what every function of FOLDER/NAME.blood answers (NAME is the folder's own name), and writes
// the answers into the file's last test, for judge.ts. The file: `namespace NAME`, then functions `pub fn a1_words() -> str`: one letter, one digit
// from 1 to 9, an underscore, words. An answer has at most about 150 letters and no "; ".
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"
import { blood, blood_env, cache, need_tools, run } from "../tools"
if (!process.argv[2] || !existsSync(process.argv[2])) { console.error("bun compiler/checks/answers.ts FOLDER"); process.exit(2) }
const dir = resolve(process.argv[2]).replace(/\\/g, "/"), name = dir.split("/").pop()!, file = `${dir}/${name}.blood`, tmp = `${cache}/checks/ask/${name}`, env = blood_env(2)
await need_tools()
mkdirSync(tmp, { recursive: true })
if (!existsSync(`${dir}/package.blood`)) writeFileSync(`${dir}/package.blood`, `Package { name: "${name}" }\n`)
const text = readFileSync(file, "utf8").replace(/\r/g, ""), cut = text.search(/^test "all"/m), body = cut < 0 ? text.trimEnd() + "\n\n" : text.slice(0, cut), names = [...body.matchAll(/^pub fn ([a-z]\d_\w+)\(\) -> str/gm)].map(m => m[1])
// Each function gets a test that cannot pass, and Blood says what the answer was.
writeFileSync(`${tmp}/package.blood`, readFileSync(`${dir}/package.blood`)); writeFileSync(`${tmp}/${name}.blood`, body + names.map(n => `test "say ${n}" { assert ${n}() == "\\u{1}" }`).join("\n") + "\n")
const checked = await run([blood, "check", "--all-errors"], tmp, env)
if (checked.code !== 0) { console.log(checked.text.slice(0, 6000)); console.log("Blood refuses this. Mend it or take the function out."); process.exit(1) }
const played = (await run([blood, "test", "--engine", "vm"], tmp, env)).text, said = new Map<string, string>()
for (const m of played.matchAll(/^\S*?say ([a-z]\d_\w+) \(depth[^\n]*\n[ \t]*(\w+)([^\n]*)/gm)) { const v = /assertion_failed: ("(?:[^"\\]|\\.)*")(…?)/.exec(m[3]); said.set(m[1], v ? (v[2] ? "TOO LONG" : JSON.parse(v[1].replace(/\\u\{(\w+)\}/g, (_, h) => `\\u${h.padStart(4, "0")}`))) : `STOPS: ${m[3].trim().slice(0, 160)}`) }
let bad = 0
for (const n of names) { const v = said.get(n); if (v === undefined || /^(STOPS: |TOO LONG)/.test(v) || v.includes("; ")) { bad++; console.log(`${n}: ${v ?? "no answer found"}`) } }
if (bad) { console.log(`${bad} functions have no usable answer: a function that stops, answers more than about 150 letters or answers "; " cannot be used. Change it or take it out.`); if (process.argv[3] === "raw") console.log(played.slice(0, 3000)); process.exit(1) }
writeFileSync(file, body + `test "all" { assert "${names.map(n => `\${${n}()}`).join("; ")}" == ${JSON.stringify(names.map(n => said.get(n)).join("; "))} }\n`)
const again = await run([blood, "test", "--engine", "vm"], dir, env)
console.log(names.map(n => `${n}: ${said.get(n)}`).join("\n"))
console.log(again.code === 0 ? `${names.length} functions, all answers written, and the test passes in Blood` : `the written test does not pass:\n${again.text.slice(0, 1500)}`)
process.exit(again.code === 0 ? 0 : 1)
