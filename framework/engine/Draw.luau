--!strict
-- What the rules that only draw do to a place: they bend joints, on this device alone. Roblox looks at the `Transform` of a joint
-- only in a step of its physics, 60 times a second, and an `Animator` writes there just before. So this runs in those steps, behind
-- the game's own one, and in it the rules once for each picture that the player got.
local RunService = game:GetService("RunService")
local Key = require(script.Parent.Key)
local Side = require(script.Parent.Side)

--- A place comes piece by piece. So many seconds after the last joint of a thing came, one that is not there is missing.
local ALL_HERE = 5

local Draw = {}
Draw.__index = Draw

--- `due`: the player got a picture since the rules ran. `since`: the seconds since they did, and `on`: those since the last step of the game.
function Draw.new(side: any): any
	return setmetatable({ side = side, new = false, eye = Vector3.zero, due = false, since = 0, on = 0, steps = 0, seek = {} }, Draw)
end
--- New code draws anew.
function Draw.learn(draw: any) draw.new = true end

local function is_joint(d: any): boolean return d:IsA("AnimationConstraint") or d:IsA("Motor6D") end
--- The joints of a thing by their names, without those of another thing that stands in it. When one more comes, or the thing gets
--- another body, they are looked for again, and all that was bent is written anew.
local function find(side: any, row: any)
	local whole = if row.tag == "Player" then row.inst.Character else row.inst
	if not whole then return end
	row.joints, row.joints_at, row.found, row.animator, row.anew = {}, row.part, os.clock(), nil, true
	for _, d in whole:GetDescendants() do
		if not (is_joint(d) or d:IsA("Animator")) or (side:thing_of(d) or row.id) ~= row.id then continue end
		if is_joint(d) then row.joints[d.Name] = d else row.animator = d end
	end
	if row.whole == whole then return end
	row.whole = whole
	table.insert(row.ears, whole.DescendantAdded:Connect(function(d) if is_joint(d) then row.joints_at = nil end end))
end
--- Between two steps, with each picture: what a step may not ask for.
function Draw.frame(draw: any)
	draw.eye, draw.due = workspace.CurrentCamera.CFrame.Position, true
	for row in draw.seek do find(draw.side, row) end
	table.clear(draw.seek)
end

--- In every step of the physics.
function Draw.step(draw: any, dt: number)
	local side, again = draw.side, RunService:IsResimulating()
	if draw.new then
		-- From the joints as the builder left them. Only a step may write there.
		draw.new = false
		for _, row in side.order do for _, joint in row.joints or {} do joint.Transform = CFrame.identity end end
	end
	if not side.world.drawn or not side.step then return end
	if not again then
		if draw.steps ~= side.steps then draw.steps, draw.on = side.steps, 0 end
		draw.on += dt
		draw.since += dt
		if draw.due then draw:rules(dt) end
	end
	draw:bend(again)
end
--- The rules, for the picture that comes next. In the tables every body stands where it will be then; the next step of the game reads them anew.
function Draw.rules(draw: any, dt: number)
	local side = draw.side
	for _, kind in side.list do
		if kind.at == 0 then continue end
		local its, slots = Side.table_of(side, kind)
		for i, it in its do
			local row = side.rows[slots[i].id]
			local part = row and not row.away and row.part
			if not part then continue end
			local b, place = it[kind.body], part.CFrame
			b.at, b.facing = place.Position, place.LookVector
			-- The physics go on by one step before the player sees it.
			if b.vel ~= Vector3.zero and not part.Anchored then b.at += b.vel * dt end
		end
	end
	local step = table.clone(side.step)
	step.now += draw.on
	local frame = { step = step, dt = math.min(draw.since, 0.1), me = { user = Key.user(side.me) }, eye = draw.eye }
	draw.due, draw.since = false, 0
	side.code.draw(side.world, frame, side.stopped)
end
--- Writes what the rules bent, and nothing else. All of it where a rollback put back what stood there before (`again`), and where
--- an `Animator` writes too: there a joint that is not bent stays with the animation.
function Draw.bend(draw: any, again: boolean)
	local side = draw.side
	for _, kind in side.list do
		local kept = side.world.drawn[kind.field]
		for i, id in if kept then kept.ids else {} do
			local row, bent = side.rows[id], kept.its[i].all
			if not row or not row.part or #bent == 0 then continue end
			if row.joints_at ~= row.part then draw.seek[row] = true; continue end
			local every = row.anew or row.animator or (again and side.ahead[row])
			row.anew = false
			for _, b in bent do
				if not (b.fresh or every) then continue end
				local joint = row.joints[b.name]
				if joint then
					local to = CFrame.new(b.shift) * CFrame.fromEulerAnglesYXZ(b.nod, b.spin, b.lean)
					if not row.animator or to ~= CFrame.identity then joint.Transform = to end
					b.fresh = false
				elseif os.clock() - row.found > ALL_HERE then
					side:say(`{row.path} has no AnimationConstraint and no Motor6D "{b.name}" in it, so nothing bends there`)
					b.fresh = false
				end
			end
		end
	end
end

return Draw
