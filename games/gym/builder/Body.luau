-- Makes a body of parts out of the limbs that stand as numbers in games/gym/shapes. The page draws the same numbers, and the same moves bend both.
--
-- A limb is a model with its pieces. They weigh nothing, touch nothing, and are welded to the first of them; the first one hangs on the limb before
-- it by a joint with the limb's name, that turns about the hinge.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Coat = Looks.Coat
local V = Vector3.new

local SHADOW = 1.2 -- cubic studs; a smaller piece throws none
-- Where faces of two pieces lie in one plane they flicker, so of the thicker pieces each is by so many studs larger than the one before it.
local PROUD, ROUND, THICK = 0.026, 5, 0.6

local function vector(at: any): Vector3 return V(at.x, at.y, at.z) end
local function turned(by: any): CFrame return CFrame.fromOrientation(math.rad(by.x), math.rad(by.y), math.rad(by.z)) end

-- What the function `name` of the package `shapes` answers in the printed game. From a copy, because `require` remembers what it read before.
local function limbsOf(name: string): { any }
	local home = ReplicatedStorage.Blood
	local code = home.game:Clone()
	code.Name = "ReadByTheBuilder"
	code.Parent = home
	local module = code:FindFirstChild("lib_shapes_" .. name)
	local limbs = module and (require(module) :: any)[name]()
	code:Destroy()
	return limbs or error(`the printed game has no lib_shapes_{name}; build it first`)
end

-- The piece `p` of a limb, its `n`th. `kit` has the floor under the body as its origin.
local function piece(kit: any, p: any, n: number): BasePart
	local look, size = Coat[p.coat], vector(p.size)
	if math.min(size.X, size.Y, size.Z) > THICK then size += Vector3.one * (PROUD * (n % ROUND)) end
	local round = p.form == "Ball" and p.size.x == p.size.y and p.size.y == p.size.z
	local at = CFrame.new(vector(p.at)) * turned(p.turn)
	local more: any = { CastShadow = not look.glows and p.coat ~= "Glass" and size.X * size.Y * size.Z >= SHADOW }
	if p.form == "Rod" then more.Shape = Enum.PartType.Cylinder elseif round then more.Shape = Enum.PartType.Ball end
	local part = kit:put(if p.form == "Wedge" then "WedgePart" else "Part", p.coat, look, size, at, more)
	if p.form == "Ball" and not round then Parts.make("SpecialMesh", "Egg", part, { MeshType = Enum.MeshType.Sphere }) end
	return part
end

-- `hinge`: where it turns, in the directions of the body at rest.
local function hang(name: string, part: BasePart, on: BasePart, hinge: CFrame)
	local from = Parts.make("Attachment", name .. "Hinge", on, { CFrame = on.CFrame:ToObjectSpace(hinge) })
	local to = Parts.make("Attachment", "Hinge", part, { CFrame = part.CFrame:ToObjectSpace(hinge) })
	Parts.make("AnimationConstraint", name, part, { Attachment0 = from, Attachment1 = to, IsKinematic = true })
end

local Body = {}

-- The body of a thing: `name` is `scout` or `beast`. The first limb hangs on `root`, whose underside is the floor. With `as` a piece may look
-- another way here than on the page. Gives back the first piece of each limb.
function Body.build(model: Model, root: BasePart, name: string, as: ((limb: string, p: any) -> any)?): { [string]: BasePart }
	local floor = root.CFrame * CFrame.new(0, -root.Size.Y / 2, 0)
	local first: { [string]: BasePart } = { [""] = root }
	for _, limb in limbsOf(name) do
		local kit = Parts.kit(Parts.make("Model", limb.name, model), floor)
		for n, p in limb.pieces do
			local part = piece(kit, if as then as(limb.name, p) else p, n)
			local base = first[limb.name]
			if base then
				Parts.weld(part, base)
			else
				first[limb.name] = part
				Parts.free(part)
				hang(limb.name, part, first[limb.on], floor * CFrame.new(vector(limb.hinge)))
			end
		end
	end
	return first
end

-- Limbs that belong to no thing: they stand there and move no more.
local function still(parent: Instance, floor: CFrame, limb: any): Model
	local kit = Parts.kit(Parts.make("Model", limb.name, parent), floor)
	for n, p in limb.pieces do
		piece(kit, p, n)
	end
	return kit.parent
end
-- Some limbs of a body, as they are at rest over `floor`.
function Body.stand(parent: Instance, floor: CFrame, body: string, names: { string })
	for _, limb in limbsOf(body) do
		if table.find(names, limb.name) then still(parent, floor, limb) end
	end
end
-- One limb alone: its hinge comes to `at`. With `straight` its piece of that number looks where `at` looks.
function Body.lay(parent: Instance, at: CFrame, body: string, name: string, straight: number?): Model
	for _, limb in limbsOf(body) do
		if limb.name ~= name then continue end
		local back = if straight then turned(limb.pieces[straight].turn):Inverse() else CFrame.identity
		local model = still(parent, at * back * CFrame.new(-vector(limb.hinge)), limb)
		model.WorldPivot = at
		return model
	end
	error(`{body} has no limb {name}`)
end

-- The part that the rules and the physics know of a thing with a body: unseen, and the only one of it that weighs something.
-- `dense`: how much, for each cubic stud. What runs through a crowd has to be heavy, or the crowd takes its speed and pushes it aside.
function Body.root(model: Model, size: Vector3, at: CFrame, dense: number?): BasePart
	local root = Parts.kit(model):put("Part", "Root", Looks.Look.unseen, size, at, {
		Anchored = false,
		CanCollide = true,
		CanQuery = true,
		CanTouch = true,
		RootPriority = 127,
		CustomPhysicalProperties = PhysicalProperties.new(dense or 0.7, 0, 0, 100, 100),
	})
	model.PrimaryPart = root
	return root
end

return Body
