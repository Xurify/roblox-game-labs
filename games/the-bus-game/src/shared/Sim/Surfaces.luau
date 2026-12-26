--!strict
--[[ Surfaces: what every kind of thing is made of, in each version of the look. No Roblox globals, the specs read it.
  Surfaces.of(kind, version) -> Made     material (a name of Enum.Material) and the skin a mesh wears over it
Versions: "A" the plaster of 25 December 2026, only to compare. "B" the calmest built-in materials. "C" our own even skin, the
default. "D" smooth plastic in a light that makes no spots. docs/look.md, "One place for every surface", says why. ]]
local Surfaces = {}

export type Version = "A" | "B" | "C" | "D"
export type Made = {
	material: string,
	skin: string?, -- a key of SKINS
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
} :: { [string]: { roughness: number } }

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

local KINDS: { [string]: { [Version]: Made } } = {
	paint = flat("Plaster"), -- whatever says nothing: walls, ceilings, animals, small things
	plain = flat("SmoothPlastic"), -- the same, for what was plastic in A
	wood = flat("Wood"), -- painted or varnished wood: counters, frames, furniture
	cloth = flat("Fabric"), -- coats, hats, seats, bags
	wool = flat("Fabric"), -- knitted things and fur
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

-- knit, felt and weave are drawn into cloth only in the old look
function Surfaces.woven(version: string): boolean
	return version == "A"
end

return Surfaces
