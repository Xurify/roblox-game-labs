--!strict
-- The shape of the desert, shared by the server (walkers follow it), the client (dune meshes, planted feet)
-- and the specs. Dunes are long wandering crests: a gentle windward rise, a knife edge, a steep slip face.

local Dunes = {}

Dunes.FLOOR = -16 -- trough height; port decks and walker decks sit well above it
Dunes.SPACING = 132 -- mean distance between crests
Dunes.SLIP = 0.3 -- share of the spacing taken by the steep face

local ANGLE = 0.38
local CA, SA = math.cos(ANGLE), math.sin(ANGLE)
local noise, clamp, floor = math.noise, math.clamp, math.floor

export type Region = { x: number, z: number, half: number }
local PORT = { x = 50, z = 0, half = 330 }
local regions: { Region } = {
	PORT,
	{ x = 4200, z = 0, half = 1500 },
	{ x = 8600, z = 0, half = 1500 },
	{ x = 13000, z = 0, half = 1500 },
}

-- (x, z) <-> (along the crest, across it)
function Dunes.toCrest(x: number, z: number): (number, number)
	return x * CA + z * SA, -x * SA + z * CA
end

function Dunes.fromCrest(c: number, w: number): (number, number)
	return c * CA - w * SA, c * SA + w * CA
end

-- Calm where people play, towering at the rim.
function Dunes.swell(x: number, z: number): number
	local best = 2.6
	for _, r in regions do
		local d = math.max(math.abs(x - r.x), math.abs(z - r.z)) - r.half
		local near = if r == PORT then 0.28 else 1
		local k = clamp(d / 420, 0, 1)
		best = math.min(best, near + (2.6 - near) * k * k * (3 - 2 * k))
	end
	return best
end

-- Where crest k runs, measured across the wind, at distance c along it.
function Dunes.crest(k: number, c: number): number
	return k * Dunes.SPACING + 78 * noise(c / 410, k * 0.37 + 5.1) + 16 * noise(c / 130, k * 0.7 + 1.3)
end

function Dunes.crestHeight(k: number, c: number): number
	return clamp(8 + 14 * noise(c / 300, k * 0.61, 7.3), 1.5, 17)
end

-- Height above the trough for a point t (0..1) of the way from crest k to crest k + 1.
function Dunes.profile(t: number, from: number, to: number): number
	if t < Dunes.SLIP then
		local u = 1 - t / Dunes.SLIP
		return from * u ^ 1.35
	end
	local u = (t - Dunes.SLIP) / (1 - Dunes.SLIP)
	return to * u ^ 1.55
end

-- Ground height, and which crest interval the point is in.
function Dunes.height(x: number, z: number): (number, number, number)
	local c, w = Dunes.toCrest(x, z)
	local k = floor(w / Dunes.SPACING)
	while Dunes.crest(k, c) > w do
		k -= 1
	end
	while Dunes.crest(k + 1, c) <= w do
		k += 1
	end
	local a, b = Dunes.crest(k, c), Dunes.crest(k + 1, c)
	local t = (w - a) / math.max(1, b - a)
	local h = Dunes.profile(t, Dunes.crestHeight(k, c), Dunes.crestHeight(k + 1, c))
	return Dunes.FLOOR + h * Dunes.swell(x, z), k, t
end

-- What a long-legged walker feels: the average under its feet, so it rides over crests smoothly.
function Dunes.ride(x: number, z: number, heading: number, length: number): number
	local dx, dz = math.sin(heading) * length * 0.5, math.cos(heading) * length * 0.5
	local sum = (Dunes.height(x, z)) + (Dunes.height(x + dx, z + dz)) + (Dunes.height(x - dx, z - dz))
	return sum / 3
end

-- The highest sand under a hull: a sharp crest can stand well above the average.
function Dunes.peak(x: number, z: number, heading: number, length: number): number
	local best = -math.huge
	for i = -3, 3 do
		local d = i / 6 * length
		best = math.max(best, (Dunes.height(x + math.sin(heading) * d, z + math.cos(heading) * d)))
	end
	return best
end

return Dunes
