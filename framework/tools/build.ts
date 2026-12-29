// `bun blood.ts build GAME`: writes games/GAME/.out, a project that gate delivers into Studio. In it stand the printed game, the
// engine's side with the functions of this game's types, and the place. It stops with a sentence, and the old .out stays, when
// something would not load in Roblox or does not fit the place.
import { dirname } from "node:path"
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, renameSync, rmdirSync, rmSync, writeFileSync } from "node:fs"
import { here, luau, print_game, read, root, run, slash, win } from "./parts"
import { luau_compile } from "../../compiler/tools"
import { sides } from "./sides"
import { place_files, type Node } from "./world"

/// Studio takes no script with more letters than this.
const LETTERS = 199_999
const ENGINE = `${root}/framework/engine`
const border = () => [...read(`${ENGINE}/border.blood`).matchAll(/^pub fn (\w+)/gm)].map(m => `border.${m[1]}`)
const luaus = (dir: string) => readdirSync(dir).filter(f => f.endsWith(".luau"))
const empty = (dir: string) => { if (existsSync(dir)) for (const f of readdirSync(dir)) rmSync(`${dir}/${f}`, { recursive: true }); mkdirSync(dir, { recursive: true }) }

type Val = { tag: string; value?: unknown }
export type Key = { name: string; zero: Val; class: string; cue: string; saved: number; time: boolean; field: string; card: Key[]; words: string[]; many: boolean; long: boolean }
export type Kind = { tag: string; keys: Key[]; blank: Val[]; field: string; one: boolean; row?: unknown }
type Told = { kinds: Kind[]; screens: Kind[]; nodes: Node[]; misfits: string[]; rules: string[]; asks: string[]; grown: Record<string, unknown[]> }

/// The game and its border as a workspace that the compiler can print: no tests, no stage, the place's text as a page of the game.
async function copy_of(name: string, copy: string): Promise<string> {
  const made = await run(["bun", `${here}/played.ts`, root, name, copy, "names"], root); if (!made.ok) return made.out
  const places = `${copy}/game/places_tests.blood`
  if (!existsSync(places)) return `games/${name}/places_tests.blood is missing: it holds the place as text`
  if (!new RegExp(`^pub fn ${name}\\(\\) -> str`, "m").test(read(places))) return `games/${name}/places_tests.blood has no \`pub fn ${name}() -> str\`: that is the place that gets built`
  renameSync(places, `${copy}/game/places.blood`)
  for (const part of ["place", "game"]) for (const f of readdirSync(`${copy}/${part}`)) if (f.endsWith("_tests.blood")) rmSync(`${copy}/${part}/${f}`)
  empty(`${copy}/stage`)
  mkdirSync(`${copy}/border`, { recursive: true }); cpSync(`${ENGINE}/border.blood`, `${copy}/border/border.blood`)
  writeFileSync(`${copy}/game/package.blood`, 'Package { name: "game", caps: [], deps: [Dep { name: "place" }] }\n')
  writeFileSync(`${copy}/border/package.blood`, 'Package { name: "border", caps: [], deps: [Dep { name: "place" }, Dep { name: "game" }] }\n')
  writeFileSync(`${copy}/workspace.blood`, 'Workspace { members: ["place", "game", "border"] }\n')
  return ""
}

/// Loads the printed game in plain Luau, once, and asks it what the engine's side has to know. Plain Luau has no `Vector3`, so
/// every file of this one copy gets one.
async function ask(dir: string, name: string): Promise<Told | string> {
  empty(`${dir}/plain`)
  for (const f of luaus(`${dir}/printed`)) writeFileSync(`${dir}/plain/${f}`, `local Vector3 = { new = vector.create, zero = vector.zero } ${read(`${dir}/printed/${f}`)}`)
  writeFileSync(`${dir}/plain/ask.luau`, `
local code, places = require("./border"), require("./game_places")
local function json(v)
	local t = type(v)
	if t == "string" then return '"' .. string.gsub(v, '[%c"\\\\\\128-\\255]', function(c) return string.format("\\\\u%04x", string.byte(c)) end) .. '"'
	elseif t == "number" then return if v ~= v or math.abs(v) == math.huge then "null" else string.format("%.17g", v)
	elseif t == "boolean" then return tostring(v)
	elseif t == "vector" then return string.format('{"vector":[%.9g,%.9g,%.9g]}', v.x, v.y, v.z)
	elseif t ~= "table" then return "null" end
	local out = {}
	if #v > 0 or next(v) == nil then for i, x in v do out[i] = json(x) end; return "[" .. table.concat(out, ",") .. "]" end
	for k, x in v do table.insert(out, json(tostring(k)) .. ":" .. json(x)) end
	return "{" .. table.concat(out, ",") .. "}"
end
local kinds, world = code.kinds(), code.new_place()
for i, k in kinds do
	code.load(world, { tag = k.tag, id = i, path = k.tag, vals = k.blank, of = 0 }, true)
	k.row = if k.one then world[k.field] else world[k.field].its[1]
end
local text = places.${name}()
-- What a nest in the place grows, for the builder of the plain one.
local grown = {}
for _, n in code.nodes(text) do
	for _, k in kinds do
		if n.tags[1] ~= k.tag then continue end
		local vals = table.clone(k.blank)
		for i, key in k.keys do
			if key.name == ":Position" then vals[i] = { tag = "Spot", value = n.at } end
			for _, v in n.vals do if v[1] == key.name then vals[i] = v[2] end end
		end
		local all, out = {}, {}
		code.grow({ tag = k.tag, id = 1, path = n.path, vals = vals, of = 0 }, all)
		for i, rec in all do
			local one = { tag = rec.tag, here = true }
			for _, kind in kinds do if kind.tag == rec.tag then for j, key in kind.keys do
				if key.name == ":Position" then one.at = rec.vals[j].value elseif key.name == "Here" then one.here = rec.vals[j].value end
			end end end
			out[i] = one
		end
		if #out > 0 then grown[n.path] = out end
	end
end
print("@@" .. json({ kinds = kinds, screens = code.screen_kinds(), nodes = code.nodes(text), misfits = code.misfit(text), rules = code.rules(), asks = code.asks(), grown = if next(grown) then grown else nil }))
`)
  const r = await run([luau, "-O2", win(`${dir}/plain/ask.luau`)], `${dir}/plain`), at = r.out.indexOf("@@")
  return r.ok && at >= 0 ? JSON.parse(r.out.slice(at + 2)) as Told : `the printed game does not load:\n${r.out.trim().slice(0, 1500)}`
}

/// The named checks of a game, for a copy of the place in Studio: games/GAME/checks.luau with a script for each side, the plain
/// Workspace, and for each `-- plant NAME: "OLD" => "NEW"` in it the game's code once more with that change, as new code that
/// comes while somebody plays.
function checks(game: string, files: Map<string, string>, plain: string): string {
  const file = `${game}/checks.luau`; if (!existsSync(file)) return `${file} is missing`
  const text = read(file), code = [...files].filter(([f]) => f.startsWith("Blood/game/"))
  files.set("Blood/Checks/init.luau", text); files.set("Blood/Plain.luau", plain)
  for (const side of ["Client", "Server"]) for (const end of ["server.luau", "meta.json"]) files.set(`Blood/Checks/${side}.${end}`, read(`${ENGINE}/${side}.${end}`))
  for (const [, name, old, now] of text.matchAll(/^-- plant (\w+): (".*") => (".*")$/gm)) {
    let n = 0; for (const [f, t] of code) { const [a, b] = [JSON.parse(old), JSON.parse(now)]; n += t.split(a).length - 1; files.set(f.replace("Blood/game/", `Blood/Checks/${name}/`), t.replace(a, () => b)) }
    if (n !== 1) return `${file}: what \`${name}\` replaces is in the printed game ${n} times`
  }
  return ""
}

export async function build(name: string, cache: string, with_checks: boolean): Promise<boolean> {
  const dir = `${cache}/build`, no = (why: string) => { console.log(`the build stops here, and games/${name}/.out stays as it was\n${why.trim()}`); return false }
  mkdirSync(dir, { recursive: true })
  const bad = await copy_of(name, `${dir}/copy`); if (bad) return no(bad)
  const made = await print_game(`${dir}/copy`, `${dir}/printed`, [...border(), `play.${name}`]); if (!made.ok) return no(made.said)
  // One place where the Luau says more than the Blood: a run of the game's code that stops is an answer, and not the end.
  let held = 0
  for (const f of luaus(`${dir}/printed`)) { const t = read(`${dir}/printed/${f}`), to = t
    .replace(/(function (?:own\.)?mistake_in\([^\n]*\n)[\s\S]*?\nend/, (_, head) => { held++; return `${head}\tlocal fine, why = xpcall(f, function(e) return tostring(e) end)\n\treturn if fine then "" else why\nend` })
    .replace(/(function (?:own\.)?catches\(\)[^\n]*\n\treturn )false/, (_, head) => `${head}true`)
    if (to !== t) writeFileSync(`${dir}/printed/${f}`, to) }
  if (held !== 1) return no(`the printed game has \`mistake_in\` ${held} times, and the build knows how to hold it once; a rule that stops would stop the game`)
  const told = await ask(dir, name); if (typeof told === "string") return no(told)
  writeFileSync(`${dir}/told.json`, JSON.stringify(told, null, 1))
  if (told.misfits.length) return no(`the place does not fit the code:\n  ${told.misfits.join("\n  ")}`)

  // What goes to Roblox: the border and what it needs, the engine's side, and what stands in the place.
  const game = `${root}/games/${name}`, files = new Map<string, string>(), printed = new Set<string>()
  const take = (f: string) => { if (printed.has(f)) return; printed.add(f); const t = read(`${dir}/printed/${f}.luau`); files.set(`Blood/game/${f}.luau`, t); for (const m of t.matchAll(/require\("\.\/([\w.]+)"\)/g)) take(m[1]) }
  take("border")
  files.set("Blood/game/rows.luau", sides(told.kinds))
  for (const f of readdirSync(ENGINE)) if (/\.(luau|json)$/.test(f)) files.set(`Blood/${f}`, read(`${ENGINE}/${f}`))
  const place = place_files(game, told.nodes, told.grown ?? {}); if (place.wrong.length) return no(`what stands in games/${name}/models does not fit the code:\n  ${place.wrong.join("\n  ")}`)
  for (const [f, t] of place.files) files.set(f, t)
  if (with_checks) { const bad = checks(game, files, place.files.get("plain.luau")!); if (bad) return no(bad) }
  for (const [f, t] of files) if (f.endsWith(".luau") && t.length > LETTERS) return no(`${f} would have ${t.length} letters, and Studio takes ${LETTERS}`)
  empty(`${dir}/out`)
  for (const [f, t] of files) { mkdirSync(dirname(`${dir}/out/${f}`), { recursive: true }); writeFileSync(`${dir}/out/${f}`, t) }
  const wrong = await run([luau_compile, "--null", ...[...files.keys()].filter(f => f.endsWith(".luau")).map(f => win(`${dir}/out/${f}`))], dir); if (!wrong.ok) return no(`not every file is Luau:\n${wrong.out.trim().slice(0, 1500)}`)

  const project = `${game}/default.project.json`
  if (!existsSync(project)) writeFileSync(project, JSON.stringify({ name, servePlaceIds: [0], gate: { world: "world", land: { build: `bun ../../blood.ts build ${name}` } }, tree: place.tree }, null, 2) + "\n")
  const lacks = differs(place.tree, JSON.parse(read(project)).tree ?? {}, ""); if (lacks.length) return no(`games/${name}/default.project.json has to say:\n  ${lacks.join("\n  ")}`)

  const changed = mirror(files, `${game}/.out`)
  console.log(`games/${name}/.out: ${files.size} files, ${changed} of them changed. ${printed.size} printed from Blood, the largest ${Math.max(...[...printed].map(f => files.get(`Blood/game/${f}.luau`)!.length))} letters.${place.made.length ? `\nPlain ones, because games/${name}/models has none: ${place.made.join(", ")}` : ""}`)
  return true
}
/// What the project file has to say and does not.
function differs(want: Record<string, any>, has: Record<string, any>, at: string): string[] {
  return Object.entries(want).flatMap(([k, v]) => typeof v === "object" && !Array.isArray(v) ? differs(v, has?.[k] ?? {}, at ? `${at}.${k}` : k) : JSON.stringify(has?.[k]) === JSON.stringify(v) ? [] : [`${at}: "${k}": ${JSON.stringify(v)}`])
}
/// Makes a folder hold these files and no others, and touches only what differs. A folder with nothing left in it goes too, or gate would make one in Studio.
function mirror(files: Map<string, string>, to: string): number {
  let changed = 0
  if (existsSync(to)) for (const f of readdirSync(to, { recursive: true, withFileTypes: true })) { const path = slash(`${f.parentPath}/${f.name}`).slice(slash(to).length + 1); if (f.isFile() && !files.has(path)) { rmSync(`${to}/${path}`); changed++ } }
  if (existsSync(to)) for (const f of readdirSync(to, { recursive: true, withFileTypes: true }).filter(f => f.isDirectory()).map(f => slash(`${f.parentPath}/${f.name}`)).sort((a, b) => b.length - a.length)) if (!readdirSync(f).length) rmdirSync(f)
  for (const [f, t] of files) { if (existsSync(`${to}/${f}`) && readFileSync(`${to}/${f}`, "utf8") === t) continue; mkdirSync(dirname(`${to}/${f}`), { recursive: true }); writeFileSync(`${to}/${f}`, t); changed++ }
  return changed
}
