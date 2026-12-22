--!strict
-- Where every tree, rock, fern and mushroom stands. Pure and seeded, so the server can build the hidden
-- colliders and each client can place the matching sculpted meshes without sending a single one of them.

export type Prop = { kind: string, x: number, z: number, s: number, r: number, v: number }

local Layout = {}

Layout.TrunkRadius = 4.4 -- studs at chest height for a tree of scale 1

Layout.RockRadius = 5.6 -- a boulder of scale 1
Layout.StumpRadius = 8.6

-- How wide something solid is, `up` studs above its foot. The camera and the colliders both trust this.
function Layout.girth(kind: string, s: number, up: number): number
	if kind == "tree" then
		return Layout.TrunkRadius * s * (1 + 0.85 * math.exp(-math.max(up, 0) / (3.4 * s)))
	elseif kind == "stump" then
		return if up < 13 * s then Layout.StumpRadius * s else 0
	elseif kind == "rock" then
		local top = 6.6 * s
		return if up < top then Layout.RockRadius * 1.2 * s * math.sqrt(1 - (math.max(up, 0) / top) ^ 2) else 0
	end
	return 0
end

local function rng(seed: number): () -> number
	local s = seed
	return function(): number
		s = (s * 1103515245 + 12345) % 2147483648
		return (s // 256 % 65536) / 65536
	end
end

function Layout.build(arena: any, land: any, seed: number?): { Prop }
	local roll = rng(seed or 90210)
	local out: { Prop } = {}
	local oz = arena.Origin.z
	local half = arena.HalfSize

	local keepOut: { { number } } = { { 0, -36, 46 }, { 0, 4, 34 }, { arena.Beacon.x, arena.Beacon.z + oz, 26 } }
	for _, h in arena.Hotspots do
		table.insert(keepOut, { h.x, h.z + oz, 27 })
	end
	for _, list in { arena.MonsterSpawns, arena.HunterDrops } do
		for _, h in list do
			table.insert(keepOut, { h.x, h.z + oz, 13 })
		end
	end
	for _, h in arena.Perches do
		table.insert(keepOut, { h.x, h.z + oz, 15 })
	end

	-- Grid buckets so spacing checks stay cheap.
	local cells: { [string]: { Prop } } = {}
	local function clear(x: number, z: number, gap: number, layer: string): boolean
		local cx, cz = x // 24, z // 24
		for ix = cx - 1, cx + 1 do
			for iz = cz - 1, cz + 1 do
				for _, p in cells[layer .. ix .. ":" .. iz] or {} do
					if (p.x - x) ^ 2 + (p.z - z) ^ 2 < gap * gap then
						return false
					end
				end
			end
		end
		return true
	end
	local function put(layer: string, p: Prop)
		local key = layer .. (p.x // 24) .. ":" .. (p.z // 24)
		cells[key] = cells[key] or {}
		table.insert(cells[key], p)
		table.insert(out, p)
	end
	local function blocked(x: number, z: number, pad: number): boolean
		for _, k in keepOut do
			if (x - k[1]) ^ 2 + (z - k[2]) ^ 2 < (k[3] + pad) ^ 2 then
				return true
			end
		end
		return false
	end

	for _, h in arena.Perches do
		put("big", { kind = "stump", x = h.x, z = h.z + oz, s = 0.9 + roll() * 0.25, r = roll() * 6.28, v = 1 })
	end

	-- Giants: a wall of trunks round the lodge yard and the valley, spaced glades in the hunting ground.
	for _ = 1, 2600 do
		local x = (roll() - 0.5) * 480
		local z = -120 + roll() * 830
		local w = land.wall(x, z)
		local inArena = z > oz - half - 10
		local lane = math.abs(x) < 30 and z > -20 and z < oz - half + 40
		-- A break in the canopy keeps the moon over the gate from the lodge porch.
		lane = lane or (z > 34 and z < oz - half + 30 and math.abs(x + (z - 34) * 0.2) < 46)
		if not lane and w < 0.72 and not blocked(x, z, 4) then
			local gap = if inArena and w < 0.05 then 31 else 19
			if clear(x, z, gap, "big") then
				local s = 0.72 + roll() * 0.62
				put("big", { kind = "tree", x = x, z = z, s = s, r = roll() * 6.28, v = 1 + math.floor(roll() * 3) })
			end
		end
	end
	for _ = 1, 700 do
		local x = (roll() - 0.5) * 420
		local z = -100 + roll() * 790
		local w = land.wall(x, z)
		if
			w < 0.5
			and math.abs(x) > 13
			and not blocked(x, z, -4)
			and clear(x, z, 11, "big")
			and clear(x, z, 22, "rock")
		then
			local kind = if roll() < 0.24 then "log" else "rock"
			local size = 0.6 + roll() ^ 2 * 1.5
			put("rock", {
				kind = kind,
				x = x,
				z = z,
				-- a fallen log is something you hop, never a wall
				s = if kind == "log" then 0.6 + (size - 0.6) * 0.27 else size,
				r = roll() * 6.28,
				v = 1 + math.floor(roll() * 2),
			})
		end
	end

	-- Glowing mushrooms cluster at the feet of trees; ferns fill the ground everywhere else.
	local trees = {}
	for _, p in out do
		if p.kind == "tree" or p.kind == "log" then
			table.insert(trees, p)
		end
	end
	for _, t in trees do
		if roll() < 0.42 and land.wall(t.x, t.z) < 0.3 then
			local a = roll() * 6.28
			local d = (if t.kind == "tree" then 7.2 else 4) * t.s + roll() * 2
			local x, z = t.x + math.cos(a) * d, t.z + math.sin(a) * d
			if math.abs(x) > 9 or z > oz - half then
				put("low", {
					kind = "shroom",
					x = x,
					z = z,
					s = 0.6 + roll() * 0.9,
					r = roll() * 6.28,
					v = 1 + math.floor(roll() * 2),
				})
			end
		end
	end
	for _ = 1, 3600 do
		local x = (roll() - 0.5) * 430
		local z = -70 + roll() * 740
		local w = land.wall(x, z)
		local thick = math.noise(x / 28, z / 28, 1.5)
		if w < 0.3 and thick > -0.12 and land.path(x, z) < 0.05 and land.wet(x, z) < 0.3 then
			if
				not (math.abs(x) < 27 and z > -62 and z < 13)
				and clear(x, z, 7.5, "low")
				and clear(x, z, 6.5, "big")
			then
				put("low", {
					kind = "fern",
					x = x,
					z = z,
					s = 0.7 + roll() * 0.9,
					r = roll() * 6.28,
					v = 1 + math.floor(roll() * 2),
				})
			end
		end
	end
	return out
end

return Layout
