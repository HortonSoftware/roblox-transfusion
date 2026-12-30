-- A small stand-in for Roblox in plain Luau: as much as the server's side of framework/engine asks for, and no more. `blood run
-- start.engine.main` puts it in front of the engine and a built game, and visit.luau behind them. What is missing here stops with "attempt to
-- call a nil value"; add it as Roblox's documentation says it is. It has no physics and no network, events come at once, and it does not know
-- what a step of the simulation may not do. For all that there is only Studio.

-- ------------------------------------------------------------ time, and what is said

--- Seconds since this server began, and what the world's clock said then.
local seconds, BEGAN = 0, 1767225600
local os = { clock = function() return seconds end }
local function time() return seconds end
local DateTime = { now = function() return { UnixTimestampMillis = (BEGAN + seconds) * 1000 } end }

--- What the game printed, warned and threw, and how often.
local said: { [string]: number } = {}
local tell = print
local function say(text: string) said[text] = (said[text] or 0) + 1 end
local function print(...) say(tostring((...))) end
local function warn(...) say("WARNING " .. tostring((...))) end

local task, asleep = {}, {}
local function go_on(thread, ...)
	local fine, why = coroutine.resume(thread, ...)
	if not fine then say("ERROR " .. tostring(why)) end
end
function task.spawn(f, ...) go_on(coroutine.create(f), ...) end
function task.wait(long: number?)
	table.insert(asleep, { thread = coroutine.running(), till = seconds + (long or 0) })
	coroutine.yield()
end
local function wake()
	for n = #asleep, 1, -1 do if asleep[n].till <= seconds then go_on(table.remove(asleep, n).thread) end end
end
local function signal()
	local ears = {}
	local s = {}
	function s.Connect(_, f)
		local ear = { Disconnect = function(ear) ears[ear] = nil end }
		ears[ear] = f
		return ear
	end
	function s.Once(_, f)
		local ear
		ear = s:Connect(function(...) ear:Disconnect(); f(...) end)
		return ear
	end
	function s.fire(...) for ear, f in table.clone(ears) do if ears[ear] then f(...) end end end
	return s
end

-- ------------------------------------------------------------ values

--- The sums are Luau's own with its vectors, as in Roblox: each part is a small float.
local Vector3, vector_of = {}, {}
local function plain(v) return if type(v) == "table" then vector.create(v.X, v.Y, v.Z) else v end
local function dressed(v) return setmetatable({ X = v.x, Y = v.y, Z = v.z }, vector_of) end
function Vector3.new(x, y, z) return dressed(vector.create(x or 0, y or 0, z or 0)) end
function vector_of.__index(v, name) return if name == "Magnitude" then vector.magnitude(plain(v)) else nil end
function vector_of.__add(a, b) return dressed(plain(a) + plain(b)) end
function vector_of.__sub(a, b) return dressed(plain(a) - plain(b)) end
function vector_of.__unm(a) return dressed(-plain(a)) end
function vector_of.__mul(a, b) return dressed(plain(a) * plain(b)) end
function vector_of.__div(a, b) return dressed(plain(a) / plain(b)) end
function vector_of.__eq(a, b) return a.X == b.X and a.Y == b.Y and a.Z == b.Z end
Vector3.zero, Vector3.yAxis = Vector3.new(0, 0, 0), Vector3.new(0, 1, 0)

local CFrame = {}
function CFrame.lookAlong(at, facing) return { Position = at, LookVector = facing } end
function CFrame.new(x, y, z) return CFrame.lookAlong(Vector3.new(x, y, z), Vector3.new(0, 0, -1)) end
--- `Enum.AuthorityMode.Server` is "Server".
local Enum = setmetatable({}, { __index = function() return setmetatable({}, { __index = function(_, name) return name end }) end })
local plain_typeof = typeof
local function typeof(v) return if type(v) == "table" and getmetatable(v) == vector_of then "Vector3" else plain_typeof(v) end

-- ------------------------------------------------------------ instances

--- What an instance is beside its own class.
local IS = {
	Part = { "BasePart", "PVInstance" }, Seat = { "BasePart", "PVInstance" }, SpawnLocation = { "BasePart", "PVInstance" }, Model = { "PVInstance" },
	Frame = { "GuiObject" }, TextLabel = { "GuiObject" }, TextButton = { "GuiObject", "GuiButton" },
}
local Instance, method, instance_of = {}, {}, {}
--- What an instance knows of itself: `props`, `attrs`, `kids`, its parent, and the events that somebody listens to.
local function own(i) return rawget(i, "own") end
local function event(i, name)
	local on = own(i).on
	on[name] = on[name] or signal()
	return on[name]
end
local function happens(i, name, ...) if own(i).on[name] then own(i).on[name].fire(...) end end

function Instance.new(class: string, name: string?, parent: any): any
	local i: any = setmetatable({ own = { class = class, props = { Name = name or class }, attrs = {}, kids = {}, on = {}, parent = nil } }, instance_of)
	if IS[class] and IS[class][1] == "BasePart" then
		i.CFrame, i.Anchored = CFrame.new(0, 0, 0), true
		i.AssemblyLinearVelocity, i.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
	end
	if parent then i.Parent = parent end
	return i
end
local EVENTS = { AttributeChanged = true, Changed = true, ChildAdded = true, DescendantAdded = true, OnServerEvent = true }
function instance_of.__index(i, name)
	local me = own(i)
	if method[name] then return method[name] elseif EVENTS[name] then return event(i, name) end
	if name == "Parent" then return me.parent elseif name == "ClassName" then return me.class end
	if name == "Position" and me.props.CFrame then return me.props.CFrame.Position elseif name == "AssemblyRootPart" then return i end
	if me.props[name] ~= nil then return me.props[name] end
	return method.FindFirstChild(i, name)
end
function instance_of.__newindex(i, name, v)
	local me = own(i)
	if name == "Parent" then
		if me.parent then table.remove(own(me.parent).kids, table.find(own(me.parent).kids, i)) end
		me.parent = v
		if not v then return end
		table.insert(own(v).kids, i)
		happens(v, "ChildAdded", i)
		while v do happens(v, "DescendantAdded", i); v = own(v).parent end
	elseif me.props[name] ~= v then
		me.props[name] = v
		happens(i, "." .. name)
		happens(i, "Changed", if me.class == "StringValue" then v else name)
	end
end
function method.IsA(i, class) return own(i).class == class or table.find(IS[own(i).class] or {}, class) ~= nil end
function method.GetAttribute(i, name) return own(i).attrs[name] end
function method.SetAttribute(i, name, v)
	if own(i).attrs[name] == v then return end
	-- a longer one does not arrive on a device
	if type(v) == "string" and #v > 50 then say(`ERROR {i:GetFullName()} has {#v} letters in its attribute {name}`) end
	own(i).attrs[name] = v
	happens(i, "AttributeChanged", name)
	happens(i, "@" .. name)
end
function method.GetAttributeChangedSignal(i, name) return event(i, "@" .. name) end
function method.GetPropertyChangedSignal(i, name) return event(i, "." .. name) end
function method.GetChildren(i) return table.clone(own(i).kids) end
function method.GetDescendants(i)
	local all = {}
	for _, kid in own(i).kids do
		table.insert(all, kid)
		for _, d in method.GetDescendants(kid) do table.insert(all, d) end
	end
	return all
end
local function first_kid(i, fits) for _, kid in own(i).kids do if fits(kid) then return kid end end return nil end
function method.FindFirstChild(i, name) return first_kid(i, function(kid) return own(kid).props.Name == name end) end
function method.FindFirstChildOfClass(i, class) return first_kid(i, function(kid) return own(kid).class == class end) end
method.WaitForChild = method.FindFirstChild
function method.IsDescendantOf(i, of)
	local at = own(i).parent
	while at and at ~= of do at = own(at).parent end
	return at == of
end
function method.GetFullName(i)
	local above = own(i).parent
	return if above then `{method.GetFullName(above)}.{own(i).props.Name}` else own(i).props.Name
end
function method.GetConnectedParts(i) return { i } end
function method.GetPivot(i) return (i.PrimaryPart or i).CFrame end
function method.Destroy(i) i.Parent = nil end
--- Of a seat, with somebody's humanoid.
function method.Sit(seat, human)
	seat.Occupant, human.Sit = human, true
	human:GetPropertyChangedSignal("Sit"):Once(function() seat.Occupant = nil end)
end
function method.BulkMoveTo(_, parts, places) for n, part in parts do part.CFrame = places[n] end end

local workspace = Instance.new("Workspace")
--- The folder that the build makes, and a script in it.
local Blood = Instance.new("ModuleScript", "Blood")
local script = Instance.new("ModuleScript", "Script", Blood)
Instance.new("Folder", "game", Blood)

-- ------------------------------------------------------------ services

local function nothing() end
local tagged, players = {}, {}
local function tag(i, name)
	tagged[name] = tagged[name] or {}
	table.insert(tagged[name], i)
end
--- Everything of the engine that wants to run in a step, and after it.
local steps, after = {}, signal()
local services = {
	Players = {
		PlayerAdded = signal(), PlayerRemoving = signal(),
		GetPlayers = function() return table.clone(players) end,
		GetPlayerByUserId = function(_, id) for _, p in players do if p.UserId == id then return p end end return nil end,
		GetPlayerFromCharacter = function(_, figure) for _, p in players do if p.Character == figure then return p end end return nil end,
	},
	RunService = {
		IsStudio = function() return true end, IsServer = function() return true end, IsClient = function() return false end,
		IsResimulating = function() return false end, PostSimulation = after,
		BindToSimulation = function(_, f) table.insert(steps, f) end,
	},
	CollectionService = {
		GetTagged = function(_, name) return table.clone(tagged[name] or {}) end,
		GetInstanceAddedSignal = signal, GetInstanceRemovedSignal = signal,
	},
	HttpService = {
		GenerateGUID = function() return "this server" end,
		JSONEncode = function(_, t) return table.clone(t) end, JSONDecode = function(_, t) return table.clone(t) end,
	},
	PhysicsService = { IsCollisionGroupRegistered = nothing, RegisterCollisionGroup = nothing, CollisionGroupSetCollidable = nothing },
	ProximityPromptService = { PromptTriggered = signal() },
	StarterPlayer = Instance.new("StarterPlayer"), DataStoreService = {},
}
local game = { GetService = function(_, name) return services[name] or error("roblox.luau has no " .. name) end, BindToClose = nothing }
