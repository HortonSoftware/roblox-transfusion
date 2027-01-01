--!strict
-- Carries what the trips of a game want to MemoryStore and to TeleportService, and the answers back. Server only. Who goes where, and when, is decided
-- in place/trips_book.blood. No step of the simulation may call any of this, so it all happens after one, each call in a thread of its own, and its
-- answer waits for the next `after`.
--
-- The name of a raid is the `ReservedServerId` of its server. It is on no instance and in no output. After a failed teleport Roblox hands it to the
-- device of that player all the same, so it opens nothing: a raid asks for the note in the save.
local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TeleportService = game:GetService("TeleportService")

--- The hash maps: `OPEN` has the raid that still takes people in, by the port; `RUNS` has how it is with a raid, by its name.
local OPEN, RUNS = "BloodOpen", "BloodRuns"
--- Roblox takes so many players in one teleport.
local TOGETHER = 50
--- An opening that is over may lie there for so many seconds more.
local LINGERS = 60
--- So long a server that closes tries to get its last word through, of the 30 seconds that Roblox gives it, and after how long it tries again.
local LAST_WORD, ASKS_AGAIN = 27, 2

local Trips = {}
Trips.__index = Trips

--- The places of the game, in the order in which they stand there.
local function ports(): { any }
	local folder, out = ReplicatedStorage:FindFirstChild("Ports"), {}
	for _, p in if folder then folder:GetChildren() else {} do
		local function number(name) return math.max(0, tonumber(p:GetAttribute(name)) or 0) end
		table.insert(out, { name = p.Name, place = number("Place"), seats = number("Seats"), open = number("Open") })
	end
	return out
end

function Trips.new(side: any, saves: any): any
	local studio = RunService:IsStudio()
	-- A server that somebody has rented has a `PrivateServerId` too, and an owner.
	local raid = if game.PrivateServerId ~= "" and game.PrivateServerOwnerId == 0 then game.PrivateServerId else ""
	local trips: any = setmetatable({
		side = side, saves = saves, answers = {}, flying = {}, same = {}, told = {}, busy = 0, on = false,
		-- In Studio nobody can be teleported to where a ticket could be checked.
		book = side.code.new_trips(saves.name, ports(), if studio then 0 else game.PlaceId, if studio then "" else raid),
	}, Trips)
	-- A game whose players have no trip asks Roblox for nothing of all this.
	local kind = side.kinds.Player
	trips.on = kind ~= nil and side.code.trips_in_keys(kind.keys)
	if not trips.on then return trips end
	if not side.code.trips_pretend(trips.book) then
		TeleportService.TeleportInitFailed:Connect(function(...) trips:failed(...) end)
	elseif studio then
		print("Trips are only pretended: this is Studio. Who sets out reads two seconds later that they could not go.")
	else
		warn(`Blood: nobody can go on a trip from here: no port under ReplicatedStorage.Ports has Place={game.PlaceId}`)
	end
	return trips
end

--- Says what went wrong, once, and never the name of a raid.
local function tell(trips: any, text: string)
	text = string.gsub(text, "%x%x%x%x%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%-%x%x%x%x%x%x%x%x%x%x%x%x", "(a server)")
	if trips.told[text] then return end
	trips.told[text] = true
	warn(`Blood: {text}`)
end

-- ------------------------------------------------------------ MemoryStore

--- What a map holds for a key, as a table, and what it is to hold.
local function update(name: string, key: string, seconds: number, change: (any) -> any)
	MemoryStoreService:GetHashMap(name):UpdateAsync(key, function(old: any) return change(if type(old) == "table" then old else nil) end, seconds)
end
--- What stands there of a raid, nil for nothing.
local function known(raid: string): any
	local found = MemoryStoreService:GetHashMap(RUNS):GetAsync(raid)
	return if type(found) == "table" then found else nil
end
local function seat(trips: any, e: any): any
	local code, fresh, now = trips.side.code, HttpService:GenerateGUID(false), nil
	local function take(but: string)
		update(OPEN, e.port, e.open + LINGERS, function(old)
			now = code.trips_seat(old, e.many, e.seats, e.open, trips.saves.wall(), fresh, but)
			return now
		end)
	end
	take(e.but)
	-- It may stand there as open, and its server has died.
	if now.raid ~= fresh and not code.trips_takes_in(known(now.raid), trips.saves.wall()) then take(now.raid) end
	return code.trips_raid(now.raid)
end
local function runs(trips: any, e: any): any
	local code, now = trips.side.code, nil
	update(RUNS, e.raid, code.trips_keeps(), function(old)
		now = code.trips_mark(old, trips.saves.name, e.over, trips.saves.wall())
		return now
	end)
	-- It is over or lost: nobody gets a seat in it any more.
	if now.life ~= "Runs" then update(OPEN, e.port, LINGERS, function(old) return code.trips_shut(old, e.raid) end) end
	return code.trips_says(now, trips.saves.wall())
end
local function look(trips: any, e: any): any return trips.side.code.trips_says(known(e.raid), trips.saves.wall()) end

-- ------------------------------------------------------------ teleports

local function back(trips: any, no: number, users: { number }, flooded: boolean)
	for _, user in users do trips.flying[user] = nil end
	table.insert(trips.answers, { no, trips.side.code.trips_back(users, flooded) })
end
--- One call for all who go together.
local function send(trips: any, e: any, together: { any }, options: any)
	local users = {}
	for _, player in together do table.insert(users, player.UserId); trips.flying[player.UserId] = e.no end
	trips.busy += 1
	task.spawn(function()
		local fine, why = pcall(function() TeleportService:TeleportAsync(e.place, together, options) end)
		trips.busy -= 1
		if fine then return end
		tell(trips, `{#users} could not go to {e.port}, and it is tried again. {why}`)
		back(trips, e.no, users, false)
	end)
end
local function fly(trips: any, e: any)
	local group = {}
	for _, user in e.users do
		local player = Players:GetPlayerByUserId(user)
		if not player then continue end
		-- Roblox says with which options somebody gets to the others of their group, who are there already.
		local same = e.raid == "" and trips.same[user]
		if same then send(trips, e, { player }, same) else table.insert(group, player) end
	end
	for from = 1, #group, TOGETHER do
		local options = Instance.new("TeleportOptions")
		if e.raid ~= "" then options.ReservedServerId = e.raid end
		send(trips, e, table.move(group, from, math.min(from + TOGETHER - 1, #group), 1, {}), options)
	end
end
--- Roblox took the call, and somebody is still here.
function Trips.failed(trips: any, player: any, result: any, why: string, place: number, options: any)
	local no = trips.flying[player.UserId]
	-- `IsTeleporting`: an earlier try is still on its way, and that one counts.
	if not no or result == Enum.TeleportResult.IsTeleporting then return end
	if options and options.ServerInstanceId ~= "" then trips.same[player.UserId] = options end
	tell(trips, `a teleport to place {place} failed: {if typeof(result) == "EnumItem" then result.Name else tostring(result)}. {why}`)
	back(trips, no, { player.UserId }, result == Enum.TeleportResult.Flooded)
end

-- ------------------------------------------------------------ for the host

local CARRY: { [string]: (any, any) -> any } = { Seat = seat, Runs = runs, Look = look }
local function carry(trips: any, e: any)
	if e.tag == "Fly" then fly(trips, e); return end
	trips.busy += 1
	task.spawn(function()
		local fine, says = pcall(CARRY[e.tag], trips, e)
		trips.busy -= 1
		if not fine then tell(trips, `MemoryStore did not answer, and is asked again. {says}`) end
		table.insert(trips.answers, { e.no, if fine then says else trips.side.code.trips_down() })
	end)
end
--- In a step, before the rules: what came of the trips stands in the wishes.
function Trips.before(trips: any, all: { any }, now: number) if trips.on then trips.side.code.trips_before(trips.book, all, now) end end
--- After a step. Whoever sets out is written by the saves in the same turn, so this comes before them.
function Trips.after(trips: any, now: number, started: number)
	if not trips.on then return end
	local code, came = trips.side.code, trips.answers
	trips.answers = {}
	for _, one in came do code.trips_heard(trips.book, one[1], one[2], now) end
	for _, e in code.trips_errands(trips.book, trips.saves.vault, trips.side.world, now, started) do carry(trips, e) end
end
--- Somebody's save is open. In a raid only who has a note for it may come in.
function Trips.lets_in(trips: any, user: number): boolean
	return not trips.on or trips.side.code.trips_let_in(trips.book, trips.saves.vault, user, trips.side.now)
end
function Trips.came(trips: any, user: number) if trips.on then trips.side.code.trips_in(trips.book, trips.saves.vault, user) end end
function Trips.left(trips: any, user: number) trips.flying[user], trips.same[user] = nil, nil end
--- For `BindToClose`: with its server a raid is over. `close` begins to say so, again and again until it stands there, or whoever was cut off would
--- hear that it is lost. `closed` waits for it.
function Trips.close(trips: any)
	trips.till = os.clock() + LAST_WORD
	if not trips.on then return end
	for _, e in trips.side.code.trips_last(trips.book) do
		trips.busy += 1
		task.spawn(function()
			while true do
				local fine, why = pcall(runs, trips, e)
				if fine or os.clock() + ASKS_AGAIN >= trips.till then break end
				tell(trips, `MemoryStore did not hear that this raid is over, and is told again. {why}`)
				task.wait(ASKS_AGAIN)
			end
			trips.busy -= 1
		end)
	end
end
function Trips.closed(trips: any)
	while trips.busy > 0 and os.clock() < trips.till do task.wait() end
end

return Trips
