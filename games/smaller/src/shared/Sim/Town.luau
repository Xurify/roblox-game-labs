--!strict
-- What can be brought, and where it stands in the tiny town for ever. The town lies behind the hall's far wall.
local Town = {}

export type Thing = {
	id: string,
	name: string,
	weight: number, -- 1 light, 2, 3 heavy: slower and lower jumps once you are small
	loud: number, -- how far the cat notices it
	from: number, -- shown on the shelf from this many things in the town
	x: number, -- its place in the town
	z: number,
	folk: number, -- how many move in because of it
}
Town.Things = {
	{ id = "lamp", name = "Lamp", weight = 1, loud = 1, from = 0, x = 520, z = 150, folk = 2 },
	{ id = "cake", name = "Cake", weight = 1, loud = 1, from = 0, x = 503, z = 133, folk = 2 },
	{ id = "globe", name = "Snow globe", weight = 2, loud = 1, from = 0, x = 566, z = 150, folk = 2 },
	{ id = "music", name = "Music box", weight = 1, loud = 1.35, from = 0, x = 503, z = 167, folk = 2 },
	{ id = "teacup", name = "Teacup", weight = 1, loud = 1, from = 1, x = 538, z = 170, folk = 2 },
	{ id = "candle", name = "Candle", weight = 1, loud = 1.2, from = 2, x = 538, z = 130, folk = 2 },
	{ id = "clock", name = "Clock", weight = 3, loud = 1.35, from = 2, x = 548, z = 150, folk = 3 },
	{ id = "boat", name = "Toy boat", weight = 2, loud = 1, from = 3, x = 520, z = 184, folk = 2 },
	{ id = "plant", name = "Plant", weight = 2, loud = 1, from = 4, x = 520, z = 116, folk = 2 },
	{ id = "drum", name = "Drum", weight = 2, loud = 1.5, from = 5, x = 576, z = 122, folk = 3 },
} :: { Thing }
Town.Of = {} :: { [string]: Thing }
for _, t in Town.Things do
	Town.Of[t.id] = t
end
Town.Area = { x0 = 472, x1 = 592, z0 = 96, z1 = 204 }
Town.Gate = { x = 478, z = 150 }

-- solid pieces of the town: walls around it. The things and houses are small enough to walk around, not through.
function Town.solids(): any
	local a = Town.Area
	local function b(kind: string, x0: number, x1: number, y1: number, z0: number, z1: number): any
		return { kind = kind, x0 = x0, x1 = x1, y0 = 0, y1 = y1, z0 = z0, z1 = z1 }
	end
	return {
		b("townwall", 464, a.x0, 40, a.z0 - 8, 147),
		b("townwall", 464, a.x0, 40, 153, a.z1 + 8),
		b("townwall", a.x0, a.x1, 40, a.z0 - 8, a.z0),
		b("townwall", a.x0, a.x1, 40, a.z1, a.z1 + 8),
		b("townwall", a.x1, a.x1 + 8, 40, a.z0 - 8, a.z1 + 8),
	}
end

-- the four on the shelf tonight: first what the town does not have yet, in the order it appears
function Town.shelf(have: { [string]: number }, count: number, random: () -> number, need: number): { string }
	local fresh, rest = {}, {}
	for _, t in Town.Things do
		if (have[t.id] or 0) == 0 and count >= t.from then
			table.insert(fresh, t.id)
		elseif (have[t.id] or 0) > 0 then
			table.insert(rest, t.id)
		end
	end
	table.sort(rest, function(p, q)
		return have[p] < have[q] or (have[p] == have[q] and p < q)
	end)
	local out = {}
	while #out < need and (#fresh > 0 or #rest > 0) do
		if #fresh > 0 then
			table.insert(
				out,
				table.remove(fresh, math.min(#fresh, 1 + math.floor(random() * math.min(4, #fresh)))) :: string
			)
		else
			table.insert(out, table.remove(rest, 1) :: string)
		end
	end
	return out
end

return Town
