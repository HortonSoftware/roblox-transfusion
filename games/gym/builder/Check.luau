-- Looks at what was built and says in plain words what is wrong. It changes nothing.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local WANTED = require(script.Parent.Gym)

local PARTS, BODY_PARTS, LIGHTS, SHADOWS = 2000, 320, 24, 4
local NEAR = 0.06 -- studs; what is closer than this touches
local FLUSH = 0.012 -- two faces closer than this flicker
local LARGE = 1 -- square studs of two such faces that are worth a word
local BODIES = { "Mech", "Kaiju" } -- what is made of limbs; its pieces go into each other
-- The game finds these by name and class anywhere in a thing.
local FIELDS = { Seat = "Seat", Lamp = "SpotLight", Motor = "AudioPlayer", Hinge = "HingeConstraint", Sign = "TextLabel", Prompt = "ProximityPrompt" }
-- Nothing solid may stand here: { what for, from, to }.
local FREE = {
	{ "the way of the mech", Vector3.new(-6, 0.1, -43), Vector3.new(6, 14, -8) },
	{ "the way through the door", Vector3.new(89, 0.1, -46), Vector3.new(111, 13.4, -12) },
	{ "the place of the kaiju", Vector3.new(-12, 0.1, -92), Vector3.new(12, 16, -48) },
	{ "the place in front of the terminal", Vector3.new(-106, 0.1, -28), Vector3.new(-94, 8, -10) },
	{ "the place in front of the desk", Vector3.new(34, 0.1, -20.5), Vector3.new(38, 8, -17) },
	{ "the place where one comes in", Vector3.new(8, 0.5, -15), Vector3.new(22, 10, -1) },
}

-- ---------------------------------------------------------------- what the game asks for

local function words(line: string): { string }
	local out, word, quoted = {}, "", false
	for c in string.gmatch(line .. " ", ".") do
		if c == '"' then quoted = not quoted end
		if c == " " and not quoted then
			if word ~= "" then table.insert(out, word) end
			word = ""
		else
			word ..= c
		end
	end
	return out
end
local function value(text: string): any
	if text == "true" then return true elseif text == "false" then return false end
	if string.sub(text, 1, 1) == '"' then return string.sub(text, 2, -2) end
	local x, y, z = string.match(text, "^([^,]+),([^,]+),([^,]+)$")
	if x then return Vector3.new(tonumber(x), tonumber(y), tonumber(z)) end
	return tonumber(text)
end
local function same(is: any, want: any): boolean
	if typeof(is) == "EnumItem" then return is.Name == want end
	if typeof(is) == "Vector3" and typeof(want) == "Vector3" then return (is - want).Magnitude < 0.01 end
	return is == want
end

-- What belongs to a thing may stand anywhere inside it. A limb of its body may have the same name, so the class counts.
local function inside(parent: Instance, name: string, class: string?): Instance?
	if #CollectionService:GetTags(parent) == 0 then return parent:FindFirstChild(name) end
	for _, it in parent:GetDescendants() do
		if it.Name == name and (not class or it.ClassName == class) then return it end
	end
	return nil
end
local function wanted(problems)
	local above: { any } = {}
	for line in string.gmatch(WANTED, "[^\n]+") do
		local bare = string.match(line, "^%s*(.-)%s*$") :: string
		if bare == "" then continue end
		local depth = (#line - #(string.match(line, "^%s*(.*)$") :: string)) // 2
		local all = words(bare)
		local name = all[1]
		local class = if all[2] and not string.find(all[2], "=") then all[2] else nil
		local it
		if depth == 0 then
			it = game:GetService(name)
		else
			local parent = above[depth]
			it = parent and inside(parent, name, class)
			if parent and not it then table.insert(problems, `{parent:GetFullName()} lacks {name} ({class})`) end
		end
		above[depth + 1] = it
		if not it then continue end
		local path = it:GetFullName()
		if class and it.ClassName ~= class then table.insert(problems, `{path} is a {it.ClassName}, not a {class}`) end
		for i = if class then 3 else 2, #all do
			local word = all[i]
			if string.sub(word, 1, 1) == "#" then
				if not CollectionService:HasTag(it, string.sub(word, 2)) then table.insert(problems, `{path} lacks the tag {string.sub(word, 2)}`) end
			elseif string.sub(word, 1, 1) == "@" then
				local part = if it:IsA("Model") then it.PrimaryPart else it
				local want = value(string.sub(word, 2))
				-- The pad one comes in on lies on the floor; everything else is measured by its middle.
				if part and it:IsA("SpawnLocation") then want = Vector3.new(want.X, part.Position.Y, want.Z) end
				if not part then table.insert(problems, `{path} has no PrimaryPart`)
				elseif not same(part.Position, want) then table.insert(problems, `{path} stands at {part.Position}, not at {want}`) end
			else
				local key, text = string.match(word, "^([^=]+)=(.*)$")
				local want = value(text :: string)
				local ok, is = pcall(function()
					-- A model has no Orientation of its own: how it is turned is how its PrimaryPart is turned.
					if key == ":Orientation" and it:IsA("Model") then return it.PrimaryPart.Orientation end
					return if string.sub(key :: string, 1, 1) == ":" then it[string.sub(key :: string, 2)] else it:GetAttribute(key)
				end)
				if not ok or not same(is, want) then table.insert(problems, `{path}: {key} is {if ok then tostring(is) else "not there"}, not {text}`) end
			end
		end
	end
end

-- ---------------------------------------------------------------- how it hangs together

-- How high the lowest point of a part is.
local function lowest(part: BasePart): number
	local up, half = part.CFrame:VectorToObjectSpace(Vector3.yAxis):Abs(), part.Size / 2
	if part:FindFirstChildOfClass("SpecialMesh") or part:IsA("Part") and part.Shape == Enum.PartType.Ball then
		return part.Position.Y - (up * half).Magnitude
	elseif part:IsA("Part") and part.Shape == Enum.PartType.Cylinder then
		return part.Position.Y - up.X * half.X - math.sqrt(math.max(0, 1 - up.X ^ 2)) * half.Y
	end
	return part.Position.Y - up:Dot(half)
end
-- A body stands on the floor; a corner of a stone may be pressed into it.
local function body(problems, model: Model, all: { Instance })
	local parts, low = 0, math.huge
	for _, it in all do
		if not it:IsA("BasePart") then continue end
		parts += 1
		if it.Transparency < 1 then low = math.min(low, lowest(it)) end
	end
	if parts > BODY_PARTS then table.insert(problems, `{model:GetFullName()} has {parts} parts, and {BODY_PARTS} are the limit`) end
	if low < -0.5 or low > 0.1 then table.insert(problems, `{model:GetFullName()} stands with its lowest piece at y = {math.round(low * 100) / 100}`) end
end

local function things(problems)
	for _, tag in { "Mech", "Kaiju", "Door", "Terminal", "Desk", "Exhibit" } do
		for _, model in CollectionService:GetTagged(tag) do
			local path, root = model:GetFullName(), model.PrimaryPart
			if not root or root.Name ~= "Root" then
				table.insert(problems, `{path}: its PrimaryPart has to be a part called Root`)
				continue
			end
			if math.abs(root.Position.Y - 3) > 0.001 or root.Size.Y ~= 6 then
				table.insert(problems, `{path}.Root: its middle is at y = {root.Position.Y} and it is {root.Size.Y} tall; it has to be 3 and 6`)
			end
			if tag == "Exhibit" then continue end
			local all = model:GetDescendants()
			for field, class in FIELDS do
				local n = 0
				for _, it in all do
					if it.Name == field and it:IsA(class) then n += 1 end
				end
				if n > 1 then table.insert(problems, `{path}: {n} things in it are called {field}; the game takes the first one`) end
			end
			if table.find(BODIES, tag) then body(problems, model, all) end
		end
	end
end

local function loose(problems, parts)
	local on: { [Instance]: BasePart } = {}
	for _, part in parts do
		for _, it in part:GetChildren() do
			if it:IsA("WeldConstraint") and it.Part0 and it.Part1 then on[it.Part1] = it.Part0 end
			if (it:IsA("HingeConstraint") or it:IsA("AnimationConstraint")) and it.Attachment0 and it.Attachment1 then
				on[it.Attachment1.Parent :: Instance] = it.Attachment0.Parent :: BasePart
			end
		end
	end
	local function stands(part: BasePart?): boolean
		for _ = 1, 20 do
			local model = part and part:FindFirstAncestorOfClass("Model")
			if not part or part.Anchored or model and model.PrimaryPart == part then return part ~= nil end
			part = on[part]
		end
		return false
	end
	for _, part in parts do
		if part.Anchored then continue end
		if not stands(part) then table.insert(problems, `{part:GetFullName()} is loose: nothing that it hangs on stands fast`) end
		if on[part] and part.Name ~= "Leaf" and (part.CanCollide or part.CanTouch or part.CanQuery or not part.Massless) then
			table.insert(problems, `{part:GetFullName()} hangs on something and still touches or weighs something`)
		end
	end
end

-- ---------------------------------------------------------------- how it stands

type Shape = { part: BasePart, at: Vector3, axes: { Vector3 }, half: { number }, low: Vector3, high: Vector3, round: boolean }

local function shape(part: BasePart): Shape
	local cf, h = part.CFrame, part.Size / 2
	local x, y, z = cf.XVector, cf.YVector, cf.ZVector
	local reach = Vector3.new(
		math.abs(x.X) * h.X + math.abs(y.X) * h.Y + math.abs(z.X) * h.Z,
		math.abs(x.Y) * h.X + math.abs(y.Y) * h.Y + math.abs(z.Y) * h.Z,
		math.abs(x.Z) * h.X + math.abs(y.Z) * h.Y + math.abs(z.Z) * h.Z
	)
	local round = part:FindFirstChildOfClass("SpecialMesh") ~= nil or part:IsA("Part") and part.Shape ~= Enum.PartType.Block
	return { part = part, at = cf.Position, axes = { x, y, z }, half = { h.X, h.Y, h.Z }, low = cf.Position - reach, high = cf.Position + reach,
		round = round }
end
local function boxesMeet(p: Shape, q: Shape, by: number): boolean
	return p.low.X - by <= q.high.X and q.low.X - by <= p.high.X
		and p.low.Y - by <= q.high.Y and q.low.Y - by <= p.high.Y
		and p.low.Z - by <= q.high.Z and q.low.Z - by <= p.high.Z
end
-- Two turned boxes are apart when some direction has a gap between them.
local function meet(p: Shape, q: Shape, by: number): boolean
	if not boxesMeet(p, q, by) then return false end
	local d = q.at - p.at
	local function gap(axis: Vector3): boolean
		local r = 0
		for i = 1, 3 do
			r += math.abs(p.axes[i]:Dot(axis)) * p.half[i] + math.abs(q.axes[i]:Dot(axis)) * q.half[i]
		end
		return math.abs(d:Dot(axis)) > r + by
	end
	for i = 1, 3 do
		if gap(p.axes[i]) or gap(q.axes[i]) then return false end
	end
	for i = 1, 3 do
		for j = 1, 3 do
			local axis = p.axes[i]:Cross(q.axes[j])
			if axis.Magnitude > 0.01 and gap(axis.Unit) then return false end
		end
	end
	return true
end

-- Every pair whose boxes meet, found by going from west to east.
local function pairsOf(shapes: { Shape }, by: number, f: (number, number) -> ())
	local order = table.create(#shapes)
	for i = 1, #shapes do order[i] = i end
	table.sort(order, function(i, j) return shapes[i].low.X < shapes[j].low.X end)
	for n, i in order do
		for m = n + 1, #order do
			local j = order[m]
			if shapes[j].low.X - by > shapes[i].high.X then break end
			if boxesMeet(shapes[i], shapes[j], by) then f(i, j) end
		end
	end
end

local function in_body(part: Instance): boolean
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		for _, tag in BODIES do
			if model:HasTag(tag) then return true end
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end
local function standing(problems, all: { Shape })
	local shapes = {}
	for _, one in all do
		if not in_body(one.part) then table.insert(shapes, one) end
	end
	local next, queue, held = {}, {}, {}
	for i, one in shapes do
		next[i] = {}
		if one.part.Name == "Floor" or one.part.Name == "WallNorth" or one.part.Name == "WallSouth" then
			held[i] = true
			table.insert(queue, i)
		end
	end
	pairsOf(shapes, NEAR, function(i, j)
		if meet(shapes[i], shapes[j], NEAR) then
			table.insert(next[i], j)
			table.insert(next[j], i)
		end
	end)
	while #queue > 0 do
		for _, j in next[table.remove(queue) :: number] do
			if not held[j] then
				held[j] = true
				table.insert(queue, j)
			end
		end
	end
	for i, one in shapes do
		local name = one.part:GetFullName()
		if not held[i] then table.insert(problems, `{name} floats: nothing joins it to the floor`) end
		if one.low.Y < -0.02 and not string.find(name, "%.Ground%.") and not string.find(name, "%.Wall[NS]o[ru]th$") then
			table.insert(problems, `{name} is sunk into the floor by {math.round(-one.low.Y * 100) / 100}`)
		end
	end
end

-- The flat faces of a part: middle, outward direction, and its two edges with half their lengths.
local function faces(s: Shape): { any }
	local out = {}
	if s.round then return out end
	local wedge = s.part:IsA("WedgePart")
	for i = 1, 3 do
		local j, k = i % 3 + 1, (i + 1) % 3 + 1
		for sign = -1, 1, 2 do
			-- A wedge has no top and no front.
			if wedge and (i == 2 and sign == 1 or i == 3 and sign == -1) then continue end
			table.insert(out,
				{ at = s.at + s.axes[i] * (s.half[i] * sign), out = s.axes[i] * sign, u = s.axes[j], a = s.half[j], v = s.axes[k], b = s.half[k] })
		end
	end
	return out
end
local function flicker(problems, shapes: { Shape })
	local all = {}
	for i, one in shapes do all[i] = if one.part.Transparency < 1 then faces(one) else {} end
	-- A face that lies against something else is seen by nobody.
	local function covered(p: Vector3): boolean
		for _, s in shapes do
			if s.part.Transparency > 0 or s.round then continue end
			local d = p - s.at
			if math.abs(d:Dot(s.axes[1])) < s.half[1] and math.abs(d:Dot(s.axes[2])) < s.half[2] and math.abs(d:Dot(s.axes[3])) < s.half[3] then
				return true
			end
		end
		return false
	end
	pairsOf(shapes, FLUSH, function(i, j)
		for _, f in all[i] do
			-- Nobody sees what lies on the floor from below.
			if f.out.Y < -0.99 and f.at.Y < 0.02 then continue end
			for _, g in all[j] do
				if f.out:Dot(g.out) < 0.9999 or math.abs((g.at - f.at):Dot(f.out)) > FLUSH then continue end
				local d = g.at - f.at
				local ru = math.abs(g.u:Dot(f.u)) * g.a + math.abs(g.v:Dot(f.u)) * g.b
				local rv = math.abs(g.u:Dot(f.v)) * g.a + math.abs(g.v:Dot(f.v)) * g.b
				local u0, u1 = math.max(-f.a, d:Dot(f.u) - ru), math.min(f.a, d:Dot(f.u) + ru)
				local v0, v1 = math.max(-f.b, d:Dot(f.v) - rv), math.min(f.b, d:Dot(f.v) + rv)
				local across, along = u1 - u0, v1 - v0
				if across > 0 and along > 0 and across * along >= LARGE and not covered(f.at + f.u * ((u0 + u1) / 2) + f.v * ((v0 + v1) / 2) + f.out * 0.02) then
					local one, two, size = shapes[i].part:GetFullName(), shapes[j].part.Name, math.round(across * along * 10) / 10
					table.insert(problems, `{one} and {two} have a face in one plane and flicker ({size} square studs)`)
				end
			end
		end
	end)
end

local function free(problems, parts)
	for _, room in FREE do
		local size = room[3] - room[2]
		local box = { at = (room[2] + room[3]) / 2, axes = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis },
			half = { size.X / 2, size.Y / 2, size.Z / 2 }, low = room[2], high = room[3] }
		for _, part in parts do
			if part.CanCollide and part.Anchored and part.Name ~= "Root" and meet(shape(part), box :: any, -0.01) then
				table.insert(problems, `{part:GetFullName()} stands in {room[1]}`)
			end
		end
	end
end

-- `roots`: everything the builder made.
return function(roots: { Instance }): { string }
	local problems: { string } = {}
	wanted(problems)
	things(problems)
	local parts, seen, lights, shadows = {}, {}, 0, 0
	local function take(it)
		if it:IsA("BasePart") then
			table.insert(parts, it)
			if it.Transparency < 1 or it.Name == "Floor" then table.insert(seen, shape(it)) end
		elseif it:IsA("Light") then
			lights += 1
			if it.Shadows then shadows += 1 end
		end
	end
	for _, root in roots do
		take(root)
		for _, it in root:GetDescendants() do take(it) end
	end
	if #parts >= PARTS then table.insert(problems, `{#parts} parts, and {PARTS} are the limit`) end
	if lights > LIGHTS or shadows > SHADOWS then
		table.insert(problems, `{lights} lights, {shadows} of them with shadows; {LIGHTS} and {SHADOWS} are the limit`)
	end
	loose(problems, parts)
	standing(problems, seen)
	flicker(problems, seen)
	free(problems, parts)
	-- What a new place brings with it: the project files make both unseen and without use.
	local plate, spawner = workspace:FindFirstChild("Baseplate"), workspace:FindFirstChild("SpawnLocation")
	if plate and (plate.Transparency < 1 or plate.CanCollide) then table.insert(problems, "Workspace.Baseplate lies in the floor of the hall") end
	if spawner and spawner.Enabled then table.insert(problems, "Workspace.SpawnLocation is a second place to come in") end
	if Lighting.GlobalShadows == false then table.insert(problems, "Lighting.GlobalShadows is off, so the hall looks flat") end
	return problems
end
