-- `blood run -- build GAME` plays this once in plain Luau: it asks the printed game what the engine's side has to know, and says it as JSON.
-- The build puts in front of it all printed files as one, with `need`, a `Vector3`, which plain Luau has not, and `NAME`, the game's name.
local code, places = need("border"), need("game_places")

-- A number as short as it can be. JSON knows neither NaN nor infinity.
local function number(v)
	if v ~= v or math.abs(v) == math.huge then return "null" end
	-- `+ 0`, for -0 is 0
	return (string.gsub(tostring(v + 0), "e([+-])0", "e%1"))
end
-- A `Vector3` holds nine digits at most; what stands behind them says nothing.
local function digits(v) return number(tonumber(string.format("%.9g", v))) end
local function json(v)
	local t = type(v)
	if t == "string" then return '"' .. string.gsub(v, '[%c"\\]', function(c) return string.format("\\u%04x", string.byte(c)) end) .. '"'
	elseif t == "number" then return number(v)
	elseif t == "boolean" then return tostring(v)
	elseif t == "vector" then return `\{"vector":[{digits(v.x)},{digits(v.y)},{digits(v.z)}]}`
	elseif t ~= "table" then return "null" end
	local out = {}
	if #v > 0 or next(v) == nil then
		for i, x in v do out[i] = json(x) end
		return "[" .. table.concat(out, ",") .. "]"
	end
	for k, x in v do table.insert(out, json(tostring(k)) .. ":" .. json(x)) end
	return "{" .. table.concat(out, ",") .. "}"
end

-- One of each kind as it is when nobody has said anything about it.
local kinds, world = code.kinds(), code.new_place()
for i, k in kinds do
	code.load(world, { tag = k.tag, id = i, path = k.tag, vals = k.blank, of = 0 }, true)
	k.row = if k.one then world[k.field] else world[k.field].its[1]
end

-- What a nest in the place grows, for the builder of the plain one.
local function grows(k, n)
	local vals = table.clone(k.blank)
	for i, key in k.keys do
		if key.name == ":Position" then vals[i] = { tag = "Spot", value = n.at } end
		for _, v in n.vals do if v[1] == key.name then vals[i] = v[2] end end
	end
	local all, out = {}, {}
	code.grow({ tag = k.tag, id = 1, path = n.path, vals = vals, of = 0 }, all)
	for i, rec in all do
		local one = { tag = rec.tag, here = true }
		for _, kind in kinds do
			if kind.tag ~= rec.tag then continue end
			for j, key in kind.keys do
				if key.name == ":Position" then one.at = rec.vals[j].value elseif key.name == "Here" then one.here = rec.vals[j].value end
			end
		end
		out[i] = one
	end
	return out
end
local text = places[NAME]()
-- What gate wrote of the place, it also delivers: the build makes only what stands beside that.
local by_gate = make["game_placed"] and need("game_placed")
local by_hand = text
if by_gate then
	local from, to = string.find(text, by_gate.PLACED, 1, true)
	if from then by_hand = string.sub(text, 1, from - 1) .. string.sub(text, to + 1) end
end
local grown = {}
for _, n in code.nodes(by_hand) do
	for _, k in kinds do
		if n.tags[1] ~= k.tag then continue end
		local out = grows(k, n)
		if #out > 0 then grown[n.path] = out end
	end
end
-- What does not fit begins with the path of an instance. Of one that gate wrote, the line in place.txt stands before it.
local misfits, placed = code.misfit(text), if by_gate then code.nodes(by_gate.PLACED) else {}
for i, why in misfits do
	local at, letters = nil, 0
	for _, n in placed do
		local size = #n.path
		if size > letters and string.sub(why, 1, size) == n.path and string.find(why, "^[: ]", size + 1) then at, letters = n.line, size end
	end
	if at then misfits[i] = `place.txt:{at}: {why}` end
end
print("@@" .. json({ kinds = kinds, nodes = code.nodes(by_hand), misfits = misfits, grown = if next(grown) then grown else nil }))
