--!strict
-- What only a player's device does: which bodies Roblox works out ahead here, what the player pushes, and once a frame what
-- they see and hear.
local Players = game:GetService("Players")
local ProximityPromptService = game:GetService("ProximityPromptService")
local RunService = game:GetService("RunService")
local Draw = require(script.Parent.Draw)
local Hands = require(script.Parent.Hands)
local Key = require(script.Parent.Key)
local Look = require(script.Parent.Look)
local Side = require(script.Parent.Side)

local ON, OFF, LEFT_ALONE = Enum.PredictionMode.On, Enum.PredictionMode.Off, Enum.PredictionMode.Automatic

local Device = {}
Device.__index = Device

function Device.new(side: any): any
	local device: any = setmetatable({ side = side, draw = Draw.new(side), look = nil, stale = true, turn = 0, ages = {}, late = 0 }, Device)
	device.look = Look.new(side, function(name) Hands.ask(side.me, name) end, function(name, down)
		if down then return Hands.down(side.me, name) end
		Hands.up(side.me, name)
		return true
	end)
	return device
end
function Device.learn(device: any) device.look:learn(); device.draw:learn() end

--- A player is in the game when the server says so, and the one of this device when what they keep is here too. Until then there
--- is nothing about them in the tables.
local function follow(side: any, player: any)
	local gui = if player == side.me then player:WaitForChild("PlayerGui") else nil
	local function playing()
		local is = player:GetAttribute("Playing") == true and (not gui or gui:FindFirstChild(Side.BOX) ~= nil)
		if is == (side.id_of[player] ~= nil) or not side.kinds.Player then return end
		if not is then side:leave(player); return end
		local row = side:enter(player, "Player", Key.user(player))
		row.path = `Players.{player.Name}`
		side:came(row)
	end
	player:GetAttributeChangedSignal("Playing"):Connect(playing)
	if gui then gui.ChildAdded:Connect(playing) end
	playing()
end

--- Set on a model alone it does nothing for the part that carries the others, so every part is told.
local function set_mode(inst: any, part: any, mode: any)
	RunService:SetPredictionMode(inst, mode)
	for _, p in inst:GetDescendants() do
		if p:IsA("BasePart") then RunService:SetPredictionMode(p, if mode == ON and p ~= part then LEFT_ALONE else mode) end
	end
end

--- What this device works out ahead: its player, what they sit in, and what says that it is `near` them, with its rules. Left
--- alone, Roblox would take everything near them that moves, also the machine of somebody else, and nothing that is anchored.
--- What it takes and no rule moves here jumps all the time, so everything else is only shown.
function Device.modes(device: any)
	local side, me = device.side, Key.user(device.side.me)
	device.turn += 1
	local all, own = device.turn % 10 == 0, side.rows[me]
	local at = own and own.part and own.part.Position
	for _, row in side.order do
		if row.kind.at == 0 or not row.part then continue end
		if row.tag == "Player" then
			local figure = row.inst.Character
			if row ~= own and row.mode ~= figure then row.mode = figure; set_mode(figure, nil, OFF) end
			continue
		end
		local seats, near = row.kind.seats, row.kind.near
		if not all and #seats == 0 and row.mode then continue end
		local want = OFF
		if #seats > 0 then
			for _, seat in seats do if row.raw[seat.k] == me then want = ON end end
		elseif near > 0 then if at and (row.part.Position - at).Magnitude <= near then want = ON end
		elseif row.part.Anchored then continue end
		side.near[row] = if want == ON then true else nil
		if row.mode ~= want or row.mode_of ~= row.part then row.mode, row.mode_of = want, row.part; set_mode(row.inst, row.part, want) end
	end
end

--- How far this player is ahead of what they see: the clock of this device, less the server's time that has just come with what it left.
--- It is the middle one of the last five, for now and then one comes late.
local function listen_to_clock(device: any)
	script.Parent:GetAttributeChangedSignal("Clock"):Connect(function()
		local ages = device.ages
		table.insert(ages, time() - script.Parent:GetAttribute("Clock"))
		if #ages > 5 then table.remove(ages, 1) end
		local sorted = table.clone(ages)
		table.sort(sorted)
		device.late = sorted[(#sorted + 1) // 2]
	end)
end
--- The thing in which this device's player sits, or what that hangs on.
local function seat_of(side: any): any
	local human = side.me.Character and side.me.Character:FindFirstChildOfClass("Humanoid")
	local row = human and human.SeatPart and side.rows[side:thing_of(human.SeatPart)]
	while row and side:carried(row) do row = side.rows[row.of] end
	return row and row.inst
end

function Device.start(device: any)
	local side, me = device.side, device.side.me
	side.guesses = (workspace :: any).AuthorityMode == Enum.AuthorityMode.Server
	-- Without Server Authority the two have different clocks, and no key reaches the server either.
	if side.guesses then listen_to_clock(device) end
	me.DescendantAdded:Connect(function() device.stale = true end)
	ProximityPromptService.PromptTriggered:Connect(function(prompt) Hands.use(side, prompt) end)
	-- A place comes piece by piece, and a prompt may come after its thing.
	workspace.DescendantAdded:Connect(function(d) if d:IsA("ProximityPrompt") then side:find_prompts() end end)
	side:find(function(row) side:came(row) end)
	Players.PlayerAdded:Connect(function(player) follow(side, player) end)
	Players.PlayerRemoving:Connect(function(player) side:leave(player) end)
	for _, player in Players:GetPlayers() do follow(side, player) end
	if RunService:IsStudio() then side:for_tests("TryHere", {}) end
end
function Device.frame(device: any)
	local side = device.side
	if device.stale then device.stale = false; Hands.find(side.me) end
	if side.guesses then device:modes() end
	Hands.push(side.me)
	-- In a film the camera is not theirs, and the aim stays as it was.
	if side.aims and not device.look.filming then Hands.aim(side.me, seat_of(side), device.late) end
	device.look:frame(side.step)
	device.draw:frame()
end

return Device
