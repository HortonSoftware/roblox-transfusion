// bun play.ts PRINTED OUT_FILE COPY: all printed modules and the player of tests as one Luau file. PRINTED comes from `blood2luau.ts --names`,
// made from the Blood in COPY.
// luau.exe -O2 OUT_FILE -a PART PARTS WORDS [record] [THING KEY STEPS]..: plays the tests with these words in their name, one part of
// the seeds in each process. It prints `@@ number seed ms ok|FAIL name`, and what a test left to say behind it.
import { readdirSync, readFileSync, writeFileSync } from "node:fs"
const [printed, out, copy] = Bun.argv.slice(2)
const modules = readdirSync(printed).filter(f => f.endsWith(".luau")).map(f => f.slice(0, -5)).sort()
if (!modules.includes("names")) { console.error(`play.ts: ${printed} has no names.luau; print it with --names`); process.exit(1) }
// what the player of tests listens to. A game that never uses one of them does not have it printed; one that the framework has no more is a mistake here
const source = ["place", "stage"].flatMap(d => readdirSync(`${copy}/${d}`).filter(f => f.endsWith(".blood")).map(f => readFileSync(`${copy}/${d}/${f}`, "utf8"))).join("\n")
for (const n of ["Stage.tick", "Stage.open", "Stage.resume", "mistake_in", "catches", "act", "rows_of", "came_to"]) if (!new RegExp(`\\bfn ${n.replace(".", "\\.")}\\b`).test(source)) { console.error(`play.ts listens to ${n}, and the framework has no such function`); process.exit(1) }
// `do -- door` stands in front of the first line of a module, so that a line of this file leads back to one of door.luau
const parts = ["--!nocheck", "--!optimize 2", "local ARGS = { ... }", "local make, made = {}, {}", "local function need(name: string) if made[name] == nil then made[name] = make[name]() end return made[name] end"]
for (const n of modules) parts.push(`make[${JSON.stringify(n)}] = function()`, `do -- ${n}`, readFileSync(`${printed}/${n}.luau`, "utf8").replace(/\r/g, "").replace(/^--!.*$/gm, "").replace(/^export type/gm, "type").replace(/require\("\.\/(\w+)"\)/g, (_, m) => `need("${m}")`), "end end")
parts.push(`local names = need("names")
-- every place of the function with this Blood name, or with the only name that ends like this
local function places(name: string)
	if names[name] then return names[name] end
	local found
	for full, at in names do if string.sub(full, -#name - 1) == "." .. name then if found then error("play.ts: more than one function is called " .. name) end found = at end end
	return found
end
local function ask(name: string) local at = places(name) if not at then error("play.ts: nothing printed is called " .. name) end return at[1][1][at[1][2]] end
local function wrap(name: string, around)
	local all = places(name)
	for _, at in all or {} do at[1][at[2]] = around(at[1][at[2]]) end
	return all ~= nil
end
local function must_wrap(name: string, around) if not wrap(name, around) then error("play.ts: nothing printed is called " .. name) end end
-- the stage that ran last: when a test is over, it can be asked why its values are what they are
local last
wrap("Stage.tick", function(was) return function(s, ...) last = s return was(s, ...) end end)
local function opened(was) return function(...) last = was(...) return last end end
wrap("Stage.open", opened)
wrap("Stage.resume", opened)
-- the places where the Luau says more than the Blood: a trial run that stops is an answer and not an end, and a failure keeps its words
wrap("mistake_in", function() return function(_, f) local fine, why = xpcall(f, function(e) return tostring(e) end) return if fine then "" else why end end)
wrap("catches", function() return function() return true end end)
wrap("std.test.fail_msg_tag", function() return function(words: string) error(words, 2) end end)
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
if places("act") then
	local rows, rules = ask("rows_of"), ask("Game_for_World.rules")()
	must_wrap("Game_for_World.why", function(why) return function(w, hand, ask, step) local said = why(w, hand, ask, step) if said ~= "" then saw("said " .. ask .. "\\t" .. said) end return said end end)
	wrap("act", function(act) return function(g, step, d)
		local name = if d.tag == "Asks" then "ask " .. d.ask else "rule " .. rules[d.value + 1]
		-- to look at everything before and after costs time: rules are watched in the first play of each test
		if d.tag == "Rule" then scene = rules[d.value + 1] end
		if seen[name] or (d.tag == "Rule" and not first) then return act(g, step, d) end
		local before = rows(g)
		act(g, step, d)
		if not same(before, rows(g)) then saw(name) end
	end end)
	wrap("came_to", function() return function(beat) saw("beat " .. scene .. "\\t" .. beat) return true end end)
end
if ARGS[1] == "fields" then print(ask("play.fields")()) return end
if ARGS[1] == "shape" then print(ask("play.shape")()) return end
if ARGS[1] == "lost" then for _, line in ask("play.lost_from")(ARGS[2]) do print(line) end return end
local run_test, scenes_of, lines_of, why_then = ask("play.run_test"), ask("play.scenes_of"), ask("play.lines_of"), ask("play.why_then")
local part, many, words, record = tonumber(ARGS[1]) or 0, tonumber(ARGS[2]) or 1, string.lower(ARGS[3] or ""), ARGS[4] == "record"
local asks = {}
for i = 5, #ARGS, 3 do table.insert(asks, { ARGS[i], ARGS[i + 1], tonumber(ARGS[i + 2]) }) end
local count = 0
for which, name in ask("play.test_names")() do
	if not string.find(string.lower(name), words, 1, true) then continue end
	for seed = 0, if string.sub(name, 1, 8) == "8 seeds:" then 7 else 0 do
		count += 1
		if count % many ~= part then continue end
		last, first = nil, seed == 0
		local from = os.clock()
		local fine, err = xpcall(run_test, function(e) return tostring(e) .. "\\n" .. debug.traceback() end, which, seed)
		print(string.format("@@ %d %d %.0f %s %s", which, seed, (os.clock() - from) * 1000, if fine then "ok" else "FAIL", name))
		if not fine then print("!! " .. err) end
		if not fine and last then for _, line in scenes_of(last) do print("~~ " .. line) end end
		if record then
			local lines = if last then lines_of(last) else {}
			for _, line in lines do print(line) end
			print(string.format("## %d %s", #lines, if last then "stage" else "none"))
		end
		if last then for _, a in asks do print("?? " .. why_then(last, a[1], a[2], a[3])) end end
	end
end`)
writeFileSync(out, parts.join("\n"))
