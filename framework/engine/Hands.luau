--!strict
-- What the players press. Each has the game's actions under themselves, made by the server. Roblox brings what is down to the
-- server in the step it belongs to, and says the same again when a device plays that step once more.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

--- The actions beside those of the game: where a player wants to go, as a direction in the world; and which prompt they used, as
--- three numbers: which thing, counted from the first one, which of the game's asks, and how many they have used so far.
local PUSH, USE = "Push", "Use"
--- And where they aim, in a game that asks for it: the way, as long as 1 and the age of their picture in seconds; zero is nowhere.
local AIM = "Aim"
--- The eyes above the middle of a figure and the oldest picture that counts, as in place/aims.blood. What one points at is looked for so far.
local EYES, LATEST, FAR = Vector3.new(0, 1.5, 0), 0.25, 2000
local OWN = "Blood"
local COUNT = "Count_"
--- So many presses are made up for, one in each step. Older ones are forgotten: nobody wants the shots of a long stall.
local MADE_UP = 4

-- `count`: how often its player has pressed it so far, as their device says. What is down in a step gets lost when a step comes too
-- late or a press is too short; a number that goes up does not. `met`: what of it the rules have had, step by step.
type Press = { action: any, name: string, log: { { any } }, count: any, met: { { number } } }
type Has = { push: any, aim: any, use: Press?, presses: { Press }, script: { [string]: any }, sent: Vector3?, aimed: Vector3? }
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

--- A script can press it too: a button on the screen, or a test. `numbers`: it carries no direction, so nothing may shorten it.
local function by_script(action: any, numbers: boolean?)
	local b: any = Instance.new("InputBinding")
	b.Name, b.Type, b.ClampMagnitudeToOne, b.Parent = "Script", Enum.InputBindingType.Scriptable, not numbers, action
end
--- Roblox's own actions for a figure: `MoveAction`, `JumpAction`.
local function walking(player: any, name: string?): any
	local all = player:FindFirstChild("InputContexts")
	local figure = all and all:FindFirstChild("CharacterContext")
	return figure and figure:FindFirstChild(name or "MoveAction")
end

--- The server gives a player who came their actions.
function Hands.give(player: any)
	local inputs, counts = ReplicatedStorage:FindFirstChild("Inputs"), {}
	for _, context in if inputs then inputs:GetChildren() else {} do
		local copy = context:Clone()
		for _, d in copy:GetDescendants() do
			if not d:IsA("InputAction") then continue end
			by_script(d)
			local name = COUNT .. d.Name
			if (d :: any).Type == Enum.InputActionType.Bool and not table.find(counts, name) then table.insert(counts, name) end
		end
		copy.Parent = player
	end
	local own = Instance.new("InputContext")
	own.Name = OWN
	for _, name in counts do
		local action: any = Instance.new("InputAction")
		action.Name, action.Type, action.Parent = name, Enum.InputActionType.Direction3D, own
		by_script(action, true)
	end
	for _, name in { PUSH, USE } do
		local action: any = Instance.new("InputAction")
		action.Name, action.Type, action.Parent = name, Enum.InputActionType.Direction3D, own
		by_script(action, name == USE)
	end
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

--- On the server, in a game where somebody aims: whoever has no action for it yet gets one.
function Hands.let_aim(player: any)
	local mine = has[player]
	local own = mine and not mine.aim and player:FindFirstChild(OWN)
	if not own then return end
	local action: any = Instance.new("InputAction")
	action.Name, action.Type = AIM, Enum.InputActionType.Direction3D
	by_script(action, true)
	action.Parent = own
	Hands.find(player)
end

--- The same action once more, for this device alone. That of the player goes by the steps of the simulation: it says a press again
--- when steps are played again, and never when it was over between two of them. This one goes by what the player does, because it
--- stands outside of the player. Under them it would go by the steps too, and no key of theirs would reach the server any more.
--- It stands as high as the player's own, so a context with `Sink` above them takes the key from both.
local twins: { [any]: any } = setmetatable({}, { __mode = "k" }) :: any
local function follow(from: any, to: any, names: { string })
	for _, name in names do
		to[name] = from[name]
		from:GetPropertyChangedSignal(name):Connect(function() to[name] = from[name] end)
	end
end
local function twin(a: any): any
	if twins[a] then return twins[a] end
	local all = ReplicatedStorage:FindFirstChild("BloodKeys")
	if not all then
		all = Instance.new("Folder")
		all.Name, all.Parent = "BloodKeys", ReplicatedStorage
	end
	local context, own: any, copy: any = a:FindFirstAncestorOfClass("InputContext"), Instance.new("InputContext"), Instance.new("InputAction")
	own.Name, own.Sink, copy.Name = context.Name, false, a.Name
	follow(context, own, { "Enabled", "Priority" })
	follow(a, copy, { "Type", "Enabled" })
	-- The keys of an action may come after it, and a player may choose others.
	local function key(b: any)
		if not b:IsA("InputBinding") then return end
		local mine: any = b:Clone()
		mine.Parent = copy
		b.Changed:Connect(function(name)
			if name ~= "Parent" then mine[name] = b[name] elseif b.Parent ~= a then mine:Destroy() end
		end)
	end
	a.ChildAdded:Connect(key)
	for _, b in a:GetChildren() do key(b) end
	copy.Parent = own
	own.Parent = all
	twins[a] = copy
	return copy
end

--- On a device: how far each count is. Two actions of the same name, one on foot and one at the wheel, count together.
local sent: { [any]: number } = setmetatable({}, { __mode = "k" }) :: any

--- Between two steps: finds the actions of a player. On their device they come some time after the player.
function Hands.find(player: any): Has
	local new: Has = { push = nil, aim = nil, use = nil, presses = {}, script = {} }
	local old = has[player]
	--- What it was in the last steps is not forgotten.
	local function press(a: any): Press
		if old and old.use and old.use.action == a then return old.use end
		local made: Press = { action = a, name = a.Name, log = {}, count = nil, met = {} }
		for _, p in if old then old.presses else {} do if p.action == a then made = p end end
		-- The count may come after the action. On their own device each press counts one further.
		local own = player:FindFirstChild(OWN)
		local count = own and own:FindFirstChild(COUNT .. a.Name)
		local bind = count and count:FindFirstChild("Script")
		if made.count or not bind then return made end
		made.count = count
		if RunService:IsClient() then
			sent[count] = sent[count] or count:GetState().X
			twin(a).Pressed:Connect(function()
				sent[count] = sent[count] % 1024 + 1
				bind:Fire(Vector3.new(sent[count], 0, 0))
			end)
		end
		return made
	end
	for _, context in player:GetChildren() do
		if not context:IsA("InputContext") then continue end
		for _, a in context:GetDescendants() do
			if not a:IsA("InputAction") then continue end
			if context.Name == OWN then
				new.script[`{OWN}.{a.Name}`] = a:FindFirstChild("Script")
				if a.Name == PUSH then new.push = a elseif a.Name == AIM then new.aim = a elseif a.Name == USE then new.use = press(a) end
				continue
			end
			new.script[a.Name] = a:FindFirstChild("Script")
			if (a :: any).Type == Enum.InputActionType.Bool then table.insert(new.presses, press(a)) end
		end
	end
	if old then new.sent, new.aimed = old.sent, old.aimed end
	has[player] = new
	return new
end
function Hands.knows(player: any): boolean return has[player] ~= nil end

--- What an action says now, and what it said one step before. When a device plays steps again, what it knows of later ones does
--- not count.
local function said(press: Press, now: number, dt: number): (any, any)
	local is, log = press.action:GetState(), press.log
	while #log > 0 and log[#log][1] > now - dt / 2 do table.remove(log) end
	local was = if #log > 0 then log[#log][2] else nil
	if is ~= was then
		table.insert(log, { now, is })
		if #log > 40 then table.remove(log, 1) end
	end
	return is, was
end

--- Whether the rules get a press in this step. When more came at once, the others follow in the next steps.
local function counted(press: Press, now: number, dt: number): boolean
	local state, met = press.count:GetState(), press.met
	while #met > 0 and met[#met][1] > now - dt / 2 do table.remove(met) end
	local is = if typeof(state) == "Vector3" and state.X == state.X then math.clamp(math.floor(state.X), 0, 1024) else 0
	local had = if #met > 0 then met[#met][2] else 0
	local open = (is - had) % 1024
	if open == 0 then return false end
	local next = if open <= MADE_UP then had % 1024 + 1 else (is - MADE_UP) % 1024 + 1
	table.insert(met, { now, next })
	if #met > 40 then table.remove(met, 1) end
	return true
end

--- The hand of a player in the step at `now`.
function Hands.of(side: any, row: any, now: number, dt: number): any
	local hand, mine = side.code.hand(row.id), has[row.inst]
	if row.part then hand.at = row.part.Position end
	if not mine then return hand end
	for _, press in mine.presses do
		local is, was = said(press, now, dt)
		local new = if press.count then counted(press, now, dt) else is == true and was ~= true
		if (is == true or new) and not table.find(hand.down, press.name) then table.insert(hand.down, press.name) end
		if new and not table.find(hand.new, press.name) then table.insert(hand.new, press.name) end
	end
	-- Which prompt it was comes from a device, too. Only one that stands in the place counts, and that the server has not switched off.
	if mine.use then
		local is, was = said(mine.use, now, dt)
		local ask = if typeof(is) == "Vector3" and is ~= was and is.Z ~= 0 then side.asks[is.Y] else nil
		if ask then
			local id = side.code.first_number() + is.X
			for _, one in side.prompts do
				if one[1] == id and one[2] == ask and (one[3].Enabled or not side.server) then hand.used, hand.wants = id, ask end
			end
		end
	end
	-- The stick comes from a device: it may be anything, and none of it may be more than all the way.
	local push = mine.push and mine.push:GetState()
	if typeof(push) == "Vector3" then
		local flat = Vector3.new(push.X, 0, push.Z)
		local far = flat.Magnitude
		if far <= 1 then hand.push = flat elseif far < 1e6 then hand.push = flat / far end
	end
	-- So does the aim. What of it can be true, place/aims.blood says. Who has no figure has no eyes either, and aims nowhere.
	local aim = row.part and mine.aim and mine.aim:GetState()
	if typeof(aim) == "Vector3" then hand.aim = aim end
	return hand
end

--- On a device, once a frame: which way its player pushes. On foot Roblox knows it. In a seat it is the stick, seen from the
--- camera. It is sent only when it changed, so that a test can hold a direction of its own.
function Hands.push(me: any)
	local mine = has[me]
	local bind, figure = mine and mine.script[`{OWN}.{PUSH}`], me.Character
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

--- The point of the screen that its player aims with, and whether they move it. With a mouse it is the pointer. Who turns the camera to
--- aim, with a gamepad, a finger or a mouse that is held in the middle, aims with the middle.
local function pointer(camera: any): (Vector2, boolean)
	local mouse = UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
	if mouse and UserInputService.MouseBehavior ~= Enum.MouseBehavior.LockCenter then return UserInputService:GetMouseLocation(), true end
	return camera.ViewportSize / 2, false
end
--- It stands fast, and one sees what is behind it better than the thing itself: a roof that the game or the camera hides, a wall that nobody is to
--- see. What moves may have a clear part for a body, and that is meant.
local function is_clear(part: any): boolean return part.Anchored and (1 - part.Transparency) * (1 - part.LocalTransparencyModifier) < 0.5 end
local sight = RaycastParams.new()
sight.IgnoreWater = true
--- On a device, once a frame: where its player aims. What they point at is looked for from the camera, and the way goes there from
--- their eyes: so the server need not know of cameras. `seat`: the thing they sit in. `late`: how old the picture is that they see.
function Hands.aim(me: any, seat: any, late: number)
	local mine, camera, figure = has[me], workspace.CurrentCamera, me.Character
	local bind, root = mine and mine.script[`{OWN}.{AIM}`], figure and figure:FindFirstChild("HumanoidRootPart")
	if not (bind and camera) then return end
	local aim = Vector3.zero
	if root then
		local eyes, point, free = root.Position + EYES, pointer(camera)
		local ray = camera:ViewportPointToRay(point.X, point.Y)
		local from, but, met = ray.Origin, { figure, seat }, nil
		-- In the middle of the screen stands their own figure, so there it begins level with the eyes: what is between the camera and the figure is
		-- not meant. A pointer means what it lies on, and where the camera looks down that is often nearer than the figure.
		if not free then from += ray.Direction * math.max(0, (eyes - ray.Origin):Dot(ray.Direction)) end
		for _ = 1, 8 do
			sight.ExcludeInstances = but
			met = workspace:Raycast(from, ray.Direction * FAR, sight)
			if not met or not is_clear(met.Instance) then break end
			table.insert(but, met.Instance)
		end
		local way = (if met then met.Position else from + ray.Direction * FAR) - eyes
		if way.Magnitude < 0.1 then way = ray.Direction end
		aim = way.Unit * (1 + math.round(math.clamp(late, 0, LATEST) * 100) / 100)
	end
	-- Only what changed is sent. This is a tenth of a stud 900 studs away.
	if (aim - (mine.aimed or Vector3.zero)).Magnitude > 0.0001 then
		mine.aimed = aim
		bind:Fire(aim)
	end
end

--- On a device: its player has used a prompt. It goes to the server with the step that comes next, and that step runs ahead here.
function Hands.use(side: any, prompt: any)
	local mine, id = has[side.me], side:thing_of(prompt)
	local bind, ask = mine and mine.script[`{OWN}.{USE}`], table.find(side.asks, prompt:GetAttribute("Asks"))
	if not (bind and id and ask) then return end
	bind:Fire(Vector3.new(id - side.code.first_number(), ask, bind.Parent:GetState().Z % 1024 + 1))
end

--- How many fingers keep an action down, and since when the last one: a screen may have two buttons for the same.
local held: { [string]: { fingers: number, since: number } } = {}
--- On a device: a button goes down. When there is an action for what it asks, it presses that, and it runs ahead like a key. False when
--- there is none.
function Hands.down(me: any, name: string): boolean
	local mine = has[me]
	local bind = mine and mine.script[name]
	if not bind then return false end
	local one = held[name] or { fingers = 0, since = 0 }
	one.fingers, one.since, held[name] = one.fingers + 1, os.clock(), one
	bind:Fire(true)
	twin(bind.Parent):FindFirstChild("Script"):Fire(true)
	return true
end
--- And up again with the last finger, a tenth of a second later at least: a step has to see it.
function Hands.up(me: any, name: string)
	local one = held[name]
	if not one then return end
	task.delay(math.max(0, 0.1 - (os.clock() - one.since)), function()
		one.fingers -= 1
		if one.fingers > 0 then return end
		held[name] = nil
		local mine = has[me]
		local bind = mine and mine.script[name]
		if not bind then return end
		bind:Fire(false)
		twin(bind.Parent):FindFirstChild("Script"):Fire(false)
	end)
end
--- On a device: an ask by a button that only says that it was pressed. Without an action for it, it goes to the server, once.
function Hands.ask(me: any, name: string)
	if Hands.down(me, name) then Hands.up(me, name); return end
	local ask: any = script.Parent:FindFirstChild("Ask")
	if ask then ask:FireServer(name) end
end

return Hands
