--!strict
-- What only the server does: who comes in, with their save, and who goes; what Roblox has to know about each body; asks by a
-- prompt or a button; and what brings back a device that guessed wrong.
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")
local Hands = require(script.Parent.Hands)
local Key = require(script.Parent.Key)
local Saves = require(script.Parent.Saves)
local Settings = require(script.Parent.Settings)
local Trips = require(script.Parent.Trips)
local Ways = require(script.Parent.Ways)

--- What a device works out ahead must not bump into what it only shows: the two would part all the time. So people and the
--- machines they are in go through each other and through all else that moves. A machine with nobody in it stands in the way
--- like a wall.
local AHEAD, SHOWN, ALL = "BloodAhead", "BloodShown", "Default"
--- After so many seconds without a new figure Roblox is asked for it again.
local ANEW = 15

local Host = {}
Host.__index = Host

function Host.new(side: any): any
	local host: any = setmetatable({
		side = side, saves = Saves.new(side.code, RunService:IsStudio()), asks = {}, picks = {}, outside = {}, pressed = {}, asked = {},
		refused = {}, touches = 0, touched = 0, closing = false, clocked = -1, held = {}, ways = Ways.new(side),
	}, Host)
	host.trips = Trips.new(side, host.saves)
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
	table.clear(host.picks)
	for _, name in host.side.code.picks() do host.picks[name] = true end
end

-- ------------------------------------------------------------ bodies

local function group_of(row: any): string
	if #row.kind.seats > 0 then
		for _, seat in row.kind.seats do if (row.raw[seat.k] or 0) ~= 0 then return AHEAD end end
		return ALL
	end
	-- What the devices near it work out ahead too, with its rules, may stand in their players' way.
	return if row.kind.near > 0 then ALL else SHOWN
end
local function group(inst: any, name: string)
	for _, p in inst:GetDescendants() do if p:IsA("BasePart") then p.CollisionGroup = name end end
end
--- Somebody got in or out.
local function regroup(row: any)
	local name = group_of(row)
	if row.group ~= name then row.group = name; group(row.inst, name) end
end
--- In a game that casts lines, a big hat makes nobody a bigger target: what somebody wears is out of the way of lines, and Roblox heeds
--- that only where nobody can bump into it either.
local function wears(p: any)
	if p:IsA("BasePart") and p:FindFirstAncestorWhichIsA("Accoutrement") then p.CanCollide, p.CanQuery = false, false end
end
--- What Roblox has to know about a body that moves: it stays upright, it is what the others hang on, and what it bumps into.
function Host.fit(host: any, row: any)
	local side, part = host.side, row.part
	if row.tag == "Player" then
		local figure = row.inst.Character
		group(figure, AHEAD)
		if side.stands.cast then for _, p in figure:GetDescendants() do wears(p) end end
		table.insert(row.ears, figure.DescendantAdded:Connect(function(p)
			if p:IsA("BasePart") then p.CollisionGroup = AHEAD end
			if side.stands.cast then wears(p) end
		end))
		part:SetAttribute("Touch", 0)
		return
	end
	local fast = if row.away then row.anchored else part.Anchored
	if fast or side.carried(side, row) then return end
	row.moves = true
	regroup(row)
	-- Only an ask seats somebody. Roblox would seat whoever touches it.
	for _, seat in row.kind.seats do
		local on = Key.child_of(row, seat.k, string.match(row.kind.keys[seat.k].name, "^(.*):"), "Seat")
		if on then on.CanTouch = false end
	end
	row.inst:SetAttribute("Touch", 0)
	if part:FindFirstChild("Upright") then return end
	local up, keep = Instance.new("Attachment"), Instance.new("AlignOrientation")
	up.Name, up.Axis, up.Parent = "Up", Vector3.yAxis, part
	keep.Name, keep.Mode, keep.AlignType = "Upright", Enum.OrientationAlignmentMode.OneAttachment, Enum.AlignType.PrimaryAxisParallel
	keep.PrimaryAxis, keep.Attachment0, keep.RigidityEnabled, keep.Parent = Vector3.yAxis, up, true, part
	part.RootPriority = 127
end

-- ------------------------------------------------------------ who comes and goes

--- Somebody has set out, and waits to be taken to another place. Their figure stands still meanwhile, and nobody runs into it.
local function hold(host: any, player: any)
	local figure = player.Character
	local human, root = figure and figure:FindFirstChildOfClass("Humanoid"), figure and figure:FindFirstChild("HumanoidRootPart")
	host.held[player] = { figure = figure, asked = -math.huge }
	if not human or not root then return end
	-- Out of the seat first, or what they sit in would stand still too.
	local weld = human.SeatPart and human.SeatPart:FindFirstChild("SeatWeld")
	if weld then weld:Destroy() end
	human.Sit = false
	root.Anchored = true
end
--- Who could not go gets a new figure, at the spawn, because what stood on them is gone, as after leaving. Says whether it is there. Roblox takes its
--- time for that, and whoever came in before would bring along what stands on the old one.
local function stands_anew(host: any, player: any): boolean
	local held = host.held[player]
	if not held then return true end
	if player.Character and player.Character ~= held.figure then
		host.held[player] = nil
		return true
	end
	if os.clock() - held.asked > ANEW then
		held.asked = os.clock()
		task.spawn(function()
			local fine, why = pcall(player.LoadCharacterAsync, player)
			if not fine then warn(`Blood: {player.Name} waits for a new figure: {why}`) end
		end)
	end
	return false
end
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
		host.trips:came(user)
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
	host.outside[player], host.pressed[player], host.asked[player], host.held[player] = nil, nil, nil, nil
	host.trips:left(Key.user(player))
	if not host.side.kinds.Player then return end
	host.saves:left(host.side.world, Key.user(player), Saves.wall() - host.side.now)
	host.side:leave(player)
end
--- Twice a second, where somebody aims: what time it was in the last step. It comes to a device together with what that step left, so
--- the device knows from it how old its picture is.
local function clock(host: any)
	local side = host.side
	if not side.aims or side.now - host.clocked < 0.5 then return end
	host.clocked = side.now
	script.Parent:SetAttribute("Clock", side.now)
	for _, player in Players:GetPlayers() do Hands.let_aim(player) end
end
--- Who looks into a pack has a copy of its text in their box, which goes to them alone, until it is shut. `row.copies`: the boxes of this thing in
--- theirs, by their number.
local function copy_open(host: any)
	local side = host.side
	for _, row in side.order do
		if #row.kind.packs == 0 then continue end
		row.lookers, row.copies = row.lookers or {}, row.copies or {}
		local wanted = {}
		for _, i in row.kind.packs do
			local name, text = row.kind.keys[i].name, row.raw[i] or ""
			local has = row.lookers[name]
			-- Only a text that is a new one is read.
			if not has or has.text ~= text then has = { text = text, users = side.code.lookers(text) }; row.lookers[name] = has end
			for _, user in has.users do
				local who = side.rows[user]
				if not who or not who.box then continue end
				local copy = row.copies[user]
				if not copy or copy.Parent ~= who.box then
					copy = Instance.new("Configuration")
					copy.Name, row.copies[user] = tostring(row.id), copy
				end
				local value = copy:FindFirstChild(name)
				if not value then value = Instance.new("StringValue"); value.Name, value.Parent = name, copy end
				if value.Value ~= text then value.Value = text end
				-- with the text in it, so that no device sees an empty one
				if copy.Parent ~= who.box then copy.Parent = who.box end
				wanted[user] = wanted[user] or {}
				wanted[user][name] = true
			end
		end
		for user, copy in row.copies do
			if not wanted[user] then copy:Destroy(); row.copies[user] = nil; continue end
			for _, value in copy:GetChildren() do if not wanted[user][value.Name] then value:Destroy() end end
		end
	end
end
--- After every step, because a step may not do any of this.
function Host.after(host: any)
	local side, saves = host.side, host.saves
	if host.closing then return end
	clock(host)
	local started = Saves.wall() - side.now
	host.trips:after(side.now, started)
	saves:step(side.world, side.now, started)
	host.ways:after(side.now)
	for _, row in side.order do if row.moves and #row.kind.seats > 0 then regroup(row) end end
	-- How many lie in each store, for the devices that have not loaded them.
	local stores = table.concat(side.code.stores(side.world), " ")
	if stores ~= (script.Parent:GetAttribute("Stores") or "") then script.Parent:SetAttribute("Stores", stores) end
	for _, row in table.clone(side.order) do
		if row.tag ~= "Player" then continue end
		local state = saves:state(row.id)
		if state ~= "away" and state ~= "going" and state ~= "off" then continue end
		-- Their save was opened somewhere else, or they have set out: whatever they do here would be lost.
		row.inst:SetAttribute("Playing", false)
		if state ~= "away" then hold(host, row.inst) end
		side:leave(row.inst)
		host.outside[row.inst] = true
	end
	for player in table.clone(host.outside) do
		local user = Key.user(player)
		if saves:state(user) == "open" and player:FindFirstChildOfClass("PlayerGui") and host.trips:lets_in(user) and stands_anew(host, player) then bring_in(host, player, user, started) end
		local words = if host.outside[player] then saves:words(user) else nil
		if player:GetAttribute("Waiting") ~= words then player:SetAttribute("Waiting", words) end
	end
	copy_open(host)
end

-- ------------------------------------------------------------ asks

--- So many letters can an ask have, with the thing of a pack behind it: `Take NUMBER ABOUT 4,2`.
local LETTERS = 120
--- An ask that a device sends. It is a name, and behind that of an ask with a pick which thing of a pack; the rules check both like everything a
--- player wants.
local function heard(host: any, player: any, name: any)
	if type(name) ~= "string" or #name > LETTERS or not host.side.id_of[player] then return end
	local ask = string.match(name, "^[^ ]*") :: string
	if not host.asks[ask] or ask ~= name and not host.picks[ask] then return end
	local n = host.asked[player]
	if not n or os.clock() - n.from >= 1 then n = { from = os.clock(), count = 0 }; host.asked[player] = n end
	n.count += 1
	if n.count > Settings.get("AsksASecond") then return end
	local all = host.pressed[player] or {}
	host.pressed[player] = all
	if not table.find(all, name) then table.insert(all, name) end
end
--- In a step: what came by a button since the last one.
function Host.add(host: any, player: any, hand: any)
	for _, name in host.pressed[player] or {} do if not table.find(hand.new, name) then table.insert(hand.new, name) end end
	host.pressed[player] = nil
end

-- ------------------------------------------------------------ a device that guessed wrong

--- Before the rules: what came of the wishes of things.
local function grant(host: any, step: any)
	local code, world = host.side.code, host.side.world
	local all = code.wishes(world)
	if #all == 0 then return end
	host.ways:before(all, step.now)
	host.trips:before(all, step.now)
	code.granted(world, all)
	-- It may have changed what is put away too, and that is passed over when it is stored.
	for _, wish in all do local row = host.side.rows[wish.id]; if row then row.sleeps = nil end end
end
--- And which presses will be refused. The device may have thought otherwise and has done it already.
function Host.before(host: any, step: any)
	grant(host, step)
	if not Settings.get("TouchAfterRefusal") then return end
	local side = host.side
	local function judge(hand: any, name: string)
		if host.asks[name] and side.code.why(side.world, hand, name, step, side.stopped) ~= "" then host.refused[hand.who.user] = true end
	end
	for _, hand in step.hands.all do
		if hand.used ~= 0 then judge(hand, hand.wants) end
		for _, said in hand.new do
			local one = side.code.press(hand, said)
			judge(one, one.wants)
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
	-- The players come first in the order.
	local eyes = {}
	for _, row in side.order do
		if row.tag == "Player" then
			if row.on and (all or host.refused[row.id]) then row.on:SetAttribute("Touch", host.touches); table.insert(eyes, row.part.Position) end
			continue
		end
		if row.kind.near > 0 and row.part then
			for _, eye in eyes do if (row.part.Position - eye).Magnitude <= row.kind.near + 8 then row.inst:SetAttribute("Touch", host.touches); break end end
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
	-- A part that a film looks from can be far away from a player, and then it is not on their device.
	local shots = workspace:FindFirstChild("Shots")
	for _, shot in if shots then shots:GetChildren() else {} do if shot:IsA("BasePart") then shots:SetAttribute(shot.Name, shot.CFrame) end end
	side:find(function(row) side:came(row) end)
	Players.PlayerAdded:Connect(function(player) host:come(player) end)
	Players.PlayerRemoving:Connect(function(player) host:go(player) end)
	for _, player in Players:GetPlayers() do host:come(player) end
	game:BindToClose(function()
		host.closing = true
		host.trips:close()
		host.saves:close(side.world, side.now, Saves.wall() - side.now)
		host.trips:closed()
	end)
	if RunService:IsStudio() then host:for_tests() end
end
--- For tests in Studio: what the store has, and what goes wrong with it next.
function Host.for_tests(host: any)
	host.side:for_tests("Try", {
		touches = function() return host.touches end,
		trouble = function(word) table.insert(host.saves.trouble, word); return #host.saves.trouble end,
		trouble_left = function() return #host.saves.trouble end,
		shelf = function(user) return host.saves:shelf(user) end,
	})
end

return Host
