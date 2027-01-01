-- `blood run -- build GAME` plays this once in plain Luau: it asks the printed game what the engine's side has to know, and says it as JSON.
-- The build puts in front of it all printed files as one, with `need`, a `Vector3`, which plain Luau has not, and `NAME`, the game's name, and `OTHERS`, its other places.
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

-- A field may be called `until` or `task`, which mean something in Luau: there the compiler puts a line behind it, as `field_name` in compiler/luau/pats.blood.
local WORDS = {}
for word in string.gmatch([[and break do else elseif end false for function if in local nil not or repeat return then true until while
	utf8 own assert type typeof export continue self script task coroutine buffer vector]], "%w+") do WORDS[word] = true end
local function printed(field) return (string.gsub(field, "[^.]+", function(part) return if WORDS[part] then part .. "_" else part end)) end

-- One of each kind as it is when nobody has said anything about it.
local kinds, world = code.kinds(), code.new_place()
for i, k in kinds do
	code.load(world, { tag = k.tag, id = i, path = k.tag, vals = k.blank, of = 0 }, true)
	for _, key in k.keys do key.field = printed(key.field) end
	k.row = if k.one then world[k.field] else world[k.field].its[1]
end

-- A name that carries another is a table in the printed game. `name_of` in command/sides.blood makes one word of it, and whoever writes a `Cell` by
-- hand may make another text of it. So each name of the list is taken in and read off again, and the fast way is for those alone that come out right.
local function name_of(v)
	if type(v) == "string" then return v end
	for k, more in v do if k ~= "tag" then return v.tag .. name_of(more) end end
	return v.tag
end
local function stands_in(k, i, word)
	local other, vals = code.new_place(), table.clone(k.blank)
	vals[i] = { tag = "Text", value = word }
	code.load(other, { tag = k.tag, id = 1, path = k.tag, vals = vals, of = 0 }, true)
	local at = if k.one then other[k.field] else other[k.field].its[1]
	for part in string.gmatch(k.keys[i].field, "[^.]+") do at = at[part] end
	return at
end
local function joins(k, i)
	local key = k.keys[i]
	if #key.words == 0 or key.many or key.counts then return false end
	local carries = false
	for _, word in key.words do
		local fine, same = pcall(function()
			local v = stands_in(k, i, word)
			carries = carries or type(v) == "table"
			return name_of(v) == word
		end)
		if not fine or not same then return false end
	end
	return carries
end
for _, k in kinds do for i, key in k.keys do key.joins = joins(k, i) end end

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
if by_gate and by_gate.PLACED then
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
-- What does not fit begins with the path of an instance. Of one that gate wrote, the line in its file stands before it.
local function misfits_of(whole, file, by_gate)
	local out, placed = code.misfit(whole), if by_gate then code.nodes(by_gate) else {}
	for i, why in out do
		local at, letters = nil, 0
		for _, n in placed do
			local size = #n.path
			if size > letters and string.sub(why, 1, size) == n.path and string.find(why, "^[: ]", size + 1) then at, letters = n.line, size end
		end
		if at then out[i] = `{file}:{at}: {why}` end
	end
	return out
end
local misfits = misfits_of(text, "place.txt", by_gate and by_gate.PLACED)
-- All places run the same code. What nobody asks for in one of them is well when somebody does in another.
local ASKS, unasked = "^nothing in the place asks for ", {}
for _, why in misfits do unasked[why] = 1 end
for _, other in OTHERS do
	local file = `place_{other}.txt`
	for _, why in misfits_of(places[other](), file, by_gate and by_gate["PLACED_" .. string.upper(other)]) do
		if string.find(why, ASKS) then unasked[why] = (unasked[why] or 0) + 1 else table.insert(misfits, if string.sub(why, 1, #file) == file then why else `{file}: {why}`) end
	end
end
for i = #misfits, 1, -1 do
	if string.find(misfits[i], ASKS) and unasked[misfits[i]] <= #OTHERS then table.remove(misfits, i) end
end
print("@@" .. json({ kinds = kinds, nodes = code.nodes(by_hand), misfits = misfits, hint = code.hint(text), grown = if next(grown) then grown else nil }))
