--!nocheck
-- Builds a plain Workspace for a game from its text, in Studio's Edit mode: grey boxes, but everything the game asks for is
-- there. What an earlier run built is taken away first. Nothing else in the place is touched.
local SIZE = {
	Mech = Vector3.new(4, 6, 4), Kaiju = Vector3.new(8, 6, 8), Crawler = Vector3.new(2, 2, 2), Door = Vector3.new(1, 6, 1),
	Terminal = Vector3.new(2, 6, 2), Nest = Vector3.new(4, 1, 4), Exhibit = Vector3.new(1, 1, 1),
}
local MOVES = { Mech = true, Kaiju = true, Crawler = true }
local COLOR = { Mech = Color3.fromRGB(70, 130, 190), Kaiju = Color3.fromRGB(120, 60, 130), Crawler = Color3.fromRGB(150, 60, 50), Door = Color3.fromRGB(90, 90, 95), Terminal = Color3.fromRGB(60, 150, 90) }
-- No friction: what a rule sets as speed has to last.
local SMOOTH = PhysicalProperties.new(0.7, 0, 0, 100, 100)

local function part(class, name, size, at, parent)
	local p = Instance.new(class)
	p.Name, p.Size, p.CFrame, p.Anchored, p.Parent = name, size, at, true, parent
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end
local function weld(root, p, stops)
	local w = Instance.new("Weld")
	w.Part0, w.Part1, w.C0, w.Parent = root, p, root.CFrame:ToObjectSpace(p.CFrame), p
	p.Massless, p.Anchored = true, false
	if not stops then p.CanCollide, p.CanTouch, p.CanQuery = false, false, false end
end
local function plain(v)
	if type(v.value) == "table" then return Vector3.new(table.unpack(v.value.vector)) end
	return v.value
end
local function root(model, tag, at)
	local r = part("Part", "Root", SIZE[tag] or Vector3.new(2, 6, 2), at, model)
	r.CustomPhysicalProperties, r.RootPriority, r.Color = SMOOTH, 100, COLOR[tag] or r.Color
	if tag == "Exhibit" or tag == "Nest" then r.CanCollide, r.CanQuery, r.Transparency = false, false, 1 end
	model.PrimaryPart = r
	if tag ~= "" and tag ~= "Nest" then model.ModelStreamingMode = if tag == "Exhibit" or tag == "Terminal" then Enum.ModelStreamingMode.Atomic else Enum.ModelStreamingMode.Persistent end
	return r
end

-- A joint bends the part of a thing that it stands in, and else a box of its own. That stands on the thing, has no weight and stops nobody.
local function bends(joint, above)
	local model = if above:IsA("BasePart") and #above:GetTags() == 0 then above:FindFirstAncestorOfClass("Model") else nil
	local r = if model or above:IsA("Model") then (model or above).PrimaryPart else above
	if not (r and r:IsA("BasePart")) then joint.Parent = above; return end -- in no thing
	local limb = if model then above else part("Part", "Limb", Vector3.one, r.CFrame, above)
	-- one with a size stays where the text has it, and hangs on the joint alone
	local held = limb:FindFirstChildOfClass("Weld")
	if held then held:Destroy()
	else limb.Size, limb.CFrame, limb.Transparency = Vector3.new(1, 4, 1), r.CFrame * CFrame.new(0, r.Size.Y / 2 + 2, 0), 0 end
	local foot = CFrame.new(0, -limb.Size.Y / 2, 0)
	local top = r.CFrame:ToObjectSpace(limb.CFrame * foot)
	limb.Anchored, limb.Massless, limb.CanCollide, limb.CanTouch, limb.CanQuery = false, true, false, false, false
	if joint:IsA("Motor6D") then
		joint.Part0, joint.Part1, joint.C0, joint.C1 = r, limb, top, foot
	else
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.CFrame, b.CFrame, a.Parent, b.Parent = top, foot, r, limb
		joint.Attachment0, joint.Attachment1, joint.IsKinematic = a, b, true
	end
	joint.Parent = limb
end

local function build(given)
	for _, old in workspace:GetChildren() do if old:GetAttribute("Plain") then old:Destroy() end end
	local at_path, things, count = { Workspace = workspace }, {}, 0
	local plate = workspace:FindFirstChild("Baseplate")
	if not (plate and plate.CanCollide) then
		local floor = part("Part", "Floor", Vector3.new(1200, 4, 1200), CFrame.new(0, -2, 0), workspace)
		floor.Color = Color3.fromRGB(70, 80, 75)
		floor:SetAttribute("Plain", true)
	end
	for _, n in given.nodes do
		local above = at_path[string.match(n.path, "^(.*)%.[^.]+$")]
		local at, tag = Vector3.new(table.unpack(n.at.vector)), n.tags[1] or ""
		local facing, turn = -Vector3.zAxis, nil
		local class = if n.class == "ProceduralModel" then "Model" else n.class
		local inst = Instance.new(class)
		inst.Name = n.name
		-- as long as the text says nothing else of a light
		if inst:IsA("Light") then inst.Brightness, inst.Shadows = 1, true; if not inst:IsA("SurfaceLight") then inst.Range = 24 end end
		count += 1
		local sized = false
		for _, pair in n.vals do
			local k, v = pair[1], plain(pair[2])
			if k == ":LookVector" then facing = v
			elseif k == ":Orientation" then turn = v
			elseif string.sub(k, 1, 1) == ":" then inst[string.sub(k, 2)] = v; sized = sized or k == ":Size" else inst:SetAttribute(k, v) end
		end
		local stands = if turn then CFrame.new(at) * CFrame.fromOrientation(math.rad(turn.X), math.rad(turn.Y), math.rad(turn.Z)) else CFrame.lookAlong(at, facing)
		if inst:IsA("SpawnLocation") then inst.Anchored, inst.Size, inst.Position = true, Vector3.new(12, 1, 12), at - Vector3.new(0, 2.5, 0)
		elseif inst:IsA("BasePart") and not inst:IsA("Seat") then
			inst.Anchored, inst.CFrame = true, stands
			-- a part without a size only marks a place, except on a model that is a thing
			if not sized then inst.CanCollide, inst.CanQuery, inst.Transparency = false, false, 1 end
		elseif inst:IsA("Model") then root(inst, tag, stands); things[#things + 1] = { inst, tag }
		elseif inst:IsA("SurfaceGui") then inst.SizingMode, inst.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
		elseif inst:IsA("TextLabel") then inst.Size, inst.TextScaled, inst.Text = UDim2.fromScale(1, 1), true, "" end
		local thing = if above:IsA("Model") then above else above:FindFirstAncestorWhichIsA("Model")
		if inst:IsA("AnimationConstraint") or inst:IsA("Motor6D") then bends(inst, above)
		elseif sized and thing ~= workspace and inst:IsA("BasePart") and not inst:IsA("Seat") then
			-- the text says how big it is, as with the leaf of a door and the handle on it: it goes with its thing and stops people
			if at == Vector3.zero then inst.CFrame = thing.PrimaryPart.CFrame end
			inst.Parent = above
			weld(thing.PrimaryPart, inst, true)
		elseif above:IsA("Model") and above ~= workspace then
			local r = above.PrimaryPart
			if inst:IsA("Seat") then inst.Size, inst.CFrame = Vector3.new(2, 1, 2), r.CFrame * CFrame.new(0, 3.5, 0); inst.Parent = above; weld(r, inst)
			elseif inst:IsA("HingeConstraint") then
				local leaf = part("Part", "Leaf", Vector3.new(6, 6, 0.5), r.CFrame * CFrame.new(3.75, 0, 0), above)
				leaf.CustomPhysicalProperties, leaf.Anchored = SMOOTH, false
				local a, b = Instance.new("Attachment"), Instance.new("Attachment")
				a.CFrame, b.CFrame = CFrame.new(0.6, 0, 0) * CFrame.Angles(0, 0, math.pi / 2), CFrame.new(-3.15, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
				a.Parent, b.Parent, inst.Attachment0, inst.Attachment1 = r, leaf, a, b
				inst.ActuatorType, inst.ServoMaxTorque, inst.AngularSpeed, inst.Parent = Enum.ActuatorType.Servo, 1e9, 4, r
			elseif inst:IsA("BasePart") then
				-- a part of a thing: a plate hangs on it, a board stands beside it
				inst.Parent = above
				if #inst:GetTags() > 0 or tag ~= "" then inst.Size, inst.Transparency = Vector3.new(1.5, 3, 1.5), 0; weld(r, inst)
				else inst.Size, inst.Transparency, inst.CFrame = Vector3.new(10, 5, 0.5), 0, CFrame.new(r.Position + Vector3.new(-9, 1, 4)) * CFrame.Angles(0, math.pi, 0); inst.Color = Color3.fromRGB(30, 30, 35) end
			else inst.Parent = if inst:IsA("Model") then above else r end
			if inst:IsA("ProximityPrompt") then inst.RequiresLineOfSight, inst.MaxActivationDistance = false, 12 end
		else
			inst.Parent = above
		end
		if inst.Parent == workspace then inst:SetAttribute("Plain", true) end
		at_path[n.path] = inst
		if n.tags[1] then inst:SetAttribute("GateTag", nil); for _, t in n.tags do inst:AddTag(t) end end
	end
	for path, all in given.grown do
		for i, one in all do
			local m = Instance.new("Model")
			m.Name = `{one.tag}{i}`
			root(m, one.tag, CFrame.new(table.unpack(one.at.vector)))
			m:SetAttribute("Here", one.here)
			m.Parent = at_path[path]
			m:AddTag(one.tag)
			things[#things + 1] = { m, one.tag }
		end
	end
	for _, t in things do if MOVES[t[2]] then t[1].PrimaryPart.Anchored = false end end
	return `{count} instances, {#things} models`
end
