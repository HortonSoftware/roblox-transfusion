-- The desk of the briefing, and behind it the map of what is voted on. One stands in front of it (+Z).
-- All numbers count from the floor under its middle.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local L, Ink = Looks.Look, Looks.Ink
local rgb = Color3.fromRGB
local V = Vector3.new
local Y, Z = Vector3.yAxis, Vector3.zAxis

local WALL = -5 -- the back of the map
local LEFT, RIGHT, LOW, HIGH = -0.4, 12.6, 3.3, 9.9 -- the map from face to face; on its left it hangs on the post of the board
local MIDDLE = (LEFT + RIGHT) / 2
local STILL = { CanCollide = false, CanQuery = false, CastShadow = false }

local function desk(kit)
	local tilt = CFrame.Angles(math.rad(14), 0, 0)
	kit:box("Foot", L.graphite, -1.5, 1.5, 0, 0.5, -1, 1, STILL)
	kit:box("Stem", L.teal, -1, 1, 0.5, 3.1, -0.5, 0.5, STILL)
	local top = kit:block("Top", L.graphite, V(3.8, 0.35, 2.2), V(0, 3.3, 0.1), tilt, STILL)
	kit:block("Button", L.ember, V(1, 0.2, 0.8), V(0.8, 3.44, 0.35), tilt, STILL)
	kit:block("Paper", L.paint, V(1.3, 0.1, 1.5), V(-0.6, 3.46, 0.2), tilt, STILL)
	kit:rod("Neck", L.black, V(-1.6, 3.4, -0.3), V(-1.1, 4.9, 0.3), 0.14, STILL)
	kit:rod("Microphone", L.steel, V(-1.1, 4.9, 0.3), V(-0.95, 5.1, 0.75), 0.4, STILL)
	Parts.make("ProximityPrompt", "Prompt", top, { ActionText = "Begin", MaxActivationDistance = 10, RequiresLineOfSight = false }):SetAttribute("Asks", "Begin")
end

local function map(kit)
	local plate = kit:plate("Map", L.screen, RIGHT - LEFT, HIGH - LOW, 0.4, V(MIDDLE, (LOW + HIGH) / 2, WALL), Z, Y, { CanCollide = true, CastShadow = false })
	kit:plate("MapPost", L.graphite, 0.4, HIGH + 0.4, 0.5, V(RIGHT + 0.2, (HIGH + 0.4) / 2, WALL), Z, Y, STILL)
	kit:plate("MapFoot", L.concrete, 1.8, 0.5, 2.6, V(RIGHT + 0.2, 0.25, WALL - 1.05), Z, Y, STILL)
	kit:plate("MapTop", L.orange, RIGHT - LEFT, 0.4, 0.5, V(MIDDLE, HIGH + 0.2, WALL), Z, Y, STILL)

	local gui = Parts.face(plate, "Shows", 0)
	-- Left, top, width and height, as parts of the whole.
	local function patch(name, color, x, y, wide, high)
		return Parts.make("Frame", name, gui, { Position = UDim2.fromScale(x, y), Size = UDim2.fromScale(wide, high), BorderSizePixel = 0, BackgroundColor3 = color })
	end
	patch("Water", rgb(10, 52, 64), 0, 0, 1, 0.6)
	patch("Land", rgb(30, 34, 37), 0, 0.6, 1, 0.4)
	patch("Quay", rgb(120, 126, 128), 0, 0.6, 1, 0.015)
	patch("Bridge", rgb(150, 156, 160), 0.18, 0, 0.045, 0.6)
	for i = 0, 2 do patch("Pier" .. i + 1, rgb(150, 156, 160), 0.68 + i * 0.08, 0.38, 0.035, 0.22) end
	patch("Hangar", Ink.orange, 0.465, 0.72, 0.07, 0.14)
	Parts.label(gui, "BridgeName", "BRIDGE", Ink.white, UDim2.fromScale(0.34, 0.2), UDim2.fromScale(0.035, 0.69))
	Parts.label(gui, "DocksName", "DOCKS", Ink.white, UDim2.fromScale(0.34, 0.2), UDim2.fromScale(0.61, 0.69))
	-- What stands in the water.
	local it = patch("It", L.cold.color, 0.47, 0.12, 0.06, 0.12)
	Parts.make("UIAspectRatioConstraint", "Round", it, { AspectRatio = 1 })
	Parts.make("UICorner", "Corner", it, { CornerRadius = UDim.new(0.5, 0) })
	Parts.make("UIStroke", "Ring", it, { Color = L.cold.color, Transparency = 0.6, Thickness = 9 })
end

-- Dark until somebody begins; then the game writes on it.
local function air(kit)
	local box = kit:plate("AirBox", L.black, 5.6, 1.7, 0.5, V(MIDDLE, HIGH + 1.25, WALL), Z, Y, STILL)
	Parts.label(Parts.face(box, "Face", 0), "Air", "", Ink.orange, UDim2.fromScale(0.9, 0.84), UDim2.fromScale(0.05, 0.08))
end

-- For the crew that listens: two benches with a way between them.
local function benches(kit)
	for s = -1, 1, 2 do
		local function out(name, look, a, b, y0, y1, z0, z1, more) kit:box(name, look, math.min(a * s, b * s), math.max(a * s, b * s), y0, y1, z0, z1, more) end
		out("BenchSeat", L.tealDark, 1.8, 6.8, 1.1, 1.5, 8, 9.5, { CanCollide = true, CastShadow = false })
		for _, x in { 2.4, 5.8 } do out("BenchLeg", L.graphite, x, x + 0.4, 0, 1.1, 8.2, 9.3, STILL) end
	end
end

-- `at`: the middle of its root, three studs above the floor. `faces`: to where one looks at it from. Gives back its frame.
return function(stand: Instance, at: Vector3, faces: Vector3): CFrame
	local origin = CFrame.lookAlong(V(at.X, 0, at.Z), -faces)
	local model = Parts.make("Model", "Desk", stand, { ModelStreamingMode = Enum.ModelStreamingMode.Atomic })
	local kit = Parts.kit(model, origin)
	-- One simple block to bump into, and the place the rules measure from.
	model.PrimaryPart = kit:block("Root", L.unseen, V(3.8, 6, 2.4), V(0, at.Y, 0), nil, { CanCollide = true })
	desk(kit)
	map(kit)
	air(kit)
	benches(Parts.kit(stand, origin))
	model:AddTag("Desk")
	return origin
end
