-- The mech "Scout": feet, legs, hips, an open cockpit between two big shoulders, fists, a lamp on top. About 13 studs tall.
-- It faces -Z. All numbers count from the floor between its feet; x is its right.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local L, Ink = Looks.Look, Looks.Ink
local V, C = Vector3.new, CFrame.Angles

local ROOT = V(6, 6, 6) -- what the rules and the physics know of it
local LEG = 2.1 -- how far each leg stands from the middle
local RIM = 10.2 -- the edge of the cockpit
local CAGE = 12.9 -- the bar above the pilot's head

local function leg(kit, s)
	local x = LEG * s
	kit:box("Sole", L.graphite, x - 1.2, x + 1.2, 0, 0.7, -2.5, 1.9)
	kit:wedge("Toe", L.orange, V(2, 0.9, 2.2), V(x, 1.15, -1.35))
	kit:box("Ankle", L.steel, x - 0.8, x + 0.8, 0.7, 1.8, -0.25, 1.4)
	kit:block("Shin", L.teal, V(2, 2.7, 2.1), V(x, 2.95, 0.4), C(math.rad(-5), 0, 0))
	kit:block("ShinPlate", L.steel, V(1.4, 2, 0.4), V(x, 3.1, -0.75), C(math.rad(-5), 0, 0))
	kit:rod("Knee", L.graphite, V(x - 1.1, 4.5, 0), V(x + 1.1, 4.5, 0), 1.6)
	kit:block("Thigh", L.steel, V(1.7, 2.2, 1.9), V(x, 5.6, 0.3), C(math.rad(6), 0, 0))
	kit:rod("Piston", L.bright, V(x, 1.7, 1.75), V(x, 5.2, 1.55), 0.4)
end

local function arm(kit, s)
	-- From a side at `a` to a side at `b`, counted outward.
	local function out(name, look, a, b, y0, y1, z0, z1)
		return kit:box(name, look, math.min(a * s, b * s), math.max(a * s, b * s), y0, y1, z0, z1)
	end
	kit:rod("Joint", L.graphite, V(3.2 * s, 9.9, 0), V(3.8 * s, 9.9, 0), 1.7)
	out("Shoulder", L.teal, 3.7, 6.5, 8.9, 11.5, -1.8, 1.8)
	-- Its slope falls outward.
	kit:wedge("ShoulderTop", L.orange, V(3.6, 0.9, 2.8), V(5.1 * s, 11.95, 0), C(0, math.rad(-90 * s), 0))
	local plate = kit:plate("Number", L.tealDark, 2.4, 1.6, 0.15, V(6.5 * s, 10.1, 0), V(s, 0, 0), Vector3.yAxis)
	Parts.label(Parts.face(plate, "Letters", 1), "Text", "01", Ink.white, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
	out("UpperArm", L.steel, 4.3, 5.9, 6.8, 8.9, -0.8, 0.9)
	kit:rod("Elbow", L.graphite, V(4 * s, 6.4, 0.1), V(6.2 * s, 6.4, 0.1), 1.8)
	out("Forearm", L.teal, 3.9, 6.3, 5.1, 7.5, -3.4, -0.5)
	out("Cuff", L.graphite, 3.7, 6.5, 4.9, 7.7, -4.2, -3.4)
	out("Fist", L.orange, 3.6, 6.6, 4.7, 7.8, -6.5, -4.2)
	out("Knuckles", L.steel, 3.75, 6.45, 6.2, 7.5, -6.9, -6.5)
	out("Thumb", L.graphite, 3, 3.6, 5.3, 6.6, -6.2, -4.7)
end

local function cockpit(kit, model)
	kit:box("Hips", L.graphite, -3.2, 3.2, 6.3, 7.2, -1.3, 1.6)
	kit:box("Groin", L.steel, -0.9, 0.9, 5.1, 6.3, -0.9, 1.1)
	kit:box("Belly", L.tealDark, -2.7, 2.7, 7.2, 8, -2.3, 2.4)
	for s = -1, 1, 2 do
		kit:box("Side", L.teal, math.min(2.1 * s, 3.2 * s), math.max(2.1 * s, 3.2 * s), 8, RIM, -2.6, 2.4)
		kit:box("Rim", L.orange, math.min(1.95 * s, 3.35 * s), math.max(1.95 * s, 3.35 * s), RIM, RIM + 0.25, -2.7, 2.5)
		kit:rod("Exhaust", L.graphite, V(1.15 * s, 9.2, 3.4), V(1.15 * s, 11.7, 3.9), 0.85)
		kit:rod("Ember", L.ember, V(1.15 * s, 11.68, 3.896), V(1.15 * s, 11.78, 3.916), 0.6)
		kit:bar("CageBack", L.black, V(2.5 * s, RIM + 0.25, 1.9), V(2.2 * s, CAGE, 1.5), 0.32, 0.32)
		kit:bar("CageFront", L.black, V(2.5 * s, RIM + 0.25, -2.2), V(2.2 * s, CAGE, 1.3), 0.32, 0.32)
	end
	kit:box("Front", L.teal, -2.1, 2.1, 8, 9.7, -2.6, -1.8)
	kit:wedge("Nose", L.orange, V(4.4, 1.7, 1.5), V(0, 8.85, -3.35))
	kit:box("Dash", L.black, -1.6, 1.6, 9.7, 10, -2.4, -1.7)
	kit:box("Dials", L.lamp, -1, 1, 9.76, 9.92, -1.7, -1.64)
	kit:box("Back", L.tealDark, -2.1, 2.1, 8, 10, 1.7, 2.4)
	local engine = kit:box("Engine", L.graphite, -1.9, 1.9, 7.3, 9.7, 2.4, 3.9)
	for i = 0, 2 do
		kit:box("Grill" .. i + 1, L.steel, -1.5, 1.5, 7.65 + i * 0.7, 7.95 + i * 0.7, 3.9, 4.05)
	end
	kit:box("SeatBack", L.rubber, -0.9, 0.9, 8.5, 10.7, 1.35, 1.7)
	kit:put("Seat", "Seat", L.rubber, V(2, 0.5, 1.8), CFrame.new(0, 8.25, 0.45))
	kit:box("CageTop", L.black, -2.4, 2.4, CAGE - 0.05, CAGE + 0.3, 1.2, 1.65)
	local head = kit:box("HeadLamp", L.graphite, -0.95, 0.95, CAGE + 0.3, CAGE + 1.2, 0.5, 1.6)
	kit:box("Lens", L.lamp, -0.75, 0.75, CAGE + 0.45, CAGE + 1.05, 0.4, 0.5)

	-- What the game touches by name.
	Parts.light("SpotLight", "Lamp", head, Ink.warm, 2, 55, { Face = Enum.NormalId.Front, Angle = 55, Enabled = false })
	Parts.make("AudioPlayer", "Motor", engine, { Looping = true })
	Parts.make("ProximityPrompt", "Prompt", model, { ActionText = "Get in", MaxActivationDistance = 12, RequiresLineOfSight = false }):SetAttribute("Asks", "Board")
end

-- `at`: the middle of its root, three studs above the floor.
return function(parent: Instance, at: Vector3)
	local model = Parts.make("Model", "Mech", parent, { ModelStreamingMode = Enum.ModelStreamingMode.Persistent })
	local root = Parts.kit(model):block("Root", L.unseen, ROOT, at, nil, {
		Anchored = false,
		CanCollide = true,
		CanQuery = true,
		CanTouch = true,
		CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 100),
	})
	model.PrimaryPart = root
	local kit = Parts.kit(model, CFrame.lookAlong(at - V(0, ROOT.Y / 2, 0), -Vector3.zAxis), root)
	for s = -1, 1, 2 do
		leg(kit, s)
		arm(kit, s)
	end
	cockpit(kit, model)
	model:SetAttribute("Model", "Scout")
	model:AddTag("Mech")
	return model
end
