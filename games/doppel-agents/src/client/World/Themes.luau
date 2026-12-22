--!strict
-- One entry per room look: which papers, floors and woods the shell uses. Colour is the wayfinding.
local P = require(script.Parent.Parent.Palette)
local Paints = require(script.Parent.Paints)

local C = Color3.fromRGB

export type Theme = {
	wall: Color3,
	paper: () -> Content?,
	paperSize: number,
	dado: Color3, -- wainscot colour
	wood: boolean,
	trim: Color3,
	floor: () -> Content?,
	floorColor: Color3,
	floorSize: number,
	ceiling: Color3,
	coffer: Color3,
	rug: { Color3 }?, -- field, border, line
	accent: Color3,
}

local hallFloor = function()
	return Paints.marble("hall", C(196, 186, 170), C(136, 112, 104), P.wine, P.brass)
end

local Themes: { [string]: Theme } = {
	hall = {
		wall = C(176, 160, 142),
		paper = function()
			return Paints.paper("hall", "plain", C(184, 168, 150), C(172, 154, 138), P.brass)
		end,
		paperSize = 14,
		dado = P.burgundy,
		wood = false,
		trim = P.brass,
		floor = hallFloor,
		floorColor = P.marble,
		floorSize = 10,
		ceiling = C(120, 88, 58),
		coffer = P.burgundy,
		accent = P.burgundy,
	},
	teal = {
		wall = P.teal,
		paper = function()
			return Paints.paper("teal", "fan", C(22, 86, 86), C(30, 112, 108), P.brass)
		end,
		paperSize = 9,
		dado = C(18, 58, 60),
		wood = false,
		trim = P.brass,
		floor = function()
			return Paints.checker("teal", C(212, 198, 166), C(34, 84, 84))
		end,
		floorColor = P.teal,
		floorSize = 14,
		ceiling = C(20, 66, 66),
		coffer = C(28, 88, 86),
		rug = { P.burgundy, P.ink, P.brass },
		accent = P.teal,
	},
	gallery = {
		wall = P.burgundy,
		paper = function()
			return Paints.paper("gallery", "damask", C(118, 32, 46), C(136, 40, 52), C(168, 78, 66))
		end,
		paperSize = 8,
		dado = P.walnut,
		wood = true,
		trim = P.brass,
		floor = function()
			return Paints.parquet("gallery", C(150, 98, 54), C(104, 62, 36))
		end,
		floorColor = P.walnut,
		floorSize = 9,
		ceiling = C(82, 44, 34),
		coffer = C(116, 58, 44),
		rug = { P.deepTeal, P.wine, P.brass },
		accent = P.burgundy,
	},
	kitchen = {
		wall = C(196, 188, 166),
		paper = function()
			return Paints.checker("kitchenwall", C(206, 198, 176), C(196, 188, 164))
		end,
		paperSize = 6,
		dado = P.teal,
		wood = false,
		trim = P.ivory,
		floor = function()
			return Paints.checker("kitchen", C(204, 194, 168), C(46, 42, 48))
		end,
		floorColor = P.marble,
		floorSize = 12,
		ceiling = C(150, 140, 120),
		coffer = C(176, 166, 144),
		accent = P.ochre,
	},
	bar = {
		wall = C(116, 66, 38),
		paper = function()
			return Paints.paper("bar", "stripe", C(150, 90, 40), C(120, 66, 34), P.ochre)
		end,
		paperSize = 7,
		dado = C(64, 34, 26),
		wood = true,
		trim = P.brass,
		floor = function()
			return Paints.parquet("bar", C(112, 66, 40), C(70, 40, 28))
		end,
		floorColor = P.walnut,
		floorSize = 8,
		ceiling = C(60, 34, 28),
		coffer = C(92, 50, 34),
		rug = { P.burgundy, P.ink, P.ochre },
		accent = P.ochre,
	},
	ink = {
		wall = C(56, 50, 66),
		paper = function()
			return Paints.paper("ink", "stripe", C(58, 52, 70), C(48, 44, 60), P.teal)
		end,
		paperSize = 9,
		dado = C(32, 28, 40),
		wood = false,
		trim = C(120, 112, 118),
		floor = function()
			return Paints.checker("ink", C(74, 68, 84), C(48, 44, 58))
		end,
		floorColor = P.ink,
		floorSize = 14,
		ceiling = C(40, 36, 48),
		coffer = C(52, 46, 62),
		accent = P.red,
	},
	cafe = {
		wall = P.ochre,
		paper = function()
			return Paints.paper("cafe", "stripe", C(206, 148, 58), C(222, 190, 128), P.burgundy)
		end,
		paperSize = 8,
		dado = C(126, 54, 38),
		wood = true,
		trim = P.ivory,
		floor = function()
			return Paints.checker("cafe", C(214, 196, 158), C(132, 48, 44))
		end,
		floorColor = P.marble,
		floorSize = 12,
		ceiling = C(168, 122, 70),
		coffer = C(196, 152, 92),
		accent = P.ochre,
	},
	vip = {
		wall = P.wine,
		paper = function()
			return Paints.paper("vip", "fan", C(66, 18, 34), C(96, 26, 44), P.ochre)
		end,
		paperSize = 9,
		dado = C(44, 22, 28),
		wood = true,
		trim = P.brass,
		floor = function()
			return Paints.parquet("vip", C(96, 54, 36), C(58, 32, 26))
		end,
		floorColor = P.walnut,
		floorSize = 8,
		ceiling = C(52, 20, 30),
		coffer = C(84, 28, 42),
		rug = { P.wine, P.ink, P.ochre },
		accent = P.ochre,
	},
	staff = {
		wall = C(150, 146, 122),
		paper = function()
			return Paints.paper("staff", "plain", C(160, 152, 122), C(150, 144, 118), P.teal)
		end,
		paperSize = 12,
		dado = C(74, 94, 84),
		wood = false,
		trim = C(204, 190, 156),
		floor = function()
			return Paints.parquet("staff", C(140, 104, 66), C(108, 78, 50))
		end,
		floorColor = P.walnut,
		floorSize = 10,
		ceiling = C(120, 110, 90),
		coffer = C(146, 136, 110),
		accent = P.teal,
	},
	ballroom = {
		wall = C(206, 180, 140),
		paper = function()
			return Paints.paper("ballroom", "damask", C(204, 176, 134), C(214, 188, 146), C(178, 130, 74))
		end,
		paperSize = 10,
		dado = C(150, 60, 58),
		wood = false,
		trim = P.brass,
		floor = function()
			return Paints.parquet("ballroom", C(188, 132, 74), C(142, 90, 50))
		end,
		floorColor = P.walnut,
		floorSize = 11,
		ceiling = C(142, 100, 66),
		coffer = C(176, 132, 90),
		accent = P.burgundy,
	},
	tailor = {
		wall = P.burgundy,
		paper = function()
			return Paints.paper("tailor", "stripe", C(112, 34, 46), C(92, 26, 38), P.brass)
		end,
		paperSize = 7,
		dado = C(70, 40, 28),
		wood = true,
		trim = P.brass,
		floor = function()
			return Paints.parquet("bar", C(112, 66, 40), C(70, 40, 28))
		end,
		floorColor = P.walnut,
		floorSize = 8,
		ceiling = C(62, 36, 28),
		coffer = C(96, 54, 36),
		rug = { P.deepTeal, P.ink, P.brass },
		accent = P.teal,
	},
	nighthall = {
		wall = C(66, 78, 124),
		paper = function()
			return Paints.paper("nighthall", "star", C(50, 60, 106), C(50, 60, 106), P.ivory)
		end,
		paperSize = 14,
		dado = C(28, 34, 70),
		wood = false,
		trim = P.brass,
		floor = function()
			return Paints.marble("night", C(120, 126, 158), C(70, 78, 118), C(24, 28, 58), P.brass)
		end,
		floorColor = P.night,
		floorSize = 10,
		ceiling = C(34, 40, 78),
		coffer = C(46, 56, 104),
		accent = P.night,
	},
	night = {
		wall = C(38, 48, 92),
		paper = function()
			return Paints.paper("night", "star", C(36, 46, 90), C(36, 46, 90), P.ochre)
		end,
		paperSize = 9,
		dado = C(26, 28, 56),
		wood = false,
		trim = P.brass,
		floor = function()
			return Paints.checker("night", C(150, 150, 168), C(44, 52, 96))
		end,
		floorColor = P.night,
		floorSize = 14,
		ceiling = C(28, 34, 70),
		coffer = C(38, 46, 92),
		rug = { P.night, P.burgundy, P.brass },
		accent = P.night,
	},
}

local Module = {}
function Module.of(name: any): Theme
	return Themes[if type(name) == "string" then name else "teal"] or Themes.teal
end
return Module
