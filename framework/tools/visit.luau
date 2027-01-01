-- Three people let loose in a game, through the server's side of the engine and on the stand-in of roblox.luau. They ask for whatever there is,
-- go from prompt to prompt, die, leave and come back, and now and then the game gets new code. Nobody says what should come of it. What must
-- hold at any time: nothing breaks off, the game's tables say what the instances say, and what somebody keeps stands in their own box alone.
-- `NAME`: the game. It has been built.
local LONG = 600

-- keys and the stick do not come here. Where somebody aims stands in `aims`, by their number; and a prompt that somebody used comes in the next step.
local aims, has_used = {}, {}
made.Hands = {
	give = nothing, find = nothing, knows = nothing, let_aim = nothing, keys = function() return {} end,
	of = function(all, row)
		local hand = all.code.hand(row.id)
		if row.part then hand.at, hand.aim = row.part.Position, aims[row.id] or hand.aim end
		local prompt = has_used[row.id]
		has_used[row.id] = nil
		local id = prompt and prompt.Enabled ~= false and all:thing_of(prompt)
		if id then hand.used, hand.wants = id, prompt:GetAttribute("Asks") end
		return hand
	end,
}

--- The engine makes its own; the last ones are looked at here.
local side, saves
local Side, Saves, Key = need("Side"), need("Saves"), need("Key")
local new_side, new_saves = Side.new, Saves.new
local made_of
function Side.new(what, me) made_of, side = what, new_side(what, me); return side end
function Saves.new(...) saves = new_saves(...); return saves end

-- ------------------------------------------------------------ the place, from its text

local code = need("border")
local at_path = { Workspace = workspace, StarterPlayer = services.StarterPlayer, ReplicatedStorage = services.ReplicatedStorage }
local function part(name, class, at, parent)
	local p = Instance.new(class, name)
	p.CFrame = CFrame.lookAlong(at, Vector3.new(0, 0, -1))
	p.Parent = parent
	return p
end
--- What a procedural model has grown in Edit stands in it: a store of things, put away.
local function grow(node, model)
	local vals, out = {}, {}
	for _, kind in code.kinds() do
		if kind.tag ~= node.tags[1] then continue end
		for i, key in kind.keys do
			vals[i] = { tag = "Unset" }
			for _, val in node.vals do if val[1] == key.name then vals[i] = val[2] end end
		end
	end
	code.grow({ tag = node.tags[1], id = 0, path = node.path, vals = vals, of = 0 }, out)
	for n, rec in out do
		local one = Instance.new("Model", `{rec.tag}{n}`, model)
		one.PrimaryPart = part("Body", "Part", node.at, one)
		for _, kind in code.kinds() do
			for i, key in if kind.tag == rec.tag then kind.keys else {} do
				if not string.find(key.name, ":") and rec.vals[i].value ~= nil then one:SetAttribute(key.name, rec.vals[i].value) end
			end
		end
		tag(one, rec.tag)
	end
end
local function build(node)
	local above, i = at_path[string.match(node.path, "^(.*)%.") or ""], at_path[node.path]
	if not i and IS[node.class] and IS[node.class][1] == "BasePart" then
		-- a part that does not say where it stands is with the thing it belongs to
		local beside = node.at.Magnitude == 0 and above ~= workspace and above:IsA("PVInstance")
		i = part(node.name, node.class, if beside then above:GetPivot().Position else node.at, above)
	elseif not i then i = Instance.new(node.class, node.name, above) end
	at_path[node.path] = i
	if node.class == "Model" or node.class == "ProceduralModel" then i.PrimaryPart = part("Body", "Part", node.at, i) end
	for _, val in node.vals do
		local name, v = val[1], val[2].value
		if string.sub(name, 1, 1) == ":" then i[string.sub(name, 2)] = v elseif v ~= nil then i:SetAttribute(name, v) end
	end
	for _, name in node.tags do tag(i, name) end
	if node.class == "ProceduralModel" then grow(node, i) end
end
for _, node in code.nodes(need("game_places")[NAME]()) do build(node) end
local prompts = {}
for _, d in workspace:GetDescendants() do if d:IsA("ProximityPrompt") and d:GetAttribute("Asks") then table.insert(prompts, d) end end

-- ------------------------------------------------------------ the people

local function person(name, user)
	local p = Instance.new("Player", name)
	p.UserId = user
	Instance.new("PlayerGui", "PlayerGui", p)
	return p
end
local people = { person("Ada", 1), person("Ben", 2), person("Cleo", 3) }
--- A new figure instead of the last one.
local function stands_up(p)
	if p.Character then p.Character.Parent = nil end
	local figure = Instance.new("Model", p.Name, workspace)
	figure.PrimaryPart = part("HumanoidRootPart", "Part", Vector3.new(0, 3, 0), figure)
	part("Handle", "Part", Vector3.new(0, 5, 0), Instance.new("Accessory", "Hat", figure))
	figure.PrimaryPart.Anchored = false
	local human = Instance.new("Humanoid", "Humanoid", figure)
	human.Health, human.MaxHealth, human.WalkSpeed, human.JumpHeight, human.AutoRotate = 100, 100, 16, 7.2, true
	p.Character = figure
end
stands_up_again = stands_up
local function goes_to(p, at) if p.Character then p.Character.PrimaryPart.CFrame = CFrame.new(at.X + 2, at.Y, at.Z + 2) end end
local function run(long)
	for _ = 1, math.ceil(long * 60) do
		seconds += 1 / 60
		for _, step in steps do step(1 / 60) end
		wake()
		after.fire()
	end
end

-- ------------------------------------------------------------ what must hold

local wrong = {}
local function differs(row, i, key)
	-- what is put away stands far below, and the tables have where it would be
	if row.away and i >= row.kind.at and i < row.kind.here then return end
	local v, raw = row.kind.access[i].read(row, i), row.raw[i]
	if v ~= nil and v ~= raw then table.insert(wrong, `{row.path} says {key.name} = {v}, and the tables {raw}`) end
end
--- The tables themselves: what the last step left there, but for what moves, stands on the instance.
local function tables_say()
	local all = {}
	code.rows(side.world, all)
	for _, rec in all do
		local row = side.rows[rec.id]
		for i, key in row.kind.keys do
			local v = rec.vals[i].value
			if row.fresh or not row.on or v == nil or type(v) == "table" or (row.later and row.later[i] ~= nil) or row.waits[i] then continue end
			if v == v and v ~= row.raw[i] and not (key.name == "Here" and not row.part) then table.insert(wrong, `{rec.path} has {key.name} = {v}, and its instance {row.raw[i]}`) end
		end
	end
end
local function stands_alone(row, key)
	if key.seen == "all" or key.saved == 0 then return end
	local elsewhere = row.inst:GetAttribute(key.name) ~= nil or row.inst:FindFirstChild(key.name) or row.on and row.on:GetAttribute(key.name) ~= nil
	if elsewhere then table.insert(wrong, `everybody can read {key.name} of {row.path}`) end
	if row.box:GetAttribute(key.name) == nil and not row.box:FindFirstChild(key.name) then
		table.insert(wrong, `{key.name} of {row.path} is not in their box`)
	end
end
--- Whose each part is the engine has to know without looking for it in a step. And what people wear it touches only in a game that casts lines.
local function look_for_lines()
	local casts, known = code.casts(), 0
	for _, i in workspace:GetDescendants() do
		if not i:IsA("BasePart") then continue end
		local row, n = nil, 0
		for _, one in if casts then side.order else {} do
			local model = if one.tag == "Player" then one.inst.Character else one.inst
			local deep = #string.split(model:GetFullName(), ".")
			if one.kind.at > 0 and (i == model or i:IsDescendantOf(model)) and deep > n then row, n = one, deep end
		end
		if row then known += 1 end
		if side.parts[i] ~= row then table.insert(wrong, `{i:GetFullName()} belongs to {if row then row.path else "nobody"}, and a line says something else`) end
		if i:FindFirstAncestorWhichIsA("Accoutrement") then
			local worn = false
			for _, p in players do if p.Character and i:IsDescendantOf(p.Character) and p:GetAttribute("Playing") then worn = true end end
			if worn and (i.CanCollide == casts or i.CanQuery == casts) then table.insert(wrong, `{i:GetFullName()} has CanCollide {i.CanCollide}, and that the game casts lines is {casts}`) end
		end
	end
	for _ in side.parts do known -= 1 end
	if known ~= 0 then table.insert(wrong, `{-known} parts are remembered that are no longer there`) end
end
--- What has been in the trail at any time.
local noted = {}
--- Where everything stood a moment ago is there, in the order of the numbers, when somebody aims; and else nothing.
local function remembers()
	local steps = side.trail.steps
	if not side.aims then
		if #steps > 0 or script.Parent:GetAttribute("Clock") then table.insert(wrong, "nobody aims here, and it costs something") end
		return
	end
	local last = steps[#steps]
	if #steps < 15 or #steps > 30 or math.abs(last.at + side.dt - side.now) > 0.001 then table.insert(wrong, `{#steps} steps are remembered, the last of {last.at} at {side.now}`) end
	for n, id in last.ids do
		if n > 1 and last.ids[n - 1] >= id then table.insert(wrong, "what stood where is not in the order of the numbers") end
		noted[id] = true
		if side.rows[id] and not side.rows[id].part then table.insert(wrong, `{side.rows[id].path} stands nowhere and is remembered`) end
	end
	for n = 2, #steps do if steps[n].at <= steps[n - 1].at then table.insert(wrong, "the steps that are remembered are not in their order") end end
	if side.now - (script.Parent:GetAttribute("Clock") or -9) > 0.6 then table.insert(wrong, "no device is told how late it is") end
end
local function all_told()
	local all, out = {}, {}
	code.rows(side.world, all)
	for _, rec in all do
		for _, val in rec.vals do
			local v = val.value
			table.insert(out, if type(v) == "table" then `{v.X} {v.Y} {v.Z}` else tostring(v))
		end
	end
	return out
end
--- Whether an ask would go through is found by trying it on the things themselves. It leaves no trace, also where it stops in the middle: here
--- whenever it looks at the step for the first, second or a later time.
local turn, tries, broke = 0, 0, 0
local function try_asks()
	local all = code.asks()
	if #all == 0 or not side.step then return end
	local before = all_told()
	for _, p in players do
		if not side.id_of[p] then continue end
		turn += 1
		local ask, row = all[turn % #all + 1], side.order[turn % #side.order + 1]
		local hand, reads = code.hand(p.UserId), turn % 5
		local stands = if turn % 2 == 0 then row.part else side.rows[p.UserId].part
		if stands then hand.at, hand.used = stands.Position, if turn % 2 == 0 then row.id else 0 end
		local step = setmetatable({}, { __index = function(_, what)
			reads -= 1
			if reads == 0 then broke += 1; error("a mistake on purpose") end
			return side.step[what]
		end })
		tries += 1
		code.why(side.world, hand, ask, step, {})
		for i, now in all_told() do if now ~= before[i] then table.insert(wrong, `{ask} was only tried, and {before[i]} became {now}`) end end
	end
end
--- A device that has loaded nothing of the place yet knows how many things lie in each store.
local function far_away()
	local device = new_side({ code = code, rows = need("rows") }, people[1])
	device:look(false)
	local says, has = table.concat(code.stores(device.world), " "), table.concat(code.stores(side.world), " ")
	if says ~= has then table.insert(wrong, `the stores have {has}, and a device that is far away believes {says}`) end
end
--- What no device gets stands nowhere but in ServerStorage, and in the box of who looks into a pack.
local looked, moved, was_text = 0, 0, {}
local function stands_hidden(row, i, key)
	if row.kind.where[i] ~= "hide" then return end
	if row.inst:GetAttribute(key.name) ~= nil or row.on and row.on:GetAttribute(key.name) ~= nil then table.insert(wrong, `everybody can read {key.name} of {row.path}`) end
	if row.hide.Parent ~= services.ServerStorage:FindFirstChild(Side.HIDDEN) then table.insert(wrong, `{row.path} has no hidden box`) end
	if not key.long then return end
	local open = {}
	for _, user in code.lookers(row.raw[i]) do open[user] = true end
	for _, p in people do
		local box = p.PlayerGui:FindFirstChild(Side.BOX)
		local copy = box and box:FindFirstChild(tostring(row.id))
		local value = copy and copy:FindFirstChild(key.name)
		if value then looked += 1 end
		if box and value and (not open[p.UserId] or value.Value ~= row.raw[i]) or box and open[p.UserId] and not value then
			table.insert(wrong, `{p.Name} {if value then "still has" else "does not have"} {key.name} of {row.path}`)
		end
	end
end
--- The device of each person, as far as it only looks. It reads a pack that is open for them, and nothing of any other.
local devices = {}
local function sees_hidden(p)
	local mine = devices[p]
	if mine and mine.code ~= side.code then mine = nil end
	if not mine then
		mine = new_side(made_of, p)
		mine.code = side.code
		devices[p] = mine
		mine:find(function(row) mine:came(row) end)
	end
	-- it knows the others too, as they come and go
	for _, q in people do
		local id = side.id_of[q]
		if id and not mine.id_of[q] then mine:came(mine:enter(q, "Player", id)) elseif not id and mine.id_of[q] then mine:leave(q) end
	end
	mine:after()
	mine:look(false)
	for id, row in side.rows do
		for i, key in row.kind.keys do
			if row.kind.where[i] ~= "hide" then continue end
			local open = false
			if key.long then for _, user in code.lookers(row.raw[i]) do open = open or user == p.UserId end end
			local has = mine.rows[id] and mine.rows[id].raw[i]
			local due = if open then row.raw[i] else key.zero.value
			if has ~= due then table.insert(wrong, `the device of {p.Name} reads {has} as {key.name} of {row.path}, and not {due}`) end
		end
	end
end
--- All packs, and no thing in two of them.
local function packs()
	local all, whose = {}, {}
	for _, row in side.order do
		for i, key in row.kind.keys do
			if not (key.long and #key.card > 0) then continue end
			local text, n = row.raw[i] or "", 0
			for line in string.gmatch(text, "\n([^\n]+)") do
				local no = string.match(line, "^[^ ]+") :: string
				if whose[no] then table.insert(wrong, `the thing {no} is in {whose[no]} and in {row.path}`) end
				whose[no], n = row.path, n + 1
				table.insert(all, { no, row.id })
			end
			local id = `{row.id} {key.name}`
			if was_text[id] and was_text[id] ~= n then moved += 1 end
			was_text[id] = n
		end
	end
	return all
end
--- Searches go through whoever walks by a way, also before they have ever asked for one. Who sits in something is not on the way to a far place.
local function ways_hold(row)
	local human = row.tag == "Player" and row.inst.Character and row.inst.Character:FindFirstChild("Humanoid")
	local asked, landed = row.on and row.on:GetAttribute("LandingAsked"), row.on and row.on:GetAttribute("LandingLanded")
	if human and human.SeatPart and asked and asked > landed then table.insert(wrong, `{row.path} sits in {human.SeatPart:GetFullName()} and is on the way`) end
	local walks = false
	for _, key in row.kind.keys do if string.find(key.name, "Going$") and key.hidden then walks = true end end
	if not walks or not row.part then return end
	for _, p in row.inst:GetDescendants() do
		if p:IsA("BasePart") and p.CanCollide and not p:FindFirstChild("OwnWay") then table.insert(wrong, `a search does not go through {p:GetFullName()}`) end
	end
end
local function look()
	look_for_lines()
	if side.steps > 30 then remembers() end
	tables_say()
	far_away()
	try_asks()
	packs()
	for _, row in side.order do
		ways_hold(row)
		for i, key in row.kind.keys do
			differs(row, i, key)
			if row.tag == "Player" then stands_alone(row, key) end
			stands_hidden(row, i, key)
		end
	end
	for _, p in people do
		local boxes = 0
		for _, kid in p.PlayerGui:GetChildren() do if kid.Name == Side.BOX then boxes += 1 end end
		-- somebody who comes back at once waits until the save of their last visit is closed
		local is_in = table.find(players, p) and p:GetAttribute("Playing") == true
		if boxes ~= (if is_in then 1 else 0) then table.insert(wrong, `{p.Name} has {boxes} boxes`) end
		if not is_in then devices[p] = nil elseif #packs() > 0 then sees_hidden(p) end
	end
end

-- ------------------------------------------------------------ what they do

local did, doing = {}, {}
--- In a game with packs mostly with a thing of one of them behind it, and now and then with one that is too long or none at all. There they ask
--- a few times at once, as somebody does who stands at a crate. In any other game a few try to say what their ask is about, with a number that no
--- thing can have among them.
local function asks_once(p)
	local all, things = code.asks(), packs()
	local said = all[math.random(#all)] or "Nothing"
	if #things > 0 and math.random(4) > 1 then
		local one, to = things[math.random(#things)], math.random(20)
		said ..= ` {one[1]} {if math.random(3) > 1 then one[2] else side.order[math.random(#side.order)].id}`
		if to == 1 then said ..= string.rep(" ", 200) elseif to < 8 then said ..= ` {math.random(9)},{math.random(5)}{if to < 4 then ",t" else ""}` end
	end
	if not string.find(said, " ") and math.random(4) == 1 then said ..= ` x {if math.random(3) == 1 then "18446744073709551615" else side.order[math.random(#side.order)].id}` end
	script.Parent.Ask.OnServerEvent.fire(p, said)
end
function doing.asked(p) for _ = 1, if #packs() > 0 then 12 else 1 do asks_once(p) end end
function doing.used(p)
	if #prompts == 0 then return end
	local prompt = prompts[math.random(#prompts)]
	local row = side.rows[side:thing_of(prompt) or 0]
	if row and row.part then goes_to(p, row.part.Position) end
	run(0.05)
	has_used[p.UserId] = prompt
end
--- To any thing; what one can buy there, the next ask buys.
function doing.walked(p)
	local row = side.order[math.random(#side.order)]
	if row.part then goes_to(p, row.part.Position) end
end
function doing.died(p)
	local human = p.Character:FindFirstChild("Humanoid")
	human.Health, human.Sit = 0, false
	run(1)
	look()
	stands_up(p)
end
function doing.left(p)
	table.remove(players, table.find(players, p))
	if p.Character then p.Character.Humanoid.Sit = false; p.Character.Parent = nil end
	services.Players.PlayerRemoving.fire(p)
end
function doing.came(p)
	table.insert(players, p)
	p:SetAttribute("Playing", nil)
	stands_up(p)
	services.Players.PlayerAdded.fire(p)
end
doing["got new code"] = function() side:swap({ code = code, rows = need("rows") }) end
--- At any thing, as their picture of a tenth of a second ago shows it.
local function aims_about(p)
	local row = side.order[math.random(#side.order)]
	if not (side.aims and row.part and p.Character) then return end
	local way = row.part.Position - p.Character.PrimaryPart.Position
	if way.Magnitude > 0 then aims[p.UserId] = way * (1.1 / way.Magnitude) end
end
--- How likely each is, in a hundred.
local LIKELY = { asked = 35, used = 30, walked = 25, died = 4, left = 4, ["got new code"] = 2 }
local function something()
	local n = math.random(100)
	for what, share in LIKELY do
		n -= share
		if n <= 0 then return what end
	end
	return "asked"
end

-- ------------------------------------------------------------ the visit

math.randomseed(1)
need("init").start()
for _, p in people do doing.came(p) end
--- What nobody does here by chance: the clock goes back, a thing that runs is suddenly far away, and somebody sits in what has a seat.
if side.aims then
	run(3)
	seconds -= 0.1
	run(0.05)
	remembers()
	run(1)
	local function since(row)
		local last = side.trail.steps[#side.trail.steps]
		return last.at - last.since[table.find(last.ids, row.id)]
	end
	for _, row in side.order do
		if row.tag == "Player" or not row.part or row.away or row.kind.near > 0 then continue end
		if since(row) < 0.5 then table.insert(wrong, `{row.path} stood here all the time, and is remembered for {since(row)} seconds`) end
		local at = row.part.CFrame
		row.part.CFrame = CFrame.new(at.Position.X + 60, at.Position.Y, at.Position.Z)
		run(0.1)
		if since(row) > 0.11 then table.insert(wrong, `{row.path} is suddenly far away, and is remembered as if it had gone there`) end
		row.part.CFrame = at
		for _, seat in row.kind.seats do
			local human = people[1].Character.Humanoid
			Key.child_of(row, seat.k, string.match(row.kind.keys[seat.k].name, "^(.*):"), "Seat"):Sit(human)
			run(0.1)
			local riders = side.trail.riders
			if #riders ~= 1 or riders[1][1] ~= 1 or riders[1][2] ~= row.id then table.insert(wrong, `Ada sits in {row.path}, and that is not remembered`) end
			human.Sit = false
			run(0.1)
			if #side.trail.riders > 0 then table.insert(wrong, `Ada got out of {row.path}, and is remembered in it`) end
		end
	end
end
while seconds < LONG and #wrong == 0 do
	-- a few steps at least: a new figure is known after one
	run(0.1 + math.random())
	look()
	local p = people[math.random(#people)]
	local what = if table.find(players, p) then something() else "came"
	did[what] = (did[what] or 0) + 1
	aims_about(p)
	doing[what](p)
end
run(10)
for _, row in if side.aims then side.order else {} do
	if row.part and not row.away and row.kind.at > 0 and row.kind.near == 0 and not noted[row.id] then table.insert(wrong, `where {row.path} stood is never remembered`) end
end
--- A screen with more buttons than a list mostly has: whoever looks at it soon reads of each whether it can be pressed, and then again and again.
local function greys(p)
	local page, all, asks = Instance.new("ScreenGui", "Page"), {}, code.asks()
	page.Enabled = true
	if #asks == 0 then return end
	for n = 1, 120 do
		local b = Instance.new("TextButton", "Go", page)
		b.Text, b.BackgroundTransparency, b.Visible = "Go", 0, true
		b:SetAttribute("Asks", asks[n % #asks + 1])
		table.insert(all, b)
	end
	page.Parent = p.PlayerGui
	local look = need("Look").new(setmetatable({ me = p }, { __index = side }), nothing)
	for _ = 1, 2 do
		for _, b in all do b.Interactable = nil end
		for _ = 1, 30 do
			seconds += 1 / 60
			local hand = code.hand(p.UserId)
			if p.Character then hand.at = p.Character.PrimaryPart.Position end
			look:frame({ now = side.now, dt = 1 / 60, started = 0, hands = { all = { hand }, keys = {}, prompts = {} }, server = "", stands = side.stands, trail = side.trail })
		end
		local left = 0
		for _, b in all do if b.Interactable == nil then left += 1 end end
		if left > 0 then table.insert(wrong, `{left} of {#all} buttons in sight have no answer after half a second`) end
	end
	page.Parent = nil
end
if players[1] then greys(players[1]) end
for _, p in players do if not p:GetAttribute("Playing") then table.insert(wrong, `{p.Name} never came in`) end end
for text in said do
	for _, bad in { "^ERROR", " broke off: ", " did not come in: " } do if string.find(text, bad) then table.insert(wrong, text) end end
end

local deeds = {}
for what, n in did do table.insert(deeds, `{what} {n}`) end
table.sort(deeds)
tell(`{NAME}: {math.round(seconds / 60)} minutes with three people, {side.steps} steps{if side.cost.lines > 0 then `, {side.cost.lines} lines` else ""}. They {table.concat(deeds, ", ")}.`)
tell(`An ask was tried {tries} times and stopped in the middle {broke} times.`)
for text, n in said do tell(`said {n} times: {text}`) end
for _, text in wrong do tell("WRONG: " .. text) end
if #wrong > 0 then error("something is wrong", 0) end
if #packs() > 0 then tell(`packs: something came or went {moved} times, and a copy of an open one was looked at {looked} times`) end
tell("nothing went wrong")
