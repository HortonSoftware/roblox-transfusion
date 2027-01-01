--!strict
--!optimize 2
-- The engine's side of a game that is written in Blood. The scripts `Client` and `Server` in here each call `start` on their
-- side. From then on the game runs in the steps of Roblox's simulation, and between two steps nothing exists outside the
-- instances. See framework/README.md.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Hands = require(script.Hands)
local Key = require(script.Key)
local Settings = require(script.Settings)
local Side = require(script.Side)

local Blood = {}
local side: any, host: any, device: any, keys: { { string } }, next_code: any

--- The game's code in a folder, with the functions that the build wrote for its kinds of things.
local function load(from: any): any return { code = require(from.border) :: any, rows = require(from.rows) :: any } end

local function step(dt: number)
	local from, authority = os.clock(), side.guesses or side.server and (workspace :: any).AuthorityMode == Enum.AuthorityMode.Server
	side.dt = dt
	-- Under Server Authority both sides have the same clock, and it goes back when steps are played again.
	side.now = if authority then time() else side.now + dt
	side:look(device ~= nil and RunService:IsResimulating())
	local all = {}
	for _, row in side.order do
		if row.tag ~= "Player" or (device and row.inst ~= side.me) then continue end
		local hand = Hands.of(side, row, side.now, dt)
		if host then host:add(row.inst, hand) end
		table.insert(all, hand)
	end
	local now = {
		now = side.now, dt = dt, started = side.started, hands = { all = all, keys = keys, prompts = side.prompts },
		server = if host then host.saves.name else "", stands = side.stands, trail = side.trail,
	}
	side.step = now
	if host then host:before(now) end
	side:run(now)
	side:store()
	if host then host:touch() end
	side.steps += 1
	local ms, cost = (os.clock() - from) * 1000, side.cost
	cost.n += 1; cost.sum += ms; cost.worst = math.max(cost.worst, ms)
end
--- A mistake in the engine's side itself. Roblox would call the step again and again: it is said once, and everything is
--- read anew, because half a step may have been written.
local function guarded(what: string, f: (...any) -> (), ...: any)
	local fine, why = xpcall(f, function(e) return `{e}\n{debug.traceback(nil, 2)}` end, ...)
	Key.inside = false
	if fine then return end
	side:say(`{what} broke off: {why}`)
	for _, row in side.order do row.fresh = true end
end

--- New code in a running game: a folder like `game` beside it, whose attribute `Files` says how many files belong to it.
local function take_new(folder: any)
	while folder:GetAttribute("Files") == nil or #folder:GetChildren() < folder:GetAttribute("Files") do task.wait() end
	local fine, made = pcall(load, folder)
	if fine then next_code = made else warn(`Blood: the new code does not load, and the old goes on: {made}`) end
end
local function between()
	-- What the world's clock said when the game's was at 0. A step may not ask for it.
	side.started = (if side.server then DateTime.now().UnixTimestampMillis / 1000 else workspace:GetServerTimeNow()) - side.now
	if next_code then
		side:swap(next_code)
		next_code = nil
		if host then host:learn() else device:learn() end
		print(`Blood: new code, on {if host then "the server" else "this device"}.`)
	end
	side:after()
	if host then host:after() else device:frame() end
end

function Blood.start()
	if side then return end
	-- Only a device is ever told that all is loaded; on the server `IsLoaded` stays false.
	if RunService:IsClient() and not game:IsLoaded() then game.Loaded:Wait() end
	side = Side.new(load(script:WaitForChild("game")), if RunService:IsServer() then nil else Players.LocalPlayer)
	keys = Hands.keys()
	if side.server then
		host = require(script.Host :: any).new(side)
		host:start()
	else
		device = require(script.Device :: any).new(side)
		device:start()
	end
	if (workspace :: any).AuthorityMode ~= Enum.AuthorityMode.Server then
		if side.server then warn("Blood: Server Authority is off in this place, so no device runs ahead, and neither keys nor prompts reach the server. Switch it on in Studio, once: click Workspace in the Explorer, and in Properties set AuthorityMode to Server.") end
	end
	script.ChildAdded:Connect(function(child) if child:IsA("Folder") then take_new(child) end end)
	local hz = Settings.get("StepsASecond");
	(RunService :: any):BindToSimulation(function(dt: number)
		Key.inside = true
		guarded("a step", step, dt)
	end, (Enum :: any).StepFrequency[`Hz{hz}`])
	-- Behind the game's own step, which has the priority 2000.
	local function draw(dt: number) guarded("a picture", device.draw.step, device.draw, dt) end
	if device then (RunService :: any):BindToSimulation(draw, (Enum :: any).StepFrequency.Hz60, 3000) end
	if side.server then RunService.PostSimulation:Connect(function() guarded("the work after a step", between) end)
	else RunService.PreRender:Connect(function() guarded("a frame", between) end) end
end

return Blood
