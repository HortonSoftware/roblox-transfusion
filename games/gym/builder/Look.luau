-- What everything is made of. One colour or material is changed here and nowhere else.
--
-- Three inks, as on the page: paper white, black, and red. Red is blood, or something that acts when one uses it; nothing else is ever red.
local M = Enum.Material
local rgb = Color3.fromRGB

export type Look = {
	color: Color3,
	material: Enum.Material,
	shine: number?, -- Reflectance
	clear: number?, -- Transparency
	glows: boolean?, -- gives light, so it throws no shadow
}
-- Neon is always a little clear: so it reads as a lit surface, and does not blind.

local PAPER, RED = rgb(232, 228, 218), rgb(196, 14, 28)

local Look = {
	-- the hall: concrete, black steel, white paint
	concrete = { color = rgb(98, 98, 100), material = M.Concrete },
	concreteDark = { color = rgb(58, 58, 61), material = M.Concrete },
	slab = { color = rgb(74, 74, 77), material = M.Concrete },
	joint = { color = rgb(16, 16, 17), material = M.Concrete },
	iron = { color = rgb(38, 39, 42), material = M.Metal },
	steel = { color = rgb(104, 106, 110), material = M.Metal },
	bright = { color = rgb(178, 180, 184), material = M.Metal, shine = 0.1 },
	black = { color = rgb(20, 20, 22), material = M.SmoothPlastic },
	rubber = { color = rgb(24, 24, 25), material = M.Rubber },
	tread = { color = rgb(58, 59, 62), material = M.DiamondPlate },
	white = { color = PAPER, material = M.SmoothPlastic },
	paper = { color = rgb(206, 202, 192), material = M.Plaster },
	paint = { color = PAPER, material = M.SmoothPlastic },
	crate = { color = rgb(118, 116, 110), material = M.WoodPlanks },
	screen = { color = rgb(8, 8, 9), material = M.Glass },
	glass = { color = rgb(214, 222, 226), material = M.Glass, clear = 0.72 },
	-- the high windows: it is night, and a little of the harbour's light hangs in them
	pane = { color = rgb(48, 50, 54), material = M.Neon, clear = 0.4, glows = true },
	-- what gives light
	lamp = { color = rgb(255, 250, 240), material = M.Neon, clear = 0.4, glows = true },
	cold = { color = rgb(230, 236, 244), material = M.Neon, clear = 0.4, glows = true },
	-- what stands in a glass: behind glass Roblox draws nothing that one can see through itself
	coolant = { color = rgb(230, 236, 244), material = M.Neon, glows = true },
	blood = { color = rgb(120, 0, 8), material = M.Neon, glows = true },
	-- what acts when one uses it, and what waits for that
	red = { color = RED, material = M.SmoothPlastic },
	act = { color = rgb(220, 18, 32), material = M.Neon, clear = 0.4, glows = true },
	-- there, but not seen
	unseen = { color = rgb(255, 0, 255), material = M.SmoothPlastic, clear = 1, glows = true },
} :: { [string]: Look }

-- The two bodies: one for each `Coat` of games/gym/shapes.
local Coat = {
	Shell = { color = rgb(208, 205, 198), material = M.SmoothPlastic, shine = 0.05 },
	Trim = { color = rgb(122, 120, 115), material = M.SmoothPlastic, shine = 0.03 },
	Frame = { color = rgb(26, 27, 29), material = M.Metal },
	Steel = { color = rgb(186, 189, 194), material = M.Metal, shine = 0.14 },
	Rubber = Look.rubber,
	Red = Look.red,
	-- It lies behind glass and glows a little: dark red neon gives less light than bright.
	Blood = { color = rgb(176, 8, 20), material = M.Neon, clear = 0.4, glows = true },
	Glass = Look.glass,
	Lamp = Look.lamp,
	Ember = { color = rgb(255, 226, 190), material = M.Neon, clear = 0.4, glows = true },
	Hide = { color = rgb(27, 27, 28), material = M.Slate },
	Scale = { color = rgb(46, 46, 47), material = M.Slate },
	Stone = { color = rgb(14, 14, 15), material = M.Basalt },
	Horn = { color = rgb(200, 195, 182), material = M.Limestone },
	Crack = { color = rgb(230, 238, 248), material = M.Neon, clear = 0.4, glows = true },
	-- The builder's own two, for the kaiju's head: its eyes burn, and what shines in its mouth is dim, so that the teeth stand before it.
	Eye = { color = rgb(240, 246, 255), material = M.Neon, glows = true },
	Throat = { color = rgb(86, 86, 86), material = M.Neon, clear = 0.4, glows = true },
} :: { [string]: Look }

-- Text on walls and floors, and the light of lamps.
local Ink = {
	white = PAPER,
	black = rgb(16, 16, 18),
	red = rgb(226, 24, 38),
	light = rgb(255, 246, 232),
	coldLight = rgb(236, 240, 246),
	bloodLight = rgb(255, 34, 40),
	sign = Font.new("rbxasset://fonts/families/Oswald.json", Enum.FontWeight.Bold),
	text = Font.new("rbxasset://fonts/families/BuilderSans.json", Enum.FontWeight.Bold),
}

-- The same look a little lighter or darker, so that forty slabs are not one slab. `n` picks the shade: always the same one.
local function worn(look: Look, n: number): Look
	local shades = { 0, 0.05, -0.05, 0.02, -0.09, 0.08, -0.03 }
	local by = shades[n % #shades + 1]
	local to = if by < 0 then Color3.new(0, 0, 0) else Color3.new(1, 1, 1)
	return { color = look.color:Lerp(to, math.abs(by)), material = look.material, shine = look.shine, clear = look.clear }
end

return { Look = Look, Coat = Coat, Ink = Ink, worn = worn }
