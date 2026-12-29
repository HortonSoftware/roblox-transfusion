-- The four stands: what one can try, and beside it a board that says which keys there are.
local Looks = require(script.Parent.Look)
local Parts = require(script.Parent.Parts)
local buildMech = require(script.Parent.Mech)
local buildKaiju = require(script.Parent.Kaiju)
local buildDoor = require(script.Parent.Door)
local buildTerminal = require(script.Parent.Terminal)
local buildDesk = require(script.Parent.Desk)
local L, Ink = Looks.Look, Looks.Ink
local V = Vector3.new
local Y, Z = Vector3.yAxis, Vector3.zAxis

local MECH, KAIJU = V(0, 3, -20), V(0, 3, -70)
local KAIJU_FACES = Z -- at the mech and at who comes in; the game turns it as soon as it walks
local DOOR, SHOP = V(100, 3, -30), V(-100, 3, -30)
local DESK, DESK_FACES = V(38, 3, -22), V(-0.6, 0, 0.8) -- at who comes in
local WIDE, HIGH = 12.4, 6.6 -- a board; its letters are read from 25 studs
local STILL = { CanCollide = false, CanQuery = false, CastShadow = false }

-- `at`: the middle of its back. `words`: what it says; without any, the game writes there which keys there are.
-- On legs it is solid: Roblox's camera goes round what is solid, and would else look at its black back.
local function board(stand: Model, title: string, words: string, at: Vector3, normal: Vector3, legs: boolean): BasePart
	local kit = Parts.kit(stand)
	local side = Y:Cross(normal)
	local part = kit:plate("Board", L.screen, WIDE, HIGH, 0.4, at, normal, Y, { CanCollide = legs })
	local gui = Parts.face(part, "Face", 0.15)
	Parts.label(gui, "Title", title, Ink.orange, UDim2.fromScale(0.92, 0.3), UDim2.fromScale(0.04, 0.04), { TextXAlignment = Enum.TextXAlignment.Left })
	Parts.make("Frame", "Line", gui, { Size = UDim2.fromScale(0.92, 0.015), Position = UDim2.fromScale(0.04, 0.37), BorderSizePixel = 0, BackgroundColor3 = Ink.orange })
	Parts.label(gui, "Sign", words, Ink.white, UDim2.fromScale(0.92, 0.54), UDim2.fromScale(0.04, 0.42), {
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
	return part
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

-- Where the mech is serviced: a tower on its left with a platform at the height of the cockpit, and two arms above the mech
-- that carry its hoist. Its right side stays open, so that whoever comes in sees the mech and, behind it, the kaiju.
local function dock(parent: Instance)
	local folder = Parts.make("Folder", "Dock", parent)
	local kit = Parts.kit(folder, CFrame.new(MECH.X, 0, MECH.Z))
	local near, far, top, reach = -9.6, -13.4, 21, 4.6
	local AIR = { CanCollide = false }
	for _, z in { -5, 5 } do
		kit:box("Post", L.graphite, far, far + 1.2, 0, top, z - 0.6, z + 0.6)
		kit:box("PostFoot", L.concrete, far - 0.7, far + 1.9, 0, 0.8, z - 1.3, z + 1.3)
		kit:box("Arm", L.graphite, far, reach, top, top + 1.4, z - 0.6, z + 0.6, { CanCollide = false, CastShadow = false })
		kit:bar("ArmBrace", L.steel, V(far + 1.1, 15.6, z), V(-6.4, top + 0.1, z), 0.6, 0.6, AIR)
		-- Work lamps at the height of its chest.
		kit:box("WorkLampArm", L.black, far + 1.2, far + 1.6, 12.6, 13, z - 0.3, z + 0.3, AIR)
		kit:box("WorkLamp", L.lamp, far + 1.6, far + 2, 11.2, 14.4, z - 0.4, z + 0.4)
	end
	kit:box("Platform", L.tread, far + 1.2, near, 8, 8.4, -5.6, 5.6)
	kit:box("PlatformEdge", L.orange, near, near + 0.2, 7.9, 8.5, -5.6, 5.6)
	kit:box("Under", L.graphite, far + 1.2, near, 7.2, 8, 4.5, 5.5, AIR)
	kit:box("UnderFar", L.graphite, far + 1.2, near, 7.2, 8, -5.5, -4.5, AIR)
	kit:box("Tie", L.graphite, far + 0.1, far + 1.1, 14.4, 15.2, -4.4, 4.4, AIR)
	kit:box("Rail", L.orange, far + 0.45, far + 0.75, 11.2, 11.5, -4.4, 4.4, AIR)
	kit:bar("Cross", L.steel, V(far + 0.6, 8.6, -4.4), V(far + 0.6, 14.4, 4.4), 0.5, 0.5, AIR)
	kit:box("ArmEnd", L.graphite, reach - 1, reach, top + 0.1, top + 1.3, -4.4, 4.4, { CanCollide = false, CastShadow = false })
	-- The hoist: a beam from arm to arm, a drum on it, and the hook above the mech's head.
	kit:box("HoistBeam", L.orange, -0.7, 0.7, top + 0.2, top + 1.2, -4.4, 4.4, { CanCollide = false, CastShadow = false })
	kit:box("HoistDrum", L.steel, -1, 1, top - 1, top + 0.2, -1.2, 1.2, AIR)
	kit:rod("HoistRope", L.black, V(0, 17, 0), V(0, top - 1, 0), 0.25, STILL)
	kit:box("HoistHook", L.orange, -0.6, 0.6, 15.9, 17, -0.4, 0.4, STILL)
	Parts.stripes(kit:plate("ArmWarning", L.paintOrange, 16.8, 1.2, 0.08, V(-4.4, top + 0.7, 5.6), Z, Y, STILL))
end

return function()
	-- It stands where its board is, so that one can use the prompt there: left of the mech, turned to where one comes from.
	local mechSpot = stand("MechSpot", V(-20, 3, -10), 90)
	local mechBoard = board(mechSpot, "SCOUT 01", "", V(-20.5, 6.6, -9.5), V(0.6, 0, 0.8), true)
	Parts.make("ProximityPrompt", "PutBack", mechBoard, { ActionText = "Put back", MaxActivationDistance = 10, RequiresLineOfSight = false }):SetAttribute("Asks", "PutBack")
	dock(mechSpot)
	buildMech(mechSpot, MECH)
	buildKaiju(mechSpot, KAIJU, KAIJU_FACES)

	local doorSpot = stand("DoorSpot", DOOR, 30)
	board(doorSpot, "HANGAR DOOR", "Opens at the prompt, and closes by itself.", V(DOOR.X - 21, 8, DOOR.Z + 0.75), Z, false)
	buildDoor(doorSpot, DOOR)

	local shopSpot = stand("ShopSpot", SHOP, 30)
	board(shopSpot, "SUPPLY", "Power fists hit twice as hard. With Coolant you boost every 2 seconds.", V(SHOP.X - 14, 7.4, SHOP.Z - 7), Z, false)
	buildTerminal(shopSpot, SHOP)

	local briefingSpot = stand("BriefingSpot", DESK, 30)
	local desk = buildDesk(briefingSpot, DESK, DESK_FACES)
	board(briefingSpot, "BRIEFING", "A film, a question to everybody, and an answer.", desk * V(-7, 6.6, -5), DESK_FACES, true)
	Parts.make("Configuration", "Briefing", briefingSpot):AddTag("Scene")
end
