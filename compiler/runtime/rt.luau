--!strict
--!optimize 2
-- What compiled Blood needs and Luau does not have. Written by hand; everything else is generated.

local rt = {}

--- A float as Blood writes it: `90.0`, `0.1`, `1e16`, `1e-7`, `NaN`.
function rt.f64(x: number): string
	if x ~= x then
		return "NaN"
	elseif x == math.huge then
		return "inf"
	elseif x == -math.huge then
		return "-inf"
	end
	local size = math.abs(x)
	if size == 0 or (size >= 1e-4 and size < 1e16) then
		return if x % 1 == 0 then tostring(x) .. ".0" else tostring(x)
	end
	local sign = if x < 0 then "-" else ""
	local digits, power = string.match(tostring(size), "^([%d%.]+)e([+-]%d+)$")
	if digits then
		return `{sign}{digits}e{tonumber(power)}`
	end
	-- Luau writes 1e16 to 1e20 out in full and 0.00001 without an exponent.
	local whole = string.match(tostring(size), "^(%d+)$")
	if whole then
		local kept = string.gsub(whole, "0+$", "")
		return `{sign}{string.sub(kept, 1, 1)}{if #kept > 1 then "." .. string.sub(kept, 2) else ""}e{#whole - 1}`
	end
	local zeros, rest = string.match(tostring(size), "^0%.(0*)(%d+)$")
	assert(zeros and rest)
	return `{sign}{string.sub(rest, 1, 1)}{if #rest > 1 then "." .. string.sub(rest, 2) else ""}e-{#zeros + 1}`
end

--- What a native build does when a check fails: stop, and say which check.
function rt.trap(kind: string): never
	error(`trap: {kind}`, 2)
end

-- Text goes out in whole lines here: a script's only way to write is `print`.
local pending = ""

--- Writes text, or the bytes of one, holding back an unfinished line until its end comes. Never fails.
function rt.write(text: string | { number }): nil
	if type(text) == "table" then
		for i = 1, #text, 4096 do
			pending ..= string.char(table.unpack(text, i, math.min(i + 4095, #text)))
		end
	else
		pending ..= text
	end
	local start = 1
	while true do
		local stop = string.find(pending, "\n", start, true)
		if not stop then
			break
		end
		print(string.sub(pending, start, stop - 1))
		start = stop + 1
	end
	pending = string.sub(pending, start)
	return nil
end

--- A copy that shares nothing with the original.
function rt.copy<T>(value: T): T
	if type(value) ~= "table" then
		return value :: any
	end
	local out: any = table.clone(value :: any)
	for key, inner in out do
		if type(inner) == "table" then
			out[key] = rt.copy(inner)
		end
	end
	return out
end

local function misfit(x: number): never
	-- Only a division by zero leaves the finite numbers.
	error(if x ~= x or x == math.huge or x == -math.huge then "trap: division_by_zero" else "trap: integer_overflow", 3)
end

--- A float turned into a whole number: cut toward zero, held inside the type's range, NaN is 0. What is past 2^53 then stops, as
--- every whole number there does.
function rt.whole(x: number, low: number, high: number): number
	if x ~= x then
		return 0
	end
	local cut = if x < 0 then math.ceil(x) + 0 else math.floor(x) + 0
	local held = if cut < low then low elseif cut >= high then high - 1 else cut
	if held > 0x1FFFFFFFFFFFFF or held < -0x1FFFFFFFFFFFFF then
		return misfit(held)
	end
	return held
end

--- A whole number cut to fewer bits, as a conversion to a signed type does it.
local function wrap(x: number, size: number): number
	local low = x % size
	return if low >= size / 2 then low - size else low
end

function rt.wrap_i8(x: number): number
	return wrap(x, 0x100)
end

function rt.wrap_i16(x: number): number
	return wrap(x, 0x10000)
end

function rt.wrap_i32(x: number): number
	return wrap(x, 0x100000000)
end

--- Nothing past 2^53 is exact here, so nothing that fits needs cutting.
function rt.wrap_i64(x: number): number
	return x
end

--- A number with a sign as a u64. Blood turns -1 into 2^64 - 1, which a double cannot hold.
function rt.wide(x: number): number
	if x < 0 then
		error("a negative number turned into a u64: the answer is past 2^53, where Luau is not exact", 2)
	end
	return x
end

--- A whole number that has to fit, or the program stops: `u32(a + b)`.
function rt.u32(x: number): number
	if x >= 0 and x <= 0xFFFFFFFF then
		return x
	end
	return misfit(x)
end

function rt.u8(x: number): number
	if x >= 0 and x <= 0xFF then
		return x
	end
	return misfit(x)
end

function rt.u16(x: number): number
	if x >= 0 and x <= 0xFFFF then
		return x
	end
	return misfit(x)
end

-- Adding 0 turns the -0 that `0 * -5` gives here into 0.
function rt.i8(x: number): number
	if x >= -0x80 and x <= 0x7F then
		return x + 0
	end
	return misfit(x)
end

function rt.i16(x: number): number
	if x >= -0x8000 and x <= 0x7FFF then
		return x + 0
	end
	return misfit(x)
end

--- 2^53 is where whole numbers stop being exact here. A native build goes on to 2^64.
function rt.u64(x: number): number
	if x >= 0 and x <= 0x1FFFFFFFFFFFFF then
		return x
	end
	return misfit(x)
end

function rt.i32(x: number): number
	if x >= -0x80000000 and x <= 0x7FFFFFFF then
		return x + 0
	end
	return misfit(x)
end

function rt.i64(x: number): number
	if x >= -0x1FFFFFFFFFFFFF and x <= 0x1FFFFFFFFFFFFF then
		return x + 0
	end
	return misfit(x)
end

--- Division of signed whole numbers cuts toward zero; Luau's `//` rounds down.
function rt.div(a: number, b: number): number
	local q = a / b
	return if q < 0 then math.ceil(q) + 0 else math.floor(q) + 0
end

--- How far to shift: by the whole width of the number or more stops the program.
function rt.shift(by: number, width: number): number
	if by >= 0 and by < width then
		return by
	end
	error("trap: shift_out_of_bounds", 2)
end

-- Bits of a u64, as far as Luau's numbers reach: two halves of 32 bits.
local HALF = 0x100000000

function rt.band64(a: number, b: number): number
	return bit32.band(a // HALF, b // HALF) * HALF + bit32.band(a % HALF, b % HALF)
end

--- How many zeros end, or begin, the 64 bits of a number.
function rt.trailing64(x: number): number
	return if x % HALF ~= 0 then bit32.countrz(x % HALF) else 32 + bit32.countrz(x // HALF)
end

function rt.leading64(x: number): number
	return if x >= HALF then bit32.countlz(x // HALF) else 32 + bit32.countlz(x)
end

local function ones(x: number): number
	x -= bit32.band(bit32.rshift(x, 1), 0x55555555)
	x = bit32.band(x, 0x33333333) + bit32.band(bit32.rshift(x, 2), 0x33333333)
	x = bit32.band(x + bit32.rshift(x, 4), 0x0F0F0F0F)
	x += bit32.rshift(x, 8)
	return bit32.band(x + bit32.rshift(x, 16), 63)
end

--- How many bits of a number are set.
function rt.popcount(x: number): number
	return ones(x // HALF) + ones(x % HALF)
end

--- The lowest `width` bits of `x`, turned left by `n` places: what falls out on one side comes in on the other.
function rt.turn(x: number, n: number, width: number): number
	local all = 2 ^ width - 1
	x = bit32.band(x, all)
	n %= width
	return bit32.bor(bit32.band(bit32.lshift(x, n), all), bit32.rshift(x, width - n))
end

function rt.bor64(a: number, b: number): number
	return bit32.bor(a // HALF, b // HALF) * HALF + bit32.bor(a % HALF, b % HALF)
end

function rt.bxor64(a: number, b: number): number
	return bit32.bxor(a // HALF, b // HALF) * HALF + bit32.bxor(a % HALF, b % HALF)
end

local scratch = buffer.create(8)

--- From `a` to `b`, as Blood's own library works it out: exact at both ends, and never past them.
function rt.lerp(a: number, b: number, t: number): number
	if a ~= a or b ~= b or t ~= t then
		return 0 / 0
	elseif t == 0 then
		return a
	elseif t == 1 then
		return b
	elseif math.abs(t) == math.huge then
		return if a == b then 0 / 0 elseif b > a then t else -t
	elseif math.abs(a) == math.huge or math.abs(b) == math.huge then
		local la = if math.abs(a) == math.huge then (if t < 1 then a else -a) else 0
		local lb = if math.abs(b) == math.huge then (if t > 0 then b else -b) else 0
		return if la == -lb then 0 / 0 else la + lb
	elseif a == b and (a ~= 0 or 1 / a == 1 / b) then
		return a
	end
	local x: number
	local across = (a <= 0 and b >= 0) or (a >= 0 and b <= 0)
	if across then
		x = t * b + (1 - t) * a
	else
		x = a + t * (b - a)
	end
	if math.abs(x) == math.huge then
		error("a lerp between numbers near the end of what a double holds", 2)
	elseif across then
		return x
	elseif (t > 1) == (b > a) then
		return if b > x then b else x
	end
	return if b < x then b else x
end

--- The nearest f32. A sum, product, quotient or root worked out as a double and then cut to this is
--- what the same sum gives in f32.
local function f32(x: number): number
	return (vector.one * x).x
end

function rt.f32_bits(x: number): number
	buffer.writef32(scratch, 0, x)
	return buffer.readu32(scratch, 0)
end

function rt.f32_from(bits: number): number
	buffer.writeu32(scratch, 0, bits)
	return buffer.readf32(scratch, 0)
end

--- An f32 as Blood writes it: the fewest digits that lead back to it.
function rt.text32(x: number): string
	if x ~= x or x == math.huge or x == -math.huge or x == 0 then
		return rt.f64(x)
	end
	for digits = 1, 9 do
		local near = tonumber(string.format(`%.{digits}g`, x)) :: number
		if f32(near) == x then
			return rt.f64(near)
		end
	end
	return rt.f64(x)
end

--- An answer that is nil for `.None`, as the table that an `Option` is when lists hold it too.
function rt.slot(value: any): any
	return if value == nil then { tag = "None" } else { tag = "Some", value = value }
end

--- The same for a value that may be nil itself, and so comes in a box.
function rt.slot_of(box: any): any
	return if box == nil then { tag = "None" } else { tag = "Some", value = box.value }
end

--- For a loop: `next` answers such an `Option`, and Luau's `for` asks until nil.
function rt.steps(next: (any) -> any): (any) -> any
	return function(state)
		return next(state).value
	end
end

--- The item at a place that has to exist.
--- For items that may be `false`: `rt.sure(list[i])`.
function rt.sure<T>(item: T): T
	if item == nil then
		error("trap: bounds_check", 2)
	end
	return item :: any
end

--- A list was read past its end: `list[i] or rt.past()`.
function rt.past(): never
	error("trap: bounds_check", 2)
end

local function splits(text: string, at: number): boolean
	local b = string.byte(text, at)
	return b ~= nil and b >= 0x80 and b < 0xC0
end

--- A part of a text, `from` counted from 0 and `to` left out, with the checks Blood makes.
function rt.cut(text: string, from: number, to: number): string
	if from > to or to > #text then
		error("trap: bounds_check", 2)
	end
	if splits(text, from + 1) or splits(text, to + 1) then
		error("trap: utf8_boundary", 2)
	end
	return string.sub(text, from + 1, to)
end

--- Puts an item in the place of another one, with the check Blood makes.
--- A length that a u32 must hold.
function rt.narrow(n: number): number
	if n > 4294967295 then
		error("trap: requires_violation", 2)
	end
	return n
end

--- Puts an item in the place of another one, with the check Blood makes.
function rt.set_at<T>(list: { T }, i: number, item: T)
	if list[i] == nil then
		error("trap: bounds_check", 2)
	end
	list[i] = item
end

--- Gives a table that others hold new contents: `list = other` for a `mut` parameter.
function rt.become<T>(old: T, new: T)
	local into: any, from: any = old, new
	if into ~= from then
		table.clear(into)
		for key, value in from do
			into[key] = value
		end
	end
end

--- A list with `n` copies of a table, none of them shared.
function rt.fill<T>(n: number, one: T): { T }
	local out = table.create(n)
	for i = 1, n do
		out[i] = rt.copy(one)
	end
	return out
end

-- A map that remembers order. Removing moves the last entry into the hole, as Blood's does, so a
-- loop over it visits the same order in both.
export type Map<K, V> = { keys: { K }, values: { V }, at: { [K]: number } }

function rt.map<K, V>(): Map<K, V>
	return { keys = {}, values = {}, at = {} }
end

function rt.get<K, V>(map: Map<K, V>, key: any): V?
	local i = map.at[key]
	return if i then map.values[i] else nil
end

--- `place` stands for a key that is a table: the text of `rt.key`.
function rt.set<K, V>(map: Map<K, V>, key: K, value: V, place: any?)
	local at: any = if place == nil then key else place
	local i = map.at[at]
	if i then
		map.values[i] = value
		return
	end
	local n = #map.keys + 1
	map.keys[n] = key
	map.values[n] = value
	map.at[at] = n
end

function rt.remove<K, V>(map: Map<K, V>, at: any, place: ((K) -> any)?): V?
	local i = map.at[at]
	if not i then
		return nil
	end
	local keys, values = map.keys, map.values
	local n = #keys
	local old = values[i]
	local last = keys[n]
	keys[i] = last
	values[i] = values[n]
	map.at[if place then place(last) else last] = i
	keys[n] = nil :: any
	values[n] = nil :: any
	map.at[at] = nil
	return old
end

-- For values that may themselves be nil: `{ value = nil }` is there, nil is not.
function rt.get_boxed<K, V>(map: Map<K, V>, at: any): { value: V }?
	local i = map.at[at]
	return if i then { value = map.values[i] } else nil
end

function rt.remove_boxed<K, V>(map: Map<K, V>, at: any, place: ((K) -> any)?): { value: V }?
	local had = map.at[at] ~= nil
	local old = rt.remove(map, at, place)
	return if had then { value = old :: any } else nil
end

--------------------------------------------------------------------------------
-- What Blood's own library does through raw memory. Each does what the Blood function of its name
-- promises. A function that can fail answers with its value and then its error.

local NOT_FOUND: any = table.freeze({ tag = "NotFound" })
local OVERFLOW: any = table.freeze({ tag = "Overflow" })

--- Whether two lists hold equal items in the same order.
function rt.same<T>(a: { T }, b: { T }, eq: ((T, T) -> boolean)?): boolean
	if #a ~= #b then
		return false
	end
	for i, x in a do
		if eq then
			if not eq(x, b[i]) then
				return false
			end
		elseif x ~= b[i] then
			return false
		end
	end
	return true
end

--- The bytes of a text.
function rt.bytes_of(s: string): { number }
	local out: { number } = table.create(#s, 0)
	for i = 1, #s do
		out[i] = string.byte(s, i)
	end
	return out
end

--- The bytes as Luau text, whatever they spell.
function rt.chars(bytes: { number }): string
	local parts: { string } = {}
	for i = 1, #bytes, 4096 do
		table.insert(parts, string.char(table.unpack(bytes, i, math.min(i + 4095, #bytes))))
	end
	return table.concat(parts)
end

local function within(bytes: { number }, from: number, to: number)
	if from > to or to > #bytes then
		error("trap: requires_violation", 3)
	end
end

--- Where the first of up to three bytes stands in the places `from` up to `to`. `to` when none is there.
function rt.find_byte(bytes: { number }, from: number, to: number, a: number, b: number?, c: number?): number
	within(bytes, from, to)
	for i = from + 1, to do
		local x = bytes[i]
		if x == a or x == b or x == c then
			return i - 1
		end
	end
	return to
end

--- The same for several bytes in a row.
function rt.find_bytes(bytes: { number }, from: number, to: number, wanted: { number }): number
	within(bytes, from, to)
	for i = from, to - #wanted do
		local same = true
		for j, x in wanted do
			if bytes[i + j] ~= x then
				same = false
				break
			end
		end
		if same then
			return i
		end
	end
	return to
end

function rt.place_of_byte(bytes: { number }, a: number, b: number?): number?
	local i = rt.find_byte(bytes, 0, #bytes, a, b)
	return if i < #bytes then i else nil
end

function rt.last_byte(bytes: { number }, a: number): number?
	for i = #bytes, 1, -1 do
		if bytes[i] == a then
			return i - 1
		end
	end
	return nil
end

function rt.count_byte(bytes: { number }, a: number): number
	local n = 0
	for _, x in bytes do
		if x == a then
			n += 1
		end
	end
	return n
end

--- How many bytes two lists have alike at their start.
function rt.shared_start(a: { number }, b: { number }): number
	local n = math.min(#a, #b)
	for i = 1, n do
		if a[i] ~= b[i] then
			return i - 1
		end
	end
	return n
end

--- Whether the bytes `from` up to `to` spell `word`, capital letters or not.
function rt.same_word(bytes: { number }, from: number, to: number, word: string): boolean
	within(bytes, from, to)
	return to - from == #word and string.lower(rt.chars(table.move(bytes, from + 1, to, 1, {}))) == string.lower(word)
end

--- Adds the bytes that hex digits spell. Answers how many.
function rt.push_hex_decoded(bytes: { number }, text: string): (number, any)
	local bad = if #text % 2 == 1 then #text + 1 else string.find(text, "%X")
	if bad then
		return nil :: any, { tag = "Malformed", at = bad - 1 }
	end
	for i = 1, #text, 2 do
		table.insert(bytes, tonumber(string.sub(text, i, i + 1), 16) :: number)
	end
	return #text // 2, nil
end

--- Where the first byte stands that belongs to no letter, counted from 0. Past the end when the last letter is cut off.
local function first_bad(bytes: { number }): number
	local i, n = 1, #bytes
	while i <= n do
		local b = bytes[i]
		if b >= 0x80 then
			if b < 0xC2 or b > 0xF4 then
				return i - 1
			end
			local more = if b < 0xE0 then 1 elseif b < 0xF0 then 2 else 3
			for k = 1, more do
				local c = bytes[i + k]
				if c == nil then
					return n
				end
				local low = if k > 1 then 0x80 elseif b == 0xE0 then 0xA0 elseif b == 0xF0 then 0x90 else 0x80
				local high = if k > 1 then 0xBF elseif b == 0xED then 0x9F elseif b == 0xF4 then 0x8F else 0xBF
				if c < low or c > high then
					return i + k - 1
				end
			end
			i += more
		end
		i += 1
	end
	return n
end

--- The text that bytes spell, or a failure when they are not UTF-8.
function rt.text_of(bytes: { number }): (string, any)
	local s = rt.chars(bytes)
	-- `utf8.len` lets halves of a surrogate pair through, which are ED A0 to ED BF.
	if utf8.len(s) == nil or string.find(s, "\xED[\xA0-\xBF]") then
		return nil :: any, { tag = "Malformed", at = first_bad(bytes) }
	end
	return s, nil
end

--- The text that stands for a table used as a key: equal contents, equal text.
function rt.key(value: any): any
	if type(value) ~= "table" then
		return value
	end
	local names = {}
	for name in value do
		table.insert(names, name)
	end
	table.sort(names, function(a, b)
		return tostring(a) < tostring(b)
	end)
	local out = {}
	for _, name in names do
		local part = tostring(rt.key(value[name]))
		table.insert(out, `{name}:{type(value[name])}:{#part}:{part}`)
	end
	return table.concat(out, ",")
end

function rt.item<T>(list: { T }, i: number): (T, any)
	local item = list[i + 1]
	return item, if item == nil then NOT_FOUND else nil
end

function rt.put<T>(list: { T }, i: number, item: T): any
	if i >= #list then
		return NOT_FOUND
	end
	list[i + 1] = item
	return nil
end

function rt.pop<T>(list: { T }): (T, any)
	local item: any = table.remove(list)
	return item, if item == nil then NOT_FOUND else nil
end

function rt.insert<T>(list: { T }, i: number, item: T): any
	if i > #list then
		return NOT_FOUND
	end
	table.insert(list, i + 1, item)
	return nil
end

function rt.take<T>(list: { T }, i: number): (T, any)
	if i >= #list then
		return nil :: any, NOT_FOUND
	end
	return table.remove(list, i + 1) :: any, nil
end

function rt.swap_remove<T>(list: { T }, i: number): (T, any)
	local n = #list
	if i >= n then
		return nil :: any, NOT_FOUND
	end
	local item = list[i + 1]
	list[i + 1] = list[n]
	list[n] = nil :: any
	return item, nil
end

function rt.truncate<T>(list: { T }, n: number)
	for i = #list, n + 1, -1 do
		list[i] = nil :: any
	end
end

--- Takes the items `from` up to, not with, `to` out of a list.
function rt.drop_range<T>(list: { T }, from: number, to: number)
	local n = #list
	if from > to or to > n then
		error("trap: requires_violation", 2)
	end
	table.move(list, to + 1, n, from + 1)
	for i = n, n - (to - from) + 1, -1 do
		list[i] = nil :: any
	end
end

function rt.swap<T>(list: { T }, i: number, j: number)
	if i >= #list or j >= #list then
		error("trap: bounds_check", 2)
	end
	list[i + 1], list[j + 1] = list[j + 1], list[i + 1]
end

function rt.reverse<T>(list: { T })
	local n = #list
	for i = 1, n // 2 do
		list[i], list[n + 1 - i] = list[n + 1 - i], list[i]
	end
end

function rt.slice<T>(list: { T }, from: number, to: number): { T }
	if from > to or to > #list then
		error("trap: bounds_check", 2)
	end
	return table.move(list, from + 1, to, 1, table.create(to - from))
end

function rt.has<T>(list: { T }, wanted: T, same: (T, T) -> boolean): boolean
	for _, item in list do
		if same(item, wanted) then
			return true
		end
	end
	return false
end

function rt.same_list<T>(a: { T }, b: { T }, same: ((T, T) -> boolean)?): boolean
	if #a ~= #b then
		return false
	end
	for i, item in a do
		if not (if same then same(item, b[i]) else item == b[i]) then
			return false
		end
	end
	return true
end

function rt.index_of<T>(list: { T }, wanted: T, same: ((T, T) -> boolean)?): (number, any)
	for i, item in list do
		if if same then same(item, wanted) else item == wanted then
			return i - 1, nil
		end
	end
	return nil :: any, NOT_FOUND
end

function rt.retain<T>(list: { T }, keep: (T) -> boolean)
	local kept = 0
	for i, item in table.clone(list) do
		if keep(item) then
			kept += 1
			list[kept] = item
		end
	end
	rt.truncate(list, kept)
end

function rt.dedup<T>(list: { T }, same: ((T, T) -> boolean)?)
	local kept = 1
	for i = 2, #list do
		local item, last = list[i], list[kept]
		if not (if same then same(item, last) else item == last) then
			kept += 1
			list[kept] = item
		end
	end
	rt.truncate(list, kept)
end

--- The order of two numbers or two texts, as the enum `Ordering`.
function rt.compare(a: any, b: any): "Less" | "Equal" | "Greater"
	if a < b then
		return "Less"
	elseif a > b then
		return "Greater"
	elseif a == b then
		return "Equal"
	end
	-- What is no number comes after every number.
	return if a == a then "Less" elseif b == b then "Greater" else "Equal"
end

--- The order of two flags: `false` comes first.
function rt.compare_flags(a: boolean, b: boolean): "Less" | "Equal" | "Greater"
	return if a == b then "Equal" elseif b then "Less" else "Greater"
end

--- `a < b` and its like by a type's own order. What holds a float that is no number comes before and after nothing.
function rt.holds<T>(a: T, b: T, word: string, cmp: (T, T) -> string, odd: (T) -> boolean): boolean
	if odd(a) or odd(b) then
		return false
	end
	local way = cmp(a, b)
	if word == "<" then
		return way == "Less"
	elseif word == "<=" then
		return way ~= "Greater"
	elseif word == ">" then
		return way == "Greater"
	end
	return way ~= "Less"
end

--- A stable sort, which `table.sort` is not. Merges runs of 1, 2, 4.. items.
function rt.sort_by<T>(list: { T }, cmp: (T, T) -> string)
	local n = #list
	local from, into = list, table.create(n) :: { T }
	local run = 1
	while run < n do
		for low = 1, n, 2 * run do
			local middle, stop = math.min(low + run, n + 1), math.min(low + 2 * run, n + 1)
			local i, j = low, middle
			for k = low, stop - 1 do
				if i < middle and (j >= stop or cmp(from[i], from[j]) ~= "Greater") then
					into[k] = from[i]
					i += 1
				else
					into[k] = from[j]
					j += 1
				end
			end
		end
		from, into = into, from
		run *= 2
	end
	if from ~= list then
		table.move(from, 1, n, 1, list)
	end
end

--- Asks for each item's key once.
function rt.sort_by_key<T, K>(list: { T }, key: (T) -> K, cmp: ((K, K) -> string)?)
	-- Blood asks for no key where there is nothing to put in order.
	if #list < 2 then
		return
	end
	local rows = {} :: { { key: any, item: T } }
	for i, item in list do
		rows[i] = { key = key(item), item = item }
	end
	rt.sort_by(rows, function(a: { key: any, item: T }, b: { key: any, item: T }): string
		if cmp then
			return cmp(a.key, b.key)
		end
		return rt.compare(a.key, b.key)
	end)
	for i, row in rows do
		list[i] = row.item
	end
end

function rt.sorted_by_key<T, K>(list: { T }, key: (T) -> K, cmp: ((K, K) -> string)?): { T }
	rt.sort_by_key(list, key, cmp)
	return list
end

function rt.need<K, V>(map: Map<K, V>, at: any): (V, any)
	local i = map.at[at]
	if i then
		return map.values[i], nil
	end
	return nil :: any, NOT_FOUND
end

function rt.entries<K, V>(map: Map<K, V>): { { any } }
	local out = {}
	for i, key in map.keys do
		out[i] = { key, map.values[i] } :: { any }
	end
	return out
end

function rt.each<K, V>(map: Map<K, V>, act: (K, V) -> ())
	for i, key in map.keys do
		act(key, map.values[i])
	end
end

function rt.keep<K, V>(map: Map<K, V>, keep: (K, V) -> boolean, place: ((K) -> any)?)
	local keys, values = map.keys, map.values
	map.keys, map.values, map.at = {}, {}, {}
	for i, key in keys do
		if keep(key, values[i]) then
			rt.set(map, key, values[i], if place then place(key) else nil)
		end
	end
end

--- `change` answers with the new value, or changes a table in place and answers nothing.
--- `back`: the closure answers with the new value, which Luau could not change in place.
function rt.modify<K, V>(map: Map<K, V>, at: any, change: (V) -> ...any, back: boolean?): boolean
	local i = map.at[at]
	if not i then
		return false
	end
	local new = change(map.values[i])
	if back then
		map.values[i] = new
	end
	return true
end

function rt.each_mut<K, V>(map: Map<K, V>, change: (K, V) -> ...any, back: boolean?)
	for i, key in map.keys do
		local new = change(key, map.values[i])
		if back then
			map.values[i] = new
		end
	end
end

function rt.clear<K, V>(map: Map<K, V>)
	table.clear(map.keys)
	table.clear(map.values)
	table.clear(map.at)
end

--- Takes an entry out and closes the gap, so the others keep their order.
function rt.shift_remove<K, V>(map: Map<K, V>, at: any, place: ((K) -> any)?): V?
	local i = map.at[at]
	if not i then
		return nil
	end
	local old = map.values[i]
	table.remove(map.keys, i)
	table.remove(map.values, i)
	map.at[at] = nil
	for k = i, #map.keys do
		local key = map.keys[k]
		map.at[if place then place(key) else key] = k
	end
	return old
end

--- Puts a value in and answers the one that was there.
function rt.swap_in<K, V>(map: Map<K, V>, key: K, value: V, place: any?): V?
	local i = map.at[if place == nil then key else place]
	local old = if i then map.values[i] else nil
	rt.set(map, key, value, place)
	return old
end

function rt.update<K, V>(map: Map<K, V>, key: K, make: () -> V, change: (V) -> ...any, place: any?, back: boolean?): number
	local at: any = if place == nil then key else place
	if not rt.modify(map, at, change, back) then
		rt.set(map, key, make(), place)
	end
	return map.at[at] - 1
end

function rt.push_entry<K, T>(map: Map<K, { T }>, key: K, item: T, place: any?)
	local i = map.at[if place == nil then key else place]
	if i then
		table.insert(map.values[i], item)
	else
		rt.set(map, key, { item }, place)
	end
end

function rt.union<T>(a: { map: Map<T, nil> }, b: { map: Map<T, nil> }, place: ((T) -> any)?): { map: Map<T, nil> }
	for _, item in b.map.keys do
		rt.set(a.map, item, nil, if place then place(item) else nil)
	end
	return a
end

--------------------------------------------------------------------------------
-- Blood's seeded numbers (SplitMix64), bit for bit. A word of 64 bits is held as two halves.

export type Rng = { high: number, low: number }

function rt.seeded(seed: number): Rng
	return { high = seed // HALF, low = seed % HALF }
end

-- The low 64 bits of a product, by pieces of 16 bits, whose sums a double holds exactly.
local function times(ah: number, al: number, bh: number, bl: number): (number, number)
	local a0, a1, a2, a3 = al % 65536, al // 65536, ah % 65536, ah // 65536
	local b0, b1, b2, b3 = bl % 65536, bl // 65536, bh % 65536, bh // 65536
	local c0 = a0 * b0
	local c1 = a1 * b0 + a0 * b1 + c0 // 65536
	local c2 = a2 * b0 + a1 * b1 + a0 * b2 + c1 // 65536
	local c3 = a3 * b0 + a2 * b1 + a1 * b2 + a0 * b3 + c2 // 65536
	return (c3 % 65536) * 65536 + c2 % 65536, (c1 % 65536) * 65536 + c0 % 65536
end

--- The next word, as its two halves.
local function draw(r: Rng): (number, number)
	local low = r.low + 0x7F4A7C15
	local high = (r.high + 0x9E3779B9 + low // HALF) % HALF
	low %= HALF
	r.high, r.low = high, low
	-- z ^ (z >> 30)
	high, low = times(
		bit32.bxor(high, bit32.rshift(high, 30)),
		bit32.bxor(low, bit32.rshift(low, 30), bit32.lshift(high, 2)),
		0xBF58476D,
		0x1CE4E5B9
	)
	-- z ^ (z >> 27)
	high, low = times(
		bit32.bxor(high, bit32.rshift(high, 27)),
		bit32.bxor(low, bit32.rshift(low, 27), bit32.lshift(high, 5)),
		0x94D049BB,
		0x133111EB
	)
	-- z ^ (z >> 31)
	return bit32.bxor(high, bit32.rshift(high, 31)), bit32.bxor(low, bit32.rshift(low, 31), bit32.lshift(high, 1))
end

-- a * b % n for a, b < n <= 2^37 and b <= 2^32, by pieces that a double holds exactly.
local function times_mod(a: number, b: number, n: number): number
	if n <= 0x4000000 then
		return a * b % n
	end
	return ((a * (b // 65536) % n) * 65536 % n + a * (b % 65536) % n) % n
end

--- A whole number under `n`, each as likely as the others.
function rt.below(r: Rng, n: number): number
	if n <= 0 then
		error("trap: requires_violation", 2)
	elseif n > 0x2000000000 then
		error("a draw below more than 2^37 is not exact in Luau", 2)
	end
	-- 2^64 % n: draws under it are thrown away, so that every remainder is as likely.
	local rest = HALF % n
	local skip = times_mod(rest, rest, n)
	while true do
		local high, low = draw(r)
		if high * HALF + low >= skip then
			return (times_mod(high % n, rest, n) + low) % n
		end
	end
end

--- A float from 0 up to 1.
function rt.unit(r: Rng): number
	local high, low = draw(r)
	return (high * 0x200000 + low // 0x800) * 2 ^ -53
end

function rt.unit32(r: Rng): number
	local high = draw(r)
	return (high // 0x100) * 2 ^ -24
end

function rt.shuffle<T>(r: Rng, list: { T })
	for i = #list, 2, -1 do
		local j = rt.below(r, i) + 1
		list[i], list[j] = list[j], list[i]
	end
end

function rt.split(text: string, sep: string): { string }
	return if sep == "" then { text } else string.split(text, sep)
end

function rt.lines(text: string): { string }
	local out = string.split(text, "\n")
	if out[#out] == "" then
		out[#out] = nil
	end
	for i, line in out do
		out[i] = if string.sub(line, -1) == "\r" then string.sub(line, 1, -2) else line
	end
	return out
end

function rt.trim(text: string): string
	return string.match(text, "^[ \t\n\r\f]*(.-)[ \t\n\r\f]*$") :: string
end

-- Letters past ASCII whose other case is one letter, made from Blood's own answers. A run reads:
-- how far past the run before, `x` how many more (`b`: every second one), how far to the other case.
local UPPER = "181+743 43x22-32 2x6-32 1+121 2x23b-1 2-232 2x2b-1 3x7b-1 3x22b-1 3x2b-1 1-300 1+195 3x1b-1 3-1 4-1 6-1 3+97 4-1 1+163 1+42561 3+130 3x2b-1 3-1 5-1 3-1 4x1b-1 3-1 4-1 2+56 6-1 1-2 2-1 1-2 2-1 1-2 2x7b-1 1-79 2x8b-1 3-1 1-2 2-1 4x19b-1 4x8b-1 9-1 3x1+10815 2-1 5x4b-1 1+10783 1+10780 1+10782 1-210 1-206 2x1-205 2-202 2-203 1+42319 4-205 1+42315 2-207 1+42343 1+42280 1+42308 2-209 1-211 1+42308 1+10743 1+42305 3-211 2+10749 1-213 3-214 2+42342 5+42342 1+10727 3-218 2+42307 1-218 4+42282 1-218 1-69 1x1-217 1-71 6-219 11+42261 1+42258 167+84 44x1b-1 4-1 4x2+130 47-38 1x2-37 2x16-32 1-31 1x8-32 1-64 1x1-63 2-62 1-57 4-47 1-54 1-8 2x11b-1 1-86 1-80 1+7 1-116 2-96 3-1 3-1 53x31-32 1x15-80 2x16b-1 10x26b-1 3x6b-1 1-15 2x47b-1 50x37-48 2890x42+3008 3x2+3008 761x5-8 2179-6254 1-6253 1-6244 1x1-6242 1-6243 1-6236 1-6181 1+35266 2-1 239+35332 4+3814 17+35384 115x74b-1 6-59 6x47b-1 1x7+8 9x5+8 11x7+8 9x7+8 9x5+8 12x3b+8 9x7+8 9x1+74 1x3+86 1x1+100 1x1+128 1x1+112 1x1+126 3x7+8 9x7+8 9x7+8 9x1+8 2+9 11-7205 5+9 13x1+8 15x1+8 4+7 14+9 347-28 34x15-16 5-1 844x25-26 1863x47-48 2-1 4-10795 1-10792 2x2b-1 7-1 3-1 11x49b-1 9x1b-1 5-1 13x37-7264 2-7264 6-7264 30996x22b-1 20x13b-1 136x6b-1 4x30b-1 11x1b-1 3x4b-1 5-1 5x1b-1 1+48 3x9b-1 12x7b-1 5x1b-1 3x7b-1 27-1 853x1+33 7-928 29x79-38864 21378x25-32 1230x39-40 137x35-40 156x10-39 2x14-39 2x6-39 2x1-39 1796x50-64 126x21-32 2875x31-32 21889x31-32 60x24-27 28782-1 8x1b-1 3-1 4-1 23x3b-1 4x6b-1 2467x33-34"
local LOWER = "192x22+32 2x6+32 34x23b+1 2-199 2x2b+1 3x7b+1 3x22b+1 2-121 1x2b+1 4+210 1x1b+1 2+206 1+1 2x1+205 1+1 3+79 1+202 1+203 1+1 2+205 1+207 2+211 1+209 1+1 4+211 1+213 2+214 1x2b+1 2+218 1+1 2+218 3+1 2+218 1+1 2x1+217 1x1b+1 2+219 1+1 4+1 8+2 1+1 2+2 1+1 2+2 1x8b+1 3x8b+1 3+2 1x1b+1 2-97 1-56 1x19b+1 2-130 2x8b+1 8+10795 1+1 2-163 1+10792 3+1 2-195 1+69 1+71 1x4b+1 290x1b+1 4+1 9+116 7+38 2x2+37 2+64 2x1+63 2x16+32 2x8+32 36+8 9x11b+1 6-60 3+1 2-7 1+1 3x2-130 1x15+80 1x31+32 49x16b+1 10x26b+1 2+15 1x6b+1 3x47b+1 3x37+48 2890x37+7264 2+7264 6+7264 723x79+38864 1x5+8 2196+1 7x42-3008 3x2-3008 321x74b+1 10-7615 2x47b+1 10x7-8 9x5-8 11x7-8 9x7-8 9x5-8 12x3b-8 9x7-8 25x7-8 9x7-8 9x7-8 9x1-8 1x1-74 1-9 12x3-86 1-9 12x1-8 1x1-100 13x1-8 1x1-112 1-7 12x1-128 1x1-126 1-9 298-7517 4-8383 1-8262 7+28 46x15+16 20+1 819x25+26 1841x47+48 49+1 2-10743 1-3814 1-10727 3x2b+1 2-10780 1-10749 1-10783 1-10782 2+1 3+1 9x1-10815 1x49b+1 9x1b+1 5+1 31054x22b+1 20x13b+1 136x6b+1 4x30b+1 11x1b+1 2-35332 1x4b+1 5+1 2-42280 3x1b+1 4x9b+1 2-42308 1-42319 1-42315 1-42305 1-42308 2-42258 1-42282 1-42261 1+928 1x7b+1 2-48 1-42307 1-35384 1x1b+1 2-42343 1x7b+1 2-42561 1-42342 5-42342 19+1 887x1-33 21428x25+32 1222x39+40 137x35+40 157x10+39 2x14+39 2x6+39 2x1+39 1771x50+64 158x21+32 2875x31+32 21889x31+32 65x24+27 28808+1 8x1b+1 3+1 4+1 23x3b+1 4x6b+1 2434x33+34"

local cases: { [string]: { [string]: string } } = {}

local function recased(text: string, runs: string): string
	local to = cases[runs]
	if not to then
		to = {}
		cases[runs] = to
		local at = 0
		for gap, more, by in string.gmatch(runs, "(%d+)(x?%d*b?)([+-]%d+)") do
			local count = tonumber(string.match(more :: string, "%d+")) or 0
			local step = if string.find(more :: string, "b", 1, true) then 2 else 1
			local first = at + (tonumber(gap) :: number)
			at = first + count * step
			for c = first, at, step do
				to[utf8.char(c)] = utf8.char(c + (tonumber(by) :: number))
			end
		end
	end
	return (string.gsub(text, "[\xC2-\xF4][\x80-\xBF]+", to))
end

function rt.upper(text: string): string
	local out = string.upper(text)
	return if string.find(out, "[\x80-\xFF]") then recased(out, UPPER) else out
end

function rt.lower(text: string): string
	local out = string.lower(text)
	return if string.find(out, "[\x80-\xFF]") then recased(out, LOWER) else out
end

function rt.starts_with(text: string, head: string): boolean
	return string.sub(text, 1, #head) == head
end

function rt.ends_with(text: string, tail: string): boolean
	return tail == "" or string.sub(text, -#tail) == tail
end

function rt.find(text: string, wanted: string): (number, any)
	local i = string.find(text, wanted, 1, true)
	if i then
		return i - 1, nil
	end
	return nil :: any, NOT_FOUND
end

function rt.replace(text: string, from: string, to: string): string
	return if from == "" then text else table.concat(string.split(text, from), to)
end

--- A set number of digits after the point; an exact tie goes away from zero.
function rt.fixed(x: number, digits: number): string
	if x ~= x or x == math.huge or x == -math.huge then
		return rt.f64(x)
	end
	digits = math.min(digits, 18)
	-- A float lies exactly halfway when it has just one binary place more than `digits`.
	if math.abs(x * 2 ^ (digits + 1)) % 2 ~= 1 then
		return string.format(`%.{digits}f`, x)
	end
	local sign = if x < 0 then "-" else ""
	local whole = math.floor(math.abs(x))
	if digits == 0 then
		return sign .. string.format("%.0f", whole + 1)
	end
	-- Digit by digit, which is exact here. The last one is a 2 or a 7, so one more never carries.
	local rest = math.abs(x) - whole
	local out = table.create(digits, 0)
	for i = 1, digits do
		rest *= 10
		out[i] = math.floor(rest)
		rest -= out[i]
	end
	out[digits] += 1
	return sign .. string.format("%.0f", whole) .. "." .. table.concat(out)
end

-- The digits that count: without the sign and the zeros before them.
local function digits_of(good: string): string
	return string.match(good, "0*(%d*)$") :: string
end

function rt.parse_whole(text: string, low: number, high: number): (number, any)
	local good = string.match(text, if low < 0 then "^[+-]?%d*" else "^%+?%d*") :: string
	if #good >= 20 then
		-- Blood reads from the left: a number that no 64 bits hold is too big, whatever comes after it.
		local digits = digits_of(good)
		if #digits > 20 or #digits == 20 and digits > "18446744073709551615" then
			return nil :: any, OVERFLOW
		end
	end
	if #good < #text or not string.find(good, "%d") then
		return nil :: any, { tag = "Malformed", at = #good }
	end
	-- There is no -0 among whole numbers.
	local x = (tonumber(good) :: number) + 0
	if x < low or x > high then
		-- A u64 or an i64 that Blood still reads: it stops here, as every whole number past 2^53 does.
		local digits, most = digits_of(good), if x < 0 then "9223372036854775808" else "9223372036854775807"
		if high == 0x1FFFFFFFFFFFFF and (low == 0 or #digits < 19 or #digits == 19 and digits <= most) then
			return misfit(x), nil
		end
		return nil :: any, OVERFLOW
	end
	return x, nil
end

function rt.parse_f64(text: string): (number, any)
	if string.find(text, "^[+-]?%d+%.?%d*[eE]?[+-]?%d*$") or string.find(text, "^[+-]?%.%d+[eE]?[+-]?%d*$") then
		local x = tonumber(text)
		if x then
			return x, nil
		end
	end
	local sign, word = string.match(string.lower(text), "^([+-]?)(%a+)$")
	if word == "inf" or word == "infinity" then
		return if sign == "-" then -math.huge else math.huge, nil
	elseif word == "nan" then
		return 0 / 0, nil
	end
	-- How far it still read as a number.
	local good = string.match(text, "^[+-]?%d*%.?%d*") :: string
	if string.find(good, "%d") then
		good ..= string.match(text, "^[eE][+-]?%d*", #good + 1) or ""
	end
	return nil :: any, { tag = "Malformed", at = #good }
end

function rt.trunc(x: number): number
	return if x < 0 then math.ceil(x) else math.floor(x)
end

--- The cube root. A third is no exact double, so one step of Newton's follows.
function rt.cbrt(x: number): number
	local size = math.abs(x)
	if x == 0 or x ~= x or size == math.huge then
		return x
	end
	local y = size ^ (1 / 3)
	if size < 1e300 then
		y -= (y * y * y - size) / (3 * y * y)
	end
	return if x < 0 then -y else y
end

--- e^x - 1, which keeps its digits near 0.
function rt.expm1(x: number): number
	local u = math.exp(x)
	if u == 1 or x ~= x then
		return x
	end
	local less = u - 1
	return if less == -1 or u == math.huge then less else less * x / math.log(u)
end

--- The logarithm of 1 + x, which keeps its digits near 0.
function rt.log1p(x: number): number
	local u = 1 + x
	if u == 1 or x ~= x then
		return x
	end
	return if u <= 0 or u == math.huge then math.log(u) else math.log(u) * x / (u - 1)
end

--- The nearest whole number, and from halfway the even one.
function rt.even(x: number): number
	local near = math.round(x)
	return if math.abs(x - near) == 0.5 then 2 * math.round(x / 2) else near
end

function rt.copysign(x: number, y: number): number
	return if y < 0 or y == 0 and 1 / y < 0 then -math.abs(x) else math.abs(x)
end

--- The smaller one, where a NaN wins and -0 lies below 0.
function rt.minimum(a: number, b: number): number
	if a ~= a or b ~= b then
		return 0 / 0
	elseif a == 0 and b == 0 then
		return if 1 / a < 0 then a else b
	end
	return if a < b then a else b
end

function rt.maximum(a: number, b: number): number
	if a ~= a or b ~= b then
		return 0 / 0
	elseif a == 0 and b == 0 then
		return if 1 / a > 0 then a else b
	end
	return if a > b then a else b
end

--- The length of two f32 in f32. Where it lies half way between two of those, what the root lost says which one is nearer.
function rt.hypot32(x: number, y: number): number
	x, y = math.abs(x), math.abs(y)
	if x == math.huge or y == math.huge then
		return math.huge
	end
	if x < y then
		x, y = y, x
	end
	local r = math.sqrt(x * x + y * y)
	local near = f32(r)
	local other = 2 * r - near
	if other ~= near and f32(other) == other then
		local lost = y * y - (r * r - x * x)
		if lost > 0 then
			return f32(r * (1 + 2 ^ -52))
		elseif lost < 0 then
			return f32(r * (1 - 2 ^ -53))
		end
	end
	return near
end

--- From 0 at the one edge to 1 at the other, with no corner at either. With `narrow` every step of the way is an f32.
function rt.smoothstep(a: number, b: number, x: number, narrow: boolean): number
	if a ~= a or b ~= b or x ~= x then
		return 0 / 0
	elseif a == b then
		return if x < a then 0 else 1
	elseif (if a < b then x <= a else x >= a) then
		return 0
	elseif (if a < b then x >= b else x <= b) then
		return 1
	end
	local span = if narrow then f32(b - a) else b - a
	local t
	if math.abs(span) < math.huge then
		t = if narrow then f32(f32(x - a) / span) else (x - a) / span
	elseif math.abs(a) == math.huge then
		return if math.abs(b) == math.huge then 0 / 0 else 1
	elseif math.abs(b) == math.huge then
		return 0
	else
		-- the edges are so far apart that only their halves have a difference
		local up, all = x * 0.5 - a * 0.5, b * 0.5 - a * 0.5
		t = if narrow then f32(f32(up) / f32(all)) else up / all
	end
	if t <= 0 then
		return 0
	elseif not narrow then
		return if t < 2 ^ -511 then t * 3 * t else t * t * (3 - 2 * t)
	elseif t < 2 ^ -63 then
		return f32(t * t * 3 * (1 - 2 ^ -53))
	end
	return f32(f32(t * t) * f32(3 - 2 * t))
end

function rt.sin_cos(x: number): { number }
	return { math.sin(x), math.cos(x) }
end

function rt.sin_cos32(x: number): { number }
	return { f32(math.sin(x)), f32(math.cos(x)) }
end

function rt.signum(x: number): number
	return if x ~= x then x elseif x > 0 or 1 / x > 0 then 1 else -1
end

--- The leading 26 bits of a float.
local function high(x: number): number
	local m, e = math.frexp(x)
	return math.ldexp(math.floor(m * 67108864), e - 26)
end

--- The length of (x, y), as exact as Blood's: what the squares lose is worked out and put back.
function rt.hypot(x: number, y: number): number
	x, y = math.abs(x), math.abs(y)
	if x == math.huge or y == math.huge then
		return math.huge
	elseif x ~= x or y ~= y then
		return 0 / 0
	end
	if x < y then
		x, y = y, x
	end
	if y == 0 then
		return x
	end
	local size = 1
	if x > 2 ^ 500 then
		x, y, size = x * 2 ^ -600, y * 2 ^ -600, 2 ^ 600
	elseif y < 2 ^ -485 then
		if x > 2 ^ -400 then
			return x
		end
		x, y, size = x * 2 ^ 600, y * 2 ^ 600, 2 ^ -600
	end
	if x / y > 2 ^ 53 then
		return x * size
	end
	local xh, yh = high(x), high(y)
	local a, b = xh * xh, yh * yh
	local sum = a + b
	local lost = (b - (sum - a)) + ((x - xh) * (x + xh) + (y - yh) * (y + yh))
	local root = math.sqrt(sum + lost)
	local rh = high(root)
	local left = ((sum - rh * rh) + lost) - (root - rh) * (root + rh)
	return (root + left / (2 * root)) * size
end

--- The smaller of two floats. A number beats NaN, and -0 counts as less than 0.
function rt.min(a: number, b: number): number
	if a < b or b ~= b then
		return a
	elseif b < a or a ~= a then
		return b
	end
	return if 1 / a < 0 then a else b
end

function rt.max(a: number, b: number): number
	if a > b or b ~= b then
		return a
	elseif b > a or a ~= a then
		return b
	end
	return if 1 / a < 0 then b else a
end

--- The smaller of any two values: the first when they are equal, and never NaN when one is a number.
function rt.first_min<T>(a: T, b: T, cmp: ((T, T) -> string)?): T
	return if (if cmp then cmp(b, a) == "Less" else (b :: any) < a or a ~= a) then b else a
end

function rt.first_max<T>(a: T, b: T, cmp: ((T, T) -> string)?): T
	return if (if cmp then cmp(b, a) == "Greater" else (b :: any) > a or a ~= a) then b else a
end

--- `x`, or the nearer of two bounds when it lies outside of them. For what is no number.
function rt.clamp<T>(x: T, low: T, high: T, cmp: ((T, T) -> string)?): T
	local order = cmp or rt.compare
	if order(low, high) == "Greater" then
		error("trap: requires_violation", 2)
	end
	return if order(x, low) == "Less" then low elseif order(x, high) == "Greater" then high else x
end

function rt.mul_u32(a: number, b: number): number
	return ((a % 65536) * b + ((a // 65536) * b % 65536) * 65536) % 4294967296
end

--------------------------------------------------------------------------------
-- More of the everyday library.

function rt.append<T>(list: { T }, more: { T })
	table.move(more, 1, #more, #list + 1, list)
end

function rt.try_take<T>(list: { T }, i: number): T?
	return if i < #list then table.remove(list, i + 1) else nil
end

function rt.drop_front<T>(list: { T }, n: number)
	local size = #list
	if n >= size then
		table.clear(list)
	elseif n > 0 then
		table.move(list, n + 1, size, 1)
		rt.truncate(list, size - n)
	end
end

--- Halves the list the way Blood does, so that a question with no clean answer gets the same one.
function rt.partition<T>(list: { T }, goes: (T) -> boolean): number
	local base, size = 0, #list
	while size > 0 do
		local half = size // 2
		if goes(list[base + half + 1]) then
			base += half + 1
			size = if size % 2 == 0 then half - 1 else half
		else
			size = half
		end
	end
	return base
end

function rt.search<T>(list: { T }, cmp: (T) -> string): (number, any)
	local at = rt.partition(list, function(item)
		return cmp(item) == "Less"
	end)
	if at < #list and cmp(list[at + 1]) == "Equal" then
		return at, nil
	end
	return nil :: any, NOT_FOUND
end

function rt.compare_lists<T>(a: { T }, b: { T }, cmp: ((T, T) -> string)?): string
	for i = 1, math.min(#a, #b) do
		local way = if cmp then cmp(a[i], b[i]) else rt.compare(a[i], b[i])
		if way ~= "Equal" then
			return way
		end
	end
	return rt.compare(#a, #b)
end

-- How each key of a map stands in its index, in the order of the keys.
local function stands(map: any): { any }
	local out = table.create(#map.keys)
	for at, i in map.at do
		out[i] = at
	end
	return out
end

function rt.index_in<K, V>(map: Map<K, V>, at: any): (number, any)
	local i = map.at[at]
	if i then
		return i - 1, nil
	end
	return nil :: any, NOT_FOUND
end

function rt.spot<K, V>(map: Map<K, V>, at: any): number?
	local i = map.at[at]
	return if i then i - 1 else nil
end

function rt.ensure<K, V>(map: Map<K, V>, key: K, init: V, place: any?): number
	local at: any = if place == nil then key else place
	if not map.at[at] then
		rt.set(map, key, init, place)
	end
	return map.at[at] - 1
end

function rt.put_in<K, V>(map: Map<K, V>, key: K, value: V, place: any?): number
	rt.set(map, key, value, place)
	return map.at[(if place == nil then key else place) :: any] - 1
end

function rt.make_in<K, V>(map: Map<K, V>, key: K, make: () -> V, place: any?): V
	local at: any = if place == nil then key else place
	if not map.at[at] then
		rt.set(map, key, make(), place)
	end
	return map.values[map.at[at]]
end

--- The value of the entry with this number. `back`: as in `rt.modify`.
function rt.change_at<K, V>(map: Map<K, V>, i: number, change: (V) -> ...any, back: boolean?)
	if i >= #map.keys then
		rt.past()
	end
	local new = change(map.values[i + 1])
	if back then
		map.values[i + 1] = new
	end
end

function rt.sift<K, V>(map: Map<K, V>, keep: (K, V) -> boolean, place: ((K) -> any)?): Map<K, V>
	rt.keep(map, keep, place)
	return map
end

function rt.map_values<K, V, U>(map: Map<K, V>, change: (V) -> U): Map<K, U>
	local values = {}
	for i = 1, #map.keys do
		values[i] = change(map.values[i])
	end
	return { keys = map.keys, values = values, at = map.at }
end

--- The entries of `a` whose key `b` has, or has not.
local function picked(a: any, b: any, wanted: boolean): any
	local out = rt.map()
	for i, at in stands(a) do
		if (b.at[at] ~= nil) == wanted then
			rt.set(out, a.keys[i], a.values[i], at)
		end
	end
	return out
end

function rt.minus<K, V, W>(a: Map<K, V>, b: Map<K, W>): Map<K, V>
	return picked(a, b, false)
end

--- `a`, then what only `b` has. `join` makes one value of two.
function rt.merge<K, V>(a: Map<K, V>, b: Map<K, V>, join: (V, V) -> V): Map<K, V>
	if #a.keys == 0 then
		return b
	end
	for i, at in stands(a) do
		local other = b.at[at]
		if other then
			a.values[i] = join(a.values[i], b.values[other])
		end
	end
	for i, at in stands(b) do
		if not a.at[at] then
			rt.set(a, b.keys[i], b.values[i], at)
		end
	end
	return a
end

--- What both have, in the order of the smaller one.
function rt.meet<K, V, W, U>(a: Map<K, V>, b: Map<K, W>, join: (V, W) -> U): Map<K, U>
	local out: Map<K, U> = rt.map()
	local first: any = if #a.keys <= #b.keys then a else b
	for i, at in stands(first) do
		local left, right = a.at[at], b.at[at]
		if left and right then
			rt.set(out, first.keys[i], join(a.values[left], b.values[right]), at)
		end
	end
	return out
end

export type Set<T> = { map: Map<T, nil> }

function rt.keep_in<T>(set: Set<T>, keep: (T) -> boolean, place: ((T) -> any)?)
	rt.keep(set.map, function(item)
		return keep(item)
	end, place)
end

function rt.shift_out<T>(set: Set<T>, at: any, place: ((T) -> any)?): boolean
	local had = set.map.at[at] ~= nil
	rt.shift_remove(set.map, at, place)
	return had
end

--- What both have, in the order of the smaller one.
function rt.common<T>(a: Set<T>, b: Set<T>): Set<T>
	if #a.map.keys <= #b.map.keys then
		return { map = picked(a.map, b.map, true) }
	end
	return { map = picked(b.map, a.map, true) }
end

function rt.without<T>(a: Set<T>, b: Set<T>): Set<T>
	return { map = picked(a.map, b.map, false) }
end

--- What only one of them has. The smaller one goes through the larger one from its end, as in Blood.
function rt.either<T>(a: Set<T>, b: Set<T>, place: ((T) -> any)?): Set<T>
	if #a.map.keys == 0 then
		return b
	elseif #b.map.keys == 0 then
		return a
	end
	local into, from = a, b
	if #a.map.keys < #b.map.keys then
		into, from = b, a
	end
	local where = stands(from.map)
	for i = #where, 1, -1 do
		if into.map.at[where[i]] then
			rt.remove(into.map, where[i], place)
		else
			rt.set(into.map, from.map.keys[i], nil, where[i])
		end
	end
	return into
end

function rt.strip_head(text: string, head: string): (string, any)
	if string.sub(text, 1, #head) == head then
		return string.sub(text, #head + 1), nil
	end
	return nil :: any, NOT_FOUND
end

function rt.strip_tail(text: string, tail: string): (string, any)
	if rt.ends_with(text, tail) then
		return string.sub(text, 1, #text - #tail), nil
	end
	return nil :: any, NOT_FOUND
end

function rt.trim_start(text: string): string
	return string.match(text, "^[ \t\n\r\f]*(.*)$") :: string
end

function rt.trim_end(text: string): string
	return string.match(text, "^(.-)[ \t\n\r\f]*$") :: string
end

--- The words of a text: what stands between spaces, tabs and ends of lines.
function rt.words(text: string): { string }
	local out = {}
	for word in string.gmatch(text, "[^ \t\n\r\f]+") do
		table.insert(out, word)
	end
	return out
end

--- Where `wanted` stands last.
function rt.rfind(text: string, wanted: string): (number, any)
	local size = #wanted
	for i = #text - size + 1, 1, -1 do
		if string.sub(text, i, i + size - 1) == wanted then
			return i - 1, nil
		end
	end
	return nil :: any, NOT_FOUND
end

local function halves(text: string, sep: string, at: number, err: any): (any, any)
	if err then
		return nil, err
	end
	return { before = string.sub(text, 1, at), after = string.sub(text, at + #sep + 1) }, nil
end

function rt.split_once(text: string, sep: string): (any, any)
	return halves(text, sep, rt.find(text, sep))
end

function rt.rsplit_once(text: string, sep: string): (any, any)
	return halves(text, sep, rt.rfind(text, sep))
end

--- At most `n` parts: the last one keeps what is left.
function rt.splitn(text: string, sep: string, n: number): { string }
	local out = {}
	local from = 1
	while n > 1 and sep ~= "" do
		local i = string.find(text, sep, from, true)
		if not i then
			break
		end
		table.insert(out, string.sub(text, from, i - 1))
		from = i + #sep
		n -= 1
	end
	if n > 0 then
		table.insert(out, string.sub(text, from))
	end
	return out
end

function rt.matches_at(text: string, at: number, wanted: string): boolean
	return at <= #text and string.sub(text, at + 1, at + #wanted) == wanted
end

--- How often `wanted` stands in a text, none of them over another.
function rt.count(text: string, wanted: string): number
	local found, from = 0, 1
	while wanted ~= "" do
		local i = string.find(text, wanted, from, true)
		if not i then
			break
		end
		found += 1
		from = i + #wanted
	end
	return found
end

--- A code point as text. What is none becomes the mark for that, as in Blood.
function rt.scalar(c: number): string
	return utf8.char(if c > 0x10FFFF or c >= 0xD800 and c <= 0xDFFF then 0xFFFD else c)
end

--- What fills a text up to `width` letters.
local function filler(text: string, width: number, fill: number): string
	return string.rep(rt.scalar(fill), math.max(0, width - (utf8.len(text) or 0)))
end

function rt.pad(text: string | number, width: number, fill: number): string
	local whole = `{text}`
	return filler(whole, width, fill) .. whole
end

function rt.pad_end(text: string, width: number, fill: number): string
	return text .. filler(text, width, fill)
end

function rt.hex(x: number, width: number, upper: boolean?): string
	local out = string.format(if upper then "%X" else "%x", x)
	return string.rep("0", width - #out) .. out
end

local ESCAPES = { ['"'] = '\\"', ["\\"] = "\\\\", ["\n"] = "\\n", ["\r"] = "\\r", ["\t"] = "\\t", ["\0"] = "\\0" }

function rt.quoted(text: string): string
	local body = string.gsub(text, '[%z\1-\31\127"\\]', function(c)
		return ESCAPES[c] or string.format("\\x%02x", string.byte(c))
	end)
	return `"{body}"`
end

--- Fixed places, without the zeros at the end.
function rt.trimmed(x: number, places: number): string
	local out = rt.fixed(x, places)
	if not string.find(out, ".", 1, true) then
		return out
	end
	return (string.gsub(string.gsub(out, "0+$", ""), "%.$", ""))
end

local OVERFLOW: any = table.freeze({ tag = "Overflow" })

--- A whole number that has to fit, or the call fails.
function rt.checked(x: number, low: number, high: number): (number, any)
	if x >= low and x <= high then
		return x + 0, nil
	end
	return nil :: any, OVERFLOW
end

--- The same for 64 bits: past 2^53 and still inside, Luau does not know the number.
function rt.checked_wide(x: number, signed: boolean): (number, any)
	local low, high = if signed then -9223372036854775808 else 0, if signed then 9223372036854775808 else 18446744073709551616
	if x < low or x >= high then
		return nil :: any, OVERFLOW
	end
	return if signed then rt.i64(x) else rt.u64(x), nil
end

function rt.isqrt(n: number): number
	local root = math.floor(math.sqrt(n))
	return if root * root > n then root - 1 else root
end

function rt.range(r: Rng, low: number, high: number): number
	return if low >= high then low else low + rt.below(r, high - low)
end

--- `dbg(x)`: where it stands, and the value.
function rt.note(site: any, text: string)
	print(`{site}: {text}`)
end

--------------------------------------------------------------------------------
-- Buffers of bytes. In Luau they are plain lists of numbers.

function rt.resize<T>(list: { T }, size: number, item: T)
	rt.truncate(list, size)
	for i = #list + 1, size do
		list[i] = item
	end
end

function rt.push_text(bytes: { number }, text: string)
	local size = #bytes
	for i = 1, #text do
		bytes[size + i] = string.byte(text, i)
	end
end

local function spread(bytes: { number }, at: number, x: number, n: number, big: boolean?)
	for i = 0, n - 1 do
		bytes[if big then at + n - i else at + i + 1] = x % 256
		x //= 256
	end
end

--- A whole number as `n` bytes at the end, the lowest first, or the highest with `big`.
function rt.push_int(bytes: { number }, x: number, n: number, big: boolean?)
	for _ = 1, n do
		table.insert(bytes, 0)
	end
	spread(bytes, #bytes - n, x, n, big)
end

function rt.put_int(bytes: { number }, at: number, x: number, n: number, big: boolean?)
	if at + n > #bytes then
		rt.past()
	end
	spread(bytes, at, x, n, big)
end

function rt.get_int(bytes: { number }, at: number, n: number, big: boolean?): number
	if at + n > #bytes then
		rt.past()
	end
	local out = 0
	for i = 1, n do
		out = out * 256 + bytes[if big then at + i else at + n - i + 1]
	end
	return if n == 8 then rt.u64(out) else out
end

--- A letter as UTF-8 at the end. Answers how many bytes that took.
function rt.push_scalar(bytes: { number }, c: number): number
	local text = rt.scalar(c)
	rt.push_text(bytes, text)
	return #text
end

-- Waiting. `fork`, `all`, `race` and `with_timeout` on coroutines that take turns on one thread: whoever
-- waits lets the next one run. Nobody is ever killed. A task that is cancelled while it waits gets the
-- failure `Cancelled` back from the call it waits in, and leaves by its own way out.

type Fiber = { thread: thread?, scope: Scope?, parked: boolean }
type Line = { [number]: Fiber }
export type Scope = {
	id: number,
	-- Cancelling reaches down from here.
	above: Scope?,
	-- What the fiber goes back to when it leaves.
	before: Scope?,
	stopped: boolean,
	-- Tasks that have not ended, how many may run at once, and who waits for one to end.
	live: number,
	most: number?,
	waiting: Fiber?,
	asleep: Line,
	inside: { [number]: Scope },
}
export type Task = { scope: Scope, done: boolean, value: any, err: any, waiting: Fiber? }
type Alarm = { at: number, id: number, fiber: Fiber?, does: (() -> ())?, rung: boolean }

rt.CANCELLED = table.freeze({ tag = "Cancelled" })
rt.TIMEOUT = table.freeze({ tag = "Timeout" })
rt.CLOSED = table.freeze({ tag = "ChannelClosed" })

-- The time in nanoseconds. It stands still while anything can run, and then goes to the next alarm;
-- with a host that has a clock of its own, `rt.step` moves it.
local clock = 0
local hosted = false
-- Everything that waits gets the next number, so that what is due together wakes in the order it began.
local count = 0
-- The program itself, which is no coroutine: while it waits it gives the others their turns.
local main: Fiber = { parked = false }
local current = main
local ready: { Fiber } = {}
local first, last = 1, 0
-- The earliest alarm stands last.
local alarms: { Alarm } = {}

local function number(): number
	count += 1
	return count
end

local function wake(fiber: Fiber)
	if fiber.parked then
		fiber.parked = false
		last += 1
		ready[last] = fiber
	end
end

local function wake_all(line: Line)
	local order = {}
	for id in line do
		table.insert(order, id)
	end
	table.sort(order)
	for _, id in order do
		wake(line[id])
	end
end

-- Wakes the one that has waited longest and has nothing to do yet.
local function wake_one(line: Line)
	local best = nil
	for id, fiber in line do
		if fiber.parked and (best == nil or id < best) then
			best = id
		end
	end
	if best then
		wake(line[best])
	end
end

local function place(at: number, id: number): number
	local low, high = 1, #alarms + 1
	while low < high do
		local middle = (low + high) // 2
		local a = alarms[middle]
		if a.at > at or a.at == at and a.id > id then
			low = middle + 1
		else
			high = middle
		end
	end
	return low
end

local function alarm_in(ns: number, fiber: Fiber?, does: (() -> ())?): Alarm
	local alarm = { at = clock + ns, id = number(), fiber = fiber, does = does, rung = false }
	table.insert(alarms, place(alarm.at, alarm.id), alarm)
	return alarm
end

local function unset(alarm: Alarm)
	local at = place(alarm.at, alarm.id)
	if alarms[at] == alarm then
		table.remove(alarms, at)
	end
end

local function ring()
	while #alarms > 0 and alarms[#alarms].at <= clock do
		local alarm = table.remove(alarms) :: Alarm
		alarm.rung = true
		if alarm.does then
			alarm.does()
		elseif alarm.fiber then
			wake(alarm.fiber)
		end
	end
end

-- Lets the next one run until it waits. True when it is the program itself.
local function turn(): boolean
	if first > last then
		first, last = 1, 0
		if #alarms == 0 then
			error("trap: deadlock: everything waits, and nothing is due", 0)
		end
		clock = math.max(clock, alarms[#alarms].at)
		ring()
	end
	local fiber = ready[first]
	ready[first] = nil
	first += 1
	if fiber == main then
		return true
	end
	current = fiber
	local thread = fiber.thread :: thread
	local ok, why = coroutine.resume(thread)
	current = main
	if not ok then
		error(`{why}\n{debug.traceback(thread)}`, 0)
	end
	return false
end

local function park()
	local me = current
	me.parked = true
	if me ~= main then
		coroutine.yield()
		return
	end
	if hosted then
		error("trap: only a task can wait here", 0)
	end
	repeat
		-- An alarm may ring with nobody to wake.
		while first > last and #alarms > 0 do
			clock = math.max(clock, alarms[#alarms].at)
			ring()
		end
	until turn()
end

local function is_stopped(scope: Scope?): boolean
	local at = scope
	while at do
		if at.stopped then
			return true
		end
		at = at.above
	end
	return false
end

-- Parks until `done()`, until `ns` have passed or until `scope` is cancelled. Whoever can make `done`
-- true wakes the fibers in `line`.
local function await(line: Line, done: () -> boolean, ns: number?, scope: Scope?)
	local me, id = current, number()
	local alarm = if ns then alarm_in(ns, me) else nil
	line[id] = me
	if scope then
		scope.asleep[id] = me
	end
	while not (done() or is_stopped(scope) or (alarm and alarm.rung)) do
		park()
	end
	if alarm and not alarm.rung then
		unset(alarm)
	end
	line[id] = nil
	if scope then
		scope.asleep[id] = nil
	end
end

local function never(): boolean
	return false
end

-- Sleeps; true when `scope` is cancelled.
local function nap(scope: Scope?, ns: number?): boolean
	if is_stopped(scope) then
		return true
	elseif not ns or ns > 0 then
		await({}, never, ns, scope)
	end
	return is_stopped(scope)
end

local function gather(scope: Scope, found: Line)
	for id, fiber in scope.asleep do
		found[id] = fiber
	end
	for _, inner in scope.inside do
		gather(inner, found)
	end
end

local function stop(scope: Scope)
	if not scope.stopped then
		scope.stopped = true
		local found = {}
		gather(scope, found)
		wake_all(found)
	end
end

--- Opens a scope: `scope { .. }`, with at most `most` tasks at once. `above`: the scope around it in the
--- text, where that is not the one the fiber is in.
function rt.enter(most: number?, above: Scope?): Scope
	local up = above or current.scope
	local scope: Scope = {
		id = number(),
		above = up,
		before = current.scope,
		stopped = false,
		live = 0,
		most = most,
		asleep = {},
		inside = {},
	}
	if up then
		up.inside[scope.id] = scope
	end
	current.scope = scope
	return scope
end

--- Leaves a scope: what still runs in it is told to stop, and has ended when this returns.
function rt.leave(scope: Scope)
	current.scope = scope.before
	stop(scope)
	while scope.live > 0 do
		scope.waiting = current
		park()
	end
	if scope.above then
		scope.above.inside[scope.id] = nil
	end
end

--- `fork { .. }`: a task of `scope`. `job` hands back its value and its failure.
function rt.fork(scope: Scope, job: () -> ...any): Task
	while scope.most and scope.live >= scope.most do
		scope.waiting = current
		park()
	end
	local task: Task = { scope = scope, done = false }
	local fiber: Fiber = { scope = scope, parked = true }
	fiber.thread = coroutine.create(function()
		task.value, task.err = job()
		task.done = true
		scope.live -= 1
		if task.waiting then
			wake(task.waiting)
		end
		if scope.waiting then
			wake(scope.waiting)
		end
	end)
	scope.live += 1
	wake(fiber)
	return task
end

local function finish(task: Task)
	while not task.done do
		task.waiting = current
		park()
	end
end

--- Waits for a task: its outcome as a `Result`.
function rt.join(task: Task): any
	finish(task)
	return if task.err == nil then { tag = "Ok", value = task.value } else { tag = "Err", error = task.err }
end

--- Waits for a task that cannot fail.
function rt.join_ok(task: Task): any
	finish(task)
	return task.value
end

--- Tells the whole scope of a task to stop, as Blood does, and does not wait.
function rt.stop(task: Task)
	stop(task.scope)
end

--- `all { .. }`: a list with the value of every arm. When one fails the others are told to stop, and the
--- failure that came first in the text of those that were not told is the answer; `Cancelled` counts last.
function rt.all(arms: { () -> ...any }, above: Scope?): (any, any)
	local scope = rt.enter(nil, above)
	local values, errs, own = {}, {}, {}
	for i, arm in arms do
		rt.fork(scope, function()
			local value, err = arm()
			if err == nil then
				values[i] = value
			else
				errs[i], own[i] = err, not scope.stopped
				stop(scope)
			end
			return
		end)
	end
	while scope.live > 0 do
		scope.waiting = current
		park()
	end
	rt.leave(scope)
	for pass = 0, 3 do
		for i = 1, #arms do
			if errs[i] ~= nil and (own[i] or pass > 1) and (errs[i] == rt.CANCELLED) == (pass % 2 == 1) then
				return nil, errs[i]
			end
		end
	end
	return values, nil
end

--- `race { .. }`: the first arm to end wins, with its value or its failure. `race_ok`: the first to end
--- with a value, and the first failure in the text when none does.
function rt.race(arms: { () -> ...any }, ok_only: boolean, above: Scope?): (any, any)
	local scope = rt.enter(nil, above)
	local won, best, bad = false, nil, nil
	local errs = {}
	for i, arm in arms do
		rt.fork(scope, function()
			local value, err = arm()
			if err ~= nil and ok_only then
				errs[i] = err
			elseif not won then
				won, best, bad = true, value, err
				stop(scope)
			end
			return
		end)
	end
	while scope.live > 0 do
		scope.waiting = current
		park()
	end
	rt.leave(scope)
	if not won then
		for i = 1, #arms do
			if errs[i] ~= nil then
				return nil, errs[i]
			end
		end
	end
	return best, bad
end

--- `with_timeout(limit) { .. }`: the body, or `Timeout` when the time is up first.
function rt.within(limit: { ns: number }, body: () -> ...any, above: Scope?): (any, any)
	if limit.ns <= 0 then
		return nil, rt.TIMEOUT
	end
	local scope = rt.enter(nil, above)
	local late = false
	local alarm = alarm_in(limit.ns, nil, function()
		if not is_stopped(scope) then
			late = true
			stop(scope)
		end
	end)
	local value, err = body()
	if not alarm.rung then
		unset(alarm)
	end
	rt.leave(scope)
	if late then
		return nil, rt.TIMEOUT
	end
	return value, err
end

--- `std.tasks.sleep`: hands back `Cancelled` when the scope it is called in is, or is meanwhile, cancelled.
function rt.sleep(time: { ns: number }): any
	return if nap(current.scope, time.ns) then rt.CANCELLED else nil
end

--- Sleeps `ns`, whatever is cancelled.
function rt.rest(ns: number)
	nap(nil, ns)
end

--- The time of the tasks, in nanoseconds.
function rt.now(): number
	return clock
end

--- The time of the machine, in nanoseconds since some start. A host that steps the tasks steps this too.
function rt.time(): number
	return if hosted then clock else math.floor(os.clock() * 1e9)
end

--- A scope that stands by itself (`CancelSource`), to be cancelled from anywhere.
function rt.source(): Scope
	return { id = number(), stopped = false, live = 0, asleep = {}, inside = {} }
end

rt.cancel = stop
rt.is_cancelled = is_stopped

function rt.scope_cancelled(): boolean
	return is_stopped(current.scope)
end

--- Waits until `scope` is cancelled, at most `ns`; true when it is.
function rt.wait_for(scope: Scope, ns: number?): boolean
	return nap(scope, ns)
end

export type Flag = { set: boolean, line: Line }

--- `WaitFlag`: something that happens once, and that any number of tasks can wait for.
function rt.flag(): Flag
	return { set = false, line = {} }
end

function rt.notify(flag: Flag)
	if not flag.set then
		flag.set = true
		wake_all(flag.line)
	end
end

--- Waits for a flag, at most `ns`; true when it is set. `heeds`: a cancelled scope ends the wait.
function rt.wait_flag(flag: Flag, ns: number?, heeds: boolean): boolean
	if not flag.set and ns ~= 0 then
		await(flag.line, function()
			return flag.set
		end, ns, if heeds then current.scope else nil)
	end
	return flag.set
end

export type Channel = { items: { [number]: any }, first: number, last: number, most: number, closed: boolean, takers: Line, givers: Line }

--- `Channel`: a queue between tasks. `most`: how many it holds, 0 for any number.
function rt.channel(most: number): Channel
	return { items = {}, first = 1, last = 0, most = most, closed = false, takers = {}, givers = {} }
end

local function take(ch: Channel): any
	local item = ch.items[ch.first]
	ch.items[ch.first] = nil
	ch.first += 1
	wake_one(ch.givers)
	return item
end

local function has_room(ch: Channel): boolean
	return ch.most == 0 or ch.last - ch.first + 1 < ch.most
end

local function give(ch: Channel, item: any, waits: boolean): any
	if waits and not ch.closed and not has_room(ch) then
		await(ch.givers, function()
			return ch.closed or has_room(ch)
		end, nil, current.scope)
	end
	if ch.closed or not has_room(ch) then
		return { tag = "Err", error = { tag = if ch.closed or waits then "Closed" else "Full", item = item } }
	end
	ch.last += 1
	ch.items[ch.last] = item
	wake_one(ch.takers)
	return { tag = "Ok" }
end

--- Puts an item in, waiting for room; the item comes back when the channel is closed or the scope cancelled.
function rt.send(ch: Channel, item: any): any
	return give(ch, item, true)
end

function rt.try_send(ch: Channel, item: any): any
	return give(ch, item, false)
end

local function await_item(ch: Channel, ns: number?): boolean
	if ch.first > ch.last and not ch.closed and ns ~= 0 then
		await(ch.takers, function()
			return ch.closed or ch.first <= ch.last
		end, ns, current.scope)
	end
	return ch.first <= ch.last
end

--- Takes the next item out, waiting for one; `ChannelClosed` when none will come or the scope is cancelled.
function rt.recv(ch: Channel): (any, any)
	if await_item(ch) then
		return take(ch), nil
	end
	return nil, rt.CLOSED
end

function rt.try_recv(ch: Channel): any
	if ch.first <= ch.last then
		return { tag = "Ok", value = take(ch) }
	end
	return { tag = "Err", error = if ch.closed then "Closed" else "Empty" }
end

function rt.recv_timeout(ch: Channel, ns: number): any
	if await_item(ch, ns) then
		return { tag = "Ok", value = take(ch) }
	end
	return { tag = "Err", error = if ch.closed or is_stopped(current.scope) then "Closed" else "Timeout" }
end

--- How many items are in it.
function rt.queued(ch: Channel): number
	return ch.last - ch.first + 1
end

function rt.close(ch: Channel)
	if not ch.closed then
		ch.closed = true
		wake_all(ch.takers)
		wake_all(ch.givers)
	end
end

--- Closes a channel and takes out all that is left in it.
function rt.drain(ch: Channel): { any }
	rt.close(ch)
	local out = {}
	for i = ch.first, ch.last do
		out[i - ch.first + 1] = ch.items[i]
	end
	ch.items, ch.first, ch.last = {}, 1, 0
	return out
end

--- For a host with a clock of its own, such as a game: starts a function as a task that belongs to nobody.
--- `rt.stop` on it cancels it, and only it.
function rt.start(job: () -> ...any): Task
	return rt.fork(rt.source(), job)
end

--- For such a host, once a frame: moves the time to `now`, in nanoseconds, and lets everything run that is due.
function rt.step(now: number)
	hosted = true
	clock = math.max(clock, now)
	ring()
	while first <= last do
		turn()
	end
	first, last = 1, 0
end

return table.freeze(rt)
