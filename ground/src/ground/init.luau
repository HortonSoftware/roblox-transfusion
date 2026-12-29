--!nocheck
--!optimize 2
-- Step one of the first proof, written by hand in plain Luau: does Roblox's Server Authority carry what the framework
-- wants to leave to it? Two machines with drivers, a door that only the server shuts, a crowd of 200.
-- `step` runs on the server and on each device. All else here is the trial: it forces the two apart and measures.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local HttpService = game:GetService("HttpService")
local PhysicsService = game:GetService("PhysicsService")

local SERVER = RunService:IsServer()
local NONE = Enum.PredictionStatus.None
local HZ, WALK, BOOST, LASTS, EVERY = 60, 24, 90, 0.3, 3
local HOME = { Vector3.new(-30, 3.05, 0), Vector3.new(30, 3.05, 0) }
local me = Players.LocalPlayer
local M = {}

-- What the trial sets, on the server only.
-- refuse: the server says no to a boost, for a reason that no device knows. touch: what it then writes. second: once a second, too.
local rules = { refuse = false, touch = "none", second = false, second_kind = "model", crowd = false, bump = true, ram = false, tracks = true }
local cost = { n = 0, sum = 0, worst = 0 }

-- ------------------------------------------------------------------ the step
local touches = 0
-- Writes something harmless on what a player's device guesses, so that Roblox compares it again.
local function touch(kind, model, body, root)
	touches += 1
	if kind == "model" or kind == "all" then model:SetAttribute("Touch", touches) end
	if kind == "body" then body:SetAttribute("Touch", touches) end -- not the root of its assembly
	if kind == "top" or kind == "all" then body.AssemblyRootPart:SetAttribute("Touch", touches) end
	if kind == "root" or kind == "all" then root:SetAttribute("Touch", touches) end
	if kind == "place" or kind == "all" then body.CFrame += Vector3.new(0, if touches % 2 == 0 then 0.002 else -0.002, 0) end
	if kind == "speed" then body.AssemblyLinearVelocity += Vector3.new(0, 0.02, 0) end
	if kind == "field" then model:SetAttribute("BoostedAt", model:GetAttribute("BoostedAt") - 0.001) end
end

local function drive(model, body, root, input, now)
	local push, down = input.Drive:GetState(), input.Boost:GetState()
	if push ~= push or push.Magnitude > 1.01 then push = Vector2.zero end
	local was = root:GetAttribute("BoostDown") == true
	if down ~= was then root:SetAttribute("BoostDown", down) end
	local at = model:GetAttribute("BoostedAt")
	if down and not was and now - at >= EVERY then
		if SERVER and rules.refuse then touch(rules.touch, model, body, root)
		else at = now; model:SetAttribute("BoostedAt", now) end
	end
	local boosting, vel, dir = now - at < LASTS, body.AssemblyLinearVelocity, Vector3.new(push.X, 0, -push.Y)
	if not boosting and dir.Magnitude > 0 and body.CFrame.LookVector:Dot(dir.Unit) < 0.9999 then
		body.CFrame = CFrame.lookAlong(body.Position, dir.Unit)
	end
	local want = if boosting then body.CFrame.LookVector * BOOST else dir * WALK
	if (want.X - vel.X) ^ 2 + (want.Z - vel.Z) ^ 2 > 1e-4 then body.AssemblyLinearVelocity = Vector3.new(want.X, vel.Y, want.Z) end
end

local crowd = {}
local function swarm(w)
	local at = {}
	for i = 1, 2 do local m = w:FindFirstChild("Mech" .. i); if m then table.insert(at, m.Body.Position) end end
	for _, root in crowd do
		local p, best, far = root.Position, nil, math.huge
		for _, q in at do local d = (q - p).Magnitude; if d < far then best, far = q, d end end
		local v = root.AssemblyLinearVelocity
		local d = Vector3.new(best.X - p.X, 0, best.Z - p.Z)
		local want = if far < 9 then Vector3.zero else d.Unit * 14
		root.AssemblyLinearVelocity = Vector3.new(want.X, v.Y, want.Z)
	end
end

-- The kaiju of this trial is the second machine without a pilot: it runs at the first one, for a second and a half, turns back, and again.
local function ram(w, now)
	local k, prey = w.Mech2.Body, w.Mech1.Body
	local beat = now % 3
	local d = if beat < 1.5 then prey.Position - k.Position else HOME[2] - k.Position
	d = Vector3.new(d.X, 0, d.Z)
	local far = d.Magnitude
	local want = if far < 1 then Vector3.zero else d.Unit * (if beat < 1.5 then 60 else 40)
	k.AssemblyLinearVelocity = Vector3.new(want.X, k.AssemblyLinearVelocity.Y, want.Z)
end

local follow, wreck -- the trial's eyes; see below
local function step(dt)
	local t0, now = os.clock(), time()
	local w = workspace:FindFirstChild("World")
	if not w then return end
	if not SERVER then follow(w, now) end
	for i = 1, 2 do
		local model = w:FindFirstChild("Mech" .. i)
		local body, seat = model and model:FindFirstChild("Body"), model and model:FindFirstChild("Seat")
		local hum = body and seat and seat.Occupant
		local player = hum and Players:GetPlayerFromCharacter(hum.Parent)
		-- A device guesses for its own player only. Of parts that hang together Roblox marks only the root part, and the model.
		if not player or not SERVER and (player ~= me or RunService:GetPredictionStatus(body.AssemblyRootPart) == NONE) then continue end
		local root, input = hum.Parent:FindFirstChild("HumanoidRootPart"), player:FindFirstChild("GroundInput")
		if not (root and input) then continue end
		if SERVER and wreck == i then
			model:SetAttribute("Health", 0); body.AssemblyLinearVelocity = Vector3.zero
			continue
		end
		drive(model, body, root, input, now)
		if SERVER and rules.second and math.floor(now) ~= math.floor(now - dt) then touch(rules.second_kind, model, body, root) end
	end
	if SERVER and rules.crowd then swarm(w) end
	if rules.ram and (SERVER or RunService:GetPredictionStatus(w.Mech2.Body.AssemblyRootPart) ~= NONE) then ram(w, now) end
	if SERVER and rules.tracks then
		local n = math.round(now * HZ)
		for _, f in w.Tracks:GetChildren() do f:SetAttribute("N", n) end
	end
	local ms = (os.clock() - t0) * 1000
	cost.n += 1; cost.sum += ms; cost.worst = math.max(cost.worst, ms)
end

-- ------------------------------------------------------------------ the world, built by the server
local function part(name, size, at, parent, anchored)
	local p = Instance.new("Part")
	p.Name, p.Size, p.CFrame, p.Anchored = name, size, CFrame.new(at), anchored
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function build()
	local old = workspace:FindFirstChild("Baseplate")
	if old then old:Destroy() end
	-- Two groups, so that the trial can say whether the crowd bumps into machines, players and itself.
	PhysicsService:RegisterCollisionGroup("Guessed"); PhysicsService:RegisterCollisionGroup("Crowd")
	local w = Instance.new("Folder")
	w.Name = "World"
	part("Floor", Vector3.new(1600, 4, 1600), Vector3.new(0, -2, 0), w, true).Color = Color3.fromRGB(70, 80, 75)
	for i, home in HOME do
		local model = Instance.new("Model")
		model.Name = "Mech" .. i
		local body = part("Body", Vector3.new(6, 6, 6), home, model, false)
		body.Color, body.CustomPhysicalProperties = Color3.fromHSV(i * 0.4, 0.6, 0.8), PhysicalProperties.new(1, 0, 0)
		local up = Instance.new("Attachment")
		up.Axis, up.Parent = Vector3.yAxis, body
		local keep = Instance.new("AlignOrientation")
		keep.Mode, keep.AlignType = Enum.OrientationAlignmentMode.OneAttachment, Enum.AlignType.PrimaryAxisParallel
		keep.PrimaryAxis, keep.Attachment0, keep.RigidityEnabled, keep.Parent = Vector3.yAxis, up, true, body
		local seat = Instance.new("Seat")
		seat.Name, seat.Size, seat.CFrame, seat.Parent = "Seat", Vector3.new(2, 1, 2), CFrame.new(home + Vector3.new(0, 3.5, 0)), model
		local weld = Instance.new("WeldConstraint")
		weld.Part0, weld.Part1, weld.Parent = body, seat, seat
		model.PrimaryPart = body
		body.CollisionGroup, seat.CollisionGroup = "Guessed", "Guessed"
		model:SetAttribute("BoostedAt", -100); model:SetAttribute("Health", 100); model:SetAttribute("Touch", 0)
		body:SetAttribute("Touch", 0)
		model.Parent = w
	end
	-- The door: up in the way, or down in the ground.
	part("Wall", Vector3.new(40, 14, 1), Vector3.new(-30, -20, -30), w, true).Color = Color3.fromRGB(200, 120, 60)
	local tracks = Instance.new("Folder")
	tracks.Name = "Tracks"
	for i = 1, 20 do local f = Instance.new("Folder"); f.Name = "T" .. i; f:SetAttribute("N", 0); f.Parent = tracks end
	tracks.Parent = w
	w.Parent = workspace
end
local function hatch(w, count)
	local side = math.ceil(math.sqrt(count))
	for i = 1, count do
		local m = Instance.new("Model")
		m.Name = "Crawler" .. i
		local root = part("Root", Vector3.new(2, 2, 2), Vector3.new((i % side - side / 2) * 5, 1.05, 90 + (i // side) * 5), m, false)
		root.CustomPhysicalProperties, m.PrimaryPart, m.Parent = PhysicalProperties.new(1, 0, 0), root, w
		root.CollisionGroup = "Crowd"
		crowd[i] = root
	end
end

-- ------------------------------------------------------------------ the trial on the server
local function serve()
	build()
	local tell, places = Instance.new("RemoteFunction"), {}
	local trace, beat = {}, { n = 0, sum = 0, worst = 0 }
	local function put(i)
		local model = workspace.World["Mech" .. i]
		model.Body.AssemblyLinearVelocity, model.Body.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
		model.Body.CFrame = CFrame.lookAlong(HOME[i], -Vector3.zAxis)
		model:SetAttribute("BoostedAt", -100); model:SetAttribute("Health", 100)
	end
	local function board(player, character)
		local hum = character:WaitForChild("Humanoid")
		character:WaitForChild("HumanoidRootPart"); task.wait(1)
		for _, p in character:GetDescendants() do if p:IsA("BasePart") then p.CollisionGroup = "Guessed" end end
		local i = places[player]
		if i then workspace.World["Mech" .. i].Seat:Sit(hum) end
	end
	local function join(player)
		local input = Instance.new("InputContext")
		input.Name = "GroundInput"
		for name, kind in { Drive = Enum.InputActionType.Direction2D, Boost = Enum.InputActionType.Bool } do
			local action, bind = Instance.new("InputAction"), Instance.new("InputBinding")
			action.Name, action.Type = name, kind
			bind.Name, bind.Type, bind.Parent = "Script", Enum.InputBindingType.Scriptable, action
			action.Parent = input
		end
		input.Parent = player
		-- The zero of the trial walks: Roblox's own character, pushed by a script instead of a key.
		task.spawn(function()
			local move = player:WaitForChild("InputContexts"):WaitForChild("CharacterContext"):WaitForChild("MoveAction")
			local bind = Instance.new("InputBinding")
			bind.Name, bind.Type, bind.Parent = "Script", Enum.InputBindingType.Scriptable, move
		end)
		places[player] = if #Players:GetPlayers() == 1 then 1 else 2
		player.CharacterAdded:Connect(function(c) board(player, c) end)
		if player.Character then board(player, player.Character) end
	end
	Players.PlayerAdded:Connect(join)
	for _, p in Players:GetPlayers() do task.spawn(join, p) end

	RunService.PostSimulation:Connect(function(dt)
		beat.n += 1; beat.sum += dt; beat.worst = math.max(beat.worst, dt)
		for i = 1, 2 do
			local m = workspace.World["Mech" .. i]
			local p, list = m.Body.Position, trace[i] or {}
			trace[i] = list
			list[#list + 1] = { time(), p.X, p.Z, m:GetAttribute("BoostedAt") }
			if #list > 1500 then table.move(list, 301, #list, 1); for k = #list, #list - 299, -1 do list[k] = nil end end
			if wreck == i and m:GetAttribute("Health") == 0 then
				local hum = m.Seat.Occupant
				if hum then hum.Sit = false end
			end
		end
	end)

	tell.Name = "GroundTell"
	tell.OnServerInvoke = function(player, what, arg)
		local i = places[player]
		local m = workspace.World["Mech" .. i]
		if what == "set" then for k, v in arg do rules[k] = v end
			workspace.World.Wall.Position = Vector3.new(HOME[i].X, if arg.wall then 7 else -20, -30)
			if arg.crowd and #crowd == 0 then hatch(workspace.World, 200) end
			local g = if arg.bump == false then "Crowd" else "Guessed"
			workspace.World.Mech2.Body.CollisionGroup, workspace.World.Mech2.Seat.CollisionGroup = g, g
			-- With two pilots the second one sits on it and must pass through the first one as well.
			local second = workspace.World.Mech2.Seat.Occupant
			if second then for _, p in second.Parent:GetDescendants() do if p:IsA("BasePart") then p.CollisionGroup = g end end end
			if not arg.ram and not arg.pair then workspace.World.Mech2.Body.AssemblyLinearVelocity = Vector3.zero; workspace.World.Mech2.Body.CFrame = CFrame.new(HOME[2]) end
			PhysicsService:CollisionGroupSetCollidable("Crowd", "Crowd", rules.bump)
			PhysicsService:CollisionGroupSetCollidable("Crowd", "Guessed", rules.bump)
		elseif what == "home" then wreck = nil; put(i); if not m.Seat.Occupant then m.Seat:Sit(player.Character.Humanoid) end
		elseif what == "shove" then m.Body.CFrame += Vector3.new(6, 0, 0)
		elseif what == "wreck" then wreck = i
		elseif what == "stand" then local hum = player.Character.Humanoid; hum.Sit = false; task.wait(0.3); player.Character:PivotTo(CFrame.new(HOME[i] + Vector3.new(0, 1, 20)))
		elseif what == "trace" then local out = {}; for _, r in trace[i] do if r[1] >= arg then out[#out + 1] = r end end; return out
		elseif what == "cost" then
			local out = { step = cost.sum / math.max(1, cost.n), worst = cost.worst, steps = cost.n, beat = 1000 * beat.sum / math.max(1, beat.n), worst_beat = 1000 * beat.worst, touches = touches }
			cost = { n = 0, sum = 0, worst = 0 }; beat = { n = 0, sum = 0, worst = 0 }
			return out
		end
		return true
	end
	tell.Parent = ReplicatedStorage
end

-- ------------------------------------------------------------------ the trial on the device
local mine                       -- the body that my device guesses
local hist, batch, batches = {}, nil, {}
follow = function(w, now)
	local k, again = math.round(now * HZ), RunService:IsResimulating()
	local pos = mine and mine.Parent and mine.Position
	if again then
		-- Roblox plays steps again: how far was my first guess from what it says now?
		batch = batch or { at = os.clock(), steps = 0, first = 0, worst = 0, last = 0 }
		local old = hist[k]
		if old and pos then
			local far = (old - pos).Magnitude
			if batch.steps == 0 then batch.first = far end
			batch.worst, batch.last = math.max(batch.worst, far), far
		end
		batch.steps += 1
	elseif batch then batches[#batches + 1] = batch; batch = nil end
	hist[k] = pos; hist[k - 600] = nil
end

local function device()
	local w, tell = workspace:WaitForChild("World"), ReplicatedStorage:WaitForChild("GroundTell")
	local input = me:WaitForChild("GroundInput")
	local stick, button = input:WaitForChild("Drive"):WaitForChild("Script"), input:WaitForChild("Boost"):WaitForChild("Script")
	local model, results, state = nil, {}, "waiting"
	local frames, log = { n = 0, sum = 0, worst = 0, mixed = 0, spread = 0, net = 0, nets = 0 }, nil
	local stats = game:GetService("Stats")

	RunService.RenderStepped:Connect(function(dt)
		frames.n += 1; frames.sum += dt; frames.worst = math.max(frames.worst, dt)
		local low, high = math.huge, -math.huge
		for _, f in w.Tracks:GetChildren() do local n = f:GetAttribute("N"); low, high = math.min(low, n), math.max(high, n) end
		if low ~= high then frames.mixed += 1; frames.spread = math.max(frames.spread, high - low) end
		if frames.n % 15 == 0 then frames.net += stats.DataReceiveKbps + stats.PhysicsReceiveKbps; frames.nets += 1 end
		if log and mine then
			local p = mine.Position
			log[#log + 1] = { os.clock(), time(), p.X, p.Z, model:GetAttribute("BoostedAt"), #batches, model:GetAttribute("Health"), model.Seat.Occupant ~= nil }
		end
	end)
	local function fresh() frames = { n = 0, sum = 0, worst = 0, mixed = 0, spread = 0, net = 0, nets = 0 }; cost = { n = 0, sum = 0, worst = 0 }; batches = {} end
	local function seen()
		local out = { frames = frames.n, frame_ms = 1000 * frames.sum / math.max(1, frames.n), worst_frame_ms = 1000 * frames.worst, mixed = frames.mixed, spread = frames.spread, kbps = frames.net / math.max(1, frames.nets) }
		out.step_ms, out.worst_step_ms, out.steps = cost.sum / math.max(1, cost.n), cost.worst, cost.n
		local far, over1, over2, replayed = 0, 0, 0, 0
		for _, b in batches do replayed += b.steps; far = math.max(far, b.last); if b.last > 1 then over1 += 1 end; if b.last > 2 then over2 += 1 end end
		out.put_back, out.replayed, out.farthest, out.over1, out.over2 = #batches, replayed, far, over1, over2
		return out
	end

	-- One forced case: from rest at home, `act` parts the two sides, then `last` seconds of looking.
	local function case(name, set, act, last)
		set.refuse, set.touch, set.second, set.wall = set.refuse == true, set.touch or "none", set.second == true, set.wall == true
		tell:InvokeServer("set", set); tell:InvokeServer("home")
		stick:Fire(Vector2.zero); button:Fire(false)
		task.wait(1.1)
		local w_, start = w, time()
		w_.Wall.Position = Vector3.new(w_.Wall.Position.X, if set.wall_here ~= nil then set.wall_here else w_.Wall.Position.Y, w_.Wall.Position.Z)
		fresh(); log = {}
		local from = mine.Position
		local clock = os.clock()
		act()
		task.wait(last)
		local mylog = log; log = nil
		stick:Fire(Vector2.zero); button:Fire(false)
		task.wait(0.5)
		local theirs = tell:InvokeServer("trace", start - 0.5)
		-- Compare at the same moment of the game's own time.
		local out = { name = name, set = set, clock = clock, off_at_start = (Vector2.new(from.X, from.Z) - Vector2.new(HOME[1].X, HOME[1].Z)).Magnitude, away = 0, seen = seen(), server = tell:InvokeServer("cost") }
		local j, last_bad, last_bad_field, first_bad = 1, nil, nil, nil
		for _, r in mylog do
			while theirs[j + 1] and theirs[j + 1][1] <= r[2] + 1e-4 do j += 1 end
			local s = theirs[j]
			if not s then continue end
			local far = math.sqrt((r[3] - s[2]) ^ 2 + (r[4] - s[3]) ^ 2)
			r[9] = far
			out.away = math.max(out.away, far)
			if far > 1 then last_bad = r[1]; first_bad = first_bad or r[1] end
			if math.abs(r[5] - s[4]) > 0.01 then last_bad_field = r[1] end
			if out.health == nil and r[7] == 0 then out.health = r[1] - clock end
			if out.out_of_seat == nil and not r[8] then out.out_of_seat = r[1] - clock end
		end
		local ends = mylog[#mylog][1]
		out.first_off = first_bad and first_bad - clock
		out.place_back = if last_bad == nil then 0 elseif ends - last_bad < 0.05 then "never" else last_bad - clock
		out.field_back = if last_bad_field == nil then 0 elseif ends - last_bad_field < 0.05 then "never" else last_bad_field - clock
		out.log, out.theirs = mylog, theirs
		results[#results + 1] = out
	end

	local function tap() button:Fire(true); task.wait(0.1); button:Fire(false) end
	local acts = {
		rest = { { refuse = true }, function() tap() end, 3 },
		moving = { { refuse = true }, function() stick:Fire(Vector2.new(0, 1)); task.wait(0.5); tap() end, 3 },
		wall = { { wall = true, wall_here = -20 }, function() stick:Fire(Vector2.new(0, 1)); task.wait(2); stick:Fire(Vector2.zero) end, 1.5 },
		jumped = { {}, function() RunService.Heartbeat:Wait(); mine.CFrame += Vector3.new(0, 0, -20) end, 3 },
		shove = { {}, function() task.spawn(tell.InvokeServer, tell, "shove") end, 1.5 },
		wreck = { {}, function() stick:Fire(Vector2.new(0, 1)); task.wait(0.4); task.spawn(tell.InvokeServer, tell, "wreck"); task.wait(1); stick:Fire(Vector2.zero) end, 0.5 },
		boost = { {}, function() tap() end, 1.5 },
		drive = { {}, function() for _, v in { Vector2.new(0, 1), Vector2.new(1, 0), Vector2.new(0, -1) } do stick:Fire(v); task.wait(0.6) end; stick:Fire(Vector2.zero) end, 0.6 },
	}
	-- Honest driving: the same turns each time, a boost now and then.
	local function honest(seconds, set)
		set.touch, set.second = set.touch or "none", set.second == true
		set.ram = set.ram == true
		RunService:SetPredictionMode(w.Mech2, if set.guess then Enum.PredictionMode.On else Enum.PredictionMode.Automatic)
		rules.ram = set.ram and set.guess == "with its rule"
		w.Mech2.Body.CollisionGroup, w.Mech2.Seat.CollisionGroup = if set.bump == false then "Crowd" else "Guessed", if set.bump == false then "Crowd" else "Guessed"
		tell:InvokeServer("set", set); tell:InvokeServer("home"); task.wait(1.1)
		tell:InvokeServer("cost"); fresh()
		local random, from, turn, boosted = Random.new(7), os.clock(), 0, 0
		while os.clock() - from < seconds do
			local t = os.clock() - from
			if t >= turn then turn = t + random:NextNumber(0.3, 0.9); local a = random:NextNumber(0, 2 * math.pi); stick:Fire(Vector2.new(math.cos(a), math.sin(a)) * (if random:NextNumber() < 0.15 then 0 else 1)) end
			if t >= boosted + 3.4 then boosted = t; task.spawn(tap) end
			task.wait()
		end
		stick:Fire(Vector2.zero)
		results[#results + 1] = { name = "honest", set = set, seen = seen(), server = tell:InvokeServer("cost"), kaiju = RunService:GetPredictionStatus(w.Mech2.Body.AssemblyRootPart).Name }
		rules.ram = false
	end
	-- Two players on one server: each runs at the other half of the time, and each device looks at its own machine.
	local function pair(seconds, set)
		set.touch, set.second, set.pair = set.touch or "model", set.second ~= false, true
		tell:InvokeServer("set", set); tell:InvokeServer("home"); task.wait(1.1)
		tell:InvokeServer("cost"); fresh()
		local other = if model.Name == "Mech1" then w.Mech2.Body else w.Mech1.Body
		local random, from, turn, boosted, nearest, met = Random.new(if model.Name == "Mech1" then 7 else 8), os.clock(), 0, 0, math.huge, 0
		while os.clock() - from < seconds do
			local t, d = os.clock() - from, other.Position - mine.Position
			if t >= turn then
				turn = t + random:NextNumber(0.3, 0.9)
				local a, at = random:NextNumber(0, 2 * math.pi), Vector2.new(d.X, -d.Z)
				stick:Fire(if random:NextNumber() < 0.6 and at.Magnitude > 0.1 then at.Unit else Vector2.new(math.cos(a), math.sin(a)))
			end
			if t >= boosted + 3.4 then boosted = t; task.spawn(tap) end
			nearest = math.min(nearest, d.Magnitude); if d.Magnitude < 7 then met += 1 end
			task.wait()
		end
		stick:Fire(Vector2.zero)
		results[#results + 1] = { name = "pair", set = set, seen = seen(), server = tell:InvokeServer("cost"), nearest = nearest, frames_near = met, mine = model.Name, statuses = M.statuses() }
	end
	-- The other zero: Roblox's own character walks the same turns, without anything of ours.
	local function walk(seconds, set)
		tell:InvokeServer("set", set); tell:InvokeServer("stand"); task.wait(1.1)
		local was, bind = mine, me.InputContexts.CharacterContext.MoveAction:WaitForChild("Script")
		mine = me.Character.HumanoidRootPart
		local at = mine.Position
		tell:InvokeServer("cost"); fresh()
		local random, from, turn, gone = Random.new(7), os.clock(), 0, 0
		while os.clock() - from < seconds do
			local t = os.clock() - from
			if t >= turn then turn = t + random:NextNumber(0.3, 0.9); local a = random:NextNumber(0, 2 * math.pi); bind:Fire(Vector2.new(math.cos(a), math.sin(a))) end
			gone += (mine.Position - at).Magnitude; at = mine.Position
			task.wait()
		end
		bind:Fire(Vector2.zero)
		results[#results + 1] = { name = "walk", set = set, gone = gone, seen = seen(), server = tell:InvokeServer("cost") }
		mine = was
	end
	-- The zero: the same line, only looking, nobody moves anything.
	local function still(seconds, set)
		tell:InvokeServer("set", set); tell:InvokeServer("home"); task.wait(1.1)
		tell:InvokeServer("cost"); fresh(); task.wait(seconds)
		results[#results + 1] = { name = "still", set = set, seen = seen(), server = tell:InvokeServer("cost") }
	end

	local port = Instance.new("BindableFunction")
	port.Name = "GroundDo"
	port.OnInvoke = function(what, arg)
		if what == "state" then return HttpService:JSONEncode({ state = state, results = #results, statuses = M.statuses() })
		elseif what == "run" then
			results, state = {}, "running"
			task.spawn(function()
				local ok, why = pcall(function()
					for _, one in HttpService:JSONDecode(arg) do
						if one.kind == "honest" then honest(one.seconds, one.set or {})
						elseif one.kind == "still" then still(one.seconds, one.set or {})
						elseif one.kind == "walk" then walk(one.seconds, one.set or {})
						elseif one.kind == "pair" then pair(one.seconds, one.set or {})
						else
							local a, set = acts[one.kind], {}
							for k, v in a[1] do set[k] = v end
							for k, v in one.set or {} do set[k] = v end
							case(one.kind, set, a[2], a[3])
						end
					end
				end)
				state = if ok then "done" else "stopped: " .. tostring(why)
			end)
			return "started"
		elseif what == "short" then
			local out = {}
			for i, r in results do local c = table.clone(r); c.log, c.theirs = nil, nil; out[i] = c end
			return HttpService:JSONEncode(out)
		elseif what == "long" then return HttpService:JSONEncode(results[arg]) end
	end
	function M.statuses()
		local out = { me = me.Name }
		local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
		local function say(name, x) out[name] = if x then RunService:GetPredictionStatus(x).Name else "not here" end
		say("root", root); say("humanoid", me.Character and me.Character:FindFirstChildOfClass("Humanoid"))
		for i = 1, 2 do local m = w:FindFirstChild("Mech" .. i); say("model" .. i, m); say("body" .. i, m and m:FindFirstChild("Body")); say("seat" .. i, m and m:FindFirstChild("Seat")); say("top" .. i, m and m:FindFirstChild("Body") and m.Body.AssemblyRootPart) end
		say("wall", w:FindFirstChild("Wall")); say("track", w.Tracks:FindFirstChild("T1")); say("crawler", w:FindFirstChild("Crawler1") and w.Crawler1:FindFirstChild("Root"))
		local near = 0
		for i = 1, 200 do local c = w:FindFirstChild("Crawler" .. i); if c and c:FindFirstChild("Root") and RunService:GetPredictionStatus(c.Root) ~= NONE then near += 1 end end
		out.crawlers_guessed = near
		return out
	end
	port.Parent = ReplicatedStorage
	-- Whichever machine I am put into is mine.
	while not mine do
		task.wait(0.1)
		for i = 1, 2 do
			local m = w:FindFirstChild("Mech" .. i)
			local s = m and m:FindFirstChild("Seat")
			local hum = s and s.Occupant
			if hum and hum.Parent == me.Character then model, mine = m, m:WaitForChild("Body"); HOME[1] = HOME[i] end
		end
	end
	state = "ready"
end

function M.start()
	if SERVER then serve() else task.spawn(device) end
	RunService:BindToSimulation(step, Enum.StepFrequency.Hz60)
end
return M
