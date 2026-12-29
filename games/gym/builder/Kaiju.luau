-- The training kaiju: heavy, hunched, long arms on the ground, plates on its back, cold light in its cracks. About 16 studs.
-- It faces -Z like the mech. All numbers count from the floor under its middle.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local L, Ink = Looks.Look, Looks.Ink
local V, C = Vector3.new, CFrame.Angles
local rad = math.rad

local ROOT = V(8, 6, 8)
local CRACK = 0.3 -- how thick a line of light is

-- The masses that cracks run over: size, middle, turn.
local CHEST = { V(9.6, 8.8, 8.6), V(0, 8.4, -1.4), C(rad(-18), 0, 0) }
local HUMP = { V(8.6, 6.4, 8), V(0, 11, 0.8), C(rad(-10), 0, 0) }
local HAUNCH = { V(7.8, 7.2, 8.8), V(0, 5.9, 3), C(0, 0, 0) }

local function egg(kit, name, look, mass)
	return kit:egg(name, look, mass[1], mass[2], mass[3])
end

-- The point where a line from the middle of a mass leaves it, in degrees: 0, 0 is straight ahead, then to its right, then up.
local function on(mass, side, up)
	local d = V(math.sin(rad(side)) * math.cos(rad(up)), math.sin(rad(up)), -math.cos(rad(side)) * math.cos(rad(up)))
	local half = mass[1] / 2
	local far = 1 / math.sqrt((d.X / half.X) ^ 2 + (d.Y / half.Y) ^ 2 + (d.Z / half.Z) ^ 2)
	return CFrame.new(mass[2]) * mass[3] * (d * far)
end
-- A line of light over a mass, from corner to corner.
local function crack(kit, name, mass, corners)
	for i = 1, #corners - 1 do
		kit:bar(name .. i, L.cold, on(mass, corners[i][1], corners[i][2]), on(mass, corners[i + 1][1], corners[i + 1][2]), CRACK, CRACK)
	end
end

-- One plate of its back: rises long from the front and falls short behind.
local function fin(kit, name, y, z, high, long, short, thick)
	kit:wedge(name .. "Front", L.shell, V(thick, high, long), V(0, y + high / 2, z - long / 2))
	kit:wedge(name .. "Back", L.shell, V(thick, high, short), V(0, y + high / 2, z + short / 2), C(0, math.pi, 0))
end

local function arm(kit, s)
	kit:egg("Shoulder", L.hide, V(5, 5.8, 5.6), V(5.3 * s, 9.2, -2.2), C(0, 0, rad(12 * s)))
	kit:block("ShoulderShell", L.shell, V(3.8, 1, 4.6), V(5.9 * s, 11.7, -2.1), C(rad(-6), 0, rad(-24 * s)))
	kit:egg("UpperArm", L.hide, V(3.6, 6.4, 4), V(6.5 * s, 6.2, -3.1), C(rad(-10), 0, rad(6 * s)))
	kit:block("Forearm", L.shell, V(3.3, 4.4, 3.7), V(6.7 * s, 3.2, -4.1), C(rad(-6), 0, 0))
	kit:box("Paw", L.hide, 6.7 * s - 1.9, 6.7 * s + 1.9, 0, 1.5, -7, -2.6)
	for i = -1, 1 do
		kit:wedge("Claw" .. i + 2, L.bone, V(0.85, 0.95, 1.8), V(6.7 * s + i * 1.25, 0.475, -7.9))
	end
end

local function leg(kit, s)
	kit:egg("Thigh", L.hide, V(4.6, 6.8, 6.2), V(4 * s, 4.5, 3.8), C(rad(8), 0, 0))
	kit:block("Shin", L.shell, V(2.7, 3, 3), V(4.7 * s, 2.4, 4.7), C(rad(-10), 0, 0))
	kit:box("Foot", L.hide, 4.7 * s - 1.75, 4.7 * s + 1.75, 0, 1.4, 0.6, 5.8)
	for i = -1, 1, 2 do
		kit:wedge("Toe" .. (i + 3) / 2, L.bone, V(1, 0.9, 1.6), V(4.7 * s + i * 0.9, 0.45, -0.2))
	end
end

local function head(kit)
	kit:egg("Neck", L.hide, V(5, 4.8, 5.6), V(0, 10, -5))
	kit:block("Skull", L.shell, V(4.2, 2.3, 4.4), V(0, 10.7, -7.7), C(rad(-7), 0, 0))
	kit:block("Snout", L.shell, V(3.1, 1.5, 2.8), V(0, 10, -10.6), C(rad(-7), 0, 0))
	kit:wedge("Brow", L.shell, V(4.6, 1.1, 3.4), V(0, 12.1, -7.3), C(rad(-7), 0, 0))
	kit:block("Jaw", L.hide, V(3.2, 0.9, 5.6), V(0, 7.9, -8.6), C(rad(-15), 0, 0))
	kit:block("Throat", L.cold, V(2.4, 0.8, 3.4), V(0, 8.8, -7.6), C(rad(-10), 0, 0))
	for s = -1, 1, 2 do
		kit:block("Eye", L.cold, V(0.4, 0.5, 1.1), V(2.05 * s, 11, -9), C(rad(-20), 0, 0))
		-- A wedge on its head is a tooth; one that lies backward is a horn.
		kit:wedge("Fang", L.bone, V(0.5, 1.2, 0.6), V(1.2 * s, 8.75, -11.5), C(0, 0, math.pi))
		kit:wedge("Tusk", L.bone, V(0.5, 1, 0.6), V(1.25 * s, 7.6, -10.9), C(rad(-15), math.pi, 0))
		kit:wedge("Horn", L.bone, V(0.9, 1.1, 4), V(1.9 * s, 12.6, -5), C(rad(24), math.pi - rad(12 * s), 0))
	end
end

-- `at`: the middle of its root; `faces`: where it looks.
return function(parent: Instance, at: Vector3, faces: Vector3)
	local model = Parts.make("Model", "Kaiju", parent, { ModelStreamingMode = Enum.ModelStreamingMode.Persistent })
	local root = Parts.kit(model):put("Part", "Root", L.unseen, ROOT, CFrame.lookAlong(at, faces), {
		Anchored = false,
		CanCollide = true,
		CanQuery = true,
		CanTouch = true,
		CustomPhysicalProperties = PhysicalProperties.new(0.7, 0, 0, 100, 100),
	})
	model.PrimaryPart = root
	local kit = Parts.kit(model, root.CFrame * CFrame.new(0, -ROOT.Y / 2, 0), root)

	egg(kit, "Haunch", L.hide, HAUNCH)
	local chest = egg(kit, "Chest", L.hide, CHEST)
	egg(kit, "Hump", L.hide, HUMP)
	kit:egg("Belly", L.hideLight, V(6.4, 5.6, 6.4), V(0, 5, -1.6))
	head(kit)
	for s = -1, 1, 2 do
		arm(kit, s)
		leg(kit, s)
	end

	fin(kit, "Fin1", 12, -2.6, 2.6, 2, 0.8, 0.8)
	fin(kit, "Fin2", 13, 0.2, 3.4, 2.6, 1, 1)
	fin(kit, "Fin3", 12.4, 3.2, 3.6, 2.8, 1.1, 1.1)
	fin(kit, "Fin4", 9.4, 6, 3, 2.4, 0.9, 0.9)
	fin(kit, "Fin5", 6.4, 8.8, 2.2, 1.9, 0.7, 0.8)

	-- The tail bends to one side and lies down.
	kit:egg("Tail1", L.hide, V(5.2, 4.6, 6), V(0, 4.8, 7.4), C(rad(14), 0, 0))
	kit:block("Tail2", L.hide, V(3, 2.7, 4.6), V(0.4, 3.3, 10.9), C(rad(17), rad(10), 0))
	kit:block("Tail3", L.shell, V(2.1, 1.9, 4.4), V(1.6, 1.9, 14.6), C(rad(13), rad(22), 0))
	kit:block("Tail4", L.hide, V(1.4, 1.2, 4), V(3.6, 0.95, 18.2), C(rad(6), rad(34), 0))
	kit:wedge("Tail5", L.shell, V(1, 0.9, 3), V(5.9, 0.45, 21), C(0, math.pi + rad(44), 0))

	for s = -1, 1, 2 do
		crack(kit, if s < 0 then "CrackL" else "CrackR", CHEST, { { 30 * s, 24 }, { 44 * s, 6 }, { 34 * s, -12 }, { 52 * s, -26 } })
		crack(kit, if s < 0 then "SpineL" else "SpineR", HUMP, { { 130 * s, 52 }, { 146 * s, 30 }, { 128 * s, 12 } })
	end
	crack(kit, "Rump", HAUNCH, { { 160, 40 }, { 172, 22 }, { 156, 4 } })

	-- Its heart lights the floor around it.
	Parts.light("PointLight", "Heart", chest, Ink.coldLight, 2.4, 20)
	model:SetAttribute("Health", 300)
	model:SetAttribute("Full", 300)
	model:AddTag("Kaiju")
	return model
end
