--!strict
--[[ What lies in the dream and can come home. The order is the order of the row on the screen: the deeper, the further right.
  from     first layer it lies in (1 = from the start, 3 = after a minute)
  weight   small, medium, great: how fast you still are
  rare     lies in one of so many dreams, and only once
]]
local Things = {}

export type Weight = "small" | "medium" | "great"
export type Thing = { id: string, name: string, from: number, weight: Weight, rare: number? }

Things.list = {
	{ id = "sock", name = "A very long sock", from = 1, weight = "small" },
	{ id = "button", name = "A button", from = 1, weight = "small" },
	{ id = "sheep", name = "A sheep", from = 1, weight = "medium" },
	{ id = "sea", name = "A small sea", from = 2, weight = "small" },
	{ id = "cloud", name = "A cloud", from = 2, weight = "medium" },
	{ id = "teapot", name = "A pot of stars", from = 2, weight = "medium" },
	{ id = "moon", name = "The moon", from = 3, weight = "medium" },
	{ id = "door", name = "A door", from = 3, weight = "great" },
	{ id = "whale", name = "A sleeping whale", from = 3, weight = "medium", rare = 6 },
	{ id = "train", name = "A train", from = 4, weight = "medium" },
	{ id = "sun", name = "The sun", from = 4, weight = "great", rare = 8 },
	{ id = "tree", name = "A tree, upside down", from = 5, weight = "great" },
	{ id = "rainbow", name = "A rolled-up rainbow", from = 5, weight = "great", rare = 10 },
	{ id = "clock", name = "A clock that runs backwards", from = 6, weight = "great" },
	-- lies there while one of them lives under your bed
	{ id = "light", name = "A night light", from = 1, weight = "small" },
} :: { Thing }

Things.by = {} :: { [string]: Thing }
for _, t in Things.list do
	Things.by[t.id] = t
end

Things.LIGHT = "light"

-- What may lie in this layer: mostly what is new here, a little of what was above. Rare ones are not in it.
function Things.pool(layer: number): { Thing }
	local out: { Thing } = {}
	for _, t in Things.list do
		if not t.rare and t.id ~= Things.LIGHT and t.from <= layer then
			local age = layer - t.from
			for _ = 1, if age == 0 then 4 elseif age == 1 then 2 else 1 do
				table.insert(out, t)
			end
		end
	end
	return out
end

-- Which rare things this dream has, and in which layer they lie. `next` gives a number from 0 to 1.
function Things.rares(next: () -> number, layers: number): { [number]: { Thing } }
	local out: { [number]: { Thing } } = {}
	for _, t in Things.list do
		local odds = t.rare
		if odds and next() < 1 / odds and t.from <= layers then
			out[t.from] = out[t.from] or {}
			table.insert(out[t.from], t)
		end
	end
	return out
end

return Things
