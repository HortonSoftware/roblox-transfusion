--!strict
-- One side of a running place, the server or a player's device. The things of the place stand here as rows, between the
-- instances and the tables of the game's own code. In every step it takes in what Roblox or somebody else changed, has the
-- game do the step, and writes what that changed. Between two steps nothing exists outside the instances, so everything can be
-- thrown away and read again: after a mistake, after a rollback, and with new code.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ServerStorage = game:GetService("ServerStorage")
local RunService = game:GetService("RunService")
local Key = require(script.Parent.Key)
local Settings = require(script.Parent.Settings)

--- Where a thing is that is not here: far below, held fast.
local AWAY = CFrame.new(0, -400, 0)
local NONE = Enum.PredictionStatus.None
--- How long somebody may take to sit down after a rule put them into a seat.
local SITS_DOWN = 0.5

local Side = {}
Side.__index = Side

--- `made`: the game's code, and the functions that the build wrote for each kind of thing. `me`: the player whose device this
--- is, nil on the server.
function Side.new(made: any, me: Player?): any
	local side: any = setmetatable({
		me = me, server = me == nil, turn = 0, rows = {}, order = {}, id_of = {}, late = {}, queue = {}, stopped = {}, told = {}, counted = {}, prompts = {},
		now = 0, dt = 1 / 60, started = 0, steps = 0, writes = 0, step = nil, on_body = nil, cost = { n = 0, sum = 0, worst = 0, lines = 0 }, ahead = {}, near = {}, guesses = false, coming = false, open = {},
		-- What a line can meet and where others stood, for the steps.
		stands = { boxes = {} }, trail = { steps = {}, riders = {} }, models = {}, parts = {},
	}, Side)
	side:learn(made)
	return side
end
function Side.learn(side: any, made: any)
	side.code, side.world, side.kinds, side.list, side.asks = made.code, made.code.new_place(), {}, {}, made.code.asks()
	side.stands.cast = if made.code.casts() then Side.caster(side) else nil
	-- Somewhere in the game somebody asks where a player aims.
	side.aims = table.find(made.code.uses(), "aims") ~= nil
	for _, k in made.code.kinds() do
		local own = made.rows[k.tag]
		-- What a player keeps is not on their figure, which goes when they die: it is in their box, or for all to see on the Player. A
		-- trip is not kept and stands on the Player too, because its texts are too heavy for a figure. What only the server has is not
		-- even near the thing.
		local function where(key)
			if key.hidden and key.saved == 0 then return "hide" elseif k.tag ~= "Player" then return "on" end
			return if key.seen == "all" then "inst" elseif key.saved == 0 then "on" else "box"
		end
		local kind = { tag = k.tag, keys = k.keys, field = k.field, one = k.one, near = k.near, blank = k.blank, where = {}, access = {}, cues = {}, children = {}, long = false, hides = false, packs = {}, at = own.at, here = own.here, body = own.body, seats = own.seats, store = own.store }
		for i, key in k.keys do
			kind.where[i] = where(key)
			kind.access[i] = Key.access(key, i, kind.where[i], own.now[i] == true)
			if key.cue ~= "" then table.insert(kind.cues, i) end
			local child = string.match(key.name, "^(.+):.+$")
			if child and child ~= "" then table.insert(kind.children, { i, child, key.class }) end
			kind.long = kind.long or key.long
			if kind.where[i] == "hide" then
				kind.hides = true
				if key.long then table.insert(kind.packs, i) end
			end
		end
		side.kinds[k.tag] = kind
		table.insert(side.list, kind)
	end
end

--- Says something in the output, once.
function Side.say(side: any, text: string)
	if side.told[text] then return end
	side.told[text] = true
	table.insert(side.queue, function() warn(`Blood: {text}`) end)
end
--- A mistake in the game's own code stands in Roblox's error report as an error, and the report counts how often. The same one
--- counts after 5, 10, 20, 40 and then every 60 seconds at most: an ask can stop in every step.
local function count_it(side: any, text: string)
	local last = side.counted[text]
	if last and side.now < last.at + last.rest then return end
	side.counted[text] = { at = side.now, rest = if last then math.min(last.rest * 2, 60) else 5 }
	-- in a thread of its own, or it would end the work after the step
	table.insert(side.queue, function() task.spawn(function() error(`Blood: {text}`, 0) end) end)
end

-- ------------------------------------------------------------ rows

--- The rows of one kind in the game's tables, and beside them which thing each one is and whether this side runs the rules for it.
local function table_of(side: any, kind: any): (any, any)
	local world = side.world
	if kind.one then return { world[kind.field] }, { world[`{kind.field}_at`] } end
	local things = world[kind.field]
	return things.its, things.slots
end
Side.table_of = table_of

--- Somebody typed into Properties, or the server sent something: not what this side has just written itself.
local function listen(row: any, on: any)
	table.insert(row.ears, on.AttributeChanged:Connect(function(name)
		for i, key in row.kind.keys do if key.name == name and on:GetAttribute(name) ~= row.raw[i] then row.fresh = true end end
	end))
end
local function listen_long(side: any, row: any)
	for i, key in row.kind.keys do
		if not key.long or row.heard[key.name] then continue end
		local on = row[row.kind.where[i]]
		if not on then continue end
		local text = on:FindFirstChild(key.name)
		if not text and side.server then text = Instance.new("StringValue"); text.Name, text.Parent = key.name, on end
		if not text then continue end
		row.heard[key.name], row.fresh = true, true
		table.insert(row.ears, text.Changed:Connect(function(v) if v ~= row.raw[i] then row.fresh = true end end))
	end
end

--- Roblox itself changes what is in a figure: somebody falls, and their health goes down.
local function listen_to(row: any, i: number)
	local child, prop = row.child[i], string.match(row.kind.keys[i].name, ":(.+)$") :: string
	table.insert(row.ears, child:GetPropertyChangedSignal(prop):Connect(function()
		if child == row.child[i] and child[prop] ~= row.raw[i] then row.fresh = true end
	end))
end

--- What a player keeps stands in a box under their `PlayerGui`, because Roblox sends that to them and to nobody else. The server
--- makes it and puts it there when all is in it. It stays when their figure dies. A device has only that of its own player.
Side.BOX = "BloodKept"
local function box_of(side: any, player: any): any
	if side.me then return if player == side.me then player.PlayerGui:FindFirstChild(Side.BOX) else nil end
	local box = Instance.new("ScreenGui")
	box.Name, box.ResetOnSpawn, box.Enabled = Side.BOX, false, false
	return box
end

--- What no device gets stands in ServerStorage, in a box for each thing that is called by its number. The server makes it with the row.
Side.HIDDEN = "BloodHidden"
local function hide_of(side: any, id: number): any
	local all = ServerStorage:FindFirstChild(Side.HIDDEN)
	if not all then all = Instance.new("Folder"); all.Name, all.Parent = Side.HIDDEN, ServerStorage end
	local hide = Instance.new("Configuration")
	hide.Name, hide.Parent = tostring(id), all
	return hide
end
--- A pack that is open for somebody lies as a copy in what they keep, `BloodKept`, in a box with the number of the thing. Here a device finds
--- the ones of its player. One that is shut again is gone at once.
local function find_open(side: any)
	local mine = side.rows[Key.user(side.me)]
	local box = mine and mine.box
	for row in side.open do
		if row.hide and row.hide.Parent == box and side.rows[row.id] == row then continue end
		side.open[row], row.hide, row.fresh = nil, nil, true
		for _, i in row.kind.packs do row.heard[row.kind.keys[i].name] = nil end
	end
	for _, copy in if box then box:GetChildren() else {} do
		local row = copy:IsA("Configuration") and side.rows[tonumber(copy.Name) or 0]
		if not row or not row.kind.hides then continue end
		if row.hide ~= copy then side.open[row], row.hide, row.fresh = true, copy, true end
		listen_long(side, row)
	end
end

--- What a player carries and does not keep stands on their figure. A new figure gets it from here.
local function carry_over(row: any)
	for i, key in row.kind.keys do
		if row.kind.where[i] == "on" and row.raw[i] ~= nil and not string.find(key.name, ":") then row.kind.access[i].write(row, row.raw[i], i) end
	end
end

--- Finds the part that is a thing's body. It can come later than the thing or go before it: a device streams, and people die.
function Side.stand(side: any, row: any): boolean
	local inst, part, whole = row.inst, nil, row.inst
	if row.tag == "Player" then
		local figure = inst.Character
		whole = figure
		part = figure and figure:IsDescendantOf(workspace) and figure:FindFirstChild("HumanoidRootPart")
	elseif inst:IsA("Model") then part = inst.PrimaryPart
	elseif inst:IsA("BasePart") then part = inst end
	part = part or nil
	-- All its parts stand in here, for a line that goes past it or meets one of them.
	if whole ~= row.model then side:hold(row, whole) end
	if part == row.part then return false end
	row.part, row.fresh = part, true
	if row.tag == "Player" then
		row.on = part
		if part then
			if side.server then carry_over(row) end
			listen(row, part)
		end
	end
	row.single = part ~= nil and #part:GetConnectedParts(true) <= 1
	if part and side.on_body then side.on_body(row) end
	return true
end
--- Whether it hangs on the body of another thing, as a plate does on a kaiju: then that one moves it, and nobody else.
local function carried(side: any, row: any): boolean?
	local above = row.of ~= 0 and side.rows[row.of]
	return above and above.part and above.part ~= row.part and row.part.AssemblyRootPart == above.part.AssemblyRootPart
end
Side.carried = carried

--- The thing in whose model this one stands, the innermost; 0 for none.
local function model_of(side: any, inst: any): number
	local at = inst.Parent
	while at do
		local id = side.id_of[at]
		if id and side.rows[id].kind.at > 0 then return id end
		at = at.Parent
	end
	return 0
end
function Side.enter(side: any, inst: any, tag: string, id: number): any
	local row = {
		inst = inst, tag = tag, id = id, path = inst:GetFullName(), of = 0, kind = side.kinds[tag], on = if tag == "Player" then nil else inst, raw = {}, home = {},
		child = {}, missed = {}, waits = {}, ears = {}, heard = {}, fresh = true, single = false, things = side.id_of,
		box = if tag == "Player" then box_of(side, inst) else nil,
		hide = if side.server and side.kinds[tag].hides then hide_of(side, id) else nil,
	}
	side.rows[id], side.id_of[inst] = row, id
	-- The things around it may have taken a child of this one for theirs while nobody knew that it is a thing itself: the prompt of the
	-- lock in a door for that of the door.
	local at = inst.Parent
	while at do
		local around = side.rows[side.id_of[at]]
		for i, child in if around then around.child else {} do if child:IsDescendantOf(inst) then around.child[i], around.fresh = nil, true end end
		at = at.Parent
	end
	local n = #side.order
	while n > 0 and side.order[n].id > id do n -= 1 end
	table.insert(side.order, n + 1, row)
	listen(row, inst)
	if row.box then listen(row, row.box) end
	if row.hide then listen(row, row.hide) end
	listen_long(side, row)
	return row
end
--- Its first values. `home`: this is how the builder left it, and how it is put back.
function Side.came(side: any, row: any)
	row.of = if row.kind.at > 0 and row.tag ~= "Player" then model_of(side, row.inst) else 0
	side:stand(row)
	side:take(row, true)
	if side.server then
		side:settle(row)
		if row.box then row.box.Parent = row.inst:FindFirstChildOfClass("PlayerGui") end
		-- At the start all of them come at once, and it is said when the last one is here.
		if not side.coming then side.code.mine(side.world, 0) end
		-- A player often has no figure yet when they come in.
		for _, c in if row.tag == "Player" then {} else row.kind.children do
			if not row.kind.keys[c[1]].optional and not Key.child_of(row, c[1], c[2], c[3]) then side:say(`{row.path} has no {if c[3] == "" then "child" else c[3]} "{c[2]}" in it, so nothing comes of {row.kind.keys[c[1]].name}`) end
		end
		if row.kind.at > 0 and row.tag ~= "Player" and not row.part then side:say(`{row.path} has no PrimaryPart, so it stands nowhere`) end
	end
	side:find_prompts()
end
--- What the instance does not say yet gets the value that the code gives it, once, so that every device knows it from the
--- start. Only attributes: a place, or a property of a child, always says something, and nobody may write a default over it.
function Side.settle(side: any, row: any)
	for i, key in row.kind.keys do
		if row.raw[i] ~= nil or string.find(key.name, ":") then continue end
		local v = Key.plain(row.kind.blank[i])
		if v ~= nil then row.raw[i] = v; row.kind.access[i].write(row, v, i) end
	end
end
--- Looks after what comes and goes: the figure of a player, and on a device, which gets a place piece by piece, any part of
--- a thing. Players at every turn, of all others an eighth.
function Side.tend(side: any)
	side.turn = (side.turn + 1) % 8
	if side.me then find_open(side) end
	for n, row in side.order do
		if row.tag ~= "Player" and n % 8 ~= side.turn then continue end
		if row.kind.at > 0 then side:stand(row) end
		if row.kind.long then listen_long(side, row) end
		for _, c in row.kind.children do
			local i = c[1]
			local had, has = row.child[i], Key.child_of(row, i, c[2], c[3])
			if has ~= had then row.fresh = true end
			if row.tag == "Player" and has and c[3] ~= "" and row.heard[i] ~= has then row.heard[i] = has; listen_to(row, i) end
		end
	end
end
function Side.leave(side: any, inst: any)
	local id = side.id_of[inst]
	if not id then return end
	local row = side.rows[id]
	side.code.lose(side.world, row.tag, id)
	table.remove(side.order, table.find(side.order, row) :: number)
	side.rows[id], side.id_of[inst], side.late[row], side.ahead[row], side.near[row] = nil, nil, nil, nil, nil
	side:hold(row, nil)
	for _, ear in row.ears do ear:Disconnect() end
	if side.server and row.box then row.box:Destroy() end
	if side.server and row.hide then row.hide:Destroy() end
	side.open[row] = nil
	for _, copy in row.copies or {} do copy:Destroy() end
	side:find_prompts()
end
--- Which thing's prompt asks for what.
function Side.find_prompts(side: any) side.prompts_old = true end
local function list_prompts(side: any)
	side.prompts_old = false
	table.clear(side.prompts)
	for _, row in side.order do
		if row.tag == "Player" then continue end
		for _, d in row.inst:GetDescendants() do
			if not (d:IsA("ProximityPrompt") and d:GetAttribute("Asks") and side:thing_of(d) == row.id) then continue end
			table.insert(side.prompts, { row.id, d:GetAttribute("Asks"), d })
			-- The rules measure from the middle of the thing (`PROMPT_REACH` of framework/place/things.blood).
			local on, whole = d.Parent, row.inst
			if side.server and on:IsA("BasePart") and whole:IsA("PVInstance") then
				local off = (on.Position - whole:GetPivot().Position).Magnitude
				if off > 14 then side:say(`{d:GetFullName()} is {math.round(off)} studs from the middle of {whole.Name}, and nobody can use a prompt more than 14 studs from there. Move the pivot of {whole.Name} nearer to it.`) end
			end
		end
	end
end
--- The thing in which this instance stands, the innermost.
function Side.thing_of(side: any, inst: any): number?
	local at = inst
	while at and not side.id_of[at] do at = at.Parent end
	return at and side.id_of[at]
end

--- Everything in the place that has a tag the game knows, now and whenever something comes or goes. The server gives each
--- one a number, in the order of the names, and writes it on it. A device takes a thing in once its number is there, so that
--- all sides walk the things in the same order.
function Side.find(side: any, came: (any) -> ())
	local id = side.code.first_number()
	local function counts(inst) return inst:IsDescendantOf(workspace) end
	local function meet(inst, tag)
		if not side.kinds[tag] or not counts(inst) or side.id_of[inst] then return end
		if side.server then
			id += 1
			inst:SetAttribute("ThingId", id)
			came(side:enter(inst, tag, id))
		elseif inst:GetAttribute("ThingId") then came(side:enter(inst, tag, inst:GetAttribute("ThingId")))
		else inst:GetAttributeChangedSignal("ThingId"):Once(function() meet(inst, tag) end) end
	end
	local first = {}
	for tag in side.kinds do
		if tag == "Player" then continue end
		for _, inst in CollectionService:GetTagged(tag) do
			local n = inst:GetAttribute("ThingId")
			if counts(inst) and (side.server or n) then table.insert(first, { inst, tag, if side.server then `{inst:GetFullName()} {tag}` else n }) else meet(inst, tag) end
		end
		CollectionService:GetInstanceAddedSignal(tag):Connect(function(inst) meet(inst, tag) end)
		CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst) side:leave(inst) end)
	end
	-- First all of them, then what stands on them: a plate may be found before its kaiju.
	table.sort(first, function(a, b) return a[3] < b[3] end)
	local all = {}
	for _, one in first do
		if side.id_of[one[1]] then continue end
		local n = one[3]
		if side.server then id += 1; n = id; one[1]:SetAttribute("ThingId", n) end
		table.insert(all, side:enter(one[1], one[2], n))
	end
	side.coming = true
	for _, row in all do came(row) end
	side.coming = false
	if side.server then side.code.mine(side.world, 0) end
end

-- ------------------------------------------------------------ from the instances to the tables

local function record(row: any, vals: { any }): any return { tag = row.tag, id = row.id, path = row.path, vals = vals, of = row.of } end
--- Takes in one instance whole.
function Side.take(side: any, row: any, home: boolean)
	local kind, raw, vals = row.kind, row.raw, {}
	for i, a in kind.access do
		local n = i - kind.at + 1
		if row.later and row.later[i] ~= nil then raw[i] = row.later[i] -- written in this step, and on its way there
		elseif row.waits[i] and side.now < row.waits[i] then -- told to sit down, and not there yet
		elseif row.away and kind.at > 0 and n >= 1 and n <= 3 then raw[i] = row.away[n]
		else
			local v = a.read(row, i)
			-- What a device does not get is as if there were nothing, and not as it was the last time that it looked in.
			if v == nil and side.me and kind.where[i] == "hide" then v = Key.plain(kind.keys[i].zero) end
			-- Between two figures a player keeps what they carry.
			if v ~= nil or row.on then raw[i] = v end
		end
		vals[i] = Key.val(raw[i])
	end
	row.fresh = false
	if home then for i, key in kind.keys do row.home[key.name] = vals[i] end end
	-- Without its body it is not here, whatever stands on it.
	if kind.at > 0 and not row.part then vals[kind.here] = { tag = "Flag", value = false } end
	side.code.load(side.world, record(row, vals), home)
	-- The builder left it away, or somebody ticked `Here` in Properties.
	if side.server and row.part then side:put(row, kind.here == 0 or raw[kind.here] ~= false) end
end

--- Puts a thing away, out of sight and out of reach, or back to where it would be. `row.away` keeps that meanwhile. A part
--- that hangs on another thing only turns invisible.
function Side.put(side: any, row: any, here: boolean)
	local part, p = row.part, row.kind.at
	if p == 0 or row.tag == "Player" or here == (row.away == nil) then return end
	if carried(side, row) then
		row.away = if here then nil else { row.raw[p], row.raw[p + 1], row.raw[p + 2] }
		table.insert(side.queue, function() part.Transparency, part.CanQuery = if here then 0 else 1, here end)
	elseif here then
		local to = row.away
		row.away = nil
		row.raw[p], row.raw[p + 1], row.raw[p + 2] = to[1], to[2], to[3]
		part.Anchored = row.anchored or false
		part.CFrame = CFrame.lookAlong(to[1], to[3])
		part.AssemblyLinearVelocity = to[2]
	else
		row.away = { row.raw[p], row.raw[p + 1], row.raw[p + 2] }
		row.anchored = part.Anchored
		part.Anchored = true
		part.CFrame = AWAY
	end
end

--- Where everything stands that devices only show, as the step before has left it: for who aims. As `Trail.note` in place/aims.blood has it.
--- What hangs on the body of another thing is left out, for it goes back with that one. What only stands in the model of one may go its own way.
local TRAIL, FASTEST = 0.35, 500
local function is_noted(side: any, row: any): boolean
	return row.kind.at > 0 and row.part ~= nil and not row.away and row.kind.near == 0 and not carried(side, row)
end
local function remember(side: any)
	local at, steps, riders = side.now - side.dt, side.trail.steps, {}
	while steps[1] and steps[1].at <= at - TRAIL do table.remove(steps, 1) end
	while #steps > 0 and steps[#steps].at >= at do table.remove(steps) end
	local last, one = steps[#steps], { at = at, ids = {}, spots = {}, of = {}, since = {} }
	for _, row in side.order do
		for _, seat in row.kind.seats do
			local user = row.raw[seat.k] or 0
			if user ~= 0 then table.insert(riders, { user, row.id }) end
		end
		if not is_noted(side, row) then continue end
		local spot, above = row.raw[row.kind.at], side.rows[row.of]
		while above and not is_noted(side, above) do above = side.rows[above.of] end
		-- Without a gap, and no farther away than it can have come in one step.
		local goes_on = last and row.noted == last.at and (spot - row.spot).Magnitude <= FASTEST * (at - last.at)
		if not goes_on then row.since = at end
		row.noted, row.spot = at, spot
		table.insert(one.ids, row.id)
		table.insert(one.spots, spot)
		table.insert(one.of, if above then above.id else 0)
		table.insert(one.since, row.since)
	end
	table.insert(steps, one)
	side.trail.riders = riders
end
--- Looks where everything stands now. A device also reads how many lie in each store, for it may not have loaded them.
local function file(side: any)
	side.code.file(side.world)
	local said = if side.me then script.Parent:GetAttribute("Stores") else nil
	if not said then return end
	local all = {}
	for n in string.gmatch(said, "%d+") do table.insert(all, tonumber(n)) end
	side.code.know_stores(side.world, all)
end
--- Takes in what Roblox moved since the last step, who sits where, and what somebody else wrote. `again`: a device plays a step
--- once more after a rollback; what it does not guess has not changed since.
function Side.look(side: any, again: boolean)
	for _, row in side.order do if row.fresh then side:take(row, false) end end
	local rows, now = side.rows, side.now
	for _, kind in side.list do
		local p, seats = kind.at, kind.seats
		if p == 0 or (again and #seats == 0) then continue end
		local its, slots = table_of(side, kind)
		for i, it in its do
			local row = rows[slots[i].id]
			if not row then continue end
			local part, raw = row.part, row.raw
			if not part then it[kind.body].here = false
			elseif not row.away and not again then
				local place = part.CFrame
				local at, vel, facing = place.Position, part.AssemblyLinearVelocity, place.LookVector
				raw[p], raw[p + 1], raw[p + 2] = at, vel, facing
				local b = it[kind.body]
				b.at, b.vel, b.facing = at, vel, facing
			end
			for _, seat in seats do
				local k, has = seat.k, seat.get(it)
				local user = kind.access[k].read(row, k) or 0
				if user == has then row.waits[k] = nil
				elseif not (row.waits[k] and now < row.waits[k]) then raw[k] = user; seat.set(it, user) end
			end
		end
	end
	if side.server and side.aims then remember(side) end
	if side.me then
		side:mark()
		-- A rollback changes attributes without an event, so what this device guesses is read anew before every step.
		for _, row in side.order do if side.ahead[row] then side:take(row, false) end end
	end
	file(side)
end
--- Which rules this device runs ahead: those for its own player, for the thing in whose first seat they sit and for what is near
--- them, as far as Roblox guesses it here. Of parts that hang together Roblox names only the root part, and the model.
function Side.mark(side: any)
	local ahead = {}
	side.code.mine(side.world, if side.guesses then Key.user(side.me) else Key.NOBODY)
	for _, kind in side.list do
		local _, slots = table_of(side, kind)
		for _, slot in slots do
			local row = side.rows[slot.id]
			if not row or not (slot.mine or side.near[row]) then continue end
			slot.mine = row.part ~= nil and RunService:GetPredictionStatus(if row.tag == "Player" then row.part else row.inst) ~= NONE
			if slot.mine then ahead[row] = true end
		end
	end
	-- What it guessed until now is read anew once more, by the server's word.
	for row in side.ahead do if not ahead[row] then row.fresh = true end end
	side.ahead = ahead
end

-- ------------------------------------------------------------ what a line meets

--- The same two numbers as in framework/place/lines.blood: Roblox casts no longer line, and what is farther away is no place.
local FARTHEST, NOWHERE = 14999, 1e18
--- To which thing a part belongs: the innermost that has a body. Between the steps `side.parts` is told, for a step may not ask an instance for its
--- `Parent`, and a line that is cast must not cost more where there are many things.
local function belongs(side: any, part: any)
	local at = part
	while at and not side.models[at] do at = at.Parent end
	local row, was = at and side.models[at], side.parts[part]
	if was then was.holds[part] = nil end
	side.parts[part] = row
	if row then row.holds[part] = true end
end
--- All parts of a thing stand in this model from now on; nil: it has none any more. Only in a game that asks what a line meets somebody has to know
--- to whom they belong.
function Side.hold(side: any, row: any, model: any)
	local old = row.holds
	for _, ear in row.hears or {} do ear:Disconnect() end
	if row.model and side.models[row.model] == row then side.models[row.model] = nil end
	row.model, row.holds, row.hears = model, {}, nil
	if model and side.stands.cast and row.kind.at > 0 then
		side.models[model] = row
		local function came(part) if part:IsA("BasePart") then belongs(side, part) end end
		came(model)
		for _, part in model:GetDescendants() do came(part) end
		-- It says so before the part has gone.
		local function goes(part) if side.parts[part] then task.defer(belongs, side, part) end end
		row.hears = { model.DescendantAdded:Connect(came), model.DescendantRemoving:Connect(goes) }
	end
	-- What it had before belongs to what stands around it, or to nobody.
	for part in old or {} do if side.parts[part] == row and not row.holds[part] then belongs(side, part) end end
end
--- What answers a game that asks what a line meets: the build puts it in front of `first_on_line`. Roblox lets a step call `Raycast`, also one that
--- it plays again. Nothing that a rule moved in this step stands there yet, for that is written when the step is over.
function Side.caster(side: any): (Vector3, Vector3, { number }, number) -> any
	local how = RaycastParams.new()
	how.IgnoreWater = true
	return function(from, to, past, only)
		side.cost.lines += 1
		local way = to - from
		local far, here = way.Magnitude, from.Magnitude < NOWHERE
		if not (here and far < NOWHERE) then return { at = if here then from else Vector3.zero, side = Vector3.zero, part = "", made = "", thing = 0 } end
		if far == 0 then return nil end
		if far > FARTHEST then way *= FARTHEST / far end
		local without, alone = {}, nil
		for _, id in past do
			local row = side.rows[id]
			if row and row.model then table.insert(without, row.model) end
		end
		if only ~= 0 then
			local row = side.rows[only]
			if not (row and row.model) then return nil end
			alone = { row.model }
		end
		how.IncludeInstances, how.ExcludeInstances = alone, without
		local hit = workspace:Raycast(from, way, how)
		local on = hit and side.parts[hit.Instance]
		-- What is put away and hangs on another thing is out of sight, and may still be in the way.
		while on and on.raw[on.kind.here] == false do
			table.insert(without, on.model)
			how.ExcludeInstances = without
			hit = workspace:Raycast(from, way, how)
			on = hit and side.parts[hit.Instance]
		end
		if not hit then return nil end
		-- A step may not ask an instance for its `Name`, but for this it may. Of a name with a dot in it this is what stands behind the dot.
		local name = string.match(hit.Instance:GetFullName(), "[^%.]*$")
		return { at = hit.Position, side = hit.Normal, part = name, made = hit.Material.Name, thing = if on then on.id else 0 }
	end
end

-- ------------------------------------------------------------ from the tables to the instances

--- What a step may not write waits until it is over.
function Side.wait(side: any, row: any, i: number, v: any)
	local class = row.kind.keys[i].class
	-- Who sits where is for the server to say, and so is how somebody is: a wrong guess of their health would stay, for
	-- Roblox takes back only what a step may write.
	if side.me and (class == "Seat" or class == "Humanoid") then return end
	row.later = row.later or {}
	row.later[i] = v
	side.late[row] = true
	if class == "Seat" then row.waits[i] = side.now + SITS_DOWN end
end

local function move(side: any, row: any, b: any, parts: { any }, places: { CFrame })
	local part, raw, p, h = row.part, row.raw, row.kind.at, row.kind.here
	if not part then return end
	local at, vel, facing, was = b.at, b.vel, b.facing, raw[h] ~= false
	if was and not b.here and side.server and #row.kind.seats > 0 then
		-- Whoever sits in it gets out first, else they would go with it.
		local taken = false
		for _, seat in row.kind.seats do if row.kind.access[seat.k].read(row, seat.k) ~= 0 then taken = true; side:wait(row, seat.k, 0) end end
		if taken then return end
	end
	if b.here ~= was then
		raw[h] = b.here
		row.on:SetAttribute("Here", b.here)
		side.writes += 1
	end
	if not side.server and not b.here then return end
	if not b.here and row.away == nil then raw[p], raw[p + 1], raw[p + 2] = at, vel, facing; side:put(row, false); return end
	if row.away then
		row.away[1], row.away[2], row.away[3] = at, vel, facing
		if b.here then side:put(row, true) end
		return
	end
	-- A place, a speed or a direction that is no number would never leave the part again.
	if (at ~= raw[p] or (facing - raw[p + 2]).Magnitude > 1e-4) and at == at and facing == facing and facing.Magnitude > 0.5 and not carried(side, row) then
		raw[p], raw[p + 2] = at, facing
		local to = CFrame.lookAlong(at, facing)
		side.writes += 1
		if row.single then table.insert(parts, part); table.insert(places, to) else part.CFrame = to end
	end
	if vel ~= raw[p + 1] and (vel - raw[p + 1]).Magnitude > 0.01 and not carried(side, row) then
		raw[p + 1] = vel
		side.writes += 1
		part.AssemblyLinearVelocity = vel
	end
	-- Whatever it bumps into, a machine does not begin to spin.
	if #row.kind.seats > 0 and part.AssemblyAngularVelocity.Magnitude > 0.01 then part.AssemblyAngularVelocity = Vector3.zero end
end
--- Writes what the rules changed, and nothing else.
function Side.store(side: any)
	local parts, places, rows = {}, {}, side.rows
	for _, kind in side.list do
		local its, slots = table_of(side, kind)
		local all: { any }? = nil
		for i, it in its do
			local slot = slots[i]
			local row = slot.mine and rows[slot.id]
			if not row then continue end
			local body = kind.at > 0 and it[kind.body]
			if body then
				-- What was put away and stored so lies there as it is: no rule gets it before it is woken, and that gives it another body.
				-- Only the spots of a gym look after themselves all the time.
				if row.sleeps == body then continue end
				move(side, row, body, parts, places)
				row.sleeps = if row.away and not body.here and kind.tag ~= "Exhibit" then body else nil
			end
			if kind.store then kind.store(it, row, side); continue end
			if not all then all = {}; side.code.rows_of(side.world, kind.tag, all) end
			for k, val in (all :: { any })[i].vals do
				local v, a = Key.plain(val), kind.access[k]
				if v == nil or v == row.raw[k] or v ~= v or (kind.at > 0 and k >= kind.at and k <= kind.at + 3) then continue end
				row.raw[k] = v
				side.writes += 1
				if a.later then side:wait(row, k, v) else a.write(row, v, k) end
			end
		end
	end
	if #parts == 0 then return end
	if Settings.get("BulkMove") then workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
	else for i, part in parts do part.CFrame = places[i] end end
end

-- ------------------------------------------------------------ the step

--- The game's own part of a step. A rule or an ask that stops with a mistake may have changed half of something. Then the
--- tables are thrown away and read anew from the instances, and the step is done once more without it.
function Side.run(side: any, step: any)
	while not side.code.run(side.world, step, side.stopped) do side:anew() end
	for n = #side.stopped, 1, -1 do
		local one = side.stopped[n]
		local at = side.rows[one.thing]
		-- `lamp.shine`, `the exhibits` and `the screen Hud` run in every step; an ask only when somebody asks.
		local always = string.find(one.what, "^the ") or string.find(one.what, ".", 1, true)
		if not one.told then
			one.told = true
			local where, left_out = if at then ` at {at.path}` else "", if at then "left out for this one" else "left out"
			local later = `\nIt is {left_out} and tried again after 5, 10, 20 and 40 seconds, then every minute.`
			count_it(side, `{one.what} stopped{where}: {one.why}{if always then later else ""}`)
		end
		if not always then table.remove(side.stopped, n) end
	end
end
function Side.anew(side: any)
	-- What a device draws with is not in the instances, so it stays.
	local drawn = side.world.drawn
	side.world = side.code.new_place()
	side.world.drawn = drawn
	for _, row in side.order do
		local home = {}
		for i, key in row.kind.keys do home[i] = row.home[key.name] or Key.UNSET end
		side.code.load(side.world, record(row, home), true)
		side:take(row, false)
	end
	if side.me then side:mark() else side.code.mine(side.world, 0) end
	file(side)
end
--- Between two steps: what a step may not do, and what it wanted to say.
function Side.after(side: any)
	Key.inside = false
	local late, queue = side.late, side.queue
	side.late, side.queue = {}, {}
	for row in late do
		local later = row.later
		row.later = nil
		for i, v in later or {} do row.kind.access[i].write(row, v, i) end
	end
	for _, f in queue do f() end
	side:tend()
	if side.prompts_old then list_prompts(side) end
end
--- In Studio a test can look in from outside: `ReplicatedStorage.Blood.Try:Invoke("cost")` on the server, `TryHere` on a device.
function Side.for_tests(side: any, name: string, more: { [string]: (any) -> any })
	local try = Instance.new("BindableFunction")
	function more.cost()
		local c = side.cost
		side.cost = { n = 0, sum = 0, worst = 0, lines = 0 }
		return { steps = c.n, ms = c.sum / math.max(1, c.n), worst = c.worst, lines = c.lines / math.max(1, c.n), writes = side.writes, now = side.now, rows = #side.order, guesses = side.guesses }
	end
	function more.stopped()
		local out = {}
		for _, s in side.stopped do table.insert(out, `{s.what}: {s.why}`) end
		return out
	end
	function more.ahead()
		local out = {}
		for row in side.ahead do out[row.inst.Name] = true end
		return out
	end
	try.OnInvoke = function(what: string, a: any) return if more[what] then more[what](a) else nil end
	try.Name, try.Parent = name, script.Parent
end
--- With new code a value can have another place: a player keeps it now, `seen: "all"` came or went, or no device gets it any more.
local function carry_kept(row: any, was: any, raw: { any })
	for i, key in row.kind.keys do
		local hides, has = row.kind.where[i] == "hide", row.kind.access[i].read(row, i)
		if (key.saved == 0 and not hides) or (has ~= nil and has ~= "") then continue end
		for n, old in was.keys do if old.name == key.name and raw[n] ~= nil then row.kind.access[i].write(row, raw[n], i) end end
		if hides and row.on and row.on:GetAttribute(key.name) ~= nil then row.on:SetAttribute(key.name, nil) end
	end
end
--- New code between two steps: new tables from the same instances. Nothing else is carried over, because nothing else exists.
function Side.swap(side: any, made: any)
	side:learn(made)
	table.clear(side.stopped)
	table.clear(side.told)
	table.clear(side.counted)
	for _, row in table.clone(side.order) do
		if not side.kinds[row.tag] then side:leave(row.inst); continue end
		local was, raw = row.kind, row.raw
		row.kind, row.raw, row.child, row.missed, row.waits, row.heard, row.later, row.seen = side.kinds[row.tag], {}, {}, {}, {}, {}, nil, nil
		if side.server and row.kind.hides and not row.hide then row.hide = hide_of(side, row.id); listen(row, row.hide) end
		listen_long(side, row)
		-- the new code may ask for lines, and the old one did not
		side:hold(row, row.model)
		if side.server then carry_kept(row, was, raw) end
	end
	table.clear(side.late)
	side:anew()
	if side.server then for _, row in side.order do side:settle(row) end end
end

return Side
