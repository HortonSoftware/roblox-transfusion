-- The training kaiju: what the game finds in it by name. Its body stands in games/gym/shapes/beast.blood. It faces -Z like the mech.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Body = require(script.Parent.Body)
local Ink = Looks.Ink

-- On the page a slit of light in the dark is an eye. Under lamps, seen from below, the brow hides it: here both eyes are higher, stand further
-- out, and slant to the middle.
local function face(limb: string, p: any): any
	if limb ~= "HeadLight" and limb ~= "JawLight" then return p end
	local new = table.clone(p)
	if p.at.y < 9 then
		new.coat = "Throat"
	elseif p.at.z < -9.9 and p.size.y > 0.3 then
		local side = math.sign(p.at.x)
		new.coat, new.size = "Eye", { x = 1.4, y = 0.56, z = 0.5 }
		new.at, new.turn = { x = 1.6 * side, y = 10.24, z = -10.25 }, { x = -8, y = -18 * side, z = 15 * side }
	end
	return new
end

-- `at`: the middle of its root, three studs above the floor; `faces`: where it looks.
return function(parent: Instance, at: Vector3, faces: Vector3)
	local model = Parts.make("Model", "Kaiju", parent, { ModelStreamingMode = Enum.ModelStreamingMode.Persistent })
	local root = Body.root(model, Vector3.new(8, 6, 8), CFrame.lookAlong(at, faces), 10)
	local limb = Body.build(model, root, "beast", face)
	-- The light from its cracks and its mouth falls on the floor before it, and goes out with them.
	Parts.light("PointLight", "Heart", limb.ChestLight, Ink.coldLight, 1.4, 18)
	Parts.light("PointLight", "Throat", limb.JawLight, Ink.coldLight, 0.7, 12)
	model:SetAttribute("Health", 300)
	model:SetAttribute("Full", 300)
	model:AddTag("Kaiju")
	return model
end
