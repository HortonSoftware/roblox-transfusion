-- The few helpers that everything here is built with. A kit puts parts into one parent and counts from one origin.
-- `box` takes the faces a part reaches from and to, so what touches is written down as the same number twice.
local Looks = require(script.Parent.Look)
local Ink = Looks.Ink

local SMALL = 6 -- cubic studs; what is smaller throws no shadow and stops nobody
local PIXELS = 40 -- of a sign, for each stud
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

local Parts = {}
Parts.__index = Parts

-- `root`: parts hang on it, weigh nothing and touch nothing. Without one they stand fast.
function Parts.kit(parent: Instance, origin: CFrame?, root: BasePart?)
	return setmetatable({ parent = parent, origin = origin or CFrame.identity, root = root }, Parts)
end

function Parts.make(class: string, name: string, parent: Instance, props: { [string]: any }?): any
	local it = Instance.new(class)
	it.Name = name
	for key, value in props or {} do
		(it :: any)[key] = value
	end
	it.Parent = parent
	return it
end

-- Hangs on something, weighs nothing and touches nothing.
function Parts.free(part: BasePart)
	part.Anchored, part.Massless = false, true
	part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
end
-- For what stands in a glass. Roblox does not draw what one can see through when it is behind glass.
Parts.IN_GLASS = { Transparency = 0, CanCollide = false, CanQuery = false, CastShadow = false }

function Parts.weld(part: BasePart, to: BasePart)
	Parts.free(part)
	Parts.make("WeldConstraint", "Weld", part, { Part0 = to, Part1 = part })
end

function Parts.put(kit: any, class: string, name: string, look: any, size: Vector3, at: CFrame, more: { [string]: any }?): any
	local part: any = Instance.new(class)
	part.Name = name
	if more and more.Shape then part.Shape = more.Shape end
	part.Size, part.CFrame = size, kit.origin * at
	part.Color, part.Material = look.color, look.material
	part.Reflectance, part.Transparency = look.shine or 0, look.clear or 0
	part.TopSurface, part.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	local big = size.X * size.Y * size.Z >= SMALL
	part.CastShadow = big and not look.glows
	if kit.root then
		Parts.weld(part, kit.root)
	else
		part.Anchored, part.CanTouch = true, false
		part.CanCollide, part.CanQuery = big, big
	end
	for key, value in more or {} do
		part[key] = value
	end
	part.Parent = kit.parent
	return part
end

-- A block from face to face.
function Parts.box(kit: any, name: string, look: any, x0: number, x1: number, y0: number, y1: number, z0: number, z1: number, more: any?): any
	return kit:put("Part", name, look, Vector3.new(x1 - x0, y1 - y0, z1 - z0), CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), more)
end

-- A block, a wedge or an egg around a middle, turned.
function Parts.block(kit: any, name: string, look: any, size: Vector3, at: Vector3, turn: CFrame?, more: any?): any
	return kit:put("Part", name, look, size, CFrame.new(at) * (turn or CFrame.identity), more)
end
-- High at its back (+Z), and down to nothing at its front (-Z).
function Parts.wedge(kit: any, name: string, look: any, size: Vector3, at: Vector3, turn: CFrame?, more: any?): any
	return kit:put("WedgePart", name, look, size, CFrame.new(at) * (turn or CFrame.identity), more)
end
function Parts.egg(kit: any, name: string, look: any, size: Vector3, at: Vector3, turn: CFrame?, more: any?): any
	local part = kit:block(name, look, size, at, turn, more)
	Parts.make("SpecialMesh", "Egg", part, { MeshType = Enum.MeshType.Sphere })
	return part
end

-- A frame in the middle between two points, its X along the line.
local function along(a: Vector3, b: Vector3): CFrame
	local x = (b - a).Unit
	local z = x:Cross(if math.abs(x.Y) < 0.99 then Y else Z).Unit
	return CFrame.fromMatrix((a + b) / 2, x, z:Cross(x), z)
end
-- A round bar and a square one, from point to point.
function Parts.rod(kit: any, name: string, look: any, a: Vector3, b: Vector3, thick: number, more: any?): any
	local all = { Shape = Enum.PartType.Cylinder }
	for key, value in more or {} do
		all[key] = value
	end
	return kit:put("Part", name, look, Vector3.new((b - a).Magnitude, thick, thick), along(a, b), all)
end
function Parts.bar(kit: any, name: string, look: any, a: Vector3, b: Vector3, high: number, wide: number, more: any?): any
	return kit:put("Part", name, look, Vector3.new((b - a).Magnitude, high, wide), along(a, b), more)
end

-- A plate on a surface: its middle lies at `at`, its front looks along `normal`, and what is written on it stands upright along `up`.
function Parts.plate(kit: any, name: string, look: any, wide: number, high: number, thick: number, at: Vector3, normal: Vector3, up: Vector3,
	more: any?): any
	local back = -normal
	local frame = CFrame.fromMatrix(at + normal * (thick / 2), up:Cross(back), up, back)
	return kit:put("Part", name, look, Vector3.new(wide, high, thick), frame, more)
end

-- The front of a part as something to write on. `lit`: 1 is paint, 0 is a screen that shines by itself.
function Parts.face(part: BasePart, name: string, lit: number): SurfaceGui
	return Parts.make("SurfaceGui", name, part, {
		Face = Enum.NormalId.Front,
		SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud,
		PixelsPerStud = PIXELS,
		LightInfluence = lit,
		ClipsDescendants = true,
	})
end
function Parts.label(gui: Instance, name: string, text: string, color: Color3, size: UDim2, at: UDim2, more: any?): TextLabel
	local label = Parts.make("TextLabel", name, gui, {
		Text = text,
		TextColor3 = color,
		FontFace = Ink.sign,
		TextScaled = true,
		TextWrapped = true,
		BackgroundTransparency = 1,
		Size = size,
		Position = at,
	})
	for key, value in more or {} do
		label[key] = value
	end
	return label
end
-- Letters painted on a wall or a floor.
function Parts.letters(kit: any, name: string, text: string, color: Color3, wide: number, high: number, at: Vector3, normal: Vector3,
	up: Vector3): any
	local plate = kit:plate(name, Looks.Look.unseen, wide, high, 0.08, at, normal, up, { CanCollide = false, CanQuery = false })
	Parts.label(Parts.face(plate, "Letters", 1), "Text", text, color, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0), { TextTransparency = 0.12 })
	return plate
end

-- Slanted warning stripes on the front of a part. They are square tiles in a row; two periods in the diagonal of each make them join.
local a, b = Ink.white, Ink.black
local key = ColorSequenceKeypoint.new
local BANDS = ColorSequence.new({
	key(0, a), key(0.249, a), key(0.25, b), key(0.499, b), key(0.5, a), key(0.749, a), key(0.75, b), key(1, b),
})
function Parts.stripes(part: BasePart)
	local size = part.Size
	local lies = size.X >= size.Y
	local tiles = math.max(1, math.round(if lies then size.X / size.Y else size.Y / size.X))
	local gui = Parts.face(part, "Stripes", 1)
	for i = 1, tiles do
		local tile = Parts.make("Frame", "Tile" .. i, gui, {
			BorderSizePixel = 0,
			BackgroundColor3 = Color3.new(1, 1, 1),
			BackgroundTransparency = 0.06,
			Size = if lies then UDim2.fromScale(1 / tiles, 1) else UDim2.fromScale(1, 1 / tiles),
			Position = if lies then UDim2.fromScale((i - 1) / tiles, 0) else UDim2.fromScale(0, (i - 1) / tiles),
		})
		Parts.make("UIGradient", "Bands", tile, { Color = BANDS, Rotation = 45 })
	end
end

function Parts.light(class: string, name: string, part: BasePart, color: Color3, bright: number, range: number, more: any?): any
	local light = Parts.make(class, name, part, { Color = color, Brightness = bright, Range = range, Shadows = false })
	for k, value in more or {} do
		light[k] = value
	end
	return light
end

Parts.X, Parts.Y, Parts.Z = X, Y, Z
return Parts
