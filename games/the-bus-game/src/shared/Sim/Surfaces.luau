--!strict
--[[ Surfaces: what every kind of thing is made of, in each version of the look. No Roblox globals, the specs read it.
  Surfaces.of(kind, version) -> Made     material (a name of Enum.Material), the skin a mesh wears over it, or a drawing
  Surfaces.DRAWINGS.tartan(u, v)         how much dark ink lies on the paint at a place of the picture, 0 to 1; repeats
Versions: "A" the plaster of 25 December 2026, only to compare. "B" the calmest built-in materials. "C" our own even skin, the
default. "D" smooth plastic in a light that makes no spots. docs/look.md, "One place for every surface", says why. ]]
local Surfaces = {}

export type Version = "A" | "B" | "C" | "D"
export type Made = {
	material: string,
	skin: string?, -- a key of SKINS
	drawing: string?, -- a key of DRAWINGS, where no skin brings it
}

Surfaces.VERSIONS = { "A", "B", "C", "D" } :: { Version }
Surfaces.DEFAULT = "C" :: Version
Surfaces.FALLBACK = "B" :: Version -- when the engine refuses the pictures of a skin
Surfaces.LIGHTS = { "soft", "old" }
Surfaces.LIGHT = "soft"

-- how rough a skin is: 1 = chalk. The pictures are one even colour each, so the painted colours of the mesh stay as they are
Surfaces.SKINS = {
	matte = { roughness = 1 },
	satin = { roughness = 0.62 }, -- brass and tin: a wide soft light instead of a spot
	tartan = { roughness = 1, drawing = "tartan" },
	striped = { roughness = 1, drawing = "striped" },
} :: { [string]: { roughness: number, drawing: string? } }

-- What somebody designed for a coat, not the grain of a cloth: flat ink on the painted colour, without threads. A shape can wear
-- one skin only, so the ink lies in the picture of the skin itself. The colour under it stays the one of the shape, so one
-- picture does for every coat
Surfaces.INK = { 44, 24, 38 }
local EDGE = 0.023 -- of one repeat: just enough that no edge has steps
local function band(x: number, from: number, to: number): number
	local d = math.min(x - from, to - x)
	return math.clamp(d / EDGE + 0.5, 0, 1)
end
Surfaces.DRAWINGS = {
	-- a broad band and a thin line, both ways. Where two bands cross it is darkest
	tartan = function(u: number, v: number): number
		local a, b = (u * 6) % 1, (v * 6 + 0.38) % 1
		local broad = band(a, 0.02, 0.42) + band(b, 0.02, 0.42)
		local line = math.max(band(a, 0.675, 0.745), band(b, 0.675, 0.745))
		return math.max(broad * 0.25, line * 0.42)
	end,
	striped = function(_: number, v: number): number
		return band((v * 8) % 1, 0.5, 0.99) * 0.36
	end,
} :: { [string]: (number, number) -> number }

-- the same in every version: a pattern belongs to it, or the shine does
local function always(material: string): { [Version]: Made }
	local made = { material = material }
	return { A = made, B = made, C = made, D = made }
end
-- no pattern: only the colours we painted. `old` is what it was made of before
local function flat(old: string): { [Version]: Made }
	return {
		A = { material = old },
		B = { material = "Cardboard" },
		C = { material = "Cardboard", skin = "matte" },
		D = { material = "SmoothPlastic" },
	}
end

-- cloth with a drawing on it: in the skin where there is one, else as a nearly white picture that the paint shines through
local function drawn(what: string): { [Version]: Made }
	return {
		A = { material = "Fabric" }, -- there Folk/Shape puts its woven one on
		B = { material = "Cardboard", drawing = what },
		C = { material = "Cardboard", skin = what },
		D = { material = "SmoothPlastic", drawing = what },
	}
end

local KINDS: { [string]: { [Version]: Made } } = {
	paint = flat("Plaster"), -- whatever says nothing: walls, ceilings, animals, small things
	plain = flat("SmoothPlastic"), -- the same, for what was plastic in A
	wood = flat("Wood"), -- painted or varnished wood: counters, frames, furniture
	cloth = flat("Fabric"), -- coats, hats, seats, bags
	wool = flat("Fabric"), -- knitted things and fur
	tartan = drawn("tartan"),
	striped = drawn("striped"),
	leather = flat("Leather"),
	card = flat("Cardboard"),
	leaf = flat("SmoothPlastic"), -- tree tops, hedges, grass that is carved
	bark = flat("Concrete"),
	matt = flat("Concrete"), -- brick and stone of houses with painted joints, walls with a picture (see `picture`)
	boards = flat("WoodPlanks"), -- painted walls of boards: their joints are carved
	mud = flat("Concrete"),
	metal = {
		A = { material = "Metal" },
		B = { material = "Rubber" },
		C = { material = "Rubber", skin = "satin" },
		D = { material = "SmoothPlastic" },
	},
	-- a painted picture lies on it and brings the colour: only the light on it comes from the material
	picture = always("Concrete"),
	floorboards = always("WoodPlanks"),
	stone = always("Slate"),
	cobble = always("Cobblestone"),
	brick = always("Brick"),
	concrete = always("Concrete"),
	turf = always("Grass"),
	sand = always("Sand"),
	snow = always("Snow"),
	ice = always("Ice"),
	glass = always("Glass"),
	sweet = always("SmoothPlastic"), -- meant to shine: eyes, sweets, slime, wet things
	glow = always("Neon"),
}
Surfaces.KINDS = KINDS

function Surfaces.of(kind: string, version: string): Made
	local made = KINDS[kind] or KINDS.paint
	return made[version :: Version] or made[Surfaces.DEFAULT]
end

-- knit, felt and weave are drawn into cloth only in the old look. A tartan is no grain: it has a kind of its own
function Surfaces.woven(version: string): boolean
	return version == "A"
end

return Surfaces
