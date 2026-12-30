--!nocheck
-- The named checks of the gym, for a copy of the place while it plays: `blood run -- build gym checks`, gate push, Play. They
-- begin by themselves on both sides. The device presses what a player would press, through the actions' own bindings, never a
-- key or the mouse; the server only tells it what is true there. One line for each stands in the output and in `Lines`. With two
-- players the first one does all that, and the second one looks on.
-- Behind each line stands how many steps a second the server and this device have made meanwhile: 60, unless Studio lost time. Then
-- a check that measures speeds or waits for something can fail for that alone.
-- `plant NAME: "OLD" => "NEW"` puts the game's code beside them once more with that change, to come as new code while it plays.
-- plant Stops: "function own.swarm(c: Crawler, mechs: Place.Things<Mech>, step: Place.Step)\n" => "function own.swarm(c: Crawler, mechs: Place.Things<Mech>, step: Place.Step)\n\tif c.heat.burnt.at == -7 then error(\"planted\") end\n"
-- plant Faster: "local WALK = 24" => "local WALK = 48"
local CollectionService = game:GetService("CollectionService")
local LogService = game:GetService("LogService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Blood = script.Parent

local steps = 0
RunService:BindToSimulation(function() if not RunService:IsResimulating() then steps += 1 end end)

local function one(tag) return CollectionService:GetTagged(tag)[1] end
local function until_true(f, seconds)
	local to = os.clock() + (seconds or 3)
	repeat
		local v = f()
		if v then return v end
		task.wait()
	until os.clock() > to
	return nil
end
--- What went wrong in the output, without what a check planted.
local function troubles()
	local out = {}
	for _, l in LogService:GetLogHistory() do
		local bad = l.messageType == Enum.MessageType.MessageError or (l.messageType == Enum.MessageType.MessageWarning and string.find(l.message, "^Blood"))
		if bad and not string.find(l.message, "planted") and not string.find(l.message, "Asset type does not match") and not string.find(l.message, "attribute 'Gate", 1, true) then table.insert(out, string.sub(l.message, 1, 300)) end
	end
	return out
end

-- ------------------------------------------------------------ what the server does for a check
local Do = {}
function Do.attr(_, tag, name) return one(tag):GetAttribute(name) end
function Do.set(_, tag, name, v) one(tag):SetAttribute(name, v) end
function Do.spot(_, tag) return one(tag).PrimaryPart.Position end
function Do.move(_, tag, at) one(tag).PrimaryPart.CFrame = CFrame.new(at) end
function Do.me(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end
--- Puts them somewhere, at rest: who has just jumped out of a machine that was thrown back would fly on from there.
function Do.put(player, at)
	player.Character:PivotTo(CFrame.new(at))
	player.Character.PrimaryPart.AssemblyLinearVelocity = Vector3.zero
end
function Do.sits(player)
	local seat = one("Mech"):FindFirstChildWhichIsA("Seat", true)
	return seat.Occupant ~= nil and seat.Occupant.Parent == player.Character
end
function Do.kill(player) player.Character:FindFirstChildOfClass("Humanoid").Health = 0 end
function Do.try(_, what, a) return Blood.Try:Invoke(what, a) end
function Do.shelf(player)
	local has = Blood.Try:Invoke("shelf", if player.UserId > 0 then player.UserId else 1e12 - player.UserId)
	return if has then game:GetService("HttpService"):JSONEncode(has) else nil
end
function Do.plant(_, name)
	local code = script[name]:Clone()
	code:SetAttribute("Files", #code:GetChildren())
	code.Parent = Blood
end
--- Crawlers that come while the game runs, in a row beside `at`.
function Do.crawlers(_, at, count)
	for i = 1, count do
		local m, p = Instance.new("Model"), Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Parent = "Root", Vector3.new(2, 2, 2), CFrame.new(at + Vector3.new(0, 0, i * 6)), m
		p.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 100)
		m.Name, m.PrimaryPart, m.ModelStreamingMode, m.Parent = `Late{i}`, p, Enum.ModelStreamingMode.Persistent, workspace
		m:AddTag("Crawler")
	end
end
function Do.crawler(_, i)
	local m = workspace:FindFirstChild(`Late{i}`)
	return { at = m.PrimaryPart.Position, vel = m.PrimaryPart.AssemblyLinearVelocity, here = m:GetAttribute("Here"), squashed = m:GetAttribute("Squashed") }
end
function Do.mark(_, i, name, v) workspace[`Late{i}`]:SetAttribute(name, v) end

--- Puts one somewhere, at rest.
function Do.rest(_, i, at)
	local p = workspace[`Late{i}`].PrimaryPart
	p.CFrame, p.AssemblyLinearVelocity = CFrame.new(at), Vector3.zero
end
--- Somebody says a line on the radio.
function Do.say(_, text)
	local scene = one("Scene")
	if not scene then
		scene = Instance.new("Configuration")
		scene.Name, scene.Parent = "Radio", workspace
		scene:AddTag("Scene")
	end
	local said = until_true(function() return scene:FindFirstChild("Said") end, 2)
	if not said then return "the scene got no `Said`" end
	said.Value = text
	scene:SetAttribute("SaidAt", time())
	return nil
end
--- What the place of the second mission has and this hall has not. The training kaiju stays out of the place from now on.
function Do.mission()
	local at, old = one("Mech").PrimaryPart.Position, one("Kaiju")
	local new = old:Clone()
	old.Parent = nil
	new.Name = "KaijuTwo"
	for name, v in { Here = false, Health = 300, Full = 300 } do new:SetAttribute(name, v) end
	-- It was put away, held fast far below.
	new.PrimaryPart.Anchored = false
	new:PivotTo(CFrame.new(at + Vector3.new(0, 0, -30)))
	new.Parent = workspace
	for name, off in { Left = Vector3.new(-6, 0, 0), Right = Vector3.new(6, 0, 0), Back = Vector3.new(0, 0, 6) } do
		local p, weld = Instance.new("Part"), Instance.new("WeldConstraint")
		p.Name, p.Size, p.CanCollide, p.Massless = `Plate{name}`, Vector3.new(2, 2, 2), false, true
		p.CFrame = new.PrimaryPart.CFrame * CFrame.new(off)
		weld.Part0, weld.Part1, weld.Parent = new.PrimaryPart, p, p
		p.Parent = new
		p:AddTag("Plate")
	end
	for stand, off in { Bridge = Vector3.new(0, 0, -30), Docks = Vector3.new(30, 0, -30) } do
		local p = Instance.new("Part")
		p.Name, p.Anchored, p.CanCollide, p.CanQuery, p.Transparency, p.CFrame = `{stand}Spot`, true, false, false, 1, CFrame.new(at + off)
		p:SetAttribute("Stand", stand)
		p.Parent = workspace
		p:AddTag("Spot")
	end
	local mission, scene = Instance.new("Configuration"), Instance.new("Configuration")
	workspace.Shots:SetAttribute("Harbour", CFrame.lookAt(at + Vector3.new(30, 14, 30), at))
	mission.Name, scene.Name, scene.Parent = "Mission", "Harbour", mission
	mission:AddTag("Mission")
	scene:AddTag("Scene")
	mission.Parent = workspace
end
function Do.troubles() return troubles() end
function Do.steps() return steps, os.clock() end

-- ------------------------------------------------------------ the checks, on the device
local function play()
	local me, server = Players.LocalPlayer, script:WaitForChild("Do", 20)
	local lines = Instance.new("StringValue")
	lines.Name, lines.Parent = "Lines", script
	local held, all = 0, 0
	local function say(line) print(line); lines.Value ..= line .. "\n" end
	--- How long it is until the answer is called, and how many steps a second both sides make meanwhile. Each goes by its own clock.
	local function pace()
		local there, there_from = server:InvokeServer("steps")
		local here, from = steps, os.clock()
		return function()
			local mine, seconds = steps - here, os.clock() - from
			if seconds < 0.5 then return string.format("%.1f s", seconds) end
			local now, there_now = server:InvokeServer("steps")
			return string.format("%.1f s, %.0f and %.0f steps a second", seconds, (now - there) / (there_now - there_from), mine / seconds)
		end
	end
	local whole = pace()
	--- Nothing or a text for "it holds", with something worth reading; `error` for "it does not".
	local function check(name, f, longest)
		local paced = pace()
		local from, done, fine, said = os.clock(), false, false, nil
		local run = task.spawn(function()
			fine, said = pcall(f)
			done = true
		end)
		while not done and os.clock() - from < (longest or 25) do task.wait() end
		if not done then task.cancel(run); said = `no end after {longest or 25} s` end
		all += 1
		if fine then held += 1 end
		say(`{if fine then "ok  " else "FAIL"} {name}{if said then `: {string.gsub(tostring(said), "^[^:]*:%d+: ", "")}` else ""} ({paced()})`)
	end
	local function must(v, why) if not v then error(why, 0) end return v end
	local function ask(...) return server:InvokeServer(...) end
	local function press(name, down) me.Drive[name].Script:Fire(down) end
	local function tap(name) press(name, true); task.wait(0.1); press(name, false) end
	local function push(v) me.Blood.Push.Script:Fire(v) end
	local function stick(v) me.InputContexts.CharacterContext.MoveAction.Script:Fire(v) end
	local function root() local c = me.Character; return c and c:FindFirstChild("HumanoidRootPart") end
	local function flat(v) return Vector3.new(v.X, 0, v.Z) end
	local function speed(tag) return flat(one(tag).PrimaryPart.AssemblyLinearVelocity).Magnitude end
	local function n(v) return string.format("%.1f", v) end
	--- What this player keeps: it stands in a box that comes to their device alone.
	local function kept(name) local box = me.PlayerGui:FindFirstChild("BloodKept"); return box and box:GetAttribute(name) end
	local function button(name)
		for _, d in me.PlayerGui.Hud:GetDescendants() do if d:IsA("GuiButton") and d:GetAttribute("Asks") == name then return d end end
		return nil
	end
	local function hears(line, seconds)
		local radio = me.PlayerGui.Hud.Radio
		must(until_true(function() return radio.Text == line end, seconds), `the radio says "{radio.Text}" and not "{line}"`)
	end
	--- In a film.
	local function camera_at(shot)
		local to = workspace.Shots:GetAttribute(shot).Position
		must(until_true(function() return (workspace.CurrentCamera.CFrame.Position - to).Magnitude < 0.1 end, 5), `the camera does not stand at "{shot}"`)
	end
	--- Goes to a thing, looks at its prompt and presses it.
	local function use(thing, away)
		local prompt, camera = thing:FindFirstChildWhichIsA("ProximityPrompt", true), workspace.CurrentCamera
		local at = thing.PrimaryPart.Position
		ask("put", at + away)
		must(until_true(function() return root() and (root().Position - at - away).Magnitude < 4 end), "the figure did not get there")
		camera.CameraType, camera.CFrame = Enum.CameraType.Scriptable, CFrame.lookAt(at + away * 2 + Vector3.new(0, 8, 0), at)
		task.wait(0.4)
		local pressed = false
		local ear = prompt.Triggered:Connect(function() pressed = true end)
		prompt:InputHoldBegin()
		task.wait(prompt.HoldDuration + 0.1)
		prompt:InputHoldEnd()
		camera.CameraType = Enum.CameraType.Custom
		until_true(function() return pressed end, 1)
		ear:Disconnect()
		return pressed
	end
	local function out()
		if not ask("sits") then return end
		me.InputContexts.CharacterContext.JumpAction.Script:Fire(true)
		task.wait(0.1)
		me.InputContexts.CharacterContext.JumpAction.Script:Fire(false)
		must(until_true(function() return not ask("sits") end, 2), "jumping does not get them out")
	end
	--- The farthest that a thing was from where its speed should have brought it, frame by frame.
	local function watch(part, seconds)
		local last, worst, from = part.Position, 0, os.clock()
		while os.clock() - from < seconds do
			local dt = RunService.PreRender:Wait()
			local now = part.Position
			worst = math.max(worst, (now - last).Magnitude - part.AssemblyLinearVelocity.Magnitude * math.max(dt, 1 / 60) * 1.5)
			last = now
		end
		return worst
	end

	local function sum() say(`{held} of {all} hold ({whole()})`) end

	if until_true(function() return me:GetAttribute("Looks") ~= nil end, 10) and me:GetAttribute("Looks") then
		local mech = until_true(function() return one("Mech") end, 10)
		local seat = mech:FindFirstChildWhichIsA("Seat", true)
		check("somebody else sits in the machine", function() must(until_true(function() return seat.Occupant and seat.Occupant.Parent ~= me.Character end, 60), "nobody") end, 61)
		check("what another player drives is only shown here", function()
			ask("put", ask("spot", "Mech") + Vector3.new(12, 2, 12))
			task.wait(1)
			local guessed = {}
			for _, p in mech:GetDescendants() do if p:IsA("BasePart") and RunService:GetPredictionStatus(p) ~= Enum.PredictionStatus.None then table.insert(guessed, p.Name) end end
			for _, p in seat.Occupant.Parent:GetDescendants() do if p:IsA("BasePart") and RunService:GetPredictionStatus(p) ~= Enum.PredictionStatus.None then table.insert(guessed, p.Name) end end
			must(#guessed == 0, `Roblox works out ahead: {table.concat(guessed, ", ")}`)
			must(not Blood.TryHere:Invoke("ahead").Mech, "its rules run ahead here")
			return `farthest jump in 4 s {n(watch(mech.PrimaryPart, 4))} studs`
		end)
		check("the prompt of a taken seat says so", function()
			local prompt = mech:FindFirstChildWhichIsA("ProximityPrompt", true)
			local camera = workspace.CurrentCamera
			camera.CameraType = Enum.CameraType.Scriptable
			local fine = until_true(function()
				ask("put", ask("spot", "Mech") + Vector3.new(5, 2, 0))
				camera.CFrame = CFrame.lookAt(mech.PrimaryPart.Position + Vector3.new(12, 10, 0), mech.PrimaryPart.Position)
				task.wait(0.3)
				return prompt.ObjectText ~= ""
			end, 6)
			camera.CameraType = Enum.CameraType.Custom
			must(fine, "it says nothing")
			return `"{prompt.ObjectText}"`
		end)
		check("a line of more than 50 letters reaches who only looks on", function()
			local long = string.rep("The kaiju is awake. ", 5)
			ask("say", long)
			must(until_true(function()
				for _, l in me.PlayerGui:GetDescendants() do if l:IsA("TextLabel") and l.Text == long then return true end end
				return false
			end, 5), "it is not on their screen")
			return `{#long} letters`
		end)
		check("what somebody keeps comes to their own device and to no other", function()
			must(until_true(function() return kept("Credits") end, 5), "it does not reach them")
			task.wait(1)
			local seen = {}
			for _, p in Players:GetPlayers() do
				if p == me then continue end
				if p:GetAttribute("Credits") ~= nil then table.insert(seen, `the Credits of {p.Name}`) end
				for _, d in p:GetDescendants() do if d.Name == "BloodKept" then table.insert(seen, d:GetFullName()) end end
			end
			must(#seen == 0, `seen here: {table.concat(seen, ", ")}`)
			return `mine reads {kept("Credits")} credits`
		end)
		sum()
		return
	end

	check("both sides run", function()
		must(until_true(function() return Blood:FindFirstChild("Ask") end, 10), "the server's side did not start")
		local a, b
		-- a place that has just begun is slow for some seconds
		until_true(function()
			ask("try", "cost"); Blood.TryHere:Invoke("cost")
			task.wait(1)
			a, b = ask("try", "cost"), Blood.TryHere:Invoke("cost")
			return a.steps > 50 and b.steps > 50
		end, 12)
		must(a.steps > 50, `the server did {a.steps} steps in a second`)
		must(b.steps > 50, `the device did {b.steps} steps in a second`)
		must(b.guesses, "Server Authority is off")
		return `server {a.steps} steps of {string.format("%.2f", a.ms)} ms, {a.rows} rows; device {b.steps} of {string.format("%.2f", b.ms)} ms, {b.rows} rows`
	end)
	check("the player is in the game with their save", function()
		must(until_true(function() return me:GetAttribute("Playing") end, 10), `not in after 10 s: {me:GetAttribute("Waiting")}`)
		must(until_true(function() return kept("Credits") == 500 end), `they have {kept("Credits")} credits and not 500`)
		must(until_true(root, 10), "no figure")
		must(until_true(function() return Blood.TryHere:Invoke("ahead")[me.Name] end, 3), "their device does not run them ahead")
	end)
	check("a value typed into Properties: the kaiju goes away", function()
		ask("set", "Kaiju", "Here", false)
		must(until_true(function() return one("Kaiju").PrimaryPart.Position.Y < -300 end), "it is still there")
	end)
	check("walk by the stick", function()
		ask("put", Vector3.new(20, 5, 0))
		task.wait(0.5)
		must(until_true(function() return flat(root().Position - ask("me")).Magnitude < 0.5 end, 5), "the device does not learn where the server has put them")
		local from, there = root().Position, ask("me")
		stick(Vector2.new(0, 1))
		task.wait(1)
		stick(Vector2.zero)
		task.wait(0.3)
		local far, far_there = flat(root().Position - from).Magnitude, flat(ask("me") - there).Magnitude
		must(far > 8, `{n(far)} studs in a second`)
		must(math.abs(far - far_there) < 2, `here {n(far)} studs, on the server {n(far_there)}`)
		return `{n(far)} studs in a second`
	end)
	local stand
	check("get in by the prompt", function()
		stand = ask("spot", "Mech")
		local pressed = use(one("Mech"), Vector3.new(6, 0, 0))
		must(pressed, "the prompt was not triggered")
		must(until_true(function() return ask("sits") end), "they do not sit in it on the server")
		must(until_true(function() local seat = one("Mech"):FindFirstChildWhichIsA("Seat", true); return seat.Occupant and seat.Occupant.Parent == me.Character end), "they do not sit in it here")
		must(until_true(function() return Blood.TryHere:Invoke("ahead").Mech end), `this device does not run it ahead: {RunService:GetPredictionStatus(one("Mech"))}`)
	end)
	check("drive", function()
		local mech = one("Mech")
		local from = mech.PrimaryPart.Position
		push(Vector3.new(1, 0, 0))
		local at = os.clock()
		must(until_true(function() return speed("Mech") > 20 end, 1), `after a second it drives {n(speed("Mech"))} studs a second`)
		local lag = os.clock() - at
		local worst = watch(mech.PrimaryPart, 0.7)
		push(Vector3.new(0, 0, 1))
		worst = math.max(worst, watch(mech.PrimaryPart, 0.7))
		local fast = speed("Mech")
		push(Vector3.zero)
		must(math.abs(fast - 24) < 1, `it drives {n(fast)} studs a second and not 24`)
		must(until_true(function() return speed("Mech") < 1 end, 1), "it does not stop")
		task.wait(0.4)
		local far = (mech.PrimaryPart.Position - ask("spot", "Mech")).Magnitude
		must(far < 0.5, `it stands {n(far)} studs from where the server has it`)
		return `{n((mech.PrimaryPart.Position - from).Magnitude)} studs away, moved {string.format("%.3f", lag)} s after the push, farthest jump {n(worst)}`
	end)
	check("drive by the stick, seen from the camera", function()
		stick(Vector2.new(0, 1))
		local fine = until_true(function() return speed("Mech") > 20 end, 1)
		local fast = speed("Mech")
		stick(Vector2.zero)
		must(fine, `it drives {n(fast)} studs a second`)
		must(until_true(function() return speed("Mech") < 1 end, 1), "it does not stop")
	end)
	check("boost, and not again at once", function()
		local mech, best = one("Mech"), 0
		press("Boost", true)
		until_true(function() best = math.max(best, speed("Mech")); return best > 80 end, 0.5)
		-- As long as a finger does. A press of a single step can be lost on its way to the server.
		task.wait(0.1)
		press("Boost", false)
		must(best > 80, `{n(best)} studs a second`)
		must(until_true(function() return (ask("attr", "Mech", "Boosted") or 0) > 0 end), "the server knows nothing of it")
		task.wait(0.6)
		best = 0
		press("Boost", true)
		until_true(function() best = math.max(best, speed("Mech")); return false end, 0.4)
		press("Boost", false)
		must(best < 30, `the second one went as well: {n(best)} studs a second`)
		local far = (mech.PrimaryPart.Position - ask("spot", "Mech")).Magnitude
		must(far < 1, `it stands {n(far)} studs from where the server has it`)
	end)
	check("a button says why it is grey", function()
		local b = me.PlayerGui.Hud:FindFirstChild("Boost", true)
		must(b, "there is no button Boost")
		task.wait(3)
		press("Boost", true)
		task.wait(0.1)
		press("Boost", false)
		must(until_true(function() return b:GetAttribute("Why") end, 1.5), "no reason right after a boost")
		local why, text = b:GetAttribute("Why"), b.Text
		must(not b.Interactable, "it can still be pressed")
		must(until_true(function() return b.Interactable and not b:GetAttribute("Why") end, 5), "it stays grey")
		return `"{why}", on it "{text}", then "{b.Text}" again`
	end)
	check("crawlers that come late run at the machine, and it runs them over", function()
		local at = ask("spot", "Mech")
		ask("crawlers", at + Vector3.new(40, 0, 0), 3)
		must(until_true(function() local m = workspace:FindFirstChild("Late2"); return m and m:GetAttribute("ThingId") end), "they are not there")
		local far = (ask("crawler", 2).at - at).Magnitude
		task.wait(1)
		local near = (ask("crawler", 2).at - ask("spot", "Mech")).Magnitude
		must(near < far - 8, `{n(far)} studs away, and after a second {n(near)}`)
		push(Vector3.new(1, 0, 0))
		must(until_true(function() return ask("crawler", 1).squashed ~= nil and ask("crawler", 1).here == false or ask("crawler", 2).here == false end, 3), "none was run over")
		push(Vector3.zero)
		return `{n(far)} studs away, after a second {n(near)}`
	end)
	check("a rule that stops at one thing goes on for the others", function()
		local at = ask("spot", "Mech")
		ask("mark", 3, "Burnt", -7)
		-- beside the machine and not under it
		for i = 1, 3 do ask("mark", i, "Here", true); ask("rest", i, at + Vector3.new(0, 0, 16 + i * 6)) end
		ask("plant", "Stops")
		must(until_true(function() return #ask("try", "stopped") > 0 end, 5), "nothing stopped")
		local stopped = ask("try", "stopped")
		must(#stopped == 1 and string.find(stopped[1], "crawler.swarm", 1, true), table.concat(stopped, " | "))
		ask("rest", 3, at + Vector3.new(0, 0, 50))
		-- The machine is on one side of them, then on the other: whoever still follows turns round.
		local speeds = {}
		for _, side in { 60, -60 } do
			ask("move", "Mech", at + Vector3.new(side, 0, 0))
			task.wait(0.5)
			table.insert(speeds, { ask("crawler", 1), ask("crawler", 2), ask("crawler", 3) })
		end
		ask("move", "Mech", at)
		local first, second = speeds[1], speeds[2]
		must((first[1].vel.X > 5 and second[1].vel.X < -5) or (first[2].vel.X > 5 and second[2].vel.X < -5), `the others do not turn round: {first[1].vel} to {second[1].vel}, here {second[1].here}, {second[1].at}; {first[2].vel} to {second[2].vel}, here {second[2].here}, {second[2].at}; the machine {ask("spot", "Mech")}`)
		must(first[3].vel.Magnitude < 1 and second[3].vel.Magnitude < 1, `the one it stopped at runs as well: {first[3].vel}, {second[3].vel}`)
		push(Vector3.new(1, 0, 0))
		must(until_true(function() return speed("Mech") > 20 end, 1), "the machine does not drive any more")
		push(Vector3.zero)
		return stopped[1]
	end)
	check("new code while somebody plays", function()
		ask("plant", "Faster")
		push(Vector3.new(0, 0, 1))
		local fine = until_true(function() return speed("Mech") > 40 end, 6)
		local fast = speed("Mech")
		push(Vector3.zero)
		must(fine, `it still drives {n(fast)} studs a second`)
		must(ask("sits"), "they fell out of it")
		must(kept("Credits") == 500, `they have {kept("Credits")} credits`)
		must(#ask("try", "stopped") == 0, "what stopped is still left out")
		return `{n(fast)} studs a second instead of 24`
	end)
	check("punch", function()
		local at = ask("spot", "Mech")
		ask("set", "Kaiju", "Here", true)
		must(until_true(function() return one("Kaiju").PrimaryPart.Position.Y > -10 end), "the kaiju did not come back")
		ask("move", "Kaiju", at + Vector3.new(0, 0, -10))
		task.wait(0.1)
		local had = ask("attr", "Kaiju", "Health")
		tap("Punch")
		must(until_true(function() return ask("attr", "Kaiju", "Health") < had end, 1), "it does not hurt it")
		local has = ask("attr", "Kaiju", "Health")
		must(until_true(function() return string.find(me.PlayerGui.Hud.Kaiju.Text, tostring(has), 1, true) end, 2), `the screen says "{me.PlayerGui.Hud.Kaiju.Text}"`)
		return `{had} to {has}, on the screen "{me.PlayerGui.Hud.Kaiju.Text}"`
	end)
	check("the kaiju hunts", function()
		-- Between the stand of the machine and the ring nothing is in the way. Elsewhere a board of the hall may stop the charge.
		ask("move", "Mech", stand)
		ask("move", "Kaiju", stand + Vector3.new(0, 0, -40))
		local moods, last = {}, nil
		until_true(function()
			local mood = one("Kaiju"):GetAttribute("Mood")
			if mood ~= last then table.insert(moods, mood); last = mood end
			return (one("Mech"):GetAttribute("Health") or 100) < 100
		end, 12)
		local health = one("Mech"):GetAttribute("Health")
		must(health < 100, `it did not hit the machine: {table.concat(moods, ", ")}`)
		ask("set", "Kaiju", "Here", false)
		return `{table.concat(moods, ", ")}; the machine has {health}`
	end)
	check("get out by jumping", out)
	check("the door opens by its prompt, and closes by itself", function()
		local door = one("Door")
		local hinge, moods, last = door:FindFirstChildWhichIsA("HingeConstraint", true), {}, nil
		must(use(door, Vector3.new(0, 0, 8)), "the prompt was not triggered")
		must(until_true(function() return hinge.CurrentAngle > 80 end, 3), `the leaf stands at {n(hinge.CurrentAngle)} degrees, aimed at {hinge.TargetAngle}`)
		ask("put", door.PrimaryPart.Position + Vector3.new(0, 0, 25))
		until_true(function()
			local leaf = door:GetAttribute("Leaf")
			if leaf ~= last then table.insert(moods, leaf); last = leaf end
			return leaf == "Closed"
		end, 8)
		must(last == "Closed", table.concat(moods, ", "))
		must(until_true(function() return hinge.CurrentAngle < 10 end, 2), `the leaf stands at {n(hinge.CurrentAngle)} degrees`)
		return table.concat(moods, ", ")
	end)
	check("the shop shows its cards and takes the credits", function()
		local shop = me.PlayerGui.Shop
		must(not shop.Enabled, "it is open far away from the terminal")
		ask("put", ask("spot", "Terminal") + Vector3.new(0, 0, 6))
		must(until_true(function() return shop.Enabled end), "it does not open at the terminal")
		local function button(ask_name) for _, d in shop:GetDescendants() do if d:IsA("GuiButton") and d:GetAttribute("Asks") == ask_name and d.Visible then return d end end return nil end
		local buy = must(until_true(function() return button("BuyPower") end), "no card asks BuyPower")
		Blood.Ask:FireServer("BuyPower")
		must(until_true(function() return kept("Credits") == 350 end), `they have {kept("Credits")} credits`)
		must(until_true(function() return buy:GetAttribute("Why") end, 2), "the button does not say that they have it")
		Blood.Ask:FireServer("BuyPower")
		task.wait(0.3)
		must(kept("Credits") == 350, "it was sold twice")
		return `Owns "{kept("Owns")}", the button says "{buy:GetAttribute("Why")}"`
	end)
	check("a purchase, and from now on the store fails once and lies once", function()
		ask("try", "trouble", "fails")
		ask("try", "trouble", "lies")
		Blood.Ask:FireServer("BuyCoolant")
		must(until_true(function() return kept("Credits") == 270 end), `they have {kept("Credits")} credits`)
	end)
	check("a line of more than 50 letters on the radio", function()
		local text = "Hangar to Scout: the training kaiju is awake, and it does not care that this is only an exercise."
		must(ask("say", text) == nil, "no scene")
		must(until_true(function() return me.PlayerGui.Hud.Radio.Text == text end, 3), `the screen says "{me.PlayerGui.Hud.Radio.Text}"`)
		return `{#text} letters`
	end)
	check("a death: they come back, and nothing is lost", function()
		local old = me.Character
		ask("kill")
		must(until_true(function() return me.Character ~= old and root() end, 12), "no new figure")
		must(until_true(function() return Blood.TryHere:Invoke("ahead")[me.Name] end, 5), "their device does not run them ahead any more")
		must(me:GetAttribute("Playing") and kept("Credits") == 270, `{me:GetAttribute("Playing")}, {kept("Credits")} credits`)
		task.wait(0.5)
		local from = root().Position
		stick(Vector2.new(0, 1))
		local walks = until_true(function() return (root().Position - from).Magnitude > 5 end, 3)
		stick(Vector2.zero)
		must(walks, "they cannot walk")
	end)
	check("the purchase stands in the store, once", function()
		local shelf
		-- saves are written every half a minute
		local fine = until_true(function() shelf = ask("shelf"); task.wait(0.3); return shelf and string.find(shelf, "270", 1, true) end, 75)
		must(fine, `on the shelf stands {shelf}`)
		must(ask("try", "trouble_left") == 0, "the store did not fail and lie yet")
		must(kept("Credits") == 270, `they have {kept("Credits")} credits`)
		return shelf
	end, 80)
	check("the briefing: a film, a question, an answer", function()
		local desk, camera = one("Desk"), workspace.CurrentCamera
		local air = desk:FindFirstChild("Air", true)
		must(air.Text == "", `above the desk stands "{air.Text}" before it begins`)
		must(not button("Skip").Visible and not button("StandBridge").Visible, "there are buttons for a film and a vote before there is one")
		must(use(desk, desk.PrimaryPart.CFrame:VectorToWorldSpace(Vector3.new(0, 0, 5))), "the prompt was not triggered")
		hears("Pilots, this is your hangar.", 3)
		camera_at("Hall")
		must(until_true(function() return air.Text == "ON AIR" end, 1), `above the desk stands "{air.Text}"`)
		hears("That one is for practice. Tonight a bigger one comes.", 5)
		camera_at("Eye")
		must(button("Skip").Visible, "there is no button to skip the film")
		hears("Bridge or docks? Where do we stand?", 5)
		must(until_true(function() return camera.CameraType == Enum.CameraType.Custom end, 1), "the camera does not come back to them")
		must(until_true(function() return button("StandBridge").Visible and button("StandDocks").Visible and not button("Skip").Visible end, 2), "there are no buttons to vote with")
		Blood.Ask:FireServer("StandDocks")
		-- With two players the other one does not vote, and the time runs out: 15 seconds of the game, which last longer on a busy PC.
		hears("The docks, then. There is room to fight.", 25)
		must(until_true(function() return air.Text == "" end, 7), "it does not end")
		-- The film took the prompt out of sight while it was grey.
		local prompt = desk:FindFirstChildWhichIsA("ProximityPrompt", true)
		must(until_true(function() return prompt.ObjectText == "" end, 2), `its prompt still says "{prompt.ObjectText}"`)
	end, 45)
	check("the second mission: a film, a vote, two chapters, the reward", function()
		if #Players:GetPlayers() > 1 then return "left out, it is played by one" end
		local hud, camera, had, from = me.PlayerGui.Hud, workspace.CurrentCamera, kept("Credits"), os.clock()
		--- Beside the kaiju, with a blow whenever one is ready, until it is so.
		local function fight(so, seconds)
			return until_true(function()
				if so() then return true end
				local kaiju, mech = ask("spot", "Kaiju"), ask("spot", "Mech")
				if flat(kaiju - mech).Magnitude > 11 then ask("move", "Mech", kaiju + Vector3.new(0, 0, 9)) end
				tap("Punch")
				task.wait(0.35)
				return nil
			end, seconds)
		end
		ask("mission")
		must(use(one("Mech"), Vector3.new(6, 0, 0)), "the prompt was not triggered")
		hears("Harbour control to all pilots: radar is dead.", 8)
		camera_at("Harbour")
		hears("Something is standing in the water.", 5)
		must(button("Skip").Visible, "there is no button to skip it")
		camera_at("Eye")
		Blood.Ask:FireServer("Skip")
		hears("Bridge or docks? Where do we stand?", 1)
		must(until_true(function() return camera.CameraType == Enum.CameraType.Custom end, 1), "the camera does not come back to them")
		must(until_true(function() return button("StandBridge").Visible and button("StandDocks").Visible end, 2), "there are no buttons to vote with")
		Blood.Ask:FireServer("StandBridge")
		hears("Hold the bridge. Break its plates.", 1)
		must(until_true(function() return not button("StandBridge").Visible and not button("Skip").Visible end, 2), "the buttons stay after the vote")
		must(fight(function() return hud.Radio.Text == "It is bleeding. It runs for the docks!" end, 20), `the radio says "{hud.Radio.Text}"`)
		hears("Now. Hit the heart!", 4)
		must(fight(function() return hud.Radio.Text == "The harbour stands." end, 30), `the radio says "{hud.Radio.Text}", the kaiju has {ask("attr", "Kaiju", "Health")}`)
		must(until_true(function() return hud.Result.Text == "Won" end, 1), `the screen says "{hud.Result.Text}"`)
		must(until_true(function() return kept("Credits") == had + 300 end, 1), `they have {kept("Credits")} credits and had {had}`)
		must(until_true(function() return ask("attr", "Mission", "Act") == "Calm" and not ask("sits") end, 12), `it is still {ask("attr", "Mission", "Act")}`)
		return `{math.round(os.clock() - from)} s, {had} credits to {kept("Credits")}`
	end, 90)
	check("nothing was said against the game", function()
		local here, there = troubles(), ask("troubles")
		must(#here + #there == 0, `on the device:\n  {table.concat(here, "\n  ")}\non the server:\n  {table.concat(there, "\n  ")}`)
	end)
	local a, b = ask("try", "cost"), Blood.TryHere:Invoke("cost")
	say(`a step: server {string.format("%.2f", a.ms)} ms, worst {string.format("%.1f", a.worst)}; device {string.format("%.2f", b.ms)} ms, worst {string.format("%.1f", b.worst)}`)
	sum()
end

return {
	start = function()
		if RunService:IsServer() then
			local ask = Instance.new("RemoteFunction")
			ask.OnServerInvoke = function(player, what, ...) return Do[what](player, ...) end
			ask.Name, ask.Parent = "Do", script
			local came = 0
			local function come(player) came += 1; player:SetAttribute("Looks", came > 1) end
			Players.PlayerAdded:Connect(come)
			for _, player in Players:GetPlayers() do come(player) end
		else task.spawn(play) end
	end,
}
