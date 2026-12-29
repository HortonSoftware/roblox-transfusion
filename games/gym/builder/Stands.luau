-- The three stands: what one can try, and beside it a board that says which keys there are.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local buildMech = require(script.Parent.Mech)
local buildKaiju = require(script.Parent.Kaiju)
local buildDoor = require(script.Parent.Door)
local buildTerminal = require(script.Parent.Terminal)
local L, Ink = Looks.Look, Looks.Ink
local V = Vector3.new
local Y, Z = Vector3.yAxis, Vector3.zAxis

local MECH, KAIJU = V(0, 3, -20), V(0, 3, -70)
local KAIJU_FACES = Z -- at the mech and at who comes in; the game turns it as soon as it walks
local DOOR, SHOP = V(100, 3, -30), V(-100, 3, -30)
local WIDE, HIGH = 12.4, 6.6 -- a board; its letters are read from 25 studs

-- `at`: the middle of its back.
local function board(stand: Model, title: string, at: Vector3, normal: Vector3, legs: boolean)
	local kit = Parts.kit(stand)
	local side = Y:Cross(normal)
	local part = kit:plate("Board", L.screen, WIDE, HIGH, 0.4, at, normal, Y, { CanCollide = false })
	local gui = Parts.face(part, "Face", 0.15)
	Parts.label(gui, "Title", title, Ink.orange, UDim2.fromScale(0.92, 0.3), UDim2.fromScale(0.04, 0.04), { TextXAlignment = Enum.TextXAlignment.Left })
	Parts.make("Frame", "Line", gui, { Size = UDim2.fromScale(0.92, 0.015), Position = UDim2.fromScale(0.04, 0.37), BorderSizePixel = 0, BackgroundColor3 = Ink.orange })
	-- The game writes the keys here.
	Parts.label(gui, "Sign", "", Ink.white, UDim2.fromScale(0.92, 0.54), UDim2.fromScale(0.04, 0.42), {
		FontFace = Ink.text,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	for s = -1, 1, 2 do
		local edge = at + side * (WIDE / 2 + 0.2) * s
		if legs then
			kit:plate("BoardPost", L.graphite, 0.4, at.Y + HIGH / 2 + 0.4, 0.5, V(edge.X, (at.Y + HIGH / 2 + 0.4) / 2, edge.Z), normal, Y)
			kit:plate("BoardFoot", L.concrete, 1.8, 0.5, 2.6, V(edge.X, 0.25, edge.Z) - normal * 1.05, normal, Y)
		else
			kit:plate("BoardEdge", L.graphite, 0.4, HIGH, 0.5, edge, normal, Y)
		end
	end
	kit:plate("BoardTop", L.orange, WIDE, 0.4, 0.5, at + Y * (HIGH / 2 + 0.2), normal, Y)
end

-- An exhibit: `at` is where the rules measure from, `Reach` how far one may go before it is put back.
local function stand(name: string, at: Vector3, reach: number): Model
	local model = Parts.make("Model", name, workspace, { ModelStreamingMode = Enum.ModelStreamingMode.Atomic })
	model.PrimaryPart = Parts.kit(model):block("Root", L.unseen, V(1, 6, 1), at, nil, { CanCollide = false, CanQuery = false })
	model:SetAttribute("Reach", reach)
	model:SetAttribute("Wait", 5)
	model:AddTag("Exhibit")
	return model
end

-- The frame the mech is serviced in: two towers, two beams above, a platform on each side at the height of the cockpit.
local function dock(parent: Instance)
	local folder = Parts.make("Folder", "Dock", parent)
	local kit = Parts.kit(folder, CFrame.new(MECH.X, 0, MECH.Z))
	local near, far, top = 9.6, 13.4, 21
	for s = -1, 1, 2 do
		local function out(name, look, a, b, y0, y1, z0, z1, more)
			return kit:box(name, look, math.min(a * s, b * s), math.max(a * s, b * s), y0, y1, z0, z1, more)
		end
		for _, z in { -5, 5 } do
			out("Post", L.graphite, far - 1.2, far, 0, top, z - 0.6, z + 0.6)
			out("PostFoot", L.concrete, far - 1.9, far + 0.7, 0, 0.8, z - 1.3, z + 1.3)
		end
		out("Platform", L.tread, near, far - 1.2, 8, 8.4, -5.6, 5.6)
		out("PlatformEdge", L.orange, near - 0.2, near, 7.9, 8.5, -5.6, 5.6)
		out("Under", L.graphite, near, far - 1.2, 7.2, 8, 4.5, 5.5, { CanCollide = false })
		out("UnderFar", L.graphite, near, far - 1.2, 7.2, 8, -5.5, -4.5, { CanCollide = false })
		out("Tie", L.graphite, far - 1.1, far - 0.1, 14.4, 15.2, -4.4, 4.4, { CanCollide = false })
		kit:bar("Cross", L.steel, V((far - 0.6) * s, 8.6, -4.4), V((far - 0.6) * s, 14.4, 4.4), 0.5, 0.5, { CanCollide = false })
		out("Rail", L.orange, far - 0.75, far - 0.45, 11.2, 11.5, -4.4, 4.4, { CanCollide = false })
		-- Work lamps at the height of its chest.
		out("WorkLampArm", L.black, far - 1.6, far - 1.2, 16, 16.4, 4.7, 5.3)
		out("WorkLamp", L.lamp, far - 2, far - 1.6, 14.6, 17.8, 4.6, 5.4)
	end
	for _, z in { -5, 5 } do
		kit:box("Top", L.graphite, -far, far, top, top + 1.4, z - 0.6, z + 0.6, { CastShadow = false })
	end
	Parts.stripes(kit:plate("TopWarning", L.paintOrange, 25.2, 1.2, 0.08, V(0, top + 0.7, 5.6), Z, Y, { CanCollide = false, CanQuery = false, CastShadow = false }))
end

return function()
	local mechSpot = stand("MechSpot", V(0, 3, -30), 90)
	local toSpawn = V(0.38, 0, 1).Unit
	board(mechSpot, "SCOUT 01", V(-22, 6.6, -17), toSpawn, true)
	dock(mechSpot)
	buildMech(mechSpot, MECH)
	buildKaiju(mechSpot, KAIJU, KAIJU_FACES)

	local doorSpot = stand("DoorSpot", DOOR, 30)
	board(doorSpot, "HANGAR DOOR", V(DOOR.X - 21, 8, DOOR.Z + 0.75), Z, false)
	buildDoor(doorSpot, DOOR)

	local shopSpot = stand("ShopSpot", SHOP, 30)
	board(shopSpot, "SUPPLY", V(SHOP.X - 14, 7.4, SHOP.Z - 7), Z, false)
	buildTerminal(shopSpot, SHOP)
end
