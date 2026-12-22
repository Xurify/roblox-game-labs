--!strict
-- One palette for the whole show: set, costumes, graphics.
local Palette = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Palette.Tomato = rgb(228, 71, 43)
Palette.TomatoDark = rgb(158, 40, 28)
Palette.Mustard = rgb(242, 177, 52)
Palette.MustardDark = rgb(196, 128, 28)
Palette.Cream = rgb(251, 239, 213)
Palette.CreamDark = rgb(226, 202, 160)
Palette.Teal = rgb(31, 138, 133)
Palette.TealDark = rgb(16, 84, 86)
Palette.Chocolate = rgb(74, 36, 24)
Palette.ChocolateDark = rgb(44, 20, 16)
Palette.Walnut = rgb(122, 68, 38)
Palette.Light = rgb(255, 231, 176)
Palette.Ink = rgb(38, 20, 18)
Palette.Orange = rgb(238, 122, 44)
Palette.Pink = rgb(236, 128, 120)

-- The show's rainbow, outside in.
Palette.Stripes = { Palette.Chocolate, Palette.Tomato, Palette.Orange, Palette.Mustard, Palette.Cream, Palette.Teal }

Palette.Rarity = {
	Common = rgb(156, 128, 100),
	Uncommon = Palette.Teal,
	Rare = Palette.Mustard,
	Epic = Palette.Orange,
	Legendary = Palette.Tomato,
	Mythic = rgb(150, 58, 110),
} :: { [string]: Color3 }

function Palette.dark(c: Color3, k: number): Color3
	return Color3.new(c.R * k, c.G * k, c.B * k)
end

return Palette
