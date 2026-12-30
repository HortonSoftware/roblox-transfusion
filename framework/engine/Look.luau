--!strict
-- What one player sees and hears, once a frame, after everything else: the screens, the words while they wait, the buttons and
-- prompts that say why they are grey, the cues of what changed, and the camera of a film. It reads what the last step left and
-- writes only to this player's own screen, camera and copies of cues, so nothing in here can change the game.
local ContentProvider = game:GetService("ContentProvider")
local Prompts = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Key = require(script.Parent.Key)

--- As in place/cell.blood: two moments nearer than this are one and the same, moved a little by a rollback.
local SAME_MOMENT, NEVER = 0.3, -1e9
--- What stands lower than this was put away, and nothing is heard or seen there.
local FAR_BELOW = -300
--- A sound that never says that it is over goes after this many seconds.
local LONGEST = 30

local Look = {}
Look.__index = Look

--- `side`: this player's device. `ask`: sends what a button asks for on its way.
function Look.new(side: any, ask: (string) -> ()): any
	local look: any = setmetatable({
		side = side, ask = ask, gui = side.me:WaitForChild("PlayerGui"), kinds = {}, rows = {}, nothing = {},
		buttons = {}, order = {}, turn = 0, scan = true, prompts = {}, last = nil, words = nil,
	}, Look)
	look.gui.DescendantAdded:Connect(function(d) if d:IsA("GuiButton") then look.scan = true end end)
	look.gui.DescendantRemoving:Connect(function(d) if d:IsA("GuiButton") then look.scan = true end end)
	Prompts.PromptShown:Connect(function(p)
		look.prompts[p] = look.prompts[p] or {}
		look.prompts[p].hidden = nil
	end)
	Prompts.PromptHidden:Connect(function(p) if look.prompts[p] then look.prompts[p].hidden = true end end)
	look:learn()
	-- So that the first roar is heard when it happens and not when it has been loaded. The modules are required here, for one may do something
	-- all the time.
	task.spawn(function()
		local all = ReplicatedStorage:WaitForChild("Cues", 20)
		if not all then return end
		for _, it in all:GetDescendants() do if it:IsA("ModuleScript") then task.spawn(pcall, require, it) end end
		pcall(ContentProvider.PreloadAsync, ContentProvider, { all })
	end)
	return look
end

--- Also after new code: everything is written once more, and the cards of a list are made anew.
function Look.learn(look: any)
	for _, row in look.rows do
		for _, b in row.boards or {} do
			for _, one in b.shown do one.inst:Destroy() end
			b.card.Visible = true
		end
	end
	table.clear(look.rows)
	table.clear(look.kinds)
	table.clear(look.nothing)
	look.last = nil
	for _, k in look.side.code.screen_kinds() do
		local kind = { access = {}, child = {}, class = {} }
		for i, key in k.keys do
			local child, prop = string.match(key.name, "^(.*):(.+)$")
			kind.access[i], kind.child[i] = Key.access(key, i, "on", true), child or ""
			kind.class[i] = if prop == "Cards" then "GuiObject" elseif prop and string.sub(prop, 1, 1) == "@" then "" else key.class
		end
		look.kinds[k.tag] = kind
	end
	-- An ask with nothing it could be about: its button is not there at all. All other reasons are for the player to read.
	for _, words in { "Not now", "Nothing to skip" } do look.nothing[words] = true end
	for tag in look.side.kinds do look.nothing[`You have no {string.lower(tag)}`] = true end
	local scene = look.side.kinds.Scene
	look.shot, look.lookers = nil, nil
	for i, key in if scene then scene.keys else {} do
		if key.name == "Shot" then look.shot = i elseif key.name == "Lookers" then look.lookers = i end
	end
end

-- ------------------------------------------------------------ screens

--- The screen with this name, as it stands on this player's display now. Roblox copies it anew when they come back to life.
local function screen_of(look: any, tag: string): any
	local row = look.rows[tag]
	if row and row.inst.Parent then return row end
	local inst = look.gui:FindFirstChild(tag)
	if not inst then return nil end
	row = { inst = inst, on = inst, raw = {}, to = {}, child = {}, missed = {} }
	look.rows[tag] = row
	return row
end
local function screens(look: any, step: any)
	local side = look.side
	for _, rec in side.code.screens(side.world, Key.user(side.me), step, side.stopped) do
		local kind, row = look.kinds[rec.tag], screen_of(look, rec.tag)
		if not row then continue end
		if row.was ~= nil then row.inst.Enabled, row.was = row.was, nil end
		for i, val in rec.vals do
			local v = Key.plain(val)
			if v == nil then continue end
			local at = Key.child_of(row, i, kind.child[i], kind.class[i])
			if not at then side:say(`the screen {rec.tag} has no {if kind.class[i] == "" then "child" else kind.class[i]} "{kind.child[i]}"`); continue end
			if v == row.raw[i] and at == row.to[i] then continue end
			row.raw[i], row.to[i] = v, at
			kind.access[i].write(row, v, i)
		end
	end
end
--- While they are not in the game, they see why instead of the screens.
local function wait_words(look: any, words: string?)
	if not words then
		if look.words then look.words = nil; look.card:Destroy() end
		return
	end
	for tag in look.kinds do
		local row = screen_of(look, tag)
		if row and row.was == nil then row.was, row.inst.Enabled = row.inst.Enabled, false end
	end
	if words == look.words then return end
	if not look.words then
		local card, text, edge = Instance.new("ScreenGui"), Instance.new("TextLabel"), Instance.new("UIStroke")
		card.Name, card.ResetOnSpawn, card.DisplayOrder, card.IgnoreGuiInset = "Waiting", false, 100, true
		text.Size, text.BackgroundTransparency, text.TextWrapped = UDim2.fromScale(1, 1), 1, true
		text.TextSize, text.TextColor3, text.FontFace = 26, Color3.new(1, 1, 1), Font.fromEnum(Enum.Font.BuilderSansMedium)
		edge.Thickness, edge.Transparency, edge.Parent, text.Parent, card.Parent = 2, 0.4, text, card, look.gui
		look.card, look.text = card, text
	end
	look.words, look.text.Text = words, words
end

-- ------------------------------------------------------------ why something is grey

--- Puts the reason where the caption stands, and the caption back when there is none. What somebody else writes there
--- meanwhile is the new caption.
local function reason(on: any, prop: string, had: any, why: string?)
	if had.put == nil or on[prop] ~= had.put then had.caption = on[prop] end
	local want = why or had.caption
	if on[prop] ~= want then on[prop] = want end
	had.put = why
end
--- A button that says no is mostly seen through.
local function fade(b: any, had: any, no: boolean)
	if no == (had.solid ~= nil) then return end
	local prop = if b:IsA("ImageButton") then "ImageTransparency" else "BackgroundTransparency"
	if no then had.solid = b[prop]; b[prop] = 1 - (1 - had.solid) * 0.35 else b[prop], had.solid = had.solid, nil end
end
local function find_buttons(look: any)
	look.scan = false
	table.clear(look.order)
	for _, d in look.gui:GetDescendants() do
		if not d:IsA("GuiButton") then continue end
		table.insert(look.order, d)
		if look.buttons[d] then continue end
		look.buttons[d] = {}
		d.Activated:Connect(function()
			local name = d:GetAttribute("Asks")
			if name and name ~= "" then look.ask(name) end
		end)
	end
	for d in look.buttons do if not d:IsDescendantOf(look.gui) then look.buttons[d] = nil end end
end
local function why_of(look: any, hand: any, used: number, name: string, step: any): string
	local side, one = look.side, table.clone(hand)
	one.used = used
	return side.code.why(side.world, one, name, step, side.stopped)
end
--- One button in a frame, the next one in the next: each has an answer several times a second.
local function buttons(look: any, hand: any, step: any)
	if look.scan then find_buttons(look) end
	for _ = 1, #look.order do
		look.turn = look.turn % #look.order + 1
		local b = look.order[look.turn]
		local name = b:GetAttribute("Asks")
		if not name or name == "" then continue end
		local why, had = why_of(look, hand, 0, name, step), look.buttons[b]
		local gone = look.nothing[why] == true
		if gone then
			if b.Visible then b.Visible, had.hid = false, true end
		elseif had.hid then b.Visible, had.hid = true, nil end
		local says = if why == "" or gone then nil else why
		if b:IsA("TextButton") then reason(b, "Text", had, says) end
		b.Interactable = says == nil
		fade(b, had, says ~= nil)
		b:SetAttribute("Why", says)
		return
	end
end
--- The prompts that are to be seen, usually none or one. One that is out of sight gets its caption back: when it comes into sight
--- again, the reason may be gone.
local function prompts(look: any, hand: any, step: any)
	for p, had in look.prompts do
		if had.hidden then
			reason(p, "ObjectText", had, nil)
			look.prompts[p] = nil
			continue
		end
		for _, one in look.side.prompts do
			if one[3] ~= p then continue end
			local why = why_of(look, hand, one[1], one[2], step)
			reason(p, "ObjectText", had, if why == "" then nil else why)
		end
	end
end

-- ------------------------------------------------------------ cues

--- Where sounds go: this player's speakers, and the ears on their camera, unless the place has its own.
local function speakers(look: any): any
	if look.out and look.out.Parent then return look.out end
	local out = SoundService:FindFirstChildWhichIsA("AudioDeviceOutput", true) or Instance.new("AudioDeviceOutput")
	if not out.Parent then out.Parent = SoundService end
	look.out = out
	local camera, figure = workspace.CurrentCamera, look.side.me.Character
	if not (camera:FindFirstChildWhichIsA("AudioListener", true) or figure and figure:FindFirstChildWhichIsA("AudioListener", true)) then
		local ears, wire = Instance.new("AudioListener"), Instance.new("Wire")
		ears.Parent = camera
		wire.SourceInstance, wire.TargetInstance, wire.Parent = ears, out, ears
	end
	return out
end
--- Plays a cue at a thing: `AudioPlayer` and `ParticleEmitter` as they are, a `ModuleScript` is a function of the thing and
--- the text beside the moment, and a `Folder` is all that is in it. An `AudioEmitter` in an `AudioPlayer` says how far it carries,
--- and the attribute `Varies` of the `AudioPlayer` how much higher or lower it may be each time: 0.1 is a tenth.
local function play(look: any, cue: any, row: any, text: string)
	if cue:IsA("Folder") then for _, c in cue:GetChildren() do play(look, c, row, text) end return end
	if cue:IsA("ModuleScript") then
		task.spawn(function()
			local ok, why = pcall(function() (require(cue) :: any)(row.inst, text) end)
			if not ok then look.side:say(`the cue {cue:GetFullName()}: {why}`) end
		end)
		return
	end
	-- On the thing itself while it is here, so that it moves along; else where it was last seen.
	local at = row.seen.at
	local spot
	if at then
		local part = row.part
		spot = Instance.new("Attachment")
		spot.Name = "Cue"
		if part and part.Position.Y > FAR_BELOW then spot.Parent = part else spot.Parent = workspace.Terrain; spot.WorldPosition = at end
	else
		-- A thing without a place is heard everywhere.
		spot = Instance.new("Folder")
		spot.Name, spot.Parent = "Cue", SoundService
	end
	local function over() spot:Destroy() end
	local one = cue:Clone()
	if one:IsA("AudioPlayer") then
		local out, wire = speakers(look), one:FindFirstChildOfClass("Wire") or Instance.new("Wire")
		local to = out
		if at then to = one:FindFirstChildOfClass("AudioEmitter") or Instance.new("AudioEmitter"); to.Parent = spot end
		one.Parent = spot
		wire.SourceInstance, wire.TargetInstance, wire.Parent = one, to, one
		one.PlaybackSpeed *= 1 + (one:GetAttribute("Varies") or 0) * (2 * math.random() - 1)
		one.Ended:Connect(over)
		one:Play()
		task.delay(LONGEST, over)
	elseif one:IsA("ParticleEmitter") then
		one.Enabled, one.Parent = false, spot
		task.defer(one.Emit, one, one:GetAttribute("Count") or 20)
		task.delay(one.Lifetime.Max + 0.5, over)
	else
		over()
		look.side:say(`the cue {cue:GetFullName()} is a {cue.ClassName}. It can be an AudioPlayer, a ParticleEmitter, a ModuleScript that returns a function, or a Folder of these.`)
	end
end
--- A cue is due when its moment is later than the last one that was played, or its state is a new one. A rollback can take a
--- moment back for a few steps, or move it a little; it is not played again. What a thing brings along when it comes is old.
local function cues(look: any)
	local all = ReplicatedStorage:FindFirstChild("Cues")
	for _, row in look.side.order do
		local kind, raw = row.kind, row.raw
		if #kind.cues == 0 then continue end
		local seen, p = row.seen, kind.at
		local fresh = seen == nil
		if not seen then seen = { played = {}, state = {} }; row.seen = seen end
		if p > 0 and raw[p] and raw[p].Y > FAR_BELOW then seen.at = raw[p] end
		for _, i in kind.cues do
			local new, state = raw[i] or NEVER, raw[i - 1]
			if fresh then seen.played[i], seen.state[i] = new, state; continue end
			local played, by_state = seen.played[i], kind.keys[i].cue == "="
			if new < played or not (new - played >= SAME_MOMENT or (by_state and state ~= seen.state[i])) then continue end
			seen.played[i], seen.state[i] = new, state
			local of = all and all:FindFirstChild(row.tag)
			local cue = of and of:FindFirstChild(if by_state then tostring(state) else kind.keys[i].cue)
			if cue then play(look, cue, row, if type(state) == "string" then state else "") end
		end
	end
end

-- ------------------------------------------------------------ films

--- The camera stands where the shot says as long as this player looks on, and goes back to them after it.
local function film(look: any)
	if not look.shot then return end
	local me, shot = string.format(" %d ", Key.user(look.side.me)), ""
	for _, row in look.side.order do
		if row.tag ~= "Scene" then continue end
		local name, who = row.raw[look.shot], row.raw[look.lookers]
		if name and name ~= "" and who and string.find(` {who} `, me, 1, true) then shot = name; break end
	end
	local camera, all = workspace.CurrentCamera, workspace:FindFirstChild("Shots")
	local place = if shot ~= "" and all then all:GetAttribute(shot) else nil
	if place then
		look.filming = look.filming or camera.CFrame
		camera.CameraType, camera.CFrame = Enum.CameraType.Scriptable, place
	elseif look.filming then
		camera.CameraType, camera.CFrame = Enum.CameraType.Custom, look.filming
		look.filming = nil
	end
end

-- ------------------------------------------------------------ a frame

--- `step`: the last one that this side did; nil before the first. A mistake in one part leaves the others alone.
function Look.frame(look: any, step: any)
	local side = look.side
	local function try(f: (...any) -> (), ...)
		local ok, why = pcall(f, ...)
		if not ok then side:say(tostring(why)) end
	end
	local hand = step and step.hands.all[1]
	try(wait_words, look, if hand then nil else side.me:GetAttribute("Waiting") or "")
	if hand then
		if step.now ~= look.last then look.last = step.now; try(screens, look, step) end
		try(buttons, look, hand, step)
		try(prompts, look, hand, step)
	end
	try(cues, look)
	try(film, look)
end

return Look
