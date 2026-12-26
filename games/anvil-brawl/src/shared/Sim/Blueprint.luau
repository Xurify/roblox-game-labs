--!strict
-- Weapon blueprints on a snap grid: validation, stats, serialization, random generation.
-- Pure: the config table is passed in. Connectivity here uses union-find so it stays
-- independent from Assembler's BFS (the signature spec cross-checks the two).

export type Placement = { p: string, x: number, y: number }
export type Blueprint = {
	parts: { Placement },
	name: string?,
	material: string?,
	mutation: string?,
	skin: string?,
}
export type Budget = { weight: number, power: number }
export type Result = { ok: boolean, errors: { string }, weight: number, power: number }
export type Stats = {
	damage: number,
	cooldown: number,
	reach: number,
	knock: number,
	thrust: number,
	magnet: number,
	arcs: number,
	whirl: boolean,
	crit: number,
	burn: number,
	weight: number,
	power: number,
	mass: number,
	parts: number,
	tags: { string },
}

local Blueprint = {}

local function key(x: number, y: number): string
	return x .. "," .. y
end

local function isInt(n: any): boolean
	return type(n) == "number" and n == n and math.floor(n) == n
end

-- Budget-free cost totals. Unknown parts count 0 (they fail validation anyway).
function Blueprint.cost(bp: Blueprint, cfg: any): (number, number)
	local w, p = 0, 0
	for _, pl in bp.parts do
		local def = cfg.Parts[pl.p]
		if def then
			w += def.weight
			p += def.power
		end
	end
	return w, p
end

-- unlocked == nil means every part is allowed.
function Blueprint.validate(bp: Blueprint, budget: Budget, cfg: any, unlocked: { [string]: boolean }?): Result
	local errors: { string } = {}
	local g = cfg.Grid
	local parts = bp.parts
	if type(parts) ~= "table" or #parts == 0 then
		return { ok = false, errors = { "empty" }, weight = 0, power = 0 }
	end
	if #parts > g.MaxParts then
		table.insert(errors, "too many parts")
	end
	local cells: { [string]: number } = {}
	local structural = true
	for i, pl in parts do
		if type(pl) ~= "table" or not isInt(pl.x) or not isInt(pl.y) then
			table.insert(errors, "bad placement " .. i)
			structural = false
			continue
		end
		if cfg.Parts[pl.p] == nil then
			table.insert(errors, "unknown part " .. tostring(pl.p))
			structural = false
		elseif unlocked and not unlocked[pl.p] then
			table.insert(errors, "locked part " .. pl.p)
		end
		if pl.x < g.MinX or pl.x > g.MaxX or pl.y < g.MinY or pl.y > g.MaxY then
			table.insert(errors, "out of grid " .. key(pl.x, pl.y))
			structural = false
		end
		local k = key(pl.x, pl.y)
		if cells[k] then
			table.insert(errors, "overlap " .. k)
			structural = false
		end
		cells[k] = i
	end
	local root = cells[key(0, 0)]
	if root == nil or parts[root].p ~= "handle" then
		table.insert(errors, "grip cell (0,0) needs a Haft")
		structural = false
	end
	if structural then
		-- Union-find over 4-neighbours.
		local parent: { number } = {}
		for i = 1, #parts do
			parent[i] = i
		end
		local function find(i: number): number
			while parent[i] ~= i do
				parent[i] = parent[parent[i]]
				i = parent[i]
			end
			return i
		end
		for i, pl in parts do
			for _, d in { { 1, 0 }, { 0, 1 } } do
				local j = cells[key(pl.x + d[1], pl.y + d[2])]
				if j then
					parent[find(i)] = find(j)
				end
			end
		end
		local r = find(root :: number)
		for i = 1, #parts do
			if find(i) ~= r then
				table.insert(errors, "floating part at " .. key(parts[i].x, parts[i].y))
				break
			end
		end
	end
	local w, p = Blueprint.cost(bp, cfg)
	if w > budget.weight then
		table.insert(errors, string.format("over weight budget %d/%d", w, budget.weight))
	end
	if p > budget.power then
		table.insert(errors, string.format("over power budget %d/%d", p, budget.power))
	end
	return { ok = #errors == 0, errors = errors, weight = w, power = p }
end

-- Combat stats. mods: { material, mutation, weekly } tables from config (optional).
function Blueprint.stats(bp: Blueprint, cfg: any, mods: { material: any?, mutation: any?, weekly: any? }?): Stats
	local s = cfg.Swing
	local dmg, knock, thrust, magnet, arcs, crit, mass = 0, 0, 0, 0, 0, 0, 0
	local springs, chains, rockets, gyros, maxY = 0, 0, 0, 0, 0
	for _, pl in bp.parts do
		local def = cfg.Parts[pl.p]
		if not def then
			continue
		end
		dmg += def.damage or 0
		knock += def.knock or 0
		thrust += def.thrust or 0
		magnet = math.max(magnet, def.radius or 0)
		arcs += def.arcs or 0
		crit = math.max(crit, def.crit or 0)
		mass += def.mass
		maxY = math.max(maxY, pl.y)
		if pl.p == "spring" then
			springs += 1
		elseif pl.p == "chain" then
			chains += 1
		elseif pl.p == "rocket" then
			rockets += 1
		elseif pl.p == "gyro" then
			gyros += 1
		end
	end
	local w, p = Blueprint.cost(bp, cfg)
	dmg *= s.ChainDamageMult ^ math.min(chains, 4)
	knock = (knock + w) * (1 + s.SpringKnockMult * springs)
	local cd = s.BaseCooldown + w * s.WeightCooldown - springs * s.SpringCooldown - rockets * s.RocketCooldown
	local reachMult, speedMult, burn = 1, 1, 0
	local tags: { string } = {}
	local m: { material: any?, mutation: any?, weekly: any? } = mods or { material = nil, mutation = nil, weekly = nil }
	if m.material then
		dmg *= m.material.dmg
		speedMult *= m.material.speed
	end
	if m.mutation then
		dmg *= m.mutation.dmg
		speedMult *= m.mutation.speed
		reachMult *= m.mutation.reach
		burn = m.mutation.burn or 0
		if m.mutation.id ~= "none" then
			table.insert(tags, m.mutation.name)
		end
	end
	if m.weekly then
		thrust *= m.weekly.thrust or 1
		knock *= m.weekly.knock or 1
		magnet *= m.weekly.magnet or 1
		if arcs > 0 then
			arcs += m.weekly.arcs or 0
		end
	end
	cd = math.clamp(cd / speedMult, s.MinCooldown, s.MaxCooldown)
	return {
		damage = math.floor(dmg * 10 + 0.5) / 10,
		cooldown = cd,
		reach = ((maxY + 1) * cfg.Grid.Cell + s.ArmReach) * reachMult,
		knock = knock,
		thrust = thrust,
		magnet = magnet,
		arcs = arcs,
		whirl = gyros > 0,
		crit = crit,
		burn = burn,
		weight = w,
		power = p,
		mass = mass,
		parts = #bp.parts,
		tags = tags,
	}
end

function Blueprint.serialize(bp: Blueprint): string
	local out = {}
	for _, pl in bp.parts do
		table.insert(out, string.format("%s:%d:%d", tostring(pl.p), pl.x, pl.y))
	end
	return table.concat(out, ";")
end

function Blueprint.deserialize(s: string): Blueprint
	local parts: { Placement } = {}
	for chunk in string.gmatch(s, "[^;]+") do
		local p, x, y = string.match(chunk, "^([%w_]+):(%-?%d+):(%-?%d+)$")
		if p and x and y then
			table.insert(parts, { p = p, x = tonumber(x) :: number, y = tonumber(y) :: number })
		end
	end
	return { parts = parts }
end

-- Sanitise untrusted client data into a Blueprint shape (never trusts types).
function Blueprint.fromAny(raw: any): Blueprint?
	if type(raw) ~= "table" or type(raw.parts) ~= "table" then
		return nil
	end
	local parts: { Placement } = {}
	for i, pl in raw.parts do
		if type(i) ~= "number" or i > 64 or type(pl) ~= "table" then
			return nil
		end
		if type(pl.p) ~= "string" or not isInt(pl.x) or not isInt(pl.y) or #pl.p > 16 then
			return nil
		end
		table.insert(parts, { p = pl.p, x = pl.x, y = pl.y })
	end
	return { parts = parts }
end

function Blueprint.copy(bp: Blueprint): Blueprint
	local parts: { Placement } = {}
	for _, pl in bp.parts do
		table.insert(parts, { p = pl.p, x = pl.x, y = pl.y })
	end
	return { parts = parts, name = bp.name, material = bp.material, mutation = bp.mutation, skin = bp.skin }
end

-- Free neighbour cells of the current structure (the glowing snap sockets).
function Blueprint.sockets(bp: Blueprint, cfg: any): { { x: number, y: number } }
	local g = cfg.Grid
	local used: { [string]: boolean } = {}
	for _, pl in bp.parts do
		used[key(pl.x, pl.y)] = true
	end
	local out = {}
	if not used[key(0, 0)] then
		return { { x = 0, y = 0 } }
	end
	local seen: { [string]: boolean } = {}
	for _, pl in bp.parts do
		for _, d in { { 0, 1 }, { -1, 0 }, { 1, 0 }, { 0, -1 } } do
			local x, y = pl.x + d[1], pl.y + d[2]
			local k = key(x, y)
			if x >= g.MinX and x <= g.MaxX and y >= g.MinY and y <= g.MaxY and not used[k] and not seen[k] then
				seen[k] = true
				table.insert(out, { x = x, y = y })
			end
		end
	end
	return out
end

-- Random blueprints for specs and bot loadouts.
-- mode "structural": connected, grip at (0,0), known parts, random size.
-- mode "garbage": anything goes (bad cells, overlaps, unknown ids, missing grip).
function Blueprint.random(rng: any, cfg: any, mode: string, maxParts: number?, allowed: { string }?): Blueprint
	local pool = allowed or cfg.PartOrder
	local count = rng:int(1, maxParts or 10)
	if mode == "garbage" then
		local parts: { Placement } = {}
		for _ = 1, count do
			local p = if rng:next() < 0.15 then "bogus" else rng:pick(pool)
			table.insert(parts, { p = p, x = rng:int(-4, 4), y = rng:int(-2, 8) })
		end
		return { parts = parts }
	end
	local bp: Blueprint = { parts = { { p = "handle", x = 0, y = 0 } } }
	for _ = 2, count do
		local socks = Blueprint.sockets(bp, cfg)
		if #socks == 0 then
			break
		end
		local s = rng:pick(socks)
		table.insert(bp.parts, { p = rng:pick(pool), x = s.x, y = s.y })
	end
	return bp
end

-- A budget-aware build for bots: greedy best damage that fits.
function Blueprint.botBuild(rng: any, cfg: any, budget: Budget, allowed: { string }): Blueprint
	local best: Blueprint = Blueprint.copy(cfg.Presets.starter)
	local bestScore = -1
	for _ = 1, 40 do
		local bp = Blueprint.random(rng, cfg, "structural", 9, allowed)
		local r = Blueprint.validate(bp, budget, cfg)
		if r.ok then
			local st = Blueprint.stats(bp, cfg)
			local score = st.damage / st.cooldown + st.thrust * 0.05 + rng:next()
			if score > bestScore then
				bestScore, best = score, bp
			end
		end
	end
	return best
end

export type CounterRebuild = {
	bp: Blueprint,
	partId: string,
	partName: string,
	counterKey: "damage" | "reach" | "speed",
}

local COUNTER_PARTS: { [string]: { string } } = {
	reach = { "rocket", "spring", "chain", "handle", "blade", "hammer" },
	speed = { "hammer", "blade", "chain", "handle", "spring", "rocket" },
	damage = { "rocket", "spring", "blade", "handle", "chain", "hammer" },
	skill = { "hammer", "blade", "rocket", "spring", "chain", "handle" },
}

local function counterKeyForPart(partId: string): "damage" | "reach" | "speed"
	if partId == "rocket" or partId == "spring" then
		return "speed"
	elseif partId == "handle" or partId == "chain" then
		return "reach"
	end
	return "damage"
end

-- Rebuilds a beaten rival's weapon with one concrete counter part against the winner's edge.
-- Always returns a valid, connected, in-budget blueprint that differs from `current`, naming the part.
function Blueprint.counterRebuild(
	current: Blueprint,
	winnerEdge: string,
	budget: Budget,
	cfg: any,
	allowed: { string }
): CounterRebuild
	local unlocked: { [string]: boolean } = {}
	for _, id in allowed do
		unlocked[id] = true
	end
	local order = COUNTER_PARTS[winnerEdge] or COUNTER_PARTS.skill
	local candidates: { string } = {}
	for _, id in order do
		if unlocked[id] and cfg.Parts[id] then
			table.insert(candidates, id)
		end
	end
	for _, id in allowed do
		if cfg.Parts[id] and not table.find(candidates, id) then
			table.insert(candidates, id)
		end
	end

	local beforeSerial = Blueprint.serialize(current)
	local base = Blueprint.copy(current)
	local socks = Blueprint.sockets(base, cfg)
	table.sort(socks, function(a: { x: number, y: number }, b: { x: number, y: number })
		if a.y ~= b.y then
			return a.y > b.y
		end
		return math.abs(a.x) < math.abs(b.x)
	end)

	-- 1. Try bolting on a counter part at the best open socket (highest reach first).
	for _, partId in candidates do
		for _, sock in socks do
			local trial = Blueprint.copy(base)
			table.insert(trial.parts, { p = partId, x = sock.x, y = sock.y })
			if Blueprint.validate(trial, budget, cfg, unlocked).ok and Blueprint.serialize(trial) ~= beforeSerial then
				return {
					bp = trial,
					partId = partId,
					partName = cfg.Parts[partId].name,
					counterKey = counterKeyForPart(partId),
				}
			end
		end
	end

	-- 2. Budget is full: swap one non-grip part for a counter part that fits.
	for _, partId in candidates do
		for index = #base.parts, 1, -1 do
			local existing = base.parts[index]
			if not (existing.x == 0 and existing.y == 0) and existing.p ~= partId then
				local trial = Blueprint.copy(base)
				trial.parts[index].p = partId
				if
					Blueprint.validate(trial, budget, cfg, unlocked).ok
					and Blueprint.serialize(trial) ~= beforeSerial
				then
					return {
						bp = trial,
						partId = partId,
						partName = cfg.Parts[partId].name,
						counterKey = counterKeyForPart(partId),
					}
				end
			end
		end
	end

	-- 3. Tightest budget fallback: trim the heaviest non-grip part and attach the first counter part,
	-- or reposition a non-grip part to a new socket so the rematch weapon still visibly changes.
	for _, partId in candidates do
		for index = #base.parts, 1, -1 do
			local existing = base.parts[index]
			if not (existing.x == 0 and existing.y == 0) then
				local trimmed = Blueprint.copy(base)
				table.remove(trimmed.parts, index)
				if Blueprint.validate(trimmed, budget, cfg, unlocked).ok then
					local trimSocks = Blueprint.sockets(trimmed, cfg)
					table.sort(trimSocks, function(a: { x: number, y: number }, b: { x: number, y: number })
						return a.y > b.y
					end)
					for _, sock in trimSocks do
						local trial = Blueprint.copy(trimmed)
						table.insert(trial.parts, { p = partId, x = sock.x, y = sock.y })
						if
							Blueprint.validate(trial, budget, cfg, unlocked).ok
							and Blueprint.serialize(trial) ~= beforeSerial
						then
							return {
								bp = trial,
								partId = partId,
								partName = cfg.Parts[partId].name,
								counterKey = counterKeyForPart(partId),
							}
						end
					end
				end
			end
		end
	end

	local fallbackId = candidates[1] or "handle"
	return {
		bp = base,
		partId = fallbackId,
		partName = "",
		counterKey = counterKeyForPart(fallbackId),
	}
end

return Blueprint
