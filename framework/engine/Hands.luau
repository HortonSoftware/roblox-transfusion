--!strict
-- What the players press. Each has the game's actions under themselves, made by the server. Roblox brings what is down to the
-- server in the step it belongs to, and says the same again when a device plays that step once more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

--- The action beside those of the game: where a player wants to go, as a direction in the world.
local PUSH = "Push"
local OWN = "Blood"

type Press = { action: any, name: string, log: { { any } } }
type Has = { push: any, presses: { Press }, script: { [string]: any }, sent: Vector3? }
local has: { [any]: Has } = setmetatable({}, { __mode = "k" }) :: any

local Hands = {}

--- Which key does what, for the texts of the game.
function Hands.keys(): { { string } }
	local out, inputs = {}, ReplicatedStorage:FindFirstChild("Inputs")
	for _, action in if inputs then inputs:GetDescendants() else {} do
		if not action:IsA("InputAction") then continue end
		local key = action:FindFirstChild("Key") or action:FindFirstChildOfClass("InputBinding")
		if key then table.insert(out, { action.Name, (key :: any).KeyCode.Name }) end
	end
	return out
end

--- A script can press it too: a button on the screen, or a test.
local function by_script(action: any)
	local b: any = Instance.new("InputBinding")
	b.Name, b.Type, b.Parent = "Script", Enum.InputBindingType.Scriptable, action
end
--- Roblox's own actions for a figure: `MoveAction`, `JumpAction`.
local function walking(player: any, name: string?): any
	local all = player:FindFirstChild("InputContexts")
	local figure = all and all:FindFirstChild("CharacterContext")
	return figure and figure:FindFirstChild(name or "MoveAction")
end

--- The server gives a player who came their actions.
function Hands.give(player: any)
	local inputs = ReplicatedStorage:FindFirstChild("Inputs")
	for _, context in if inputs then inputs:GetChildren() else {} do
		local copy = context:Clone()
		for _, d in copy:GetDescendants() do if d:IsA("InputAction") then by_script(d) end end
		copy.Parent = player
	end
	local own, push: any = Instance.new("InputContext"), Instance.new("InputAction")
	own.Name, push.Name, push.Type, push.Parent = OWN, PUSH, Enum.InputActionType.Direction3D, own
	by_script(push)
	own.Parent = player
	if RunService:IsStudio() then
		-- so that a test can walk and jump
		task.spawn(function()
			for _ = 1, 100 do
				local move = walking(player)
				local jump = walking(player, "JumpAction")
				if move and jump then by_script(move); by_script(jump); return end
				task.wait(0.1)
			end
		end)
	end
end

--- Between two steps: finds the actions of a player. On their device they come some time after the player.
function Hands.find(player: any): Has
	local new: Has = { push = nil, presses = {}, script = {} }
	local old = has[player]
	for _, context in player:GetChildren() do
		if not context:IsA("InputContext") then continue end
		for _, a in context:GetDescendants() do
			if not a:IsA("InputAction") then continue end
			new.script[a.Name] = a:FindFirstChild("Script")
			if context.Name == OWN then new.push = a; continue end
			if (a :: any).Type ~= Enum.InputActionType.Bool then continue end
			local log = {}
			for _, p in if old then old.presses else {} do if p.action == a then log = p.log end end
			table.insert(new.presses, { action = a, name = a.Name, log = log })
		end
	end
	new.sent = old and old.sent
	has[player] = new
	return new
end
function Hands.knows(player: any): boolean return has[player] ~= nil end

--- The hand of a player in the step at `now`. A press is an action that is down now and was not one step before; when a device
--- plays steps again, what it knows of later ones does not count.
function Hands.of(code: any, row: any, now: number, dt: number): any
	local hand, mine = code.hand(row.id), has[row.inst]
	if row.part then hand.at = row.part.Position end
	if not mine then return hand end
	for _, press in mine.presses do
		local down, log = press.action:GetState() == true, press.log
		while #log > 0 and log[#log][1] > now - dt / 2 do table.remove(log) end
		local before = #log > 0 and log[#log][2]
		if down ~= before then
			table.insert(log, { now, down })
			if #log > 40 then table.remove(log, 1) end
		end
		if down then table.insert(hand.down, press.name) end
		if down and not before then table.insert(hand.new, press.name) end
	end
	-- The stick comes from a device: it may be anything, and none of it may be more than all the way.
	local push = mine.push and mine.push:GetState()
	if typeof(push) == "Vector3" then
		local flat = Vector3.new(push.X, 0, push.Z)
		local far = flat.Magnitude
		if far <= 1 then hand.push = flat elseif far < 1e6 then hand.push = flat / far end
	end
	return hand
end

--- On a device, once a frame: which way its player pushes. On foot Roblox knows it. In a seat it is the stick, seen from the
--- camera. It is sent only when it changed, so that a test can hold a direction of its own.
function Hands.push(me: any)
	local mine = has[me]
	local bind, figure = mine and mine.script[PUSH], me.Character
	local human = figure and figure:FindFirstChildOfClass("Humanoid")
	if not (bind and human) then return end
	local push = human.MoveDirection
	if human.SeatPart and push.Magnitude < 0.01 then
		local move, camera = walking(me), workspace.CurrentCamera
		local stick = move and move:GetState()
		if typeof(stick) == "Vector2" and stick.Magnitude > 0.05 and camera then
			local look, side = camera.CFrame.LookVector * Vector3.new(1, 0, 1), camera.CFrame.RightVector * Vector3.new(1, 0, 1)
			if look.Magnitude > 0.01 then push = look.Unit * stick.Y + side.Unit * stick.X end
		end
	end
	local sent = mine.sent or Vector3.zero
	if (push - sent).Magnitude > 0.01 or (push == Vector3.zero and sent ~= push) then
		mine.sent = push
		bind:Fire(push)
	end
end

--- On a device: an ask by a button. When there is an action for it, the button presses that, and it runs ahead like a key.
--- Else it goes to the server, once.
function Hands.ask(me: any, name: string)
	local mine = has[me]
	local bind = mine and mine.script[name]
	if bind and name ~= PUSH then
		bind:Fire(true)
		task.delay(0.1, function() bind:Fire(false) end)
	else
		local ask: any = script.Parent:FindFirstChild("Ask")
		if ask then ask:FireServer(name) end
	end
end

return Hands
