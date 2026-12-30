-- The terminal where one buys: a console with a screen, and behind it the wall with what is for sale.
-- One stands south of it (+Z). All numbers count from the floor under its middle.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Body = require(script.Parent.Body)
local L, Ink = Looks.Look, Looks.Ink
local V = Vector3.new
local Y, Z = Vector3.yAxis, Vector3.zAxis

local WALL = -7 -- the front of the wall behind it
local HALF = 22 -- half the width of that wall
local STILL = { CanCollide = false, CanQuery = false, CastShadow = false }

local function console(kit)
	kit:box("Plinth", L.iron, -4, 4, 0, 0.6, -1.5, 1.5, STILL)
	kit:box("Cabinet", L.white, -3.6, 3.6, 0.6, 3.2, -1.3, 0.7, { CanCollide = false })
	kit:box("CabinetDoor", L.paper, -2.6, 2.6, 1, 2.8, 0.7, 0.85, STILL)
	kit:block("Desk", L.iron, V(7.4, 0.4, 2.6), V(0, 3.5, 0.6), CFrame.Angles(math.rad(14), 0, 0), { CanCollide = false })
	for i = -1, 1 do
		kit:block("Keys" .. i + 2, if i == 1 then L.act else L.steel, V(1.6, 0.12, 1.1), V(i * 2.1, 3.7, 0.72), CFrame.Angles(math.rad(14), 0, 0), STILL)
	end
	kit:box("Neck", L.steel, -1.4, 1.4, 3.2, 5, -1.3, -0.7, STILL)
	kit:box("Case", L.black, -4.8, 4.8, 4.8, 10.4, -1.3, -0.5, { CanCollide = false })
	kit:box("Hood", L.white, -5, 5, 10.4, 10.8, -1.5, 1, { CanCollide = false })
	kit:box("HoodLamp", L.lamp, -4, 4, 10.25, 10.4, 0.3, 0.8)
	for s = -1, 1, 2 do
		kit:box("Cheek", L.steel, if s < 0 then -5 else 4.8, if s < 0 then -4.8 else 5, 4.8, 10.4, -1.4, 0, STILL)
		kit:rod("Cable", L.rubber, V(3 * s, 1.4, -1.3), V(3.6 * s, 1.4, WALL), 0.5, STILL)
	end
	-- What its screen shows by itself: the name, and the two things one can have.
	local glass = kit:plate("Glass", L.screen, 9, 5, 0.1, V(0, 7.6, -0.5), Z, Y, STILL)
	local gui = Parts.face(glass, "Shows", 0)
	Parts.make("Frame", "Back", gui, { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0, BackgroundColor3 = Ink.black })
	Parts.make("Frame", "Line", gui,
		{ Size = UDim2.fromScale(0.9, 0.02), Position = UDim2.fromScale(0.05, 0.42), BorderSizePixel = 0, BackgroundColor3 = Ink.white })
	Parts.label(gui, "Name", "SUPPLY", Ink.light, UDim2.fromScale(0.9, 0.36), UDim2.fromScale(0.05, 0.04))
	Parts.label(gui, "First", "FISTS", Ink.white, UDim2.fromScale(0.42, 0.3), UDim2.fromScale(0.05, 0.56))
	Parts.label(gui, "Second", "COOLANT", Ink.white, UDim2.fromScale(0.42, 0.3), UDim2.fromScale(0.53, 0.56))
end

local function wall(kit)
	kit:box("Wall", L.concreteDark, -HALF, HALF, 0, 15, WALL - 1, WALL)
	kit:box("WallCap", L.white, -HALF - 0.6, HALF + 0.6, 15, 15.8, WALL - 1.4, WALL + 0.6)
	for s = -1, 1, 2 do
		kit:box("WallPost", L.iron, if s < 0 then -HALF - 0.6 else HALF - 0.4, if s < 0 then -HALF + 0.4 else HALF + 0.6, 0, 15, WALL - 1.3, WALL + 0.5)
	end
	-- What is for sale: a pair of the mech's fists on hooks, and under them coolant, cold and bright in its bottles.
	kit:box("Rack", L.iron, 8, 20.4, 1, 14.4, WALL, WALL + 0.3)
	kit:box("Shelf", L.steel, 8.4, 20, 1.6, 2, WALL + 0.3, WALL + 3.4)
	kit:box("Rail", L.steel, 8.4, 20, 13.6, 14.2, WALL + 0.3, WALL + 2.4)
	for _, x in { 11.2, 17.2 } do
		Body.lay(kit.parent, kit.origin * CFrame.lookAlong(V(x, 10.4, WALL + 2.2), -Y, Z), "scout", "RightFist", 3)
	end
	for i = 0, 3 do
		local x = 10 + i * 2.8
		kit:rod("Bottle", L.glass, V(x, 2.3, WALL + 1.9), V(x, 4.9, WALL + 1.9), 1.6, STILL)
		kit:rod("Coolant", L.cold, V(x, 2.3, WALL + 1.9), V(x, 4.5, WALL + 1.9), 1.1, Parts.IN_GLASS)
		kit:rod("BottleFoot", L.black, V(x, 2, WALL + 1.9), V(x, 2.3, WALL + 1.9), 1.8, STILL)
		kit:rod("BottleCap", L.black, V(x, 4.9, WALL + 1.9), V(x, 5.4, WALL + 1.9), 1.7, STILL)
	end
	local lamp = kit:box("RackLamp", L.lamp, 9, 19.4, 13.4, 13.6, WALL + 2.6, WALL + 3.1)
	kit:box("RackShade", L.iron, 8.6, 19.8, 13.6, 13.8, WALL + 2.4, WALL + 3.3, STILL)
	Parts.light("SpotLight", "Light", lamp, Ink.light, 2.4, 26, { Face = Enum.NormalId.Bottom, Angle = 130 })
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
