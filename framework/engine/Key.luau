--!strict
-- How one value is read from an instance and written to it: `Health`, `:Position`, `Prompt:ActionText`.
local Players = game:GetService("Players")

--- `raw`: what the instance held when this side last looked or wrote, by the number of the key. `on`: where the attributes
--- stand; for a player that is the root part of their figure, because only there a device may work them out ahead. `box`: where
--- a player keeps what nobody else gets. `hide`: where the server keeps what no device gets, and on a device the copy of a pack that is open for
--- its player.
export type Row = {
	inst: any, tag: string, id: number, path: string, of: number, kind: any, on: any, box: any, hide: any, part: any, raw: { any }, home: { [string]: any },
	child: { [number]: any }, missed: { [number]: number }, waits: { [number]: number }, later: { [number]: any }?, away: { any }?,
	fresh: boolean, single: boolean, anchored: boolean?, seen: any, ears: { any }, things: { [any]: number },
}
--- `later`: it may not be written inside a step of the simulation.
export type Access = { read: (any, number) -> any, write: (any, any, number) -> (), later: boolean }

--- `inside`: a step is running. Then nobody looks for a child; that is done between the steps.
local Key = { inside = false }

local UNSET = { tag = "Unset" }
Key.UNSET = UNSET
--- A value as the game's code knows it, and back.
function Key.val(v: any): any
	local kind = typeof(v)
	if kind == "number" then return { tag = "Num", value = v }
	elseif kind == "boolean" then return { tag = "Flag", value = v }
	elseif kind == "string" then return { tag = "Text", value = v }
	elseif kind == "Vector3" then return { tag = "Spot", value = v } end
	return UNSET
end
function Key.plain(v: any): any return if v.tag == "Unset" then nil else v.value end

--- The number the game knows a player by: the UserId. The test players of Studio have negative ones, and those count from here on.
local TEST_PLAYERS = 1e12
function Key.user(player: any): number return if player.UserId > 0 then player.UserId else TEST_PLAYERS - player.UserId end
--- A number that no player has.
Key.NOBODY = TEST_PLAYERS - 1
local function player_of(user: number): any
	return Players:GetPlayerByUserId(if user >= TEST_PLAYERS then TEST_PLAYERS - user else user)
end

--- The child with this name and class, wherever it stands inside the thing, but not inside another thing that is in it. What
--- belongs to a player is in their figure, and for a while after a death they have none.
local function child_of(row: any, i: number, name: string, class: string): any
	local had, whole = row.child[i], if row.tag == "Player" then row.inst.Character else row.inst
	if had and had.Parent and (whole == row.inst or whole and had:IsDescendantOf(whole)) then return had end
	row.child[i] = nil
	if name == "" then return row.inst end
	if Key.inside or not whole or (row.missed[i] or 0) > os.clock() then return nil end
	for _, d in whole:GetDescendants() do
		if d.Name ~= name or not (class == "" or d:IsA(class)) then continue end
		local at = d.Parent
		while at ~= whole and not (row.things and row.things[at]) do at = at.Parent end
		if at == whole then row.child[i] = d; return d end
	end
	row.missed[i] = os.clock() + 1
	return nil
end
Key.child_of = child_of

--- A list on a screen. The first thing to see in its frame is the card that somebody laid out in Studio: it is put out of
--- sight and copied, one copy for each row.
local function cards(name: string, card: { any }): Access
	local parts = {}
	for n, k in card do parts[n] = Key.access(k, n, "on", true) end
	return {
		later = true, read = function() return nil end,
		write = function(row, all, i)
			local frame = child_of(row, i, name, "GuiObject")
			if not frame then return end
			row.boards = row.boards or {}
			local b = row.boards[frame]
			if not b then
				b = { card = frame:FindFirstChildWhichIsA("GuiObject"), shown = {} }
				if not b.card then return end
				b.card.Visible, row.boards[frame] = false, b
			end
			for n, vals in all do
				local one = b.shown[n]
				if not one then
					local copy = b.card:Clone()
					copy.Name, copy.LayoutOrder, copy.Visible, copy.Parent = `{b.card.Name}{n}`, n, true, frame
					one = { inst = copy, raw = {}, child = {}, missed = {} }
					b.shown[n], row.changed = one, true
				end
				for k, val in vals do
					local v = Key.plain(val)
					if v ~= nil and v ~= one.raw[k] then one.raw[k] = v; parts[k].write(one, v, k) end
				end
			end
			for n = #b.shown, #all + 1, -1 do b.shown[n].inst:Destroy(); b.shown[n], row.changed = nil, true end
		end,
	}
end

--- `where`: which instance of the row holds it, `on`, `inst`, `box` or `hide`. `now`: Roblox lets a step write it.
function Key.access(key: any, _i: number, where: string, now: boolean): Access
	local name: string, nothing = key.name, function() end
	local child, prop = string.match(name, "^(.-):(.+)$")
	if key.long then
		-- A text of more than 50 letters does not arrive in an attribute. It stands in a `StringValue` with the name of the key.
		return {
			later = false,
			read = function(row) local c = row[where] and row[where]:FindFirstChild(name); return c and c.Value end,
			write = function(row, v) local c = row[where] and row[where]:FindFirstChild(name); if c then c.Value = v end end,
		}
	elseif not prop then
		return {
			later = false,
			read = function(row) return row[where] and row[where]:GetAttribute(name) end,
			write = function(row, v) if row[where] then row[where]:SetAttribute(name, v) end end,
		}
	elseif name == ":Position" then return { later = false, read = function(row) return row.part and row.part.Position end, write = nothing }
	elseif name == ":LookVector" then return { later = false, read = function(row) return row.part and row.part.CFrame.LookVector end, write = nothing }
	elseif name == ":AssemblyLinearVelocity" then return { later = false, read = function(row) return row.part and row.part.AssemblyLinearVelocity end, write = nothing }
	elseif name == ":UserId" then return { later = false, read = function(row) return Key.user(row.inst) end, write = nothing }
	elseif prop == "Cards" then return cards(child :: string, key.card)
	elseif string.sub(prop, 1, 1) == "@" then
		local at = string.sub(prop, 2)
		return {
			later = true,
			read = function(row, i) local c = child_of(row, i, child :: string, ""); return c and c:GetAttribute(at) end,
			write = function(row, v, i) local c = child_of(row, i, child :: string, ""); if c then c:SetAttribute(at, v) end end,
		}
	elseif prop == "Occupant" then
		return {
			later = true,
			read = function(row, i)
				local seat = child_of(row, i, child :: string, "Seat")
				local human = seat and seat.Occupant
				local player = human and Players:GetPlayerFromCharacter(human.Parent)
				return if player then Key.user(player) else 0
			end,
			write = function(row, user, i)
				local seat = child_of(row, i, child :: string, "Seat")
				if not seat then return end
				local player = user ~= 0 and player_of(user)
				local human = player and player.Character and player.Character:FindFirstChildOfClass("Humanoid")
				if human then seat:Sit(human) elseif seat.Occupant then seat.Occupant.Sit = false end
			end,
		}
	end
	return {
		later = not now,
		read = function(row, i) local c = child_of(row, i, child :: string, key.class); return c and c[prop] end,
		write = function(row, v, i) local c = child_of(row, i, child :: string, key.class); if c then c[prop] = v end end,
	}
end

return Key
