-- The mech "Scout": what the game finds in it by name. Its body stands in games/gym/shapes/scout.blood. It faces -Z.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Body = require(script.Parent.Body)
local L, Ink = Looks.Look, Looks.Ink
local V = Vector3.new

-- Between its two nozzles hangs the ribbon of a boost; the cue of the boost lets it run.
local function ribbon(motor: BasePart, floor: CFrame)
	local ends = {}
	for i, x in { -2.9, 2.9 } do
		ends[i] = Parts.make("Attachment", "Nozzle" .. i, motor, { CFrame = motor.CFrame:ToObjectSpace(floor * CFrame.new(x, 7.5, 4.6)) })
	end
	Parts.make("Trail", "Ribbon", motor, {
		Attachment0 = ends[1],
		Attachment1 = ends[2],
		Enabled = false,
		Lifetime = 0.45,
		MinLength = 0.2,
		LightEmission = 1,
		LightInfluence = 0,
		Color = ColorSequence.new(Ink.light),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.35, 0.55), NumberSequenceKeypoint.new(1, 1) }),
		WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.25) }),
	})
end

-- `at`: the middle of its root, three studs above the floor.
return function(parent: Instance, at: Vector3)
	local model = Parts.make("Model", "Mech", parent, { ModelStreamingMode = Enum.ModelStreamingMode.Persistent })
	local root = Body.root(model, V(6, 6, 6), CFrame.lookAlong(at, -Vector3.zAxis))
	local limb = Body.build(model, root, "scout")
	local floor = root.CFrame * CFrame.new(0, -3, 0)

	-- The cushion is drawn; the seat in it is what holds the pilot.
	Parts.kit(limb.Seat.Parent :: Instance, floor, limb.Seat):put("Seat", "Seat", L.unseen, V(1.9, 0.4, 1.9), CFrame.new(0, 8, 0.4))
	-- A rod lies along its x, and the one of the lamp goes to the front.
	Parts.light("SpotLight", "Lamp", limb.Lamp, Ink.light, 2, 60, { Face = Enum.NormalId.Right, Angle = 50, Enabled = false, Shadows = true })
	Parts.make("AudioPlayer", "Motor", limb.Motor, { Looping = true })
	Parts.light("PointLight", "Glow", limb.Blood, Ink.bloodLight, 0.35, 8)
	ribbon(limb.Motor, floor)
	Parts.make("ProximityPrompt", "Prompt", model,
		{ ActionText = "Get in", MaxActivationDistance = 12, RequiresLineOfSight = false }):SetAttribute("Asks", "Board")
	model:SetAttribute("Model", "Scout")
	model:AddTag("Mech")
	return model
end
