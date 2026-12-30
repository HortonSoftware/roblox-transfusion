-- The hangar door: a leaf that hangs from a hinge along its top, in a frame with stripes and lamps, and the bay behind it.
-- One comes from the south (+Z). At 0 degrees it is shut; at 90 it lies flat under the lintel, over the bay (-Z).
-- All numbers count from the floor in the middle of the doorway.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Body = require(script.Parent.Body)
local L, Ink, worn = Looks.Look, Looks.Ink, Looks.worn
local V = Vector3.new
local Y, Z = Vector3.yAxis, Vector3.zAxis

local HALF = 12 -- half the width of the way through
local HINGE = 14.2 -- how high the hinge is; it must find room to turn under the lintel
local LINTEL = 14.9 -- the underside of the lintel
local HEAD = 17.4 -- the top of the frame
local ROOM = 28 -- half the width of the bay behind the door
local DEEP = 36
local CEILING = 23
local TORQUE = 4e5 -- enough to hold the leaf up, and no catapult for who stands under it
local SPEED = 4 -- radians a second: open in half a second, like the rule says
local STILL = { CanCollide = false, CanQuery = false, CastShadow = false }

local function frame(kit)
	for s = -1, 1, 2 do
		local function out(name, look, a, b, y0, y1, z0, z1, more)
			return kit:box(name, look, math.min(a * s, b * s), math.max(a * s, b * s), y0, y1, z0, z1, more)
		end
		out("Jamb", L.iron, HALF, HALF + 2, 0, HEAD, -1.9, 1.9)
		-- Covers the slit beside the leaf.
		out("Stop", L.steel, HALF - 0.4, HALF, 0, LINTEL, 0.75, 1.1)
		out("FrontWall", L.concreteDark, HALF + 2, ROOM, 0, CEILING, -0.75, 0.75)
		out("FrontPanel", L.paper, HALF + 2.6, ROOM - 0.6, 0, 3.6, 0.75, 1.15)
		out("Beacon", L.lamp, HALF + 0.5, HALF + 1.5, HEAD, HEAD + 0.9, 0.8, 1.8)
		for _, side in { 1, -1 } do
			local plate = kit:plate("Warning", L.paint, 1.6, 14.4, 0.08, V((HALF + 1) * s, 7.3, 1.9 * side), Z * side, Y, STILL)
			Parts.stripes(plate)
		end
	end
	kit:box("Lintel", L.iron, -HALF, HALF, LINTEL, HEAD, -1.9, 1.9)
	kit:box("Lip", L.steel, -HALF, HALF, HINGE - 0.3, LINTEL, 0.8, 1.15, STILL)
	kit:box("OverWall", L.concreteDark, -HALF - 2, HALF + 2, HEAD, CEILING, -0.75, 0.75)
	kit:letters("Name", "BAY 02", Ink.white, 16, 3.6, V(0, HEAD + 2.6, 0.75), Z, Y)
	Parts.stripes(kit:plate("LintelWarning", L.paint, 24, 0.96, 0.08, V(0, LINTEL + 0.6, 1.9), Z, Y, STILL))
	for _, x in { -8, 0, 8 } do
		kit:box("FrameLamp", L.lamp, x - 1.8, x + 1.8, HEAD - 0.9, HEAD - 0.4, 1.9, 2.25)
	end
end

local function bay(kit)
	for s = -1, 1, 2 do
		local a, b = math.min((ROOM - 1.5) * s, ROOM * s), math.max((ROOM - 1.5) * s, ROOM * s)
		kit:box("SideWall", L.concreteDark, a, b, 0, CEILING, -DEEP, -0.75)
		local inner = (ROOM - 1.5) * s
		kit:box("SidePanel", L.paper, math.min(inner, inner - 0.4 * s), math.max(inner, inner - 0.4 * s), 0, 7, -DEEP + 1, -2.4)
	end
	kit:box("BackWall", L.concreteDark, -ROOM, ROOM, 0, CEILING, -DEEP - 1.5, -DEEP)
	kit:letters("Two", "02", Ink.white, 14, 9, V(0, 13.5, -DEEP), Z, Y)
	for _, x in { -14, 14 } do
		local lamp = kit:box("BayLamp", L.lamp, x - 0.5, x + 0.5, 8, 18, -DEEP, -DEEP + 0.4)
		if x < 0 then Parts.light("PointLight", "Light", lamp, Ink.light, 1.8, 36) end
	end
	-- What one finds when it opens: the second scout, half done. It has legs, and its chest hangs over them on two chains.
	local floor = kit.origin * CFrame.new(0, 0, -25) * CFrame.Angles(0, math.pi, 0)
	local legs = { "Hips" }
	for _, side in { "Left", "Right" } do
		for _, part in { "Thigh", "Shin", "Foot", "Toes", "Ram", "Rod" } do table.insert(legs, side .. part) end
	end
	Body.stand(kit.parent, floor, "scout", legs)
	Body.stand(kit.parent, floor * CFrame.new(0, 4.4, 0), "scout", { "Chest" })
	for s = -1, 1, 2 do kit:rod("Chain", L.black, V(1.9 * s, 14, -27), V(1.9 * s, CEILING, -27), 0.24, STILL) end
	-- A bench with two bottles of gas, and crates: the middle stays free.
	kit:box("Bench", L.steel, -24, -12, 3, 3.5, -DEEP + 0.4, -DEEP + 4)
	for _, x in { -23.4, -12.9 } do
		kit:box("BenchLeg", L.iron, x, x + 0.6, 0, 3, -DEEP + 0.8, -DEEP + 3.6)
	end
	kit:box("Toolbox", L.white, -20, -17, 3.5, 5, -DEEP + 1.2, -DEEP + 3)
	kit:rod("GasA", L.white, V(20, 0, -DEEP + 2), V(20, 5.4, -DEEP + 2), 1.8)
	kit:rod("GasB", L.black, V(22.2, 0, -DEEP + 2), V(22.2, 5.4, -DEEP + 2), 1.8)
	kit:box("CrateA", L.crate, 18.6, 23.6, 0, 5, -DEEP + 6, -DEEP + 11)
	kit:box("CrateB", L.iron, 19, 23, 5, 9, -DEEP + 6.4, -DEEP + 10.4)
end

-- `at`: the middle of its root, three studs above the floor.
return function(parent: Instance, at: Vector3)
	local model = Parts.make("Model", "Door", parent, { ModelStreamingMode = Enum.ModelStreamingMode.Persistent })
	local kit = Parts.kit(model, CFrame.new(at.X, 0, at.Z))
	-- Where the rules think the door is. One walks through it.
	local root = kit:block("Root", L.unseen, V(2 * HALF - 2, 6, 1), V(0, at.Y, 0), nil, { CanCollide = false, CanQuery = false })
	model.PrimaryPart = root
	frame(kit)
	bay(kit)

	local leaf = kit:box("Leaf", L.iron, -HALF + 0.2, HALF - 0.2, 0.2, HINGE, -0.4, 0.4, {
		Anchored = false,
		CanCollide = true,
		CanQuery = true,
		CanTouch = true,
		CustomPhysicalProperties = PhysicalProperties.new(0.1, 0.3, 0),
	})
	local on = Parts.kit(model, kit.origin, leaf)
	for i = -1, 1 do
		on:box("LeafLow", worn(L.white, i + 1), i * 7.7 - 3.6, i * 7.7 + 3.6, 2.2, 6.4, 0.4, 0.7)
		on:box("LeafHigh", worn(L.white, i + 4), i * 7.7 - 3.6, i * 7.7 + 3.6, 6.8, 11, 0.4, 0.7)
		on:box("Window", L.lamp, i * 7.7 - 2.4, i * 7.7 + 2.4, 11.8, 12.8, 0.4, 0.5)
	end
	for i = 0, 2 do
		on:box("BackRib", L.iron, -HALF + 0.6, HALF - 0.6, 2 + i * 4.6, 2.9 + i * 4.6, -0.75, -0.4)
	end
	on:box("Seal", L.rubber, -HALF + 0.2, HALF - 0.2, 0, 0.5, -0.3, 0.3)
	Parts.stripes(on:plate("LeafWarning", L.paint, 22.8, 1.52, 0.08, V(0, 1.1, 0.4), Z, Y))

	local high = Parts.make("Attachment", "HingeTop", root, { Position = V(0, HINGE - at.Y, 0) })
	local hung = Parts.make("Attachment", "HingeLeaf", leaf, { Position = V(0, leaf.Size.Y / 2, 0) })
	Parts.make("HingeConstraint", "Hinge", root, {
		Attachment0 = high,
		Attachment1 = hung,
		ActuatorType = Enum.ActuatorType.Servo,
		ServoMaxTorque = TORQUE,
		AngularSpeed = SPEED,
		AngularResponsiveness = 60,
		TargetAngle = 0,
	})
	-- On the root and not on the model: there it would float in the middle of the bay, high behind the door.
	Parts.make("ProximityPrompt", "Prompt", root,
		{ ActionText = "Open", MaxActivationDistance = 12, RequiresLineOfSight = false }):SetAttribute("Asks", "Open")
	model:SetAttribute("Stay", 3)
	model:AddTag("Door")
	return model
end
