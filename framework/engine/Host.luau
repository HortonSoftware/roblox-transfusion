--!strict
-- What only the server does: who comes in, with their save, and who goes; what Roblox has to know about each body; asks by a
-- prompt or a button; and what brings back a device that guessed wrong.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Hands = require(script.Parent.Hands)
local Key = require(script.Parent.Key)
local Saves = require(script.Parent.Saves)
local Settings = require(script.Parent.Settings)

--- What a device works out ahead must not bump into what it only shows: the two would part all the time. So people and the
--- machines they are in go through each other and through all else that moves. A machine with nobody in it stands in the way
--- like a wall.
local AHEAD, SHOWN, ALL = "BloodAhead", "BloodShown", "Default"

local Host = {}
Host.__index = Host

function Host.new(side: any): any
	local host: any = setmetatable({
		side = side, saves = Saves.new(side.code, RunService:IsStudio()), asks = {}, outside = {}, used = {}, pressed = {}, asked = {},
		refused = {}, touches = 0, touched = 0, closing = false,
	}, Host)
	side.on_body = function(row) host:fit(row) end
	for _, name in { AHEAD, SHOWN } do if not PhysicsService:IsCollisionGroupRegistered(name) then PhysicsService:RegisterCollisionGroup(name) end end
	PhysicsService:CollisionGroupSetCollidable(AHEAD, SHOWN, false)
	PhysicsService:CollisionGroupSetCollidable(AHEAD, AHEAD, false)
	host:learn()
	return host
end
--- New code: what is open stays open.
function Host.learn(host: any)
	host.saves:learn(host.side.code)
	table.clear(host.asks)
	for _, name in host.side.code.asks() do host.asks[name] = true end
end

-- ------------------------------------------------------------ bodies

local function group_of(side: any, row: any): string
	if #row.kind.seats > 0 then
		for _, seat in row.kind.seats do if (row.raw[seat.k] or 0) ~= 0 then return AHEAD end end
		return ALL
	end
	-- The few big things that every device near them works out ahead too, with their rules.
	if Settings.get("GuessNear") and side:count(row.tag) <= Settings.get("GuessFew") then return ALL end
	return SHOWN
end
local function group(inst: any, name: string)
	for _, p in inst:GetDescendants() do if p:IsA("BasePart") then p.CollisionGroup = name end end
end
--- Somebody got in or out, or a setting changed.
local function regroup(side: any, row: any)
	local name = group_of(side, row)
	if row.group ~= name then row.group = name; group(row.inst, name) end
end
--- What Roblox has to know about a body that moves: it stays upright, it is what the others hang on, and what it bumps into.
function Host.fit(host: any, row: any)
	local side, part = host.side, row.part
	if row.tag == "Player" then
		local figure = row.inst.Character
		group(figure, AHEAD)
		table.insert(row.ears, figure.DescendantAdded:Connect(function(p) if p:IsA("BasePart") then p.CollisionGroup = AHEAD end end))
		part:SetAttribute("Touch", 0)
		return
	end
	local fast = if row.away then row.anchored else part.Anchored
	if fast or side.carried(side, row) then return end
	row.moves = true
	regroup(side, row)
	row.inst:SetAttribute("Touch", 0)
	if part:FindFirstChild("Upright") then return end
	local up, keep = Instance.new("Attachment"), Instance.new("AlignOrientation")
	up.Name, up.Axis, up.Parent = "Up", Vector3.yAxis, part
	keep.Name, keep.Mode, keep.AlignType = "Upright", Enum.OrientationAlignmentMode.OneAttachment, Enum.AlignType.PrimaryAxisParallel
	keep.PrimaryAxis, keep.Attachment0, keep.RigidityEnabled, keep.Parent = Vector3.yAxis, up, true, part
	part.RootPriority = 127
end

-- ------------------------------------------------------------ who comes and goes

local function bring_in(host: any, player: any, user: number, started: number)
	local side, saves = host.side, host.saves
	local fine, why = pcall(function()
		local row = side:enter(player, "Player", user)
		row.path = `Players.{player.Name}`
		local starter = {}
		for i, key in row.kind.keys do starter[i] = Key.val(if string.find(key.name, ":") then nil else StarterPlayer:GetAttribute(key.name)) end
		for i, v in saves:values(user, starter, started) do
			local to = Key.plain(v)
			if row.kind.keys[i].saved > 0 and to ~= nil then row.kind.access[i].write(row, to, i) end
		end
		side:came(row)
	end)
	if not fine then
		warn(`Blood: {player.Name} did not come in: {why}`)
		side:leave(player)
	end
	-- When what stands on them is not what their save says, they stay outside, and their save stays as it was.
	if saves:stands(side.world, user) then
		host.outside[player] = nil
		player:SetAttribute("Playing", true)
	else
		side:leave(player)
	end
end
function Host.come(host: any, player: any)
	if Hands.knows(player) then return end
	Hands.give(player)
	Hands.find(player)
	if not host.side.kinds.Player then return end
	host.outside[player] = true
	host.saves:came(Key.user(player))
end
function Host.go(host: any, player: any)
	if host.closing then return end
	host.outside[player], host.used[player], host.pressed[player], host.asked[player] = nil, nil, nil, nil
	if not host.side.kinds.Player then return end
	host.saves:left(host.side.world, Key.user(player), Saves.wall() - host.side.now)
	host.side:leave(player)
end
--- After every step, because a step may not do any of this.
function Host.after(host: any)
	local side, saves = host.side, host.saves
	if host.closing then return end
	local started = Saves.wall() - side.now
	saves:step(side.world, side.now, started)
	for _, row in side.order do if row.moves and (#row.kind.seats > 0 or side.steps % 60 == 0) then regroup(side, row) end end
	for _, row in table.clone(side.order) do
		if row.tag ~= "Player" or saves:state(row.id) ~= "away" then continue end
		-- Their save was opened somewhere else: whatever they do here would be lost.
		row.inst:SetAttribute("Playing", false)
		side:leave(row.inst)
		host.outside[row.inst] = true
	end
	for player in table.clone(host.outside) do
		local user = Key.user(player)
		if saves:state(user) == "open" then bring_in(host, player, user, started) end
		local words = if host.outside[player] then saves:words(user) else nil
		if player:GetAttribute("Waiting") ~= words then player:SetAttribute("Waiting", words) end
	end
end

-- ------------------------------------------------------------ asks

--- An ask that a device sends. It is a name and nothing else, and the rules check it like everything a player wants.
local function heard(host: any, player: any, name: any)
	if type(name) ~= "string" or not host.asks[name] or not host.side.id_of[player] then return end
	local n = host.asked[player]
	if not n or os.clock() - n.from >= 1 then n = { from = os.clock(), count = 0 }; host.asked[player] = n end
	n.count += 1
	if n.count > Settings.get("AsksASecond") then return end
	local all = host.pressed[player] or {}
	host.pressed[player] = all
	if not table.find(all, name) then table.insert(all, name) end
end
--- In a step: what came by a prompt or a button since the last one.
function Host.add(host: any, player: any, hand: any)
	hand.used = host.used[player] or 0
	for _, name in host.pressed[player] or {} do if not table.find(hand.new, name) then table.insert(hand.new, name) end end
	host.used[player], host.pressed[player] = nil, nil
end

-- ------------------------------------------------------------ a device that guessed wrong

--- Before the rules: which presses will be refused. The device may have thought otherwise and has done it already.
function Host.before(host: any, step: any)
	if not Settings.get("TouchAfterRefusal") then return end
	local side = host.side
	for _, hand in step.hands.all do
		local one = table.clone(hand)
		one.used = 0
		for _, name in hand.new do
			if host.asks[name] and side.code.why(side.world, one, name, step, side.stopped) ~= "" then host.refused[hand.who.user] = true end
		end
	end
end
--- At the end of a step. Roblox compares a device with the server only where something changes. So something harmless is
--- written on what a player's device guesses, right after a refusal and once in a while without a reason.
function Host.touch(host: any)
	local side, every = host.side, Settings.get("TouchEvery")
	local all = every > 0 and side.now - host.touched >= every
	if all then host.touched = side.now elseif not next(host.refused) then return end
	host.touches += 1
	for _, row in side.order do
		if row.tag == "Player" then
			if row.on and (all or host.refused[row.id]) then row.on:SetAttribute("Touch", host.touches) end
			continue
		end
		for _, seat in row.kind.seats do
			local user = row.raw[seat.k]
			if user and user ~= 0 and (all or host.refused[user]) then row.inst:SetAttribute("Touch", host.touches) end
		end
	end
	table.clear(host.refused)
end

-- ------------------------------------------------------------ start

function Host.start(host: any)
	local side = host.side
	local ask = Instance.new("RemoteEvent")
	ask.Name, ask.Parent = "Ask", script.Parent
	ask.OnServerEvent:Connect(function(player, name) heard(host, player, name) end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt, player) host.used[player] = side:thing_of(prompt) end)
	-- A part that a film looks from can be far away from a player, and then it is not on their device.
	local shots = workspace:FindFirstChild("Shots")
	for _, shot in if shots then shots:GetChildren() else {} do if shot:IsA("BasePart") then shots:SetAttribute(shot.Name, shot.CFrame) end end
	side:find(function(row) side:came(row) end)
	Players.PlayerAdded:Connect(function(player) host:come(player) end)
	Players.PlayerRemoving:Connect(function(player) host:go(player) end)
	for _, player in Players:GetPlayers() do host:come(player) end
	game:BindToClose(function()
		host.closing = true
		host.saves:close(side.world, side.now, Saves.wall() - side.now)
	end)
	if RunService:IsStudio() then host:for_tests() end
end
--- In Studio a test can look in from outside: `ReplicatedStorage.Blood.Try:Invoke("cost")`.
function Host.for_tests(host: any)
	local try, side = Instance.new("BindableFunction"), host.side
	try.Name, try.Parent = "Try", script.Parent
	local function cost()
		local c = side.cost
		side.cost = { n = 0, sum = 0, worst = 0 }
		return { steps = c.n, ms = c.sum / math.max(1, c.n), worst = c.worst, writes = side.writes, touches = host.touches, now = side.now, rows = #side.order }
	end
	try.OnInvoke = function(what: string, a: any)
		if what == "cost" then return cost()
		elseif what == "trouble" then table.insert(host.saves.trouble, a); return #host.saves.trouble
		elseif what == "shelf" then return host.saves:shelf(a)
		elseif what == "stopped" then local out = {}; for _, s in side.stopped do table.insert(out, `{s.what}: {s.why}`) end; return out end
		return nil
	end
end

return Host
