--!strict
-- Carries what the saves of a game want to Roblox's data store, and the answers back. Server only. Whose turn it is, what may
-- be written and what a player reads meanwhile is decided in place/vault.blood; here is only the way there. Nothing in this
-- file yields except `close`: every call to the store runs in a thread of its own, and its answer waits for the next `step`.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Settings = require(script.Parent.Settings)

--- The data store with the saves of the players, and the one that a test in Studio may write to.
local PLAYERS, TESTS = "Players", "PlayersInStudio"

--- After so many seconds without an answer the same errand is sent once more, beside the first. It cannot count twice.
local PATIENCE = 30
--- Roblox gives a server that closes 30 seconds.
local CLOSING = 25
local STATES = { [0] = "coming", "open", "here", "going", "away", "off" }

type Val = { tag: string, value: any }
type Errand = { user: number, visit: string, no: number, want: string }
type Table = { [string]: any }
--- Does one call to a store: `change` gets what stands there, and gives what is to stand there, or nil for no change.
type Update = (key: string, change: (old: any) -> (Table?, { number }?)) -> ()

-- ------------------------------------------------------------ values, as the store holds them

-- Numbers, texts and flags as they are. A place, a list and "nothing" inside a list are tables with one name in them, for
-- JSON knows none of them.
local function plain(v: Val): any
	if v.tag == "Spot" then
		return { spot = { v.value.X, v.value.Y, v.value.Z } }
	elseif v.tag == "Rows" then
		local rows = {}
		for i, row in v.value do
			rows[i] = {}
			for k, one in row do rows[i][k] = plain(one) end
		end
		return { rows = rows }
	elseif v.tag == "Unset" then
		return { none = true }
	end
	return v.value
end
local function val(x: any): Val
	if type(x) == "number" then return { tag = "Num", value = x } end
	if type(x) == "string" then return { tag = "Text", value = x } end
	if type(x) == "boolean" then return { tag = "Flag", value = x } end
	if type(x) == "table" and type(x.spot) == "table" then return { tag = "Spot", value = Vector3.new(x.spot[1], x.spot[2], x.spot[3]) } end
	if type(x) == "table" and type(x.rows) == "table" then
		local rows = {}
		for i, row in x.rows do
			rows[i] = {}
			for k, one in row do rows[i][k] = val(one) end
		end
		return { tag = "Rows", value = rows }
	end
	return { tag = "Unset", value = nil }
end
--- The store refuses a whole save for one such value, again and again.
local function refused(v: Val): boolean
	if v.tag == "Num" then return v.value ~= v.value or math.abs(v.value) == math.huge end
	return v.tag == "Text" and utf8.len(v.value) == nil
end
--- What stands in the store, as the list that vault.blood reads. In order of the names, for a table has none.
local function listed(old: any): { { any } }
	if old == nil then return {} end
	-- not written by us: vault.blood leaves alone what holds an `Unset`
	if type(old) ~= "table" then return { { "?", { tag = "Unset" } } } end
	local out = {}
	for name, x in old do table.insert(out, { tostring(name), val(x) }) end
	table.sort(out, function(a, b) return a[1] < b[1] end)
	return out
end

-- ------------------------------------------------------------ the two stores

local function real(name: string): Update
	local store: DataStore? = nil
	return function(key, change)
		local s = store or DataStoreService:GetDataStore(name)
		store = s
		s:UpdateAsync(key, change :: any)
	end
end
--- A store in memory with the same protocol. `trouble` holds what goes wrong with the next calls, one word for each:
--- "fails" writes nothing and says so, "lies" writes and says it failed, "slow" takes eight seconds.
local function in_memory(shelf: { [string]: string }, trouble: { string }): Update
	return function(key, change)
		local what = table.remove(trouble, 1)
		task.wait(if what == "slow" then 8 else 0.3)
		if what == "fails" then error("made up: the store does not answer") end
		local new = change(if shelf[key] then HttpService:JSONDecode(shelf[key]) else nil)
		if new then shelf[key] = HttpService:JSONEncode(new) end
		if what == "lies" then error("made up: written, but the answer was lost") end
	end
end

-- ------------------------------------------------------------ the saves of one server

local Saves = {}
Saves.__index = Saves

--- The world's clock. What `started` says has to come from the same one.
function Saves.wall(): number return DateTime.now().UnixTimestampMillis / 1000 end

--- `code`: the printed border.blood. `studio`: nothing goes to the data store of the players. All of it stays in the memory of
--- this server or, with the setting `RealSaves`, goes to a store for tests.
function Saves.new(code: any, studio: boolean)
	local name = HttpService:GenerateGUID(false)
	local self = setmetatable({
		code = code,
		-- twelve of its letters are still no other server's
		name = string.sub((string.gsub(name, "-", "")), 1, 12),
		vault = code.new_saves(name),
		users = {} :: { [number]: boolean },
		sent = {} :: { [number]: number },
		answers = {} :: { { any } },
		said = {} :: { [number]: string },
		shelves = {} :: { [string]: string },
		trouble = {} :: { string },
		update = nil :: any,
	}, Saves)
	if not studio then
		self.update = real(PLAYERS)
	elseif Settings.get("RealSaves") then
		self.update = real(TESTS)
		print(`Saves go to the data store "{TESTS}": this is Studio, with RealSaves on. The saves of your players are in another one.`)
		print(`It needs "Enable Studio Access to API Services", in Studio under File, Experience Settings, Security.`)
	else
		self.update = in_memory(self.shelves, self.trouble)
		print("Saves stay in the memory of this server: this is Studio. Nothing goes to the data store.")
	end
	return self
end
export type Saves = typeof(Saves.new(nil, true))

--- New code in a running game: what is open stays open.
function Saves.learn(self: Saves, code: any) self.code = code end

local function carry(self: Saves, e: Errand)
	local before = self.sent[e.no]
	if before and os.clock() - before < PATIENCE then return end
	self.sent[e.no] = os.clock()
	local key, code = `User_{e.user}`, self.code
	task.spawn(function()
		local says: any = nil
		-- Roblox calls this again when somebody else wrote in between; what the last call said counts.
		local fine, why = pcall(self.update, key, function(old: any)
			local next_and_says = code.in_store(listed(old), e, Saves.wall())
			says = next_and_says[2]
			local new: { { any } }? = next_and_says[1]
			if not new then return nil end
			local out: Table = {}
			for _, one in new do
				if refused(one[2]) then
					warn(`{key}: "{one[1]}" holds something that no data store takes; what stood there before stays`)
					out[one[1]] = if type(old) == "table" then old[one[1]] else nil
				else
					out[one[1]] = plain(one[2])
				end
			end
			return out, { e.user }
		end)
		if not fine and self.said[e.user] ~= tostring(why) then
			self.said[e.user] = tostring(why)
			warn(`{key}: the data store did not answer, and is asked again. {why}`)
		end
		self.sent[e.no] = nil
		table.insert(self.answers, { e.no, if fine and says then says else code.no_answer() })
	end)
end

--- Once in every step of the server, after the rules. `now`: the game's time; `started`: what the world's clock said when
--- that was at 0.
function Saves.step(self: Saves, world: any, now: number, started: number)
	local came = self.answers
	self.answers = {}
	for _, one in came do self.code.heard(self.vault, one[1], one[2], now) end
	for _, e in self.code.errands(self.vault, world, now, started) do carry(self, e) end
end

function Saves.came(self: Saves, user: number)
	self.users[user] = true
	self.code.came(self.vault, user)
end
--- Before their row is taken out of the tables: it holds what is written.
function Saves.left(self: Saves, world: any, user: number, started: number)
	self.users[user] = nil
	self.code.went(self.vault, world, user, started)
end

--- "coming": wait. "open": put `values` on the player, take their row in and ask `stands`. "here": they play. "going": the
--- last write is on its way. "away": they cannot play here, and `words` says why. "off": all is written, and they wait to be taken to another place.
function Saves.state(self: Saves, user: number): string return STATES[self.code.stay(self.vault, user)] end
--- What somebody reads who is not in the game yet.
function Saves.words(self: Saves, user: number): string return self.code.words(self.vault, user) end
--- What they come in with: their save, and where it says nothing, `starter`. One value for each key of the kind `Player`.
function Saves.values(self: Saves, user: number, starter: { Val }, started: number): { Val }
	return self.code.first_vals(self.vault, user, starter, started)
end
--- Whether the tables now hold what their save says. If not, take the row out: nothing will be written for them.
function Saves.stands(self: Saves, world: any, user: number): boolean return self.code.stands(self.vault, world, user) end

--- For `BindToClose`. Waits until everything is written, but not longer than Roblox does.
function Saves.close(self: Saves, world: any, now: number, started: number)
	local from = os.clock()
	for user in table.clone(self.users) do self:left(world, user, started) end
	repeat
		self:step(world, now + os.clock() - from, started)
		task.wait()
	until self.code.quiet(self.vault) or os.clock() - from > CLOSING
end

--- For tests: what lies on the shelf of the store in memory.
function Saves.shelf(self: Saves, user: number): Table?
	local text = self.shelves[`User_{user}`]
	return if text then HttpService:JSONDecode(text) else nil
end

return Saves
