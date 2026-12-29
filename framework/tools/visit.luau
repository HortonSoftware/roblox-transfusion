-- Three people let loose in a game, through the server's side of the engine and on the stand-in of roblox.luau. They ask for whatever there is,
-- go from prompt to prompt, die, leave and come back, and now and then the game gets new code. Nobody says what should come of it. What must
-- hold at any time: nothing breaks off, the game's tables say what the instances say, and what somebody keeps stands in their own box alone.
-- `NAME`: the game. It has been built.
local LONG = 600

-- keys and the stick do not come here
made.Hands = {
	give = nothing, find = nothing, knows = nothing, keys = function() return {} end,
	of = function(all, row)
		local hand = all.code.hand(row.id)
		if row.part then hand.at = row.part.Position end
		return hand
	end,
}

--- The engine makes its own; the last ones are looked at here.
local side, saves
local Side, Saves = need("Side"), need("Saves")
local new_side, new_saves = Side.new, Saves.new
function Side.new(...) side = new_side(...); return side end
function Saves.new(...) saves = new_saves(...); return saves end

-- ------------------------------------------------------------ the place, from its text

local code = need("border")
local at_path = { Workspace = workspace, StarterPlayer = services.StarterPlayer }
local function part(name, class, at, parent)
	local p = Instance.new(class, name)
	p.CFrame = CFrame.lookAlong(at, Vector3.new(0, 0, -1))
	p.Parent = parent
	return p
end
local function build(node)
	local above, i = at_path[string.match(node.path, "^(.*)%.") or ""], at_path[node.path]
	if not i and IS[node.class] and IS[node.class][1] == "BasePart" then
		-- a part that does not say where it stands is with the thing it belongs to
		local beside = node.at.Magnitude == 0 and above ~= workspace and above:IsA("PVInstance")
		i = part(node.name, node.class, if beside then above:GetPivot().Position else node.at, above)
	elseif not i then i = Instance.new(node.class, node.name, above) end
	at_path[node.path] = i
	if node.class == "Model" then i.PrimaryPart = part("Body", "Part", node.at, i) end
	for _, val in node.vals do
		local name, v = val[1], val[2].value
		if string.sub(name, 1, 1) == ":" then i[string.sub(name, 2)] = v elseif v ~= nil then i:SetAttribute(name, v) end
	end
	for _, name in node.tags do tag(i, name) end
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
	local human = Instance.new("Humanoid", "Humanoid", figure)
	human.Health, human.MaxHealth, human.WalkSpeed, human.JumpHeight, human.AutoRotate = 100, 100, 16, 7.2, true
	p.Character = figure
end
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
	local v, raw = row.kind.access[i].read(row, i), row.raw[i]
	if v ~= nil and v ~= raw then table.insert(wrong, `{row.path} says {key.name} = {v}, and the tables {raw}`) end
end
local function stands_alone(row, key)
	if key.seen == "all" or key.saved == 0 then return end
	local elsewhere = row.inst:GetAttribute(key.name) ~= nil or row.inst:FindFirstChild(key.name) or row.on and row.on:GetAttribute(key.name) ~= nil
	if elsewhere then table.insert(wrong, `everybody can read {key.name} of {row.path}`) end
	if row.box:GetAttribute(key.name) == nil and not row.box:FindFirstChild(key.name) then
		table.insert(wrong, `{key.name} of {row.path} is not in their box`)
	end
end
local function look()
	for _, row in side.order do
		for i, key in row.kind.keys do
			differs(row, i, key)
			if row.tag == "Player" then stands_alone(row, key) end
		end
	end
	for _, p in people do
		local boxes = 0
		for _, kid in p.PlayerGui:GetChildren() do if kid.Name == Side.BOX then boxes += 1 end end
		-- somebody who comes back at once waits until the save of their last visit is closed
		local is_in = table.find(players, p) and p:GetAttribute("Playing") == true
		if boxes ~= (if is_in then 1 else 0) then table.insert(wrong, `{p.Name} has {boxes} boxes`) end
	end
end

-- ------------------------------------------------------------ what they do

local did, doing = {}, {}
function doing.asked(p) local all = code.asks(); script.Parent.Ask.OnServerEvent.fire(p, all[math.random(#all)] or "Nothing") end
function doing.used(p)
	if #prompts == 0 then return end
	local prompt = prompts[math.random(#prompts)]
	local row = side.rows[side:thing_of(prompt) or 0]
	if row and row.part then goes_to(p, row.part.Position) end
	run(0.05)
	services.ProximityPromptService.PromptTriggered.fire(prompt, p)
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
while seconds < LONG and #wrong == 0 do
	-- a few steps at least: a new figure is known after one
	run(0.1 + math.random())
	look()
	local p = people[math.random(#people)]
	local what = if table.find(players, p) then something() else "came"
	did[what] = (did[what] or 0) + 1
	doing[what](p)
end
run(10)
for _, p in players do if not p:GetAttribute("Playing") then table.insert(wrong, `{p.Name} never came in`) end end
for text in said do
	for _, bad in { "^ERROR", " broke off: ", " did not come in: " } do if string.find(text, bad) then table.insert(wrong, text) end end
end

local deeds = {}
for what, n in did do table.insert(deeds, `{what} {n}`) end
table.sort(deeds)
tell(`{NAME}: {math.round(seconds / 60)} minutes with three people, {side.steps} steps. They {table.concat(deeds, ", ")}.`)
for text, n in said do tell(`said {n} times: {text}`) end
for _, text in wrong do tell("WRONG: " .. text) end
if #wrong > 0 then error("something is wrong", 0) end
tell("nothing went wrong")
