-- The hall: a high nave where the mech and the kaiju stand, with a low aisle on each side for the door and the shop.
-- x: east, y: up from the floor, z: south. One sees it first from the middle, looking north (-Z).
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local Body = require(script.Parent.Body)
local L, Coat, Ink, worn = Looks.Look, Looks.Coat, Looks.Ink, Looks.worn
local V = Vector3.new
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

local NORTH, SOUTH = -135, 55 -- the inner faces of WallNorth and WallSouth
local SIDE = 150 -- the inner faces of the side walls
local NAVE = 52 -- the two rows of columns stand on this line
local LOW, HIGH = 23, 44 -- the ceilings of the aisles and of the nave; LOW is also the top of WallNorth and WallSouth
local BAYS = 6
local BAY = (SOUTH - NORTH) / BAYS -- from column to column
local GROOVE = 0.15 -- between two slabs of the floor, and how deep
local PAINT = 0.05 -- how thick a painted line is
local TRUSS = 37 -- the underside of the trusses
local RAIL = 23 -- the top of the rails the crane runs on
local DECK = 13 -- the floor of the catwalk
local STEP = 1.25 -- how deep a stair is

local function line(i: number): number return SOUTH - i * BAY end -- where column row `i` stands, 0 to 6
local function folder(parent, name) return Parts.make("Folder", name, parent) end
local FLAT = { CanCollide = false, CanQuery = false, CastShadow = false }

local function floor(hall)
	local kit = Parts.kit(folder(hall, "Ground"))
	-- One part to stand on, so that nothing catches on a seam; the slabs are only looked at.
	kit:box("Floor", L.unseen, -SIDE, SIDE, -4, 0, NORTH, SOUTH, { CanCollide = true, CanQuery = true, Material = Enum.Material.Concrete })
	kit:box("Joints", L.joint, -SIDE, SIDE, -1 - GROOVE, -GROOVE, NORTH, SOUTH, FLAT)
	local n = 0
	local function slabs(x0, x1, many)
		local wide = (x1 - x0) / many
		for row = 1, BAYS do
			for i = 0, many - 1 do
				n += 1
				kit:box("Slab" .. n, worn(L.slab, n * 3 + row), x0 + i * wide + GROOVE, x0 + (i + 1) * wide - GROOVE, -GROOVE, 0, line(row) + GROOVE,
					line(row - 1) - GROOVE, FLAT)
			end
		end
	end
	slabs(-SIDE, -NAVE, 3)
	slabs(-NAVE, NAVE, 4)
	slabs(NAVE, SIDE, 3)
end

-- Rings around the place of the kaiju, each with its studs: so one sees how far a blow and a boost carry.
local function mat(kit)
	local at, wide, size = V(0, 0, -71), 50, UDim2.fromScale
	local plate = kit:plate("Mat", L.unseen, wide, wide, PAINT - 0.02, at, Y, -Z, FLAT)
	local gui = Parts.face(plate, "Rings", 1)
	gui.PixelsPerStud = 20
	for _, studs in { 8, 16, 24 } do
		local part = 2 * studs / wide
		local ring = Parts.make("Frame", "Ring" .. studs, gui,
			{ Size = size(part, part), AnchorPoint = Vector2.new(0.5, 0.5), Position = size(0.5, 0.5), BackgroundTransparency = 1 })
		Parts.make("UICorner", "Round", ring, { CornerRadius = UDim.new(0.5, 0) })
		Parts.make("UIStroke", "Line", ring, { Color = Ink.white, Thickness = 6, Transparency = 0.25 })
		Parts.label(gui, "Studs" .. studs, tostring(studs), Ink.white, size(0.07, 0.05), size(0.465, 0.5 + part / 2 - 0.058), { TextTransparency = 0.25 })
	end
end

local function paint(hall)
	local kit = Parts.kit(folder(hall, "Paint"))
	local function stroke(name, look, x0, x1, z0, z1) kit:box(name, look, x0, x1, 0, PAINT, z0, z1, FLAT) end
	-- The edges of the nave.
	for s = -1, 1, 2 do
		stroke("Edge", L.paint, 45 * s - 0.4, 45 * s + 0.4, NORTH + 6, SOUTH - 4)
	end
	-- A way on foot to each side stand: out along the hall, then up to it.
	for s = -1, 1, 2 do
		local function across(name, from, to, z) stroke(name, L.paint, math.min(from * s, to * s), math.max(from * s, to * s), z - 0.25, z + 0.25) end
		local function up(name, x, from, to) stroke(name, L.paint, x * s - 0.25, x * s + 0.25, to, from) end
		-- Between the two ways lies the pad where one comes in.
		local from = if s < 0 then -9 else 31
		across("WayNear", from, 104.25, 8)
		across("WayFar", from, 95.75, 0)
		up("WayOut", 104, 7.75, -14)
		up("WayIn", 96, -0.25, -14)
		for _, x in if s < 0 then { 26, 72 } else { 58, 80 } do
			for half = -1, 1, 2 do
				kit:block("Arrow", L.paint, V(3.4, PAINT, 0.7), V(x * s, PAINT / 2, 4 + half * 1.02), CFrame.Angles(0, math.rad(40 * s * half), 0), FLAT)
			end
		end
	end
	local flat = function(name, text, color, wide, high, at) kit:letters(name, text, color, wide, high, at, Y, -Z) end
	flat("ToShop", "SUPPLY", Ink.white, 11, 3.6, V(-15.5, 0, 4))
	flat("ToDoor", "DOOR", Ink.white, 8, 3.6, V(37.5, 0, 4))
	-- The dock of the mech.
	for s = -1, 1, 2 do
		stroke("DockSide", L.paint, 8.4 * s - 0.3, 8.4 * s + 0.3, -29, -11)
		stroke("DockEnd", L.paint, if s < 0 then -8.1 else 3, if s < 0 then -3 else 8.1, -11.6, -11)
	end
	flat("DockNumber", "01", Ink.white, 5.4, 3.6, V(0, 0, -10.6))
	-- Where the kaiju is kept.
	for s = -1, 1, 2 do
		local wall = kit:plate("PenEnd", L.paint, 60, 2, PAINT, V(0, 0, -71 + 27 * s), Y, -Z, FLAT)
		local side = kit:plate("PenSide", L.paint, 52, 2, PAINT, V(31 * s, 0, -71), Y, X, FLAT)
		Parts.stripes(wall)
		Parts.stripes(side)
	end
	mat(kit)
end

local function walls(hall)
	local kit = Parts.kit(folder(hall, "Walls"))
	kit:box("NorthHigh", L.concreteDark, -56, 56, LOW, HIGH, NORTH - 10, NORTH)
	kit:box("SouthHigh", L.concreteDark, -56, 56, LOW, HIGH, SOUTH, SOUTH + 10)
	for s = -1, 1, 2 do
		local function out(name, look, a, b, y0, y1, z0, z1, more)
			return kit:box(name, look, math.min(a * s, b * s), math.max(a * s, b * s), y0, y1, z0, z1, more)
		end
		local side = if s < 0 then "West" else "East"
		out("Wall" .. side, L.concreteDark, SIDE, SIDE + 4, 0, LOW, NORTH, SOUTH)
		for i = 0, BAYS do
			local z = math.clamp(line(i), NORTH + 1, SOUTH - 1)
			out("Pier", L.iron, SIDE - 1.4, SIDE, 0, LOW, z - 1, z + 1)
			if i < BAYS then
				out("Panel", worn(L.paper, i * 5 + s), SIDE - 0.5, SIDE, 0, 9, line(i + 1) + 1.6, line(i) - 1.6)
				out("PanelCap", L.steel, SIDE - 0.7, SIDE, 9, 9.5, line(i + 1) + 1.6, line(i) - 1.6)
			end
		end
		-- Pipes and a tray along the whole wall.
		kit:rod("PipeWide", L.steel, V((SIDE - 2.3) * s, 17, NORTH), V((SIDE - 2.3) * s, 17, SOUTH), 1.8, { CanCollide = false })
		kit:rod("PipeThin", L.white, V((SIDE - 1.9) * s, 15.2, NORTH), V((SIDE - 1.9) * s, 15.2, SOUTH), 1, { CanCollide = false })

		-- Above the aisle: a wall with a row of high windows.
		out("SillWall", L.concreteDark, 54, 55.5, LOW, 29.5, NORTH, SOUTH, { CanCollide = false })
		out("HeadWall", L.concreteDark, 54, 55.5, 39.5, HIGH, NORTH, SOUTH, { CanCollide = false })
		for i = 0, BAYS do
			local a, b = math.max(line(i) - 4, NORTH), math.min(line(i) + 4, SOUTH)
			out("WindowPier", L.concreteDark, 54, 55.5, 29.5, 39.5, a, b, { CanCollide = false })
			if i < BAYS then
				out("Window", L.pane, 54.6, 54.9, 29.5, 39.5, line(i + 1) + 4, line(i) - 4, { CanCollide = false })
				out("Mullion", L.iron, 54.3, 55.2, 34.2, 34.8, line(i + 1) + 4, line(i) - 4, { CanCollide = false })
				out("MullionUp", L.iron, 54.4, 55.1, 29.5, 39.5, (line(i) + line(i + 1)) / 2 - 0.3, (line(i) + line(i + 1)) / 2 + 0.3, { CanCollide = false })
			end
		end
	end
end

local function columns(hall)
	local kit = Parts.kit(folder(hall, "Columns"))
	for s = -1, 1, 2 do
		local function out(name, look, a, b, y0, y1, z0, z1, more)
			return kit:box(name, look, math.min(a * s, b * s), math.max(a * s, b * s), y0, y1, z0, z1, more)
		end
		-- The beam over the opening of the aisle, and the rail for the crane.
		out("Girder", L.iron, 50.5, 55.5, 19.5, LOW, NORTH, SOUTH)
		out("CraneRail", L.steel, 47.4, 49.4, RAIL - 1.6, RAIL, NORTH, SOUTH)
		for i = 0, BAYS do
			local z = line(i)
			if i == 0 or i == BAYS then
				local a, b = if i == 0 then SOUTH - 1.7 else NORTH, if i == 0 then SOUTH else NORTH + 1.7
				out("EndColumn", L.iron, NAVE - 2, NAVE + 2, 0, HIGH, a, b)
				continue
			end
			out("FlangeIn", L.iron, NAVE - 2, NAVE - 1.4, 1.4, HIGH, z - 1.8, z + 1.8)
			out("FlangeOut", L.iron, NAVE + 1.4, NAVE + 2, 1.4, HIGH, z - 1.8, z + 1.8)
			out("Web", L.iron, NAVE - 1.4, NAVE + 1.4, 1.4, HIGH, z - 0.4, z + 0.4)
			out("Foot", L.concrete, NAVE - 3, NAVE + 3, 0, 1.4, z - 2.8, z + 2.8)
			local guard = out("Guard", L.black, NAVE - 2.3, NAVE + 2.3, 1.4, 4.6, z - 2.1, z + 2.1)
			for _, side in { { V((NAVE - 2.3) * s, 3, z), V(-s, 0, 0), 4.2 }, { V(NAVE * s, 3, z + 2.1), Z, 4.6 } } do
				local plate = kit:plate("Warning", L.paint, side[3], 3.2, 0.08, side[1], side[2], Y, FLAT)
				Parts.stripes(plate)
			end
			guard.CastShadow = false
			out("Tube", L.lamp, NAVE - 2.25, NAVE - 2, 7, 11, z - 0.3, z + 0.3)
			out("Bracket", L.iron, 47.4, 50, RAIL - 3, RAIL - 1.6, z - 0.9, z + 0.9)
			local number = kit:plate("Number", L.iron, 2.6, 2.2, 0.1, V((NAVE - 2) * s, 17.2, z), V(-s, 0, 0), Y, FLAT)
			Parts.label(Parts.face(number, "Letters", 1), "Text", (if s < 0 then "W" else "E") .. i, Ink.white, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
		end
	end
end

local function roof(hall)
	local kit = Parts.kit(folder(hall, "Roof"))
	kit:box("Deck", L.black, -56, 56, HIGH, HIGH + 2, NORTH - 10, SOUTH + 10)
	for _, x in { -37.5, -12.5, 12.5, 37.5 } do
		kit:box("Purlin", L.iron, x - 0.5, x + 0.5, HIGH - 0.8, HIGH, NORTH, SOUTH, { CastShadow = false, CanCollide = false })
	end
	for i = 1, BAYS - 1 do
		local z = line(i)
		kit:box("TrussLow", L.steel, -50, 50, TRUSS, TRUSS + 1, z - 0.5, z + 0.5, { CanCollide = false, CastShadow = false })
		kit:box("TrussHigh", L.steel, -50, 50, HIGH - 1.8, HIGH - 0.8, z - 0.5, z + 0.5, { CanCollide = false, CastShadow = false })
		for half = 0, 7 do
			local low, high = -50 + 25 * ((half + 1) // 2), -37.5 + 25 * (half // 2)
			kit:bar("Brace", L.steel, V(low, TRUSS + 0.5, z), V(high, HIGH - 1.3, z), 0.6, 0.6, { CanCollide = false, CastShadow = false })
		end
	end
	for s = -1, 1, 2 do
		kit:box("AisleRoof", L.slab, math.min(55.5 * s, (SIDE + 4) * s), math.max(55.5 * s, (SIDE + 4) * s), LOW, LOW + 2, NORTH, SOUTH)
		for i = 1, BAYS - 1 do
			kit:box("AisleBeam", L.iron, math.min(55.5 * s, SIDE * s), math.max(55.5 * s, SIDE * s), LOW - 1.5, LOW, line(i) - 0.5, line(i) + 0.5,
				{ CanCollide = false, CastShadow = false })
		end
		-- An air duct along the aisle.
		kit:rod("Duct", L.bright, V(132 * s, LOW - 3.2, NORTH), V(132 * s, LOW - 3.2, SOUTH), 3, { CanCollide = false, CastShadow = false })
	end
end

-- A lamp that hangs: a rod, a hood, and the light under it. Gives back the part that shines.
local function hanging(kit, name, x, z, from, low, wide)
	kit:rod(name .. "Rod", L.black, V(x, low + 1.2, z), V(x, from, z), 0.3)
	kit:rod(name .. "Hood", L.iron, V(x, low + 0.2, z), V(x, low + 1.2, z), wide, { CastShadow = false, CanCollide = false })
	return kit:rod(name, L.lamp, V(x, low, z), V(x, low + 0.2, z), wide - 0.6, { CanCollide = false, CanQuery = false })
end

-- The light of a lamp, as one sees it in the dust of the air: from the lamp down to `to`, `wide` studs across there.
local function shaft(lamp: BasePart, to: Vector3, wide: number, clear: number)
	local from = Parts.make("Attachment", "ShaftFrom", lamp)
	local down = Parts.make("Attachment", "ShaftTo", lamp, { Position = lamp.CFrame:PointToObjectSpace(to) })
	Parts.make("Beam", "Shaft", lamp, {
		Attachment0 = from,
		Attachment1 = down,
		Texture = "rbxasset://textures/gradient.png", -- soft at both sides
		TextureMode = Enum.TextureMode.Stretch,
		TextureSpeed = 0, -- else it runs down the shaft, and the light comes and goes
		Color = ColorSequence.new(Ink.light),
		Transparency = NumberSequence.new(clear, 1),
		LightEmission = 1,
		LightInfluence = 0,
		Width0 = 2,
		Width1 = wide,
		FaceCamera = true,
		Segments = 12,
	})
end

local function lamps(hall)
	local kit = Parts.kit(folder(hall, "Lamps"))
	for i = 1, BAYS - 1 do
		for s = -1, 1, 2 do
			local lamp = hanging(kit, "Lamp" .. (if s < 0 then "W" else "E") .. i, 25 * s, line(i), TRUSS, 31, 4.4)
			shaft(lamp, V(25 * s, 12, line(i)), 16, 0.9)
			-- Three of the ten light the room, the others only look lit. The one beside the ring is weaker: white armour that fights
			-- close under it would be one white spot without edges.
			if (i == 1 and s > 0) or (i == 5 and s > 0) then
				Parts.light("PointLight", "Light", lamp, Ink.light, 1.6, 60)
			elseif i == 3 and s < 0 then
				Parts.light("PointLight", "Light", lamp, Ink.light, 0.6, 60)
			end
			hanging(kit, "Low" .. (if s < 0 then "W" else "E") .. i, 78 * s, line(i) + BAY / 2, LOW, 18.6, 3)
		end
	end
	for s = -1, 1, 2 do
		local lamp = hanging(kit, if s < 0 then "WayLampW" else "WayLampE", 100 * s, 4, LOW, 18.6, 3.6)
		Parts.light("PointLight", "Light", lamp, Ink.light, 1.5, 46)
	end
	-- Two lights with shadows, aimed at what one came to see.
	local function aimed(name, from, to, color, bright, angle, wide)
		local at = CFrame.lookAt(from, to)
		kit:bar(name .. "Arm", L.black, V(from.X, TRUSS, from.Z), from, 0.4, 0.4)
		local can = kit:put("Part", name, L.iron, V(2, 2, 3), at, { CanCollide = false, CastShadow = false })
		shaft(kit:put("Part", name .. "Lens", L.lamp, V(1.6, 1.6, 0.1), at * CFrame.new(0, 0, -1.55), { Color = color }), to, wide, 0.72)
		Parts.light("SpotLight", "Light", can, color, bright, 60, { Face = Enum.NormalId.Front, Angle = angle, Shadows = true })
	end
	aimed("KeyMech", V(13, 31, line(2)), V(0, 7, -20), Ink.light, 2.6, 48, 20)
	aimed("KeyKaiju", V(-16, 32, line(3)), V(0, 7, -70), Ink.coldLight, 1.5, 64, 30)
	-- Dust hangs in the air over the floor of the nave.
	local air = kit:box("Air", L.unseen, -40, 40, 2, 26, -100, 20, FLAT)
	local key = NumberSequenceKeypoint.new
	Parts.make("ParticleEmitter", "Motes", air, {
		Texture = "rbxasset://textures/particles/SquareParticle.png",
		Color = ColorSequence.new(Ink.light),
		LightEmission = 1,
		LightInfluence = 0.6,
		Size = NumberSequence.new(0.035),
		Transparency = NumberSequence.new({ key(0, 1), key(0.2, 0.35), key(0.8, 0.35), key(1, 1) }),
		Lifetime = NumberRange.new(9, 16),
		Rate = 22,
		Speed = NumberRange.new(0.2, 0.7),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
	})
end

-- The crane over the nave, with its hook on the east side.
local function crane(hall)
	local kit = Parts.kit(folder(hall, "Crane"))
	local z, hook = -46, 21
	local free = { CanCollide = false }
	for s = -1, 1, 2 do
		kit:box("Truck", L.black, 48.4 * s - 1.2, 48.4 * s + 1.2, RAIL, RAIL + 1.8, z - 6, z + 6, free)
		local beam = kit:box("Beam", L.white, -49.6, 49.6, RAIL + 1.8, RAIL + 4.6, z + 3.6 * s - 0.7, z + 3.6 * s + 0.7, free)
		if s > 0 then
			local text = kit:plate("Load", L.white, 12, 2, 0.06, V(-20, RAIL + 3.2, z + 4.3), Z, Y, FLAT)
			Parts.label(Parts.face(text, "Letters", 1), "Text", "40 T", Ink.black, UDim2.fromScale(1, 1), UDim2.fromScale(0, 0))
		end
		beam.CastShadow = false
	end
	kit:box("Trolley", L.iron, hook - 3.5, hook + 3.5, RAIL + 4.6, RAIL + 5.8, z - 4.6, z + 4.6, free)
	kit:rod("Drum", L.steel, V(hook - 2.6, RAIL + 6.8, z), V(hook + 2.6, RAIL + 6.8, z), 2, free)
	for s = -1, 1, 2 do
		kit:rod("Cable", L.black, V(hook + 0.8 * s, 17.4, z), V(hook + 0.8 * s, RAIL + 4.6, z), 0.2)
	end
	kit:box("Block", L.white, hook - 1.3, hook + 1.3, 15.4, 17.4, z - 0.7, z + 0.7, free)
	kit:box("Shank", L.steel, hook - 0.3, hook + 0.3, 13.8, 15.4, z - 0.3, z + 0.3)
	kit:box("HookLow", L.steel, hook - 0.3, hook + 1.5, 13.2, 13.8, z - 0.3, z + 0.3)
	kit:box("HookTip", L.steel, hook + 0.9, hook + 1.5, 13.8, 14.7, z - 0.3, z + 0.3)
end

-- A way to watch from above, along the west columns, with stairs down to the south.
local function catwalk(hall)
	local kit = Parts.kit(folder(hall, "Catwalk"))
	local south, north = line(1) + 2, line(5) - 2
	local x0, x1 = -49.8, -44.6
	local thin = { CastShadow = false, CanCollide = false }
	local fence = { CastShadow = false, CanCollide = true }
	for i = 1, 4 do
		local a = if i == 4 then north else line(i + 1)
		local b = if i == 1 then south else line(i)
		kit:box("Deck", worn(L.tread, i), x0, x1, DECK - 0.4, DECK, a, b)
	end
	for i = 1, 5 do
		local z = line(i) + 1.2
		kit:box("Arm", L.iron, -50, x1, DECK - 1.2, DECK - 0.4, z - 0.4, z + 0.4, thin)
		kit:bar("Strut", L.iron, V(-50, DECK - 5, z), V(x1 - 0.4, DECK - 1, z), 0.5, 0.5, thin)
	end
	for _, x in { x0 + 0.2, x1 - 0.2 } do
		kit:box("RailTop", L.white, x - 0.15, x + 0.15, DECK + 3.1, DECK + 3.4, north, south, fence)
		kit:box("RailMid", L.steel, x - 0.1, x + 0.1, DECK + 1.5, DECK + 1.7, north, south, fence)
		local posts = 14
		for i = 0, posts do
			local z = north + 0.2 + (south - north - 0.4) * i / posts
			kit:box("Post", L.steel, x - 0.15, x + 0.15, DECK, DECK + 3.1, z - 0.15, z + 0.15, thin)
		end
	end
	kit:box("RailEnd", L.white, x0 + 0.35, x1 - 0.35, DECK + 3.1, DECK + 3.4, north, north + 0.3, fence)
	local steps = DECK - 1
	for i = 1, steps do
		kit:box("Step", L.tread, x0 + 0.3, x1 - 0.3, DECK - i - 0.3, DECK - i, south + (i - 1) * STEP, south + i * STEP + 0.1,
			{ CanCollide = true, CastShadow = false })
	end
	for _, x in { x0 + 0.15, x1 - 0.15 } do
		local foot = south + DECK * STEP
		kit:bar("Stringer", L.iron, V(x, DECK - 0.6, south), V(x, 0.55, foot - 0.75), 0.9, 0.36, thin)
		kit:bar("Handrail", L.white, V(x, DECK + 3.25, south - 0.15), V(x, 3.25, foot - 0.15), 0.3, 0.3, fence)
		for _, i in { 4, 8, 12 } do
			local z = south + i * STEP - 0.5
			kit:box("HandrailPost", L.steel, x - 0.12, x + 0.12, DECK - i - 0.3, DECK + 3.25 - (z - south) / STEP, z - 0.15, z + 0.15, thin)
		end
	end
end

-- The big gate at the end of the nave: white and lit, so that the black kaiju stands out before it.
local function northGate(hall)
	local kit = Parts.kit(folder(hall, "NorthGate"))
	local wide, high = 38, 34
	for s = -1, 1, 2 do
		local function out(name, look, a, b, y0, y1, z0, z1)
			return kit:box(name, look, math.min(a * s, b * s), math.max(a * s, b * s), y0, y1, NORTH + z0, NORTH + z1, { CanCollide = false })
		end
		out("Leaf", L.paper, 0.2, wide, 0, high, 0, 1)
		for i = 1, 4 do
			out("Rib", worn(L.paper, 4), 1.8, wide, 3.2 + i * 6.2, 4.4 + i * 6.2, 1, 1.6)
		end
		out("Seam", L.iron, 0.2, 1.8, 0, high, 1, 1.8)
		out("Jamb", L.iron, wide, wide + 4, 0, high + 4, 0, 2.4)
		local skirt = kit:plate("Skirt", L.paint, 36, 3, 0.1, V(19.9 * s, 1.6, NORTH + 1), Z, Y, FLAT)
		Parts.stripes(skirt)
		out("Beacon", L.lamp, wide + 1.2, wide + 2.8, high + 4, high + 5, 0.4, 2)
	end
	kit:box("Lintel", L.iron, -wide, wide, high, high + 4, NORTH, NORTH + 2.4, { CanCollide = false })
	kit:letters("Name", "HANGAR 07", Ink.white, 34, 3.4, V(0, high + 2, NORTH + 2.4), Z, Y)
	kit:letters("Seven", "07", Ink.black, 30, 24, V(-19, 17.4, NORTH + 1.62), Z, Y)
	for _, x in { -30, -15, 0, 15, 30 } do
		local lamp = kit:box("GateLamp", L.lamp, x - 2, x + 2, high - 0.5, high, NORTH + 1.9, NORTH + 2.3)
		if x == 15 or x == -15 then Parts.light("SpotLight", "Light", lamp, Ink.light, 2.4, 50, { Face = Enum.NormalId.Bottom, Angle = 150 }) end
	end
end

-- Four masts around the kaiju. Their cold light keeps it where it is.
local function pen(hall)
	local kit = Parts.kit(folder(hall, "Pen"))
	local tops = {}
	for _, x in { -34, 34 } do
		for _, z in { -46, -96 } do
			local s = if x < 0 then 1 else -1 -- where the middle of the pen lies
			kit:box("Foot", L.concrete, x - 2.4, x + 2.4, 0, 1.6, z - 2.4, z + 2.4)
			kit:box("Mast", L.iron, x - 0.9, x + 0.9, 1.6, 14, z - 0.9, z + 0.9)
			kit:box("Collar", L.white, x - 1.2, x + 1.2, 1.6, 3, z - 1.2, z + 1.2, { CanCollide = false })
			kit:box("Cold", L.cold, if s > 0 then x + 0.9 else x - 1.1, if s > 0 then x + 1.1 else x - 0.9, 4, 12.6, z - 0.3, z + 0.3)
			local cap = kit:box("Cap", L.steel, x - 1.5, x + 1.5, 14, 15, z - 1.5, z + 1.5, { CanCollide = false })
			local ring = kit:box("Ring", L.cold, x - 0.8, x + 0.8, 15, 15.5, z - 0.8, z + 0.8)
			if z == -96 then Parts.light("PointLight", "Light", ring, Ink.coldLight, 1.2, 34) end
			-- No lamp of the nave hangs on this side, and without this one the white armour is black there.
			if z == -46 and x > 0 then Parts.light("PointLight", "Light", ring, Ink.coldLight, 0.9, 48) end
			for level, y in { -5.5, -10 } do
				tops[`{x},{z},{level}`] = Parts.make("Attachment", "Hook" .. level, cap, { Position = V(0, y, 0) })
			end
		end
	end
	-- Lines of light on three sides; the side to the mech is open.
	for level = 1, 2 do
		for _, pair in { { "-34,-46", "-34,-96" }, { "34,-46", "34,-96" }, { "-34,-96", "34,-96" } } do
			local from, to = tops[`{pair[1]},{level}`], tops[`{pair[2]},{level}`]
			Parts.make("Beam", "Line", from.Parent, {
				Attachment0 = from,
				Attachment1 = to,
				Color = ColorSequence.new(Ink.coldLight),
				Transparency = NumberSequence.new(0.45),
				LightEmission = 1,
				Width0 = 0.3,
				Width1 = 0.3,
				FaceCamera = true,
				Segments = 1,
			})
		end
	end
end

-- What a crew leaves standing around.
local function crateStack(kit, x, z, turn, sizes)
	local base = CFrame.new(x, 0, z) * CFrame.Angles(0, math.rad(turn), 0)
	for i, s in sizes do
		-- { across, along, height of its bottom, size, look }
		local at = base * CFrame.new(s[1], s[3] + s[4] / 2, s[2])
		kit:put("Part", "Crate" .. i, s[5], V(s[4], s[4], s[4]), at)
		kit:put("Part", "Band" .. i, L.black, V(s[4] + 0.12, 0.5, s[4] + 0.12), at)
	end
end
local function drum(kit, look, x, z)
	kit:rod("Drum", look, V(x, 0, z), V(x, 3.4, z), 2.4)
	kit:rod("DrumBand", if look == L.white then L.black else L.white, V(x, 1.5, z), V(x, 1.9, z), 2.52, { CanCollide = false, CastShadow = false })
end
local function container(kit, look, x, z, y, word)
	kit:box("Container", look, x - 4, x + 4, y, y + 8, z - 10, z + 10)
	for i = -4, 4 do
		for s = -1, 1, 2 do
			kit:box("Rib", look, x + (if s < 0 then -4.25 else 4), x + (if s < 0 then -4 else 4.25), y + 0.5, y + 7.5, z + i * 2.2 - 0.4,
				z + i * 2.2 + 0.4, { CastShadow = false, CanCollide = false })
		end
	end
	kit:box("Doors", worn(look, 4), x - 3.6, x + 3.6, y + 0.4, y + 7.6, z + 10, z + 10.2, { CastShadow = false, CanCollide = false })
	for s = -1, 1, 2 do
		kit:rod("Bolt", L.bright, V(x + 1.2 * s, y + 0.6, z + 10.35), V(x + 1.2 * s, y + 7.4, z + 10.35), 0.3)
	end
	-- What is in it stands on the side to the hall.
	local to = if x > 0 then -1 else 1
	kit:letters("Word", word, if look == L.white then Ink.black else Ink.white, 17, 4.4, V(x + 4.26 * to, y + 4, z), V(to, 0, 0), Y)
end
local function props(hall)
	local kit = Parts.kit(folder(hall, "Props"))
	crateStack(kit, -40, 38, 8, { { 0, 0, 0, 5, L.crate }, { 5.6, 0.4, 0, 5, L.crate }, { 2.6, 0.2, 5, 4, L.crate } })
	crateStack(kit, 40, 40, -12, { { 0, 0, 0, 5, L.iron }, { -5.4, 0.6, 0, 4, L.crate }, { 0.2, 0, 5, 4, L.crate } })
	crateStack(kit, 62, -46, 20, { { 0, 0, 0, 5, L.crate }, { 0, 5.4, 0, 4, L.iron } })
	crateStack(kit, -64, -76, -15, { { 0, 0, 0, 6, L.iron }, { 6.2, 0, 0, 5, L.crate }, { 0.4, 0, 6, 4, L.crate } })
	for _, at in { { 44, 30 }, { 46.8, 31 }, { 45, 33.2 }, { -62, 26 }, { -64.8, 27.2 }, { 140, 10 }, { 142.8, 11 } } do
		drum(kit, if (at[1] + at[2]) % 2 < 1 then L.white else L.black, at[1], at[2])
	end
	container(kit, L.white, 128, -98, 0, "TEETH")
	container(kit, L.black, 116, -100, 0, "SPARE LEGS")
	container(kit, L.steel, 122, -99, 8, "SPARE ARMS")
	container(kit, L.black, -128, 30, 0, "PLATES")
	-- Spare fists of the mech, on a sledge.
	kit:box("Sledge", L.iron, 64, 78, 0, 1, 18, 26)
	for i = 0, 1 do
		Body.lay(kit.parent, CFrame.new(67.5 + i * 7, 2.5, 22.4), "scout", "RightFist", 3)
	end
end

-- What a mech lifts: a bar with two pairs of discs, that lies along the z of `at`. `wide`: across its larger discs.
local function dumbbell(kit, at: CFrame, wide: number, tons: string)
	local function round(name, look, from, to, thick) kit:rod(name, look, at * V(0, 0, from), at * V(0, 0, to), thick) end
	round("Grip", L.bright, -1.9, 1.9, 1.3)
	for s = -1, 1, 2 do
		round("Disc", L.white, 1.9 * s, 3.7 * s, wide)
		round("Hub", L.black, 3.7 * s, 4.3 * s, wide * 0.36)
	end
	local disc = at * V(0, wide * 0.34, -3.7)
	kit:letters("Tons", tons, Ink.black, wide * 0.5, wide * 0.26, disc, -at.ZVector, at.YVector)
end
-- The weights stand beside the way to the shop. The heaviest is not where it belongs.
local function weights(hall)
	local kit = Parts.kit(folder(hall, "Weights"))
	local x, high, z = -67, 4.4, 24
	kit:box("Rack", L.iron, x - 34, x, 0, 1, z - 1.7, z + 1.7)
	for i, tons in { 10, 20, 40, 60, 80 } do
		local wide = 3.4 + i * 0.8
		x -= wide / 2 + 0.8
		for s = -1, 1, 2 do kit:box("Post", L.iron, x - 0.5, x + 0.5, 1, high - 0.6, z + s - 0.4, z + s + 0.4) end
		local lies = CFrame.new(-110, wide / 2, 16) * CFrame.Angles(0, math.rad(-38), 0) * CFrame.Angles(0, 0, math.rad(65))
		dumbbell(kit, if i < 5 then CFrame.new(x, high, z) else lies, wide, tons .. " T")
		x -= wide / 2 + 0.5
	end
	for _, side in { -97, -71 } do kit:rod("SignRod", L.black, V(side, 16, z), V(side, LOW, z), 0.25) end
	kit:box("Sign", L.iron, -99, -69, 12.6, 16, z - 0.2, z + 0.2, { CanCollide = false })
	kit:letters("Word", "LIFT WITH YOUR LEGS", Ink.white, 28, 2.8, V(-84, 14.3, z - 0.2), -Z, Y)
end
-- And what it hits, before it hits the other one.
local function bag(hall)
	local kit = Parts.kit(folder(hall, "Bag"))
	local x, z, low, high = 90, line(1), 4.4, 16.6
	local function round(name, look, from, to, thick, more) kit:rod(name, look, V(x, from, z), V(x, to, z), thick, more) end
	round("Bag", L.rubber, low, high, 6)
	round("Foot", L.black, low - 0.5, low, 5.4, FLAT)
	for _, y in { 7.4, 12.8 } do round("Tape", L.white, y, y + 0.7, 6.1, FLAT) end
	round("Cap", L.steel, high, high + 0.6, 5.6, FLAT)
	for i = 0, 3 do
		local out = CFrame.Angles(0, math.rad(45 + 90 * i), 0) * V(2.4, 0, 0)
		kit:rod("Chain", L.bright, V(x, high + 0.5, z) + out, V(x, LOW - 1.5, z), 0.3, FLAT)
	end
	round("RingOut", L.paint, 0, PAINT, 13.4, FLAT)
	round("RingIn", L.slab, 0, PAINT + 0.04, 12.4, FLAT)
end

-- The gym's blood lies behind glass in the north of the west aisle. A pipe brings it to the dock of the mech: the one red line through the hall.
local function blood(hall)
	local kit = Parts.kit(folder(hall, "Blood"))
	local x0, x1, y, z = -112, -88, 7, -108
	local wet = { CanCollide = false, CanQuery = false }
	kit:rod("Glass", L.glass, V(x0, y, z), V(x1, y, z), 9.6, { CastShadow = false })
	kit:rod("Tank", Coat.Blood, V(x0, y, z), V(x1, y, z), 8.6, wet)
	for _, x in { x0, x1 } do kit:rod("Cap", L.iron, V(x - 0.6, y, z), V(x + 0.6, y, z), 10.4) end
	for _, x in { x0 + 8, x1 - 8 } do kit:rod("Band", L.white, V(x - 0.4, y, z), V(x + 0.4, y, z), 9.9, wet) end
	for _, x in { x0 + 4, x1 - 4 } do kit:box("Cradle", L.iron, x - 1, x + 1, 0, 3.4, z - 4.6, z + 4.6) end
	local over = 18.8
	local way = { V(-100, y + 4.2, z), V(-100, over, z), V(-58, over, z), V(-58, over, -20), V(-16, over, -20) }
	for i = 2, #way do
		kit:rod("Pipe", Coat.Blood, way[i - 1], way[i], 0.8, wet)
		kit:put("Part", "Joint", L.steel, V(1.5, 1.5, 1.5), CFrame.new(way[i]), { Shape = Enum.PartType.Ball, CanCollide = false, CastShadow = false })
	end
	for _, at in { V(-58, 0, -86), V(-58, 0, -53), V(-79, 0, z) } do kit:rod("Hanger", L.black, V(at.X, over, at.Z), V(at.X, LOW, at.Z), 0.3) end
	for _, x in { -44, -30 } do kit:rod("Hanger", L.black, V(x, over, -20), V(x, HIGH - 0.8, -20), 0.2) end
end

local function south(hall)
	local kit = Parts.kit(folder(hall, "SouthEnd"))
	-- A shut roller door, and the name of the crew.
	kit:box("Frame", L.iron, -17, 17, 0, 18, SOUTH - 1, SOUTH)
	for i = 0, 6 do
		kit:box("Slat" .. i + 1, worn(L.steel, i * 2), -14, 14, i * 2.2 + 0.1, i * 2.2 + 2.2, SOUTH - 1.4, SOUTH - 1,
			{ CanCollide = false, CastShadow = false })
	end
	kit:letters("Crew", "FIRST CONTACT CREW", Ink.white, 40, 4, V(0, 20.6, SOUTH), -Z, Y)
	-- The head of the first one hangs over the door. It was larger than the one down there, and no light comes out of it any more.
	local large = 1.6
	kit:box("Shield", L.crate, -10, 10, 27.4, 41.4, SOUTH - 0.8, SOUTH, { CanCollide = false })
	local neck = CFrame.new(0, 32, SOUTH - 2.2) * CFrame.Angles(math.rad(-10), 0, 0)
	Body.lay(kit.parent, neck, "beast", "Head"):ScaleTo(large)
	Body.lay(kit.parent, neck * CFrame.new(0, -1.2 * large, -0.6 * large) * CFrame.Angles(math.rad(-12), 0, 0), "beast", "Jaw"):ScaleTo(large)
	for s = -1, 1, 2 do
		local lamp = kit:box("ShieldLamp", L.lamp, 11 * s - 0.5, 11 * s + 0.5, 28, 28.3, SOUTH - 3.5, SOUTH - 0.4)
		kit:box("ShieldArm", L.iron, 11 * s - 0.7, 11 * s + 0.7, 27.6, 28, SOUTH - 3.7, SOUTH, FLAT)
		if s > 0 then Parts.light("SpotLight", "Light", lamp, Ink.light, 3, 30, { Face = Enum.NormalId.Top, Angle = 140 }) end
	end
	for s = -1, 1, 2 do
		kit:box("SouthLamp", L.lamp, 20 * s - 0.4, 20 * s + 0.4, 8, 14, SOUTH - 0.4, SOUTH)
		for i = 0, 4 do
			local x = (27 + i * 3) * s
			kit:box("Locker", worn(L.paper, i), x - 1.45, x + 1.45, 0, 7.5, SOUTH - 2.4, SOUTH)
			kit:box("LockerSlit", L.black, x - 0.8, x + 0.8, 5.8, 6.2, SOUTH - 2.45, SOUTH - 2.4)
		end
	end
end

return function(parent: Instance)
	local hall = Parts.make("Folder", "Hall", parent)
	for _, part in { floor, paint, walls, columns, roof, lamps, crane, catwalk, northGate, pen, props, weights, bag, blood, south } do
		part(hall)
	end
	return hall
end
