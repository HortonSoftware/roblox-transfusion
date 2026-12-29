// bun save.ts LOG NAME: takes the newest answer of the trial into results/NAME.json, and prints it as a table. LOG is what Claude Code
// keeps of the session that asked for it, a .jsonl file in ~/.claude/projects
const [log, name] = process.argv.slice(2)
if (!log || !name) { console.error("bun save.ts LOG NAME"); process.exit(2) }
const f = Bun.file(log), size = f.size, text = await f.slice(Math.max(0, size - 40_000_000)).text()
let found: any[] | undefined, state = ""
for (const line of text.split("\n").reverse()) {
	if (!line.includes("off_at_start") && !line.includes('\\"put_back')) continue
	let j: any; try { j = JSON.parse(line) } catch { continue }
	for (const c of j.message?.content ?? []) {
		if (c.type !== "tool_result") continue
		const s = Array.isArray(c.content) ? c.content.map((x: any) => x.text ?? "").join("") : String(c.content)
		const at = s.indexOf("\n[{"); if (at < 0) continue
		state = s.slice(0, at); found = JSON.parse(s.slice(at + 1)); break
	}
	if (found) break
}
if (!found) throw new Error("no answer in the log")
await Bun.write(import.meta.dir + "/results/" + name + ".json", JSON.stringify({ state, results: found }, null, 1))
const n = (x: any, d = 2) => x === undefined ? "" : typeof x === "number" ? x.toFixed(d) : String(x)
console.log("case      touch  2nd | off   away    place back  field back | put back  replayed  last jump  >1 >2 | kbps   mixed spread | step ms dev/srv  health/seat")
for (const r of found) {
	const s = r.seen, v = r.server ?? {}
	console.log(r.name.padEnd(9), String(r.set.touch ?? "").padEnd(6), r.set.second ? "yes" : "   ", "|", n(r.off_at_start, 1).padEnd(4), n(r.away).padStart(6), n(r.place_back, 3).padStart(11), n(r.field_back, 3).padStart(11), "|", String(s.put_back).padStart(5), String(s.replayed).padStart(9), n(s.farthest).padStart(9), String(s.over1).padStart(6), String(s.over2).padStart(2), "|", n(s.kbps, 1).padStart(5), String(s.mixed).padStart(5) + "/" + s.frames, String(s.spread).padStart(3), "|", n(s.step_ms, 3), n(v.step, 3), " ", n(r.health, 3), n(r.out_of_seat, 3))
}
