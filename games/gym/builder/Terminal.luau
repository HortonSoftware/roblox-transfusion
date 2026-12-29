-- The terminal where one buys: a console with a screen, and behind it the wall with what is for sale.
-- One stands south of it (+Z). All numbers count from the floor under its middle.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local L, Ink = Looks.Look, Looks.Ink
local V = Vector3.new
local Y, Z = Vector3.yAxis, Vector3.zAxis

local WALL = -7 -- the front of the wall behind it
local HALF = 22 -- half the width of that wall
local STILL = { CanCollide = false, CanQuery = false, CastShadow = false }

local function console(kit)
	kit:box("Plinth", L.graphite, -4, 4, 0, 0.6, -1.5, 1.5, STILL)
	kit:box("Cabinet", L.teal, -3.6, 3.6, 0.6, 3.2, -1.3, 0.7, { CanCollide = false })
	kit:box("CabinetDoor", L.tealDark, -2.6, 2.6, 1, 2.8, 0.7, 0.85, STILL)
	kit:block("Desk", L.graphite, V(7.4, 0.4, 2.6), V(0, 3.5, 0.6), CFrame.Angles(math.rad(14), 0, 0), { CanCollide = false })
	for i = -1, 1 do
		kit:block("Keys" .. i + 2, if i == 1 then L.ember else L.steel, V(1.6, 0.12, 1.1), V(i * 2.1, 3.7, 0.72), CFrame.Angles(math.rad(14), 0, 0), STILL)
	end
	kit:box("Neck", L.steel, -1.4, 1.4, 3.2, 5, -1.3, -0.7, STILL)
	kit:box("Case", L.black, -4.8, 4.8, 4.8, 10.4, -1.3, -0.5, { CanCollide = false })
	kit:box("Hood", L.orange, -5, 5, 10.4, 10.8, -1.5, 1, { CanCollide = false })
	kit:box("HoodLamp", L.lamp, -4, 4, 10.25, 10.4, 0.3, 0.8)
	for s = -1, 1, 2 do
		kit:box("Cheek", L.steel, if s < 0 then -5 else 4.8, if s < 0 then -4.8 else 5, 4.8, 10.4, -1.4, 0, STILL)
		kit:rod("Cable", L.rubber, V(3 * s, 1.4, -1.3), V(3.6 * s, 1.4, WALL), 0.5, STILL)
	end
	-- What its screen shows by itself: the name, and the two things one can have.
	local glass = kit:plate("Glass", L.screen, 9, 5, 0.1, V(0, 7.6, -0.5), Z, Y, STILL)
	local gui = Parts.face(glass, "Shows", 0)
	Parts.make("Frame", "Back", gui, { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Color3.fromRGB(10, 34, 38) })
	Parts.make("Frame", "Line", gui, { Size = UDim2.fromScale(0.9, 0.02), Position = UDim2.fromScale(0.05, 0.42), BorderSizePixel = 0, BackgroundColor3 = Ink.orange })
	Parts.label(gui, "Name", "SUPPLY", Ink.warm, UDim2.fromScale(0.9, 0.36), UDim2.fromScale(0.05, 0.04))
	Parts.label(gui, "First", "FISTS", Ink.white, UDim2.fromScale(0.42, 0.3), UDim2.fromScale(0.05, 0.56))
	Parts.label(gui, "Second", "COOLANT", Ink.white, UDim2.fromScale(0.42, 0.3), UDim2.fromScale(0.53, 0.56))
end

local function wall(kit)
	kit:box("Wall", L.concreteDark, -HALF, HALF, 0, 15, WALL - 1, WALL)
	kit:box("WallCap", L.orangeDark, -HALF - 0.6, HALF + 0.6, 15, 15.8, WALL - 1.4, WALL + 0.6)
	for s = -1, 1, 2 do
		kit:box("WallPost", L.graphite, if s < 0 then -HALF - 0.6 else HALF - 0.4, if s < 0 then -HALF + 0.4 else HALF + 0.6, 0, 15, WALL - 1.3, WALL + 0.5)
	end
	kit:letters("Name", "SUPPLY", Ink.white, 15, 3.2, V(0, 12.9, WALL), Z, Y)
	-- Two pairs of what is for sale: fists on the upper board, coolant on the lower.
	kit:box("Rack", L.tealWall, 8, 20.4, 1, 12, WALL, WALL + 0.3)
	for _, y in { 1.6, 6.8 } do
		kit:box("Shelf", L.steel, 8.4, 20, y, y + 0.4, WALL + 0.3, WALL + 3.4)
	end
	for _, x in { 11.3, 17.1 } do
		kit:box("FistCuff", L.graphite, x - 1.3, x + 1.3, 7.2, 9.8, WALL + 0.4, WALL + 1.2)
		kit:box("Fist", L.orange, x - 1.45, x + 1.45, 7.2, 10, WALL + 1.2, WALL + 3)
		kit:box("FistKnuckles", L.steel, x - 1.3, x + 1.3, 8.5, 9.7, WALL + 3, WALL + 3.3)
	end
	for i = 0, 3 do
		local x = 10 + i * 2.8
		kit:rod("Bottle", L.teal, V(x, 2, WALL + 1.9), V(x, 5, WALL + 1.9), 1.7)
		kit:rod("BottleBand", L.paint, V(x, 3.2, WALL + 1.9), V(x, 3.9, WALL + 1.9), 1.76)
		kit:rod("BottleCap", L.bright, V(x, 5, WALL + 1.9), V(x, 5.6, WALL + 1.9), 0.8)
	end
	local lamp = kit:box("RackLamp", L.lamp, 9, 19.4, 11.6, 11.9, WALL + 0.3, WALL + 1)
	Parts.light("PointLight", "Light", lamp, Ink.warm, 1.6, 30)
end

-- `at`: the middle of its root, three studs above the floor.
return function(parent: Instance, at: Vector3)
	local model = Parts.make("Model", "Terminal", parent, { ModelStreamingMode = Enum.ModelStreamingMode.Atomic })
	local kit = Parts.kit(model, CFrame.new(at.X, 0, at.Z))
	-- One simple block to bump into, and the place the rules measure from.
	model.PrimaryPart = kit:block("Root", L.unseen, V(8, 6, 3), V(0, at.Y, 0), nil, { CanCollide = true })
	console(kit)
	wall(kit)
	model:AddTag("Terminal")
	return model
end
