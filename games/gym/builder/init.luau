-- Builds the gym: a hangar with a mech, a training kaiju, a hangar door, a terminal and a briefing. Run it in Edit:
--     local copy = path.to.builder:Clone(); local said = require(copy).build(); copy:Destroy(); return said
-- (a clone, because `require` remembers what it read before). It takes away what it made before and makes it all again,
-- the same every time. It touches only the names in MADE.
--
-- Look: colours and materials. Parts: the helpers. Hall: the building. Mech, Kaiju, Door, Terminal, Desk: the things.
-- Stands: where the things stand, with their boards. Gym: what the game asks for. Check: what is wrong with the result.
local Looks = require(script.Look)
local Parts = require(script.Parts)
local buildHall = require(script.Hall)
local buildStands = require(script.Stands)
local check = require(script.Check)
local L = Looks.Look

-- Everything the builder makes, by its name in Workspace. Each of them is a unit for gate.
local MADE = { "Spawn", "WallNorth", "WallSouth", "Hall", "MechSpot", "DoorSpot", "ShopSpot", "BriefingSpot", "Shots" }

-- Where one comes in, and what one looks at then: the mech on the left, the kaiju to the right of it.
local SPAWN, SEES = Vector3.new(20, 0, 6), Vector3.new(0, 0, -39)

-- What stops the kaiju: the two walls the game knows by name. Their upper half stands above the floor.
local function wall(name: string, z: number)
	Parts.kit(workspace):put("Part", name, L.concreteDark, Vector3.new(400, 40, 10), CFrame.new(0, 3, z))
end
-- The pad is only seen: a solid edge, however low, would stop a mech that drives over it.
local function spawn()
	local at = CFrame.lookAt(SPAWN, SEES)
	local pad = Parts.kit(workspace):put("SpawnLocation", "Spawn", L.tread, Vector3.new(11, 0.06, 11), at * CFrame.new(0, 0.03, 0), { CanCollide = false, CanTouch = true, Neutral = true, Duration = 0, CastShadow = false })
	local kit = Parts.kit(pad, at)
	for s = -1, 1, 2 do
		kit:box("PadSide", L.paintOrange, 5.2 * s - 0.2, 5.2 * s + 0.2, 0.06, 0.1, -5.4, 5.4, { CanCollide = false, CanQuery = false })
		kit:box("PadEnd", L.paintOrange, -5, 5, 0.06, 0.1, 5.2 * s - 0.2, 5.2 * s + 0.2, { CanCollide = false, CanQuery = false })
	end
end

-- What the film of the briefing looks from, and at.
local SHOTS = {
	{ "Hall", Vector3.new(-38, 27, 44), Vector3.new(6, 2, -50) },
	{ "Eye", Vector3.new(8, 9, -52), Vector3.new(1, 10.8, -61.5) },
}
local function shots()
	local kit = Parts.kit(Parts.make("Folder", "Shots", workspace))
	for _, shot in SHOTS do
		kit:put("Part", shot[1], L.unseen, Vector3.one, CFrame.lookAt(shot[2], shot[3]))
	end
end

local builder = {}

function builder.build(): { made: number, problems: { string } }
	for _, name in MADE do
		for _, old in workspace:GetChildren() do
			if old.Name == name then old:Destroy() end
		end
	end
	wall("WallNorth", -140)
	wall("WallSouth", 60)
	buildHall(workspace)
	spawn()
	buildStands()
	shots()
	local roots, made = {}, 0
	for _, name in MADE do
		local root = workspace:FindFirstChild(name)
		if not root then continue end
		table.insert(roots, root)
		if root:IsA("BasePart") then made += 1 end
		for _, it in root:GetDescendants() do
			if it:IsA("BasePart") then made += 1 end
		end
	end
	return { made = made, problems = check(roots) }
end

return builder
