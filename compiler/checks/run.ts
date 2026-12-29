// bun compiler/checks/run.ts [--tools DIR] [all]   checks a build of the compiler against Blood's own answers. `all` also shows what is refused, and why.
// everyday/: 98 small programs with the answers of the native build, and 35 steps of which most have to stop.
// hard/: 104 functions chosen to hurt a printer.
// unseen/: 81 everyday functions by three writers who were told neither what they are for nor what the printer gets wrong. Do not mend the
//   printer on them and count them again: write new ones, let answers.ts write Blood's answers, and use judge.ts.
// lent/, taken/: 20 changes that reach a table in a roundabout way: through a value that was lent and came back, through the parts of
//   something taken apart, or in a function that leaves a type open.
// engine/: 21 changes of a part of an engine value (`--native`), played with values that nobody can write to, and three to be refused.
// slots/, places/, mixed/: 71 with lists whose places can be empty. marks/: 16 with queues and with equal maps and sets. pairs/: 11 with a part of a pair, looked at in place. bits/: 36 with the bit functions of small numbers, a division that can fail, and numbers read from text.
// shares/, ways/: 29 with types that are shown, equal or in order in their own way.
// exam/: 100 small programs and two tools with 30 scenes each, by four writers who never saw the compiler. They were its exams; now they are
//   checks like the others. A new exam needs new programs. tool4 is tool3 after its writer did what the compiler said at every refusal.
// refused/: what blood2luau.ts has to refuse, with the line and the exit code.
// lost/: ten changes that go nowhere, which `print.exe TREE --lost` has to name, and five that look like them.
// Exit code 0 when nothing is wrong but what KNOWN names.
import { copyFileSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { resolve } from "node:path"
import { bin, blood, blood_env, cache, here, luau, need_compiler, run, std_store, win } from "../tools"
import { judge, tell } from "./judge"
const args = process.argv.slice(2), t = args.indexOf("--tools"), tools = t >= 0 ? resolve(args.splice(t, 2)[1]).replace(/\\/g, "/") : bin, all = args.includes("all"), from = performance.now()
const checks = `${here}/checks`, out = `${cache}/checks/everyday`
if (tools === bin) await need_compiler()
rmSync(out, { recursive: true, force: true }); mkdirSync(`${cache}/front`, { recursive: true }); mkdirSync(out, { recursive: true })

type Job = { unit: string; name: string; want: string; stops: boolean }
const jobs: Job[] = [], EVERY = "98 everyday programs", STEPS = "35 steps, most of which have to stop", env = blood_env()
for (const unit of ["p1", "p2", "p3", "p5", "p4"]) for (const l of readFileSync(`${checks}/everyday/answers/${unit}.native.txt`, "utf8").replace(/\r/g, "").trim().split("\n")) { const i = l.indexOf(": "); jobs.push({ unit, name: l.slice(0, i), want: l.slice(i + 2), stops: unit === "p4" }) }
const joined = await run([`${tools}/front.exe`, win(`${checks}/everyday/sample`), win(`${cache}/front`), win(std_store), win(blood), win(`${tools}/kept.txt`), win(`${out}/all.tree`), ...jobs.map(j => `sample.${j.unit}.${j.name}`)], out, env)
if (!existsSync(`${out}/all.tree`)) { console.log(joined.text.slice(-1500)); process.exit(1) }
// Whole numbers past 2^53 stop in Luau where Blood goes on, and Luau's own atan2 differs in the last digits (CANNOT.md).
const KNOWN = new Set(["p4.t33", "p4.t34", "p4.t40", "p4.t41", "tool4.c2_sums_and_names", "odd.o3_atan2"])
const tally: Record<string, Record<string, number>> = { [EVERY]: {}, [STEPS]: {} }, told: string[] = []
let bad = 0
const one = async (j: Job) => {
  const dir = `${out}/${j.unit}_${j.name}`
  mkdirSync(dir, { recursive: true }); copyFileSync(`${tools}/rt.luau`, `${dir}/rt.luau`)
  const p = await run([`${tools}/print.exe`, win(`${out}/all.tree`), win(dir), "--root", `sample.${j.unit}.${j.name}`], out, env), gaps = p.text.split("\n").filter(l => l.startsWith("not printed: "))
  let how = "", got = ""
  if (!existsSync(`${dir}/${j.unit}.luau`)) how = gaps.length ? "refused in words" : `print.exe stopped with ${p.code}`
  else {
    writeFileSync(`${dir}/run.luau`, `print(require("./${j.unit}").${j.name}${j.stops ? `(${j.name.slice(1)}, 0, 1)` : "()"})`)
    const r = await run([luau, "-O2", "run.luau"], dir)
    got = r.text.replace(/\n$/, "")
    if (j.want === "STOPS") how = gaps.length ? "refused in words" : r.code !== 0 ? "stops, as Blood does" : "RAN ON WITHOUT A WORD"
    else how = got === j.want ? (j.stops ? "runs on, as Blood does" : "the same") : gaps.length ? "refused in words" : r.code !== 0 ? (j.stops ? "stops, where Blood runs on" : "stops when it runs") : "WRONG WITHOUT A WORD"
  }
  const count = tally[j.stops ? STEPS : EVERY]
  count[how] = (count[how] ?? 0) + 1
  if (/^(the same|.*, as Blood does)$/.test(how)) return
  if (how !== "refused in words" && !(how === "stops, where Blood runs on" && KNOWN.has(`${j.unit}.${j.name}`))) bad++
  if (all || how !== "refused in words") told.push(`    ${j.unit}.${j.name}: ${how}${how === "refused in words" ? "" : `\n        Blood ${j.want.slice(0, 200)}\n        Luau  ${got.split("\n")[0].slice(0, 200)}`}${gaps.length ? `\n        ${gaps[0].slice(0, 240)}` : ""}`)
}
let next = 0
await Promise.all(Array.from({ length: 4 }, async () => { while (next < jobs.length) await one(jobs[next++]) }))
for (const [what, count] of Object.entries(tally)) console.log(`${what}: ${Object.entries(count).sort((a, b) => b[1] - a[1]).map(([how, n]) => `${n} ${how}`).join(", ")}`)
if (told.length) console.log(told.sort().join("\n"))

for (const [what, units] of [
  ["functions chosen to hurt it", ["forms", "copies", "moved", "again", "loops", "tries", "saves", "odd", "muts"].map(u => `hard/${u}`)],
  ["everyday functions written by three who never saw the printer", ["things", "flow", "values"].map(u => `unseen/${u}`)],
  ["changes of something lent", ["lent", "taken"]],
  ["changes of an engine value", ["engine"]],
  ["lists whose places can be empty", ["slots", "places", "mixed"]],
  ["queues, maps and sets that are equal, and pairs in a map", ["marks", "pairs"]],
  ["bit functions of small numbers, a division that can fail, and numbers read from text", ["bits"]],
  ["types that are shown, equal or in order in their own way", ["shares", "ways"]],
  ["programs and scenes of the exams", ["small", "small3", "tool", "tool3", "tool4"].map(u => `exam/${u}`)],
] as [string, string[]][]) {
  const rows = (await Promise.all(units.map(u => judge(`${checks}/${u}`, tools)))).flat()
  tell(what, rows, all)
  bad += rows.filter(r => (r.how === "WRONG" || r.how === "not loaded") && !KNOWN.has(r.name)).length
}

// The command itself: what it refuses, at which line, with which exit code, and that nothing is written then.
const to = `${cache}/checks/refused`, faults: string[] = []
rmSync(to, { recursive: true, force: true })
const command = async (...more: string[]) => { const r = await run(["bun", `${here}/blood2luau.ts`, `${checks}/refused`, to, "--tools", tools, ...more], cache); return { ...r, wrote: existsSync(to) ? readdirSync(to).sort().join(" ") : "" } }
const expect = (what: string, ok: boolean, r: { code: number; text: string; wrote: string }) => { if (!ok) faults.push(`    ${what}: exit code ${r.code}, in OUT ${r.wrote || "nothing"}\n        ${r.text.trim().split("\n").slice(0, 12).join("\n        ")}`) }
const [no, long, nobody] = await Promise.all([command("refused.bits", "refused.holes", "refused.big", "refused.queue", "refused.fine"), command("refused.names"), command("refused.not_there")]), away = await command("refused.given_away"), round = await command("refused.goes_round")
expect("four things that cannot be printed", no.code === 1 && !no.wrote && [6, 10, 14, 19].every(n => no.text.includes(`refused.blood:${n}: `)) && no.text.split("\n    Instead: ").length === 5, no)
expect("an `Option` that has another form outside", away.code === 1 && !away.wrote && away.text.includes("refused.blood:25: ") && away.text.includes("nobody outside knows that"), away)
expect("a u64 that goes round", round.code === 1 && !round.wrote && round.text.includes("refused.blood:170: ") && round.text.includes("checked_sub"), round)
expect("a function that Luau cannot load", long.code === 1 && !long.wrote && /^refused\.blood:\d+: Luau cannot load what this becomes/m.test(long.text) && long.text.includes("200 names"), long)
expect("a root that is not there", nobody.code === 2 && !nobody.wrote, nobody)
const some = await command("refused.bits", "refused.fine", "--allow-gaps")
expect("--allow-gaps", some.code === 0 && some.wrote === "refused.luau refused.map rt.luau", some)
writeFileSync(`${to}/gone.luau`, "-- Written by the Blood back end from gone.blood."); writeFileSync(`${to}/mine.luau`, "return 1")
const again = await command("refused.fine")
expect("a second run into the same folder", again.code === 0 && again.wrote === "mine.luau refused.luau refused.map rt.luau", again)
const flags = readFileSync(`${checks}/engine/native.luau`, "utf8").split("\n")[0].trim().split(" ")
const inside = { ...await run(["bun", `${here}/blood2luau.ts`, `${checks}/engine`, to, "--tools", tools, ...flags, "engine.part_lent", "engine.part_swapped", "engine.taken_apart"], cache), wrote: "" }
expect("three changes inside of an engine value", inside.code === 1 && [67, 72, 77].every(n => inside.text.includes(`engine.blood:${n}: `)) && inside.text.split("put it back").length === 4, inside)
// Numbers past 2^53 that come in from a text or a float: they stop. Only what Blood refuses too is an error the program can catch.
const wide = `${cache}/checks/wide`, reads = await run(["bun", `${here}/blood2luau.ts`, `${checks}/refused`, wide, "--tools", tools, "refused.reads_wide", "refused.turns_wide"], cache)
if (reads.code === 0) writeFileSync(`${wide}/run.luau`, `local refused = require("./refused")\nlocal function try(f, x) local ok, said = pcall(f, x); print(ok, (string.gsub(tostring(said), "^.*: trap", "trap"))) end\nfor _, t in { "9007199254740991", "9007199254740992", "-9223372036854775808", "9223372036854775807", "9223372036854775808", "x" } do try(refused.reads_wide, t) end\nfor _, x in { 9e15, -9.5, 0 / 0, 1e17, 1e300, -1e300 } do try(refused.turns_wide, x) end`)
const heard = reads.code === 0 ? (await run([luau, "run.luau"], wide)).text : reads.text, stop = "false\ttrap: integer_overflow\n"
expect("numbers past 2^53 from a text or a float", heard.replace(/\r/g, "").trim() === `true\t9007199254740991\n${stop.repeat(3)}true\tover\ntrue\tbad\ntrue\t9000000000000000\ntrue\t-9\ntrue\t0\n${stop.repeat(3)}`.trim(), { code: reads.code, text: heard, wrote: "" })
// --names: a tool puts another function in the place of one, and the program uses it.
const named = `${cache}/checks/named`, gave = await run(["bun", `${here}/blood2luau.ts`, `${checks}/lent`, named, "--names", "--tools", tools, "lent.a2_number_lent"], cache)
if (gave.code === 0) writeFileSync(`${named}/run.luau`, `local names = require("./names")\nlocal less, lent = names["lent.less"][1], names["lent.a2_number_lent"][1]\nless[1][less[2]] = function(n) return n end\nprint(lent[1][lent[2]]())`)
const said = gave.code === 0 ? (await run([luau, "run.luau"], named)).text : gave.text
expect("--names", said.trim() === "Mech { hp: 10, name: m } Mech { hp: 10, name: m }", { code: gave.code, text: said, wrote: "" })
// --lost: the changes that go nowhere, and no others.
const nowhere = `${cache}/checks/lost`, kept_tree = await run(["bun", `${here}/blood2luau.ts`, `${checks}/lost`, nowhere, "--tree", `${nowhere}.tree`, "--tools", tools, "lost.all"], cache)
const lost = kept_tree.code === 0 ? (await run([`${tools}/print.exe`, win(`${nowhere}.tree`), "--lost"], cache)).text : kept_tree.text
const names_in = (t: string, re: RegExp) => [...t.matchAll(re)].map(m => m[1]).sort().join(" ")
expect("--lost", names_in(lost, /^(?:LOST|UNUSED|ONLY LOOKED AT): lost\.(\w+) line/gm) === names_in(readFileSync(`${checks}/lost/lost.blood`, "utf8"), /^fn ((?:lost|seen)_\w+)/gm), { code: kept_tree.code, text: lost, wrote: "" })
bad += faults.length
console.log(`11 calls of the command: ${11 - faults.length} do what README.md says${faults.length ? `\n${faults.join("\n")}` : ""}`)
console.log(`${bad ? `${bad} wrong` : "nothing wrong but what is known"} (${((performance.now() - from) / 1000).toFixed(0)} s)`)
process.exit(bad ? 1 : 0)
