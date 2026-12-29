// bun play.ts PRINTED OUT_FILE: all printed modules and the player of tests as one Luau file.
// luau.exe -O2 OUT_FILE -a PART PARTS WORDS [record] [THING KEY STEPS]..: plays the tests with these words in their name, one part of
// the seeds in each process. It prints `@@ number seed ms ok|FAIL name`, and what a test left to say behind it.
import { readdirSync, readFileSync, writeFileSync } from "node:fs"
const [printed, out] = Bun.argv.slice(2)
const names = readdirSync(printed).filter(f => f.endsWith(".luau")).map(f => f.slice(0, -5)).sort()
// the stage that ran last: when a test is over, it can be asked why its values are what they are
let ticks = 0
const parts = ["--!nocheck", "--!optimize 2", "local ARGS = { ... }", "local last", "local M = {}", ...names.map(n => `M[${JSON.stringify(n)}] = {}`)]
const first = (n: string) => /^[A-Z_]+_(place|stage|game)/.test(n) || n === "rt"
for (const n of [...names.filter(first), ...names.filter(n => !first(n))]) parts.push(`do -- ${n}`, readFileSync(`${printed}/${n}.luau`, "utf8").replace(/\r/g, "").replace(/^--!.*$/gm, "").replace(/^export type/gm, "type")
  .replace(/^function own\.Stage_tick<G>\((\w+): [^\n]*$/gm, (l, s) => { ticks++; return `${l}\n\tlast = ${s}` })
  // the two places where the Luau says more than the Blood: a trial run that stops is an answer and not an end, and a failure keeps its words
  .replace(/(function own\.mistake_in\([^\n]*\n)[\s\S]*?\nend/, "$1\tlocal fine, why = xpcall(f, function(e) return tostring(e) end)\n\treturn if fine then \"\" else why\nend")
  .replace(/(function own\.catches\(\)[^\n]*\n\treturn )false/, "$1true")
  .replace(/^(\s*)assert\(\w+\.fail_msg_tag\((.*)\) == ""(?:, "trap: assertion_failed")?\)$/gm, "$1error($2)")
  .replace(/require\("\.\/(\w+)"\)/g, (_, m) => `M.${m}`).replace(/\nreturn ([\s\S]*)$/, (_, m) => `\nfor k, v in ${m.trim()} do M.${n}[k] = v end`), "end")
parts.push(`local all = M.game_all_played
local hooks = 0
for _, module in M do for _, name in { "open", "resume" } do
	local make = module.why_then and module[name]
	if make then hooks += 1 module[name] = function(...) last = make(...) return last end end
end end
if hooks == 0 then error("play.ts: no stage found to listen to") end
-- what the tests have seen of the game: asks that were granted, what players were told, rules that changed something, beats of a scene
local seen, scene, first = {}, "", true
local function saw(what: string) if not seen[what] then seen[what] = true print("%% " .. what) end end
local function same(a, b)
	if a == b then return true end
	if type(a) ~= "table" or type(b) ~= "table" then return false end
	for k, v in a do if not same(v, b[k]) then return false end end
	for k in b do if a[k] == nil then return false end end
	return true
end
do
	local world, rows, act, stories = M.world_rules_game_build, M.rows_of_place_past.rows_of, M.act_place_past.act, M.came_to_place_story
	if not stories or not stories.came_to then error("play.ts: nothing says which beats a scene comes to") end
	local why, rules = world.World_why, world.World_rules()
	world.World_why = function(w, hand, ask, step) local said = why(w, hand, ask, step) if said ~= "" then saw("said " .. ask .. "\t" .. said) end return said end
	M.act_place_past.act = function(g, step, d)
		local name = if d.tag == "Asks" then "ask " .. d.ask else "rule " .. rules[d.value + 1]
		-- to look at everything before and after costs time: rules are watched in the first play of each test
		if d.tag == "Rule" then scene = rules[d.value + 1] end
		if seen[name] or (d.tag == "Rule" and not first) then return act(g, step, d) end
		local before = rows(g)
		act(g, step, d)
		if not same(before, rows(g)) then saw(name) end
	end
	stories.came_to = function(beat) saw("beat " .. scene .. "\t" .. beat) return true end
end
if ARGS[1] == "fields" then print(all.fields()) return end
if ARGS[1] == "shape" then print(all.shape()) return end
if ARGS[1] == "lost" then for _, line in all.lost_from(ARGS[2]) do print(line) end return end
local part, many, words, record = tonumber(ARGS[1]) or 0, tonumber(ARGS[2]) or 1, string.lower(ARGS[3] or ""), ARGS[4] == "record"
local asks = {}
for i = 5, #ARGS, 3 do table.insert(asks, { ARGS[i], ARGS[i + 1], tonumber(ARGS[i + 2]) }) end
local count = 0
for which, name in all.test_names() do
	if not string.find(string.lower(name), words, 1, true) then continue end
	for seed = 0, if string.sub(name, 1, 8) == "8 seeds:" then 7 else 0 do
		count += 1
		if count % many ~= part then continue end
		last, first = nil, seed == 0
		local from = os.clock()
		local fine, err = xpcall(all.run_test, function(e) return tostring(e) .. "\\n" .. debug.traceback() end, which, seed)
		print(string.format("@@ %d %d %.0f %s %s", which, seed, (os.clock() - from) * 1000, if fine then "ok" else "FAIL", name))
		if not fine then print("!! " .. err) end
		if not fine and last then for _, line in all.scenes_of(last) do print("~~ " .. line) end end
		if record then
			local lines = if last then all.lines_of(last) else {}
			for _, line in lines do print(line) end
			print(string.format("## %d %s", #lines, if last then "stage" else "none"))
		end
		if last then for _, a in asks do print("?? " .. all.why_then(last, a[1], a[2], a[3])) end end
	end
end`)
if (ticks !== 1) { console.error(`play.ts: found ${ticks} places where a stage makes a step`); process.exit(1) }
writeFileSync(out, parts.join("\n"))
