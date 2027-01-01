--!strict
-- Asks Roblox for ways round walls, and to load a far place on a player's device. Server only. Who needs one, and what comes of it, is decided in
-- place/ways_book.blood; here is only the way there. Both calls yield, and a step may not: each runs in a thread of its own between two steps, and
-- its answer waits for the next step.
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local Settings = require(script.Parent.Settings)

--- How long a device may take to load a place, in seconds: `LOADS` in place/ways_book.blood.
local LOADS = 5
--- The smallest body a way is looked for, in studs: half its width, and its height.
local RADIUS, HEIGHT = 2, 5

local Ways = {}
Ways.__index = Ways

function Ways.new(side: any)
	return setmetatable({ side = side, code = nil :: any, book = nil :: any, answers = {} :: { { any } } }, Ways)
end
export type Ways = typeof(Ways.new(nil))

--- New code begins with an empty book, and an answer to the old one is for nobody.
local function book_of(ways: Ways): any
	local code = ways.side.code
	if ways.code ~= code then ways.code, ways.book, ways.answers = code, code.new_ways(), {} end
	return ways.book
end

--- How much room a thing needs, from its parts that one can bump into: half its width and its height, in whole studs. Once for each, between two
--- steps, and then these parts also get what lets a search pass through them: its own begins in the middle of them, and it is in nobody's way.
local function measure(row: any)
	if not row.part then row.room = nil; return end
	local from, wide, low, high = row.part.CFrame, 0, 0, 0
	local parts = row.inst:GetDescendants()
	table.insert(parts, row.inst)
	for _, p in parts do
		if not p:IsA("BasePart") or not p.CanCollide then continue end
		local at, half = from:ToObjectSpace(p.CFrame), p.Size / 2
		local x, y, z = at.RightVector, at.UpVector, at.LookVector
		local function reach(axis: string): number
			return math.abs((x :: any)[axis]) * half.X + math.abs((y :: any)[axis]) * half.Y + math.abs((z :: any)[axis]) * half.Z
		end
		wide = math.max(wide, math.abs(at.Position.X) + reach("X"), math.abs(at.Position.Z) + reach("Z"))
		low, high = math.min(low, at.Position.Y - reach("Y")), math.max(high, at.Position.Y + reach("Y"))
		if p:FindFirstChild("OwnWay") then continue end
		local through: any = Instance.new("PathfindingModifier")
		through.Name, through.PassThrough, through.Parent = "OwnWay", true, p
	end
	row.room = { math.max(RADIUS, math.ceil(wide)), math.max(HEIGHT, math.ceil(high - low)) }
end

--- Before the rules: takes in what came since the last step, and says in the wishes `all` how far each is.
function Ways.before(ways: Ways, all: { any }, now: number)
	local book, code = book_of(ways), ways.side.code
	for _, one in ways.answers do code.ways_heard(book, one[1], one[2], now) end
	table.clear(ways.answers)
	for _, wish in all do
		local row = ways.side.rows[wish.id]
		if not row then continue end
		if wish.what.tag == "Way" then
			-- Searches go through it from the start, also while it stands at its post and has never asked for a way.
			if row.part and not row.room then row.room = { RADIUS, HEIGHT }; table.insert(ways.side.queue, function() measure(row) end) end
			continue
		end
		-- Who has died or sits in something does not land. The game's code knows it of what it has a field for, and here it is so for all.
		local human = if wish.what.tag == "Landing" and row.inst.Character then row.inst.Character:FindFirstChild("Humanoid") else nil
		if human and (human.Health <= 0 or human.SeatPart) then wish.body = table.clone(wish.body); wish.body.here = false end
	end
	code.ways_before(book, all, now)
end

--- The corners of a way from here to there, none when there is no way. Roblox lays them on the floor; here they are as high above it as the body, as
--- its own place is.
local function search(size: { number }, from: Vector3, to: Vector3): { Vector3 }
	local path = PathfindingService:CreatePath({ AgentRadius = size[1], AgentHeight = size[2], AgentCanJump = false, WaypointSpacing = math.huge })
	path:ComputeAsync(from, to)
	local out = {}
	if path.Status ~= Enum.PathStatus.Success then return out end
	local all = path:GetWaypoints()
	-- The first one is where it stands.
	for n = 2, #all do table.insert(out, all[n].Position + Vector3.new(0, from.Y - all[1].Position.Y, 0)) end
	return out
end

--- After a step. Who asks longest gets a search first, and no more than `WaysAtOnce` run at the same time.
function Ways.after(ways: Ways, now: number)
	local book, side = book_of(ways), ways.side
	for _, e in side.code.ways_errands(book, now, Settings.get("WaysAtOnce")) do
		local row = side.rows[if e.tag == "Load" then e.user else e.thing]
		local size = if e.tag == "Search" and row and row.part then row.room or { RADIUS, HEIGHT } else nil
		task.spawn(function()
			local fine, corners = pcall(function(): { Vector3 }
				if size then return search(size, e.from, e.to) end
				local player = e.tag == "Load" and Players:GetPlayerByUserId(e.user)
				if player then player:RequestStreamAroundAsync(e.at, LOADS) end
				return {}
			end)
			if not fine then side:say(`{if size then "a search for a way" else "loading a far place"} failed: {corners}`) end
			if ways.book == book then table.insert(ways.answers, { e.no, if fine then corners else {} }) end
		end)
	end
end

return Ways
