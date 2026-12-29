// bun weave.ts GAME_FOLDER API_DUMP: writes the joining code of a game, `build.blood`, from the heads of its functions.
// Nobody registers anything: what a function takes says what it is. A trial; it reads text, the real one asks the syntax tree.
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs"
const [folder, dump] = process.argv.slice(2)
type Param = { name: string; type: string; mut: boolean }
type Fn = { file: string; ns: string; name: string; line: number; doc: string; params: Param[]; ret: string; fails: string[] }
type Type = { file: string; line: number; marks: string; name: string; derives: string[]; tag: string; one: boolean; body: string }
const wrong: string[] = [], types = new Map<string, Type>(), fns: Fn[] = [], texts = new Map<string, string>()
const snake = (s: string) => s.replace(/([a-z0-9])([A-Z])/g, "$1_$2").toLowerCase()
const pascal = (s: string) => s.split("_").map(w => w[0].toUpperCase() + w.slice(1)).join("")
// `@Thing(many: "kaiju")` at a struct says it otherwise
const plural = (s: string) => /@Thing\([^)]*many: "(\w+)"/.exec(types.get(s)?.marks ?? "")?.[1] ?? snake(s).replace(/y$/, "ie") + "s"
const split = (s: string) => { const out: string[] = []; let depth = 0, cur = ""; for (const c of s) { if ("<([{".includes(c)) depth++; if (">)]}".includes(c)) depth--; if (c === "," && depth === 0) { out.push(cur); cur = "" } else cur += c } out.push(cur); return out.map(x => x.trim()).filter(Boolean) }
// where the bracket that opens at `i` closes; words in quotes and notes do not count
const close = (t: string, i: number) => { const open: string[] = []; for (; i < t.length; i++) { const c = t[i]; if (t.startsWith("//", i)) { i = t.indexOf("\n", i); continue } if (c === '"') { for (i++; t[i] !== '"'; i++) if (t[i] === "\\") i++; continue } if ("([{".includes(c)) open.push(c); if (")]}".includes(c)) { open.pop(); if (!open.length) return i } } return i }
for (const f of readdirSync(folder).sort()) {
  if (!f.endsWith(".blood") || f === "package.blood" || f === "build.blood" || f.endsWith("_tests.blood")) continue
  const t = readFileSync(`${folder}/${f}`, "utf8").replace(/\r/g, ""); texts.set(f, t)
  const ns = /^namespace (\w+)$/m.exec(t)?.[1] ?? ""
  for (const m of t.matchAll(/((?:^(?:\/\/\/|@)(?![^\n]*pub (?:struct|enum))[^\n]*\n)*)^([^\n/]*)pub (?:struct|enum) (\w+) \{/gm)) {
    const marks = m[1] + m[2]; types.set(m[3], { file: f, marks, line: t.slice(0, m.index! + m[1].length).split("\n").length, one: /@Thing\([^)]*one: true/.test(marks), name: m[3], derives: split(/@derive\(([^)]*)\)/.exec(marks)?.[1] ?? ""), tag: /@Thing\([^)]*\btag: "(\w+)"/.exec(marks)?.[1] ?? m[3], body: t.slice(m.index! + m[0].length - 1, close(t, m.index! + m[0].length - 1) + 1) })
  }
  for (const m of t.matchAll(/((?:^\/\/\/[^\n]*\n)*)^pub fn (\w+)\(([\s\S]*?)\)\s*(?:->\s*([^{]+?))?\s*(?:fails \{([^}]*)\})?\s*\{/gm))
    fns.push({ file: f, ns, name: m[2], line: t.slice(0, m.index! + m[1].length).split("\n").length, doc: m[1].replace(/^\/\/\/ ?/gm, "").trim(), ret: (m[4] ?? "").trim(), fails: split(m[5] ?? ""),
      params: split(m[3]).map(p => { const q = /^(mut |move )?(\w+):\s*([\s\S]+)$/.exec(p)!; return { name: q[2], type: q[3].trim(), mut: q[1] === "mut " } }) })
}
const marksOf = (n: string) => types.get(n)?.marks ?? ""
const is = (t: string, d: string) => types.get(t)?.derives.includes(d) ?? false
const things = [...types.values()].filter(t => t.derives.includes("Thing")).map(t => t.name)
const players = [...types.values()].filter(t => t.tag === "Player" && t.derives.includes("Thing"))
if (players.length !== 1) { console.error(players.length ? `${players.map(p => `\`${p.name}\``).join(" and ")} both have the tag Player; there is one kind of player` : "no struct has the tag Player: write `@derive(Thing) @Thing(tag: \"Player\")` in front of the one that says what a player is"); process.exit(1) }
const player = players[0].name
const known = new Set([...things, "Scene", "Exhibit"]), STORY = "Story<World>"
// parts: groups of fields that a thing can have, the framework's and the game's own
const parts = new Set(["Body", "Seat", "Hinge", "Sign", "Prompt", ...[...types.values()].filter(t => t.derives.includes("Cell")).map(t => t.name)]), part = (t: string) => parts.has(t) && !known.has(t)
const fieldsOf = (t: string, p: string) => [...types.get(t)!.body.matchAll(/(\w+)\s*:\s*([A-Z]\w*(?:<[^>]*>)?)/g)].filter(m => m[2] === p).map(m => m[1])
const table = (t: string) => /^Things<(\w+)>$/.exec(t)?.[1]
type Kind = "ask" | "law" | "rule" | "scene" | "screen" | "grow" | "upgrade"
const kind = new Map<Fn, Kind>()
for (const f of fns) { const [a, b] = f.params
  if (a?.name === "by" && a.type === player) kind.set(f, "ask")
  else if (a?.type === STORY && a.mut && f.fails.includes("Later")) kind.set(f, "scene")
  else if (a && is(a.type, "Screen") && f.name === "show") kind.set(f, "screen")
  else if (f.ret === "Law") kind.set(f, "law")
  else if (f.name === "upgrade" && b?.type === "Saved") kind.set(f, "upgrade")
  else if (f.name === "grow" && a && things.includes(a.type)) kind.set(f, "grow")
  else if (!f.ret && !f.fails.length && f.params.some(p => p.type === "Step")) kind.set(f, "rule")
  // whatever is `pub` on a page is there for the build; a function that it cannot place would never run, and nobody would hear of it
  else wrong.push(`${f.file}:${f.line}: \`${f.ns}.${f.name}\` is \`pub\`, but nothing says when it runs. An ask starts with \`by: ${player}\` and \`fails { No }\`; a rule takes \`step: Step\` and gives nothing back; a scene starts with \`mut s: Story<World>\` and \`fails { Later }\`; a screen is called \`show\`; a law gives back a \`Law\`. A helper is a plain \`fn\``)
}
for (const [f, k] of kind) if (k === "rule" || k === "law") for (const p of f.params) if (!(p.type === "Step" || known.has(p.type) || table(p.type) || (k === "rule" && part(p.type)))) wrong.push(`${f.file}:${f.line}: \`${f.ns}.${f.name}\` is a ${k}, and a ${k} takes things, \`Things<..>\`${k === "rule" ? ", parts" : ""} and \`step: Step\`; there is no \`${p.type}\` to give it (\`${p.name}\`)`)
const at = (f: Fn) => `${f.file}:${f.line}`, of = (k: Kind) => fns.filter(f => kind.get(f) === k)
// Blood takes an attribute of another deriver without a word, and nothing would come of it
for (const t of types.values()) for (const m of t.body.matchAll(/@(\w+)\(/g)) if (!t.derives.includes(m[1])) wrong.push(`${t.file}:${t.line + t.body.slice(0, m.index).split("\n").length - 1}: \`@${m[1]}(..)\` says nothing in \`${t.name}\`, which derives ${t.derives.join(", ")}; write \`@${t.derives.at(-1)}(..)\``)
// an ask happens whole or not at all: a refusal inside it that is thrown away would leave half of it done
for (const f of of("ask")) { const t = texts.get(f.file)!, from = t.indexOf(`pub fn ${f.name}(`), body = t.slice(from, t.indexOf("\n}", from)), m = /let _ = try\b/.exec(body); if (m) wrong.push(`${f.file}:${t.slice(0, from + m.index).split("\n").length}: what this refuses is thrown away, and the rest of \`${f.ns}.${f.name}\` would happen all the same; write \`..?\``) }
// forms that the printer of today gets wrong without a word: refused until it is mended
for (const [file, t] of texts) t.split("\n").forEach((l, i) => { if (/&&[^|{]*\bis \.\w+\(\s*[a-z]/.test(l.replace(/\/\/.*$/, ""))) wrong.push(`${file}:${i + 1}: a name bound after \`&&\` would be lost in Luau today; put the second question into an \`if\` of its own`) })
for (const [file, t] of texts) { const ns = /^namespace (\w+)$/m.exec(t); if (!ns) continue
  for (const m of t.slice(ns.index).matchAll(/^pub fn ([A-Z]\w*)\.(\w+)\(/gm)) wrong.push(`${file}:${t.slice(0, ns.index + m.index!).split("\n").length}: \`${m[1]}.${m[2]}\` is a method, and those stand above the line \`namespace ${ns[1]}\``) }
// `_ =>` in a match over a list of names: a new name would slip through, and nobody would hear of it
const wordsOf = (t: Type) => [...t.body.slice(1, -1).replace(/\/\/.*$/gm, "").replace(/\([^)]*\)/g, "").matchAll(/\w+/g)].map(m => m[0])
for (const [file, t] of texts) for (const m of t.matchAll(/\bmatch [^\n{]*\{\n/g)) { const open = m.index + m[0].length - 2, body = t.slice(open + 1, close(t, open)), inner = /^\s*/.exec(body.replace(/^\n/, ""))![0], arms = body.split("\n").filter(l => l.startsWith(inner) && !/^\s/.test(l.slice(inner.length)))
  const names = new Set(arms.flatMap(l => [.../^((?:\.\w+(?: \| )?)+)(?: if\b| =>)/.exec(l.trim())?.[1].matchAll(/\w+/g) ?? []].map(x => x[0]))), other = arms.findIndex(l => l.trim().startsWith("_ =>")); if (other < 0 || !names.size) continue
  const list = [...types.values()].find(x => x.derives.includes("Word") && [...names].every(n => wordsOf(x).includes(n))); if (!list) continue
  const hidden = wordsOf(list).filter(n => !names.has(n)); wrong.push(`${file}:${t.slice(0, t.indexOf(arms[other], open)).split("\n").length}: \`_ =>\` stands here for ${hidden.length ? hidden.map(n => `\`.${n}\``).join(", ") : "what the arms above leave over"}, and for whatever \`${list.name}\` will get; name them, so that a new one is asked about: \`${(hidden.length ? hidden : wordsOf(list)).map(n => `.${n}`).join(" | ")} =>\``) }
// a scene: what its beats say, what can be chosen in it, and the few mistakes that Blood cannot see
type Part = { file: string; ns: string; name: string; s: string; from: number; to: number }
const parts_of_scenes = new Map<string, Part>()
for (const [file, t] of texts) { const ns = /^namespace (\w+)$/m.exec(t)?.[1] ?? ""
  for (const m of t.matchAll(/^(?:pub )?fn (\w+)\(\s*mut (\w+): Story<World>/gm)) { const args = close(t, t.indexOf("(", m.index)), body = t.indexOf("{", t.indexOf("fails { Later }", args) + 15); parts_of_scenes.set(`${ns}.${m[1]}`, { file, ns, name: m[1], s: m[2], from: body, to: close(t, body) }) } }
type Beats = { text: string; at: string }[]
const choices = new Map<string, { said: string; at: string }>(); let films = false
function walk(p: Part, found: Beats, seen: Set<string>) { const t = texts.get(p.file)!, key = `${p.ns}.${p.name}`; if (seen.has(key)) return; seen.add(key)
  const here = (i: number) => `${p.file}:${t.slice(0, i).split("\n").length}`, inside: [number, number][] = []
  for (const m of t.slice(p.from, p.to).matchAll(new RegExp(`\\b${p.s}\\.(once|note|until|within|wait|say|choose|film|look)\\(`, "g"))) { const i = p.from + m.index!, args = i + m[0].length, end = close(t, args - 1), first = split(t.slice(args, end))[0] ?? ""
    if (m[1] === "film") { films = true; continue }
    for (const q of first.matchAll(/"((?:[^"\\]|\\.)*)"/g)) found.push({ text: m[1] === "look" ? `look: ${q[1]}` : q[1], at: here(i) })
    if (m[1] === "choose") { const kind = /let \w+: (\w+) = $/.exec(t.slice(t.lastIndexOf("\n", i) + 1, i))?.[1]
      if (!kind || !is(kind, "Word")) wrong.push(`${here(i)}: say what can be chosen, a list of names: \`let stand: Stand = ${p.s}.choose(..)?\``)
      else if (!choices.has(kind)) choices.set(kind, { said: /"((?:[^"\\]|\\.)*)"/.exec(first)?.[1] ?? "", at: here(i) }); continue }
    if (!["once", "note", "until", "within"].includes(m[1])) continue
    const open = t.indexOf("{", end), shut = close(t, open); if (t.slice(end + 1, open).trim() !== "") continue
    inside.push([open, shut])
    // what is worked out in a beat is gone in the next step, unless the world or a note keeps it
    const block = t.slice(open + 1, shut), own = new Set([...block.matchAll(/(?:^|[{(,;\s])(?:mut )?(\w+)(?:, (?:mut )?\w+)* =>/g)].map(x => x[1]).concat([...block.matchAll(/\b(?:let|for) (?:mut )?\(?(\w+)(?:, (\w+))?/g)].flatMap(x => [x[1], x[2]])))
    for (const w of block.matchAll(/(?:^|[;{\n]|=>)\s*(\w+)((?:\.\w+|\[[^\]]*\])*)(?:\s*(?:[-+*\/]?=)(?![=>])|\.(?:push|add|remove|clear|insert)\()/g)) if (!own.has(w[1]) && w[1] !== "let" && w[1] !== "_") wrong.push(`${here(open + 1 + w.index!)}: this beat writes into \`${w[1]}\`, which is new in every step, so the scene forgets it; let the beat answer it: \`let ${w[1]} = ${p.s}.note("..") { w => .. }\``)
  }
  // outside of a beat the time is another one in every step
  let bare = t.slice(p.from, p.to); for (const [a, b] of inside) bare = bare.slice(0, a - p.from) + bare.slice(a - p.from, b - p.from).replace(/[^\n]/g, " ") + bare.slice(b - p.from)
  bare = bare.replace(/\/\/.*$/gm, x => " ".repeat(x.length))
  for (const m of bare.matchAll(/(?:(\w+)\.)?(\w+)\(mut \w+\b[^\n]*?\)/g)) { const part = parts_of_scenes.get(`${m[1] ?? p.ns}.${m[2]}`); if (!part) continue; walk(part, found, seen); bare = bare.slice(0, m.index) + " ".repeat(m[0].length) + bare.slice(m.index! + m[0].length) }
  const step = /\bstep\b/.exec(bare); if (step) wrong.push(`${here(p.from + step.index)}: outside of a beat \`step\` is another one in every step that the scene waits; look at it inside of one`)
}
const beatsOf = new Map<Fn, Beats>(), sceneNames = new Map<string, Fn>()
for (const f of of("scene")) { const found: Beats = []; beatsOf.set(f, found); walk(parts_of_scenes.get(`${f.ns}.${f.name}`)!, found, new Set())
  const other = f.params.slice(1).filter(p => p.type !== "Step"); if (other.length) wrong.push(`${at(f)}: a scene takes \`mut ${f.params[0].name}: ${STORY}\` and \`step: Step\`, nothing else; it gets the world inside its beats: \`{ w => w.${plural(table(other[0].type) ?? other[0].type)} .. }\``)
  const twin = sceneNames.get(pascal(f.name)); if (twin) wrong.push(`${at(f)}: two scenes are called \`${pascal(f.name)}\`, here and at ${at(twin)}, and an instance finds its scene by the name`); sceneNames.set(pascal(f.name), f) }
// a scene is played where an instance has the tag `Scene` and its name: without one nobody ever sees it
{ const placed = new Map<string, string>(); for (const f of readdirSync(folder)) if (f.endsWith(".blood")) readFileSync(`${folder}/${f}`, "utf8").split("\n").forEach((l, i) => { const m = /^\s*(\w+) \w+ (?:[#@]\S+ )*#Scene\b/.exec(l); if (m && !placed.has(m[1])) placed.set(m[1], `${f}:${i + 1}`) })
  for (const [n, f] of sceneNames) if (!placed.has(n)) wrong.push(`${at(f)}: no place has an instance \`${n}\` with the tag Scene, so this scene never plays; add the line \`${n} Configuration #Scene\``)
  for (const [n, where] of placed) if (!sceneNames.has(n)) wrong.push(`${where}: no scene is called \`${n}\`; there is ${[...sceneNames.keys()].join(", ") || "none"}`) }
// a rule is run by the build and by nobody else
for (const f of of("rule")) for (const [file, t] of texts) t.split("\n").forEach((l, i) => {
  if (new RegExp(`(^|[^.\\w])${f.ns}\\.${f.name}\\(`).test(l) || (file === f.file && new RegExp(`(^|[^.\\w])${f.name}\\(`).test(l) && !l.includes(`fn ${f.name}(`)))
    wrong.push(`${file}:${i + 1}: \`${f.ns}.${f.name}\` takes a \`Step\` and only things, so it is a rule and runs by itself in every step; do not call it, or let it take what it needs of the step, \`step.now\``)
})
// a rule that takes parts runs for every thing that has all of them
const having = new Map<Fn, string[]>()
for (const f of of("rule")) { const want = f.params.filter(p => part(p.type)); if (!want.length) continue
  const all = things.filter(t => want.every(p => fieldsOf(t, p.type).length > 0)), names = want.map(p => `\`${p.type}\``).join(" and ")
  if (!all.length) wrong.push(`${at(f)}: \`${f.ns}.${f.name}\` runs for every thing that has ${names}, and nothing has`)
  for (const t of all) for (const p of want) { const two = fieldsOf(t, p.type); if (two.length > 1) wrong.push(`${at(f)}: \`${t}\` has ${two.length} fields of the type \`${p.type}\` (${two.join(", ")}), so nothing says which one \`${f.ns}.${f.name}\` means`) }
  for (const p of f.params) { const t = table(p.type) ?? (known.has(p.type) && !types.get(p.type)?.one ? p.type : ""); if (t && all.includes(t) && (p.mut || !table(p.type))) wrong.push(`${at(f)}: \`${f.ns}.${f.name}\` runs for every \`${t}\` that has ${names}, so it cannot change \`${p.name}: ${p.type}\` as well; without \`mut\` it sees them as they were before it began`) }
  having.set(f, all) }
// a kind given alone: the only one there is when its struct says so, else the one that the function is about
const only = new Set(things.filter(t => types.get(t)!.one)), about = new Map<Fn, number>()
for (const [f, k] of kind) f.params.forEach((p, i) => {
  if (table(p.type)) { if (only.has(table(p.type)!)) wrong.push(`${at(f)}: there is one \`${table(p.type)}\` in a place (${types.get(table(p.type)!)!.file} says so); take it as \`${p.name}: ${table(p.type)}\``); return }
  if (!known.has(p.type) || only.has(p.type) || (i === 0 && (k === "ask" || k === "grow" || k === "scene")) || (k === "screen" && p.type === player)) return
  if ((k === "rule" || k === "ask" || k === "law") && !about.has(f)) { about.set(f, i); return }
  const first = about.has(f) ? f.params[about.get(f)!] : undefined
  wrong.push(`${at(f)}: \`${f.ns}.${f.name}\` takes one \`${p.type}\`, and nothing says which${first ? `: it is already about the \`${first.name}\`` : ""}. Take \`${p.name}: Things<${p.type}>\` and pick from it, or write \`@Thing(one: true)\` at the struct when a place has only one`)
})
// a helper that nobody calls is mostly a rule or an ask that lacks its `pub`
const everything = [...texts.values()].map(t => t.replace(/\/\/.*$/gm, "")).join("\n")
for (const [file, t] of texts) for (const m of t.matchAll(/^(?:priv )?fn (?:[A-Z]\w*\.)?(\w+)[<(]/gm)) if (everything.split(new RegExp(`\\b${m[1]}\\b`)).length < 3) wrong.push(`${file}:${t.slice(0, m.index).split("\n").length}: nothing calls \`${m[1]}\`. If the build should run it, as an ask, a rule, a scene or a law, write \`pub fn\``)
// a law only looks
for (const [f, k] of kind) if (k === "law") for (const p of f.params) if (p.mut) wrong.push(`${at(f)}: \`${f.ns}.${f.name}\` is a law, and a law only looks: take \`${p.name}: ${p.type}\` without \`mut\``)
// the one and all the others: the others are seen as they were before the function began
const stills = (f: Fn) => { const one = about.has(f) ? [f.params[about.get(f)!].type] : having.get(f) ?? []; return f.params.filter(p => table(p.type) && one.includes(table(p.type)!)).map(p => table(p.type)!) }
for (const f of kind.keys()) if (about.has(f)) for (const p of f.params) if (p.mut && table(p.type) === f.params[about.get(f)!].type) wrong.push(`${at(f)}: \`${f.ns}.${f.name}\` is about one \`${table(p.type)}\` and wants to change all of them too; take only \`mut ${p.name}: ${p.type}\`, or leave out this \`mut\` and see them as they were before`)
const field = (t: string) => only.has(t) ? snake(t) : plural(t), local = (t: string) => only.has(t) ? `the_${snake(t)}` : `all_${plural(t)}`, still = (t: string) => `still_${plural(t)}`
for (const f of of("ask")) for (const p of f.params.slice(1)) if (p.type !== "Step" && !known.has(p.type) && !table(p.type) && !is(p.type, "Word"))
  wrong.push(`${at(f)}: \`${p.name}: ${p.type}\` would come from a player's device; an ask may carry only a list of names (\`@derive(Word)\`), so there is nothing in it to check`)
// asks: one word each; the thing's name in front when two things have the same
const verb = new Map<Fn, string>()
for (const f of of("ask")) verb.set(f, of("ask").filter(g => g.name === f.name).length > 1 ? pascal(f.ns) + pascal(f.name) : pascal(f.name))
const carries = (f: Fn) => f.params.find(p => is(p.type, "Word"))
for (const f of of("ask")) { const lists = f.params.filter(p => is(p.type, "Word")); if (lists.length > 1) wrong.push(`${at(f)}: \`${f.ns}.${f.name}\` carries ${lists.map(p => `\`${p.name}: ${p.type}\``).join(" and ")}; the name of an ask says one of them, so make it two asks, or one list of what can be asked for`) }
// the order of the rules is a file in git: new ones go to its end, nothing else moves
const orderFile = `${folder}/order.txt`, names = [...of("rule"), ...of("scene")].map(f => `${f.ns}.${f.name}`)
const before = existsSync(orderFile) ? readFileSync(orderFile, "utf8").replace(/\r/g, "").split("\n").map(x => x.trim()).filter(x => x && !x.startsWith("#")) : []
const order = [...new Set(before)].filter(n => names.includes(n)); for (const n of names) if (!order.includes(n)) order.push(n)

const need = (f: Fn) => [...(having.get(f) ?? []).map(t => ({ t, mut: true })), ...[...new Map(f.params.map(p => [table(p.type) ?? p.type, p] as const).filter(([t]) => known.has(t) && !(having.get(f) ?? []).includes(t))).entries()].map(([t]) => ({ t, mut: kind.get(f) !== "law" && f.params.some((p, i) => (p.mut || i === about.get(f)) && (table(p.type) ?? p.type) === t) }))]
const heads = (f: Fn) => need(f).map(n => `${n.mut ? "mut " : ""}${local(n.t)}: ${only.has(n.t) ? n.t : `Things<${n.t}>`}`).join(", ")
const pass = (f: Fn, from: string) => need(f).map(n => `${n.mut ? "mut " : ""}${from}${field(n.t)}`).join(", ")
const arg = (f: Fn, p: Param, i: number) => p.type === "Step" ? "step" : (p.mut ? "mut " : "") + (i === about.get(f) ? "it" : table(p.type) ? (stills(f).includes(table(p.type)!) ? still(table(p.type)!) : local(table(p.type)!)) : only.has(p.type) ? local(p.type) : is(p.type, "Word") ? "with" : p.name)
const pictures = (f: Fn) => [...new Set(stills(f))].map(t => `    let ${still(t)} = ${local(t)}.again()\n`).join("")
// calls `run` with copies of the only ones that it changes, and keeps them where this side simulates them
const lone = (f: Fn, run: (from: (n: { t: string; mut: boolean }) => string) => string) => { const all = need(f).filter(n => n.mut && only.has(n.t)).map(n => n.t), before = all.map(t => `let ${local(t)} = w.${field(t)}.clone(); `).join(""), after = all.map(t => `; if w.${field(t)}_at.is_mine() { w.${field(t)} = ${local(t)} }`).join("")
  return before + run(n => `${n.mut ? "mut " : ""}${all.includes(n.t) ? local(n.t) : `w.${field(n.t)}`}`) + after }
const hints: string[] = []
if (before.length) for (const n of order.filter(n => !before.includes(n))) { const f = fns.find(f => `${f.ns}.${f.name}` === n)!; if (kind.get(f) !== "rule") continue
  const i = order.indexOf(n), touch = order.map((o, j) => ({ o, j, g: fns.find(f => `${f.ns}.${f.name}` === o)! })).filter(x => x.o !== n && kind.get(x.g) === "rule").map(x => ({ ...x, on: need(f).filter(a => need(x.g).some(b => a.t === b.t && (a.mut || b.mut))).map(a => plural(a.t)) })).filter(x => x.on.length)
  if (touch.length) hints.push(`new: \`${n}\` runs ${[[touch.filter(x => x.j < i), "after"], [touch.filter(x => x.j > i), "before"]].filter(([a]) => (a as unknown[]).length).map(([a, w]) => `${w} ${(a as { o: string; on: string[] }[]).map(x => `\`${x.o}\` (${x.on.join(", ")})`).join(", ")}`).join(" and ")}; they touch the same things. Move its line in order.txt if that is wrong`) }
let out = `// Written by the build from the heads of the functions. Do not edit.\n\n/// Everything a player can ask for. A key, a prompt or a button in the place asks by this name.\n@derive(Copy, Word)\npub enum Ask {\n${of("ask").map(f => `    /// ${f.doc.split("\n")[0]}\n    ${verb.get(f)}${carries(f) ? `(${carries(f)!.type})` : ""}`).concat([...choices].map(([k, c]) => `    /// ${c.said}\n    ${k}(${k})`), films ? ["    /// Enough of the film; it is over when all who look on say so.\n    Skip"] : []).join("\n")}\n}\n\n/// Everything there is.\n@derive(Place)\npub struct World {\n${[...known].map(t => `    ${field(t)}: ${only.has(t) ? `${t}\n    ${field(t)}_at: Placed` : `Things<${t}>`}`).join("\n")}\n}\n`
// any class of Roblox as the type of a field, with the properties this game touches
{ type M = { Name: string; MemberType: string; ValueType: { Name: string }; Security: { Read: string; Write: string }; Tags?: unknown[] }
  const api = new Map((JSON.parse(readFileSync(dump, "utf8")).Classes as { Name: string; Superclass: string; Members: M[] }[]).map(c => [c.Name, c]))
  const props = (n: string) => { const all: M[] = []; for (let c = api.get(n); c; c = api.get(c.Superclass)) all.push(...c.Members.filter(m => m.MemberType === "Property" && m.Security.Read === "None")); return all }
  const has = new Map<string, string>(), twice = new Set<string>(), used = new Map<string, Map<string, string>>(), mine = new Set(["Seat", "Body", "Hinge", "Sign", "Button"])
  for (const t of types.values()) if (t.derives.some(d => ["Thing", "Cell", "Screen"].includes(d))) for (const m of t.body.matchAll(/(\w+)\s*:\s*([A-Z]\w+)\b(?!\s*<)/g)) if (api.has(m[2]) && !mine.has(m[2]) && !types.has(m[2])) { has.set(m[1], m[2]); if (!used.has(m[2])) used.set(m[2], new Map()) }
  for (const t of types.values()) for (const m of t.body.matchAll(/(\w+)\s*:\s*(\w+)/g)) if (has.has(m[1]) && has.get(m[1]) !== m[2]) twice.add(m[1])
  for (const t of known) if (has.has(field(t))) twice.add(field(t))
  const prop = (c: string, p: string) => props(c).some(x => snake(x.Name) === p)
  for (const [f, t] of texts) t.split("\n").forEach((l, i) => { for (const [n, c] of has) for (const m of l.matchAll(new RegExp(`\\.${n}\\.(\\w+)`, "g"))) if (!used.get(c)!.has(m[1]) && (!twice.has(n) || prop(c, m[1]))) used.get(c)!.set(m[1], `${f}:${i + 1}`) })
  const as: Record<string, string> = { bool: "bool = false", float: "f64 = 0.0", double: "f64 = 0.0", int: "f64 = 0.0", int64: "f64 = 0.0", string: 'str = ""', Vector3: "Vector3 = Vector3 {}" }
  for (const [c, ps] of [...used].sort()) { const all = props(c), fields: string[] = []
    for (const [p, where] of [...ps].sort()) { const m = all.find(x => snake(x.Name) === p); if (!m || !as[m.ValueType.Name]) wrong.push(`${where}: a ${c} has no \`${p}\` that a game can use here`); else fields.push(`${p}: ${as[m.ValueType.Name]}`) }
    out += `\n/// Roblox's \`${c}\`: the child with the name of the field. It holds what this game touches of it.\n@derive(${fields.some(x => x.includes("str")) ? "" : "Copy, "}Cell) @Cell(class: "${c}") pub struct ${c} { ${fields.join(", ")} }\n` } }
out += `\nnamespace world\n`
for (const f of of("ask")) { const c = carries(f), i = about.get(f), by = f.params[0], withs = c ? `, with: ${c.type}` : ""
  const call = `${f.ns}.${f.name}(${f.params.map((p, j) => arg(f, p, j)).join(", ")})${f.fails.length ? "?" : ""}`
  out += `\nfn ask_${f.ns}_${f.name}(${heads(f)}${withs}, hand: Hand, step: Step) fails { No } {\n${pictures(f)}`
  const each = i === undefined ? call : `${local(f.params[i].type)}.about(hand) { mut it => ${call} }?`
  if (by.mut) out += `    ${local(player)}.row(hand.who) { mut by => ${each} }?\n`
  else out += `    let .Some(by) = ${local(player)}.of(hand.who) else { fail because("Not now") }\n` + `    ${each}\n`
  out += `}\n` }
for (const f of of("scene")) out += `\nfn run_${f.ns}_${f.name}(mut w: World, step: Step) {\n    for row in w.scenes.named("${pascal(f.name)}") {\n        let it = w.scenes.lend(row)\n        play_scene(mut w, mut it, step.now) { mut s => try ${f.ns}.${f.name}(mut s${f.params.length > 1 ? ", step" : ""}) }\n        w.scenes.back(row, it)\n    }\n}\n`
for (const f of of("rule")) { const i = about.get(f), call = `${f.ns}.${f.name}(${f.params.map((p, j) => arg(f, p, j)).join(", ")})`
  out += `\nfn run_${f.ns}_${f.name}(${heads(f)}, step: Step) {\n${pictures(f)}`
  if (having.has(f)) out += having.get(f)!.map(t => `    ${local(t)}.run_each { mut it => ${f.ns}.${f.name}(${f.params.map((p, j) => part(p.type) ? `${p.mut ? "mut " : ""}it.${fieldsOf(t, p.type)[0]}` : arg(f, p, j)).join(", ")}) }\n`).join("")
  else if (i !== undefined) out += `    ${local(f.params[i].type)}.run_each { mut it => ${call} }\n`
  else out += `    ${call}\n`
  out += `}\n` }
for (const f of of("law")) { const i = about.get(f), test = `if ${f.ns}.${f.name}(${f.params.map((p, j) => arg(f, p, j)).join(", ")}) is .Broken(why) { out.push("${f.ns}.${f.name}: $why") }`
  out += `\nfn law_${f.ns}_${f.name}(${heads(f)}, ${f.params.some(p => p.type === "Step") ? "step" : "_"}: Step, mut out: Vec<str>) {\n    ${i === undefined ? test : `for it in ${local(f.params[i].type)}.all() { ${test} }`}\n}\n` }
for (const f of of("screen")) { const [s] = f.params
  out += `\nfn show_${f.ns}(w: World, me: Who, step: Step) -> Rec {\n    let it = new_screen<${s.type}>()\n    if w.${field(player)}.of(me) is .Some(row) { ${f.ns}.${f.name}(${f.params.map((p, j) => j === 0 ? "mut it" : p.type === player ? "row" : p.type === "Step" ? "step" : `w.${field(table(p.type) ?? p.type)}`).join(", ")}) }\n    said_by(it)\n}\n` }
const word = (f: Fn) => carries(f) ? `name_of(Ask.${verb.get(f)}(with))` : `"${verb.get(f)}"`
const loop = (f: Fn, line: string) => carries(f) ? `for with in all_of<${carries(f)!.type}>() { ${line} }` : line
// what a film and a question of a scene let a player ask; `tried`: on copies, for the words of the refusal
const asked = (tried: boolean) => { const all: [string, string][] = [...[...choices.keys()].map(k => [k, "answer(hand.who, with)"] as [string, string]), ...(films ? [["", "skip(hand.who)"] as [string, string]] : [])]
  return all.map(([k, call]) => { const doing = tried ? `{ let scenes = w.scenes.again(); return refusal(try scenes.${call}) }` : `{ let _ = try w.scenes.${call} }`; return k ? `        for with in all_of<${k}>() { if ask == name_of(Ask.${k}(with)) ${doing} }` : `        if ask == "Skip" ${doing}` }) }
for (const [k, c] of [...choices, ...(films ? [["Skip", { said: "", at: "" }] as [string, { said: string; at: string }]] : [])]) { const mine = of("ask").find(f => verb.get(f) === k); if (mine) wrong.push(`${at(mine)}: \`${k}\` is what a scene lets players ask${c.at ? ` (${c.at})` : ", to skip a film"}; call this ask something else`) }
const runs = order.map(n => fns.find(f => `${f.ns}.${f.name}` === n)!)
out += `\nimpl Game for World {\n    fn rules() -> Vec<str> { [${[...order, "the exhibits"].map(n => `"${n}"`).join(", ")}] }\n    fn run(mut w: Self, rule: u32, step: Step) {\n        match rule {\n`
out += runs.map((f, i) => { const did = kind.get(f) === "scene" ? `run_${f.ns}_${f.name}(mut w, step)` : lone(f, from => `run_${f.ns}_${f.name}(${need(f).map(from).join(", ")}, step)`); return `            ${i} => ${did.includes("; ") ? `{ ${did} }` : did}\n` }).join("")
out += `            _ => for spot in w.exhibits.left_alone(step) { Place.home_in(mut w, spot) }\n        }\n    }\n`
out += `    fn ask(mut w: Self, hand: Hand, ask: str, step: Step) {\n${of("ask").map(f => `        ${loop(f, `if ask == ${word(f)} { ${lone(f, from => `let _ = try ask_${f.ns}_${f.name}(${need(f).map(from).join(", ")}${carries(f) ? ", with" : ""}, hand, step)`)} }`)}`).concat(asked(false)).join("\n")}\n    }\n`
out += `    fn broken(w: Self, step: Step) -> Vec<str> {\n        let out: Vec<str> = []\n${of("law").map(f => `        law_${f.ns}_${f.name}(${pass(f, "w.")}, step, mut out)\n`).join("")}        out\n    }\n`
out += `    fn why(w: Self, hand: Hand, ask: str, step: Step) -> str {\n${of("ask").map(f => { const copies = need(f).filter(n => n.mut).map(n => `let ${local(n.t)} = w.${field(n.t)}.${only.has(n.t) ? "clone" : "again"}(); `).join("")
  const args = need(f).map(n => n.mut ? `mut ${local(n.t)}` : `w.${field(n.t)}`).join(", ")
  return `        ${loop(f, `if ask == ${word(f)} { ${copies}return refusal(try ask_${f.ns}_${f.name}(${args}${carries(f) ? ", with" : ""}, hand, step)) }`)}` }).concat(asked(true)).join("\n")}\n        ""\n    }\n`
out += `    fn screen(w: Self, which: u32, me: Who, step: Step, mut out: Vec<Rec>) {\n        match which {\n${of("screen").map((f, i) => `            ${i} => out.push(show_${f.ns}(w, me, step))\n`).join("")}            _ => {}\n        }\n    }\n    fn screen_kinds() -> Vec<Kind> { [${of("screen").map(f => `screen_kind<${f.params[0].type}>()`).join(", ")}] }\n    fn asks() -> Vec<str> { [name_of(a) for a in all_of<Ask>()] }\n    fn about(ask: str) -> str {\n${of("ask").filter(f => about.has(f)).map(f => `        ${loop(f, `if ask == ${word(f)} { return "${types.get(f.params[about.get(f)!].type)!.tag}" }`)}`).join("\n")}\n        \"\"\n    }\n`
out += `    fn upgrade(from: u32, mut old: Saved) { ${of("upgrade").map(f => `${f.ns}.upgrade(from, mut old)`).join("; ")} }\n    fn grow(model: Rec, mut out: Vec<Rec>) { ${of("grow").map(f => `if model.tag == "${types.get(f.params[0].type)!.tag}" { grown(${f.ns}.grow(thing_of<${f.params[0].type}>(model)), mut out) }`).join("; ")} }\n}\n`
if (wrong.length) { console.error([...new Set(wrong)].join("\n")); process.exit(1) }
if (hints.length) console.log(hints.join("\n"))
// only a sound game may change the order
if (order.join() !== before.join()) writeFileSync(orderFile, `# The rules in the order in which they run in a step, after what the players ask. Move a line to change it.\n${order.join("\n")}\n`)
if (!existsSync(`${folder}/build.blood`) || readFileSync(`${folder}/build.blood`, "utf8") !== out) writeFileSync(`${folder}/build.blood`, out)
if (process.argv[4] === "prove") {
  // all that a game consists of, for the runner of the tests: it says what of this no test has seen
  const body = (f: Fn) => { const t = texts.get(f.file)!, from = t.indexOf(`pub fn ${f.name}(`), i = t.indexOf("\n}", from), one = t.indexOf("\n", from); return t.slice(from, t.slice(from, one).trimEnd().endsWith("}") ? one : i) }
  const lines = (f: Fn, re: RegExp) => { const t = texts.get(f.file)!, from = t.indexOf(`pub fn ${f.name}(`); return [...body(f).matchAll(re)].map(m => ({ text: m[1], at: `${f.file}:${t.slice(0, from + m.index!).split("\n").length}` })) }
  const text = '((?:[^"\\\\$]|\\\\.|\\$\\{[^}]*\\}|\\$\\w+|\\$)*)'
  console.log(JSON.stringify({
    asks: of("ask").map(f => ({ fn: `${f.ns}.${f.name}`, at: at(f), name: verb.get(f), many: !!carries(f), says: lines(f, new RegExp(`because\\("${text}"\\)`, "g")) })),
    rules: of("rule").map(f => ({ fn: `${f.ns}.${f.name}`, at: at(f) })),
    scenes: of("scene").map(f => ({ fn: `${f.ns}.${f.name}`, at: at(f), name: pascal(f.name), beats: beatsOf.get(f)! })),
    asked: [...choices].map(([k, c]) => ({ fn: `the answer to "${c.said}"`, at: c.at, name: k, many: true, says: [] })).concat(films ? [{ fn: "Skip", at: at(of("scene")[0]), name: "Skip", many: false, says: [] }] : []) }))
} else if (process.argv[4] === "list") { const seat = (t: string) => /:\s*Seat\b/.test(types.get(t)?.body ?? ""), pad = (s: string, n: number) => s.padEnd(n)
  const changes = (f: Fn) => need(f).filter(n => n.mut).map(n => n.t.toLowerCase()), w = Math.max(...fns.map(f => `${f.ns}.${f.name}`.length)) + 2, v = Math.max(...[...verb.values()].map(x => x.length)) + 8
  const one = (f: Fn) => about.has(f) ? f.params[about.get(f)!].type.toLowerCase() : ""
  // when the one who asks sees it: a prompt is decided on the server; else their device works out ahead their own unsaved fields and what they sit in
  const byPrompt = new Set(readdirSync(folder).filter(f => f.endsWith(".blood")).flatMap(f => [...readFileSync(`${folder}/${f}`, "utf8").matchAll(/ProximityPrompt[^\n]*\bAsks="(\w+)"/g)].map(m => m[1])))
  const keeps = new Set([...types.get(player)!.body.matchAll(/(\w+)\s*:\s*([A-Z]\w+)/g)].filter(m => /saved:/.test(marksOf(m[2]))).map(m => m[1]))
  const when = (f: Fn) => { const name = verb.get(f)!; if ([...byPrompt].some(p => p === name || (carries(f) && p.startsWith(name)))) return "after the server"
    const t = texts.get(f.file)!, from = t.indexOf(`pub fn ${f.name}(`), body = t.slice(from, t.indexOf("\n}", from) + 2).split("\npub fn ")[0], mine = [...body.matchAll(/\bby\.(\w+)(?:\.\w+)*?(?:\s*[-+*\/]?=(?!=)|\.(?:go|mark|again|add|remove)\()/g)].map(m => m[1])
    const now = [...new Set(mine.filter(x => !keeps.has(x)))], later = [...new Set(mine.filter(x => keeps.has(x)))]
    for (const n of need(f).filter(n => n.mut && n.t !== player)) (about.has(f) && f.params[about.get(f)!].type === n.t && seat(n.t) ? now : later).push(n.t.toLowerCase())
    return !later.length ? "felt at once" : !now.length ? "after the server" : `felt at once: ${now.join(", ")}; after the server: ${later.join(", ")}` }
  console.log("asks: a player wants it; refused, it says why")
  for (const f of of("ask")) { const a = one(f), t = about.has(f) ? f.params[about.get(f)!].type : ""; console.log(`  ${pad(verb.get(f)! + (carries(f) ? `(${carries(f)!.type})` : ""), v)}${pad(`${f.ns}.${f.name}`, w)}${a ? `the ${a} ${seat(t) ? "they sit in, or whose prompt they used" : "whose prompt they used"}; ` : ""}changes ${changes(f).join(", ") || "nothing"}; ${when(f)}`) }
  for (const [k, c] of choices) console.log(`  ${pad(`${k}(${k})`, v)}${pad("a scene asks", w)}"${c.said}"; after the server`)
  if (films) console.log(`  ${pad("Skip", v)}${pad("a film is on", w)}for those who look on; after the server`)
  console.log("rules: in every step, in this order (order.txt)")
  for (const n of order) { const f = fns.find(f => `${f.ns}.${f.name}` === n)!; if (kind.get(f) === "rule") console.log(`  ${pad(n, w + v)}${having.has(f) ? `for each ${having.get(f)!.map(t => t.toLowerCase()).join(", ")}: whatever has ${f.params.filter(p => part(p.type)).map(p => p.type).join(" and ")}; ` : one(f) ? `for each ${one(f)}; ` : ""}changes ${changes(f).join(", ") || "nothing"}`) }
  console.log("scenes: an instance with the tag Scene and this name plays it")
  for (const f of of("scene")) console.log(`  ${pad(pascal(f.name), v)}${f.ns}.${f.name}`)
  if (of("law").length) console.log("laws: asked after every step of every test")
  for (const f of of("law")) console.log(`  ${pad(`${f.ns}.${f.name}`, w + v)}${f.doc.split("\n")[0]}`)
  console.log("screens")
  for (const f of of("screen")) console.log(`  ${pad(f.params[0].type, v)}${f.ns}.show`)
  const other = fns.filter(f => !kind.has(f)); if (other.length) console.log(`called by you alone: ${other.map(f => `${f.ns}.${f.name}`).join(", ")}`)
} else console.log(`${fns.length} functions: ${of("ask").length} asks, ${of("rule").length} rules, ${of("scene").length} scenes, ${of("screen").length} screens, ${of("law").length} laws`)
