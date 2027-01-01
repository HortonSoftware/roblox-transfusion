-- The servers of `yard` as Roblox starts them, one after the other, each on a stand-in of its own: the town, a raid on the island, and a town where
-- everything goes wrong. What MemoryStore and the data store hold goes from one to the next. It proves what Trips.luau asks Roblox for, and when.
-- That Roblox does it then, only Roblox proves. `server` stands for roblox.luau, the engine, the game, and the people of visit.luau.
local TOWN, ISLAND = 101, 102
local shown = print

--- One server, and `plays` with what it needs of it. `text`: the place, by its name.
local function server(text: string, place: number, raid: string, shelf: any, plays: (any) -> ())
local NAME = text
--SERVER
	for name, all in shelf.memory do memory[name] = all end
	for name, all in shelf.stored do stored[name] = all end
	seconds, guids = shelf.seconds, shelf.guids
	services.RunService.studio, game.PlaceId, game.PrivateServerId = false, place, raid
	need("init").start()
	local rope
	for _, prompt in prompts do if prompt:GetAttribute("Asks") == "Sail" then rope = prompt end end
	local s: any = { ada = people[1], ben = people[2], cleo = people[3], teleports = teleports, down = down, memory = memory, run = run }
	function s.comes(p)
		table.insert(players, p)
		stands_up(p)
		services.Players.PlayerAdded.fire(p)
	end
	function s.leaves(p)
		table.remove(players, table.find(players, p))
		p.Character.Parent = nil
		services.Players.PlayerRemoving.fire(p)
	end
	function s.plays(p) return p:GetAttribute("Playing") == true end
	--- Everybody aboard, and the first of them casts off.
	function s.sails(...)
		for _, p in { ... } do goes_to(p, rope.Parent:GetPivot().Position) end
		run(0.1)
		has_used[(...).UserId] = rope
	end
	function s.till(long, holds)
		local from = seconds
		while not holds() do
			if seconds - from > long then return false end
			run(0.1)
		end
		return true
	end
	function s.fails(p, result) services.TeleportService.TeleportInitFailed.fire(p, result, "made up", place, Instance.new("TeleportOptions")) end
	--- What the data store holds for them. `@Lease` is 0 when no server has it open.
	function s.saved(p) return stored.Players[`User_{p.UserId}`] end
	--- As Roblox closes a server. For so many seconds MemoryStore does not answer.
	function s.closes(long)
		down[memory] = "made up: no MemoryStore"
		task.spawn(game.closes)
		run(long)
		down[memory] = nil
		run(30 - long)
	end
	--- The name of a raid is nowhere that a device or a reader of the output can see it.
	function s.told(name)
		local out = {}
		for line in said do if string.find(line, name, 1, true) then table.insert(out, line) end end
		local all = workspace:GetDescendants()
		for _, p in people do table.insert(all, p); for _, d in p:GetDescendants() do table.insert(all, d) end end
		for _, i in all do for key, v in i:GetAttributes() do if string.find(tostring(v), name, 1, true) then table.insert(out, `{i:GetFullName()} {key}`) end end end
		return out
	end
	plays(s)
	for line in said do if string.find(line, "^ERROR") or string.find(line, " broke off: ") or string.find(line, "did not come in: ") then error(line, 0) end end
	shelf.seconds, shelf.guids = seconds + 1, guids
	for name, all in memory do shelf.memory[name] = all end
	for name, all in stored do shelf.stored[name] = all end
end

local shelf = { memory = {}, stored = {}, seconds = 0, guids = 0 }
local raid = ""
local function both(t) return #t.who == 2 end

server("yard", TOWN, "", shelf, function(s)
	s.comes(s.ada); s.comes(s.ben); s.comes(s.cleo)
	assert(s.till(5, function() return s.plays(s.ada) and s.plays(s.ben) and s.plays(s.cleo) end), "nobody came in")
	s.sails(s.ada, s.ben)
	assert(s.till(20, function() return #s.teleports == 1 end), "nobody was sent")
	local one = s.teleports[1]
	raid = one.options.ReservedServerId
	assert(both(one) and one.place == ISLAND and #raid == 36, "Ada and Ben go together, into a reserved server")
	assert(s.plays(s.cleo) and not s.plays(s.ada) and s.ada.Character.PrimaryPart.Anchored, "who waits to go plays no more, and stands still")
	assert(s.saved(s.ada)["@Lease"] == 0 and s.saved(s.ben)["@Lease"] == 0, "no server holds the save of somebody who is sent")
	-- it does not take Ben the first time, and then he gets into the same one
	s.fails(s.ben, "GameFull")
	s.leaves(s.ada)
	assert(s.till(10, function() return #s.teleports == 2 end), "nobody tried again")
	assert(#s.teleports[2].who == 1 and s.teleports[2].who[1] == s.ben and s.teleports[2].options.ReservedServerId == raid, "Ben goes after her")
	s.leaves(s.ben)
	s.run(60)
	assert(#s.teleports == 2 and s.plays(s.cleo), "nobody else was sent")
	s.leaves(s.cleo)
	s.run(5)
	for _, where in s.told(raid) do error("the name of the raid stands in: " .. where, 0) end
end)
shown("yard: two sailed from the town to one reserved server, their saves written before; one was sent once more")

server("island", ISLAND, raid, shelf, function(s)
	s.comes(s.ada); s.comes(s.cleo)
	assert(s.till(10, function() return s.plays(s.ada) end), "she has a ticket and did not get in")
	s.run(1)
	assert(s.ada:GetAttribute("TripLeg") == "Came" and s.ada:GetAttribute("TripWhy") == "Dawn" and s.ada:GetAttribute("TripLead") == 1, "she reads why she came")
	assert(s.memory.BloodRuns[raid].life == "Runs", "the raid says that it runs")
	assert(s.till(20, function() return #s.teleports == 1 end), "somebody without a ticket was not sent home")
	assert(not s.plays(s.cleo) and s.teleports[1].who[1] == s.cleo and s.teleports[1].place == TOWN and s.teleports[1].options.ReservedServerId == "", "Cleo has none")
	-- and who has a ticket and cannot be taken home comes in again
	s.leaves(s.cleo)
	s.down[s.teleports] = "made up: HTTP 500"
	s.sails(s.ada)
	assert(s.till(20, function() return not s.plays(s.ada) end), "she never set out")
	s.run(1)
	assert(s.saved(s.ada)["@Trip"] and not string.find(s.saved(s.ada)["@Trip"], raid, 1, true), "her save says that she goes home")
	assert(s.till(90, function() return s.plays(s.ada) end), "who could not go home is locked out of the raid")
	s.run(1)
	assert(s.ada:GetAttribute("TripLeg") == "Stayed" and s.ada:GetAttribute("TripTo") == "Town", "she reads that she could not go")
	s.run(8)
	assert(s.ada:GetAttribute("TripLeg") == "Came" and s.ada:GetAttribute("TripTo") == "Island", "and then that she is on the island still")
	s.closes(9)
	assert(string.find(s.saved(s.ada)["@Trip"], raid, 1, true), "her save has the ticket again")
	assert(s.memory.BloodRuns[raid].life == "Over" and s.memory.BloodOpen.Island.left == 0, "with its server the raid is over")
	for _, where in s.told(raid) do error("the name of the raid stands in: " .. where, 0) end
end)
shown("yard: the raid let in who had a ticket, sent home who had none, kept who could not go, and said at last that it was over")

server("yard", TOWN, "", shelf, function(s)
	s.comes(s.ada); s.comes(s.ben)
	assert(s.till(40, function() return s.plays(s.ada) and s.plays(s.ben) end), "nobody came in")
	s.down[s.memory] = "made up: no MemoryStore"
	s.sails(s.ada, s.ben)
	assert(s.till(40, function() return s.ada:GetAttribute("TripLeg") == "Stayed" end), "she waits for ever")
	assert(#s.teleports == 0 and s.plays(s.ada) and s.plays(s.ben), "without MemoryStore nobody leaves the place")
	s.down[s.memory] = nil
	s.run(40)
	s.down[s.teleports] = "made up: HTTP 500 for 00000000-0000-4000-8000-000000000000"
	s.sails(s.ada, s.ben)
	local figure = s.ada.Character
	figure.PrimaryPart:SetAttribute("Rounds", 7)
	assert(s.till(20, function() return not s.plays(s.ada) end), "she never set out")
	assert(s.till(90, function() return s.plays(s.ada) and s.plays(s.ben) end), "who could not go did not get back in")
	s.run(1)
	assert(s.ada.Character ~= figure and not s.ada.Character.PrimaryPart.Anchored, "she comes back with a new figure")
	assert(s.ada.Character.PrimaryPart:GetAttribute("Rounds") == 30, "and without what stood on the old one only")
	for _, where in s.told("00000000-0000-4000") do error("the name of a server stands in: " .. where, 0) end
	s.down[s.teleports] = nil
	s.run(10)
	-- a raid stands there as open, and nobody has heard of it for long
	s.memory.BloodOpen.Island = { raid = "dead", till = math.huge, left = 4 }
	s.memory.BloodRuns.dead = { server = "another", life = "Runs", at = 0 }
	s.sails(s.ada, s.ben)
	assert(s.till(30, function() return #s.teleports == 1 end), "and after that they could not go")
	assert(both(s.teleports[1]) and s.teleports[1].options.ReservedServerId ~= raid, "nobody goes to a raid that is over")
	assert(s.teleports[1].options.ReservedServerId ~= "dead" and s.memory.BloodOpen.Island.raid == s.teleports[1].options.ReservedServerId, "nor to one that has died")
end)
shown("yard: without MemoryStore nobody left, and who could not be taken came back in")
