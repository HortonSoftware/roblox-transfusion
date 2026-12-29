-- What everything is made of. One colour or material is changed here and nowhere else.
local M = Enum.Material
local rgb = Color3.fromRGB

export type Look = {
	color: Color3,
	material: Enum.Material,
	shine: number?, -- Reflectance
	clear: number?, -- Transparency
	glows: boolean?, -- gives light, so it throws no shadow
}

local Look = {
	-- the hall
	concrete = { color = rgb(96, 100, 104), material = M.Concrete },
	concreteDark = { color = rgb(58, 63, 68), material = M.Concrete },
	slab = { color = rgb(74, 79, 84), material = M.Concrete },
	joint = { color = rgb(24, 26, 28), material = M.Concrete },
	graphite = { color = rgb(44, 48, 54), material = M.Metal },
	steel = { color = rgb(98, 107, 116), material = M.Metal },
	bright = { color = rgb(164, 170, 176), material = M.Metal, shine = 0.12 },
	black = { color = rgb(22, 24, 27), material = M.SmoothPlastic },
	rubber = { color = rgb(28, 29, 31), material = M.Rubber },
	tread = { color = rgb(66, 72, 78), material = M.DiamondPlate },
	teal = { color = rgb(34, 98, 104), material = M.Metal },
	tealDark = { color = rgb(22, 62, 68), material = M.Metal },
	tealWall = { color = rgb(38, 74, 80), material = M.Metal },
	orange = { color = rgb(216, 104, 34), material = M.Metal },
	orangeDark = { color = rgb(150, 72, 28), material = M.Metal },
	crate = { color = rgb(112, 92, 62), material = M.WoodPlanks },
	paint = { color = rgb(206, 200, 180), material = M.SmoothPlastic },
	paintOrange = { color = rgb(206, 108, 38), material = M.SmoothPlastic },
	screen = { color = rgb(10, 18, 22), material = M.Glass },
	glass = { color = rgb(120, 158, 176), material = M.Glass, clear = 0.45 },
	-- what gives light
	-- nearly white: the more colour neon has, the more it glows lime
	lamp = { color = rgb(255, 224, 196), material = M.Neon, glows = true },
	ember = { color = rgb(255, 132, 44), material = M.Neon, glows = true },
	cold = { color = rgb(96, 232, 255), material = M.Neon, glows = true },
	-- the kaiju
	hide = { color = rgb(46, 58, 68), material = M.Slate },
	hideLight = { color = rgb(74, 90, 100), material = M.Slate },
	shell = { color = rgb(26, 30, 37), material = M.Basalt },
	bone = { color = rgb(188, 182, 160), material = M.Limestone },
	-- there, but not seen
	unseen = { color = rgb(255, 0, 255), material = M.SmoothPlastic, clear = 1, glows = true },
} :: { [string]: Look }

-- Text on walls and floors, and the light of lamps.
local Ink = {
	white = rgb(222, 218, 204),
	orange = rgb(232, 128, 52),
	black = rgb(20, 22, 24),
	cold = rgb(140, 238, 255),
	warm = rgb(255, 206, 150),
	coldLight = rgb(150, 230, 255),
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

return { Look = Look, Ink = Ink, worn = worn }
