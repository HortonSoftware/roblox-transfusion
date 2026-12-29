-- The training kaiju: what the game finds in it by name. Its body stands in games/gym/shapes/beast.blood. It faces -Z like the mech.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Body = require(script.Parent.Body)
local Ink = Looks.Ink

-- `at`: the middle of its root, three studs above the floor; `faces`: where it looks.
return function(parent: Instance, at: Vector3, faces: Vector3)
	local model = Parts.make("Model", "Kaiju", parent, { ModelStreamingMode = Enum.ModelStreamingMode.Persistent })
	local root = Body.root(model, Vector3.new(8, 6, 8), CFrame.lookAlong(at, faces))
	local limb = Body.build(model, root, "beast")
	-- The light from its cracks and its mouth falls on the floor before it, and goes out with them.
	Parts.light("PointLight", "Heart", limb.ChestLight, Ink.coldLight, 1.4, 18)
	Parts.light("PointLight", "Throat", limb.JawLight, Ink.coldLight, 1.2, 12)
	model:SetAttribute("Health", 300)
	model:SetAttribute("Full", 300)
	model:AddTag("Kaiju")
	return model
end
