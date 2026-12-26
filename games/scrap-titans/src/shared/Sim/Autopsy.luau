--!strict
-- What broke, what to do about it, and who did it. Pure: no Roblox globals; the blueprint rules
-- are handed in, so every refit this file suggests has already passed them.

export type Block = { x: number, y: number, z: number, id: string, mut: string?, paint: string? }
export type Blueprint = { name: string, blocks: { Block } }
export type Wound = { x: number, y: number, z: number, dmg: number, lost: number? } -- lost = order it came off
export type Part = { zone: string, label: string, dmg: number, share: number, lost: boolean, first: boolean }
export type Report = { total: number, parts: { Part }, worst: string?, first: string?, lead: string? }
export type Def = { kind: string, cpu: number, hp: number, rank: number, name: string? }
export type Op = { x: number, y: number, z: number, id: string, mut: string?, swap: boolean }
export type Refit = {
	kind: string, -- "brace" | "cover" | "fit"
	zone: string,
	op: Op,
	before: number, -- joint strength in hit points
	after: number,
}
export type Rules = {
	getDef: (string) -> Def?,
	isUnlocked: (string) -> boolean,
	-- Applies the op to a copy of the blueprint under the real builder rules; nil when it is not legal.
	apply: (Blueprint, Op) -> Blueprint?,
}
export type Best = { wrecks: number, limb: number }
export type Mark = { kind: string, value: number, best: number, record: boolean, first: boolean, next: number }
export type Rival = { pilot: string, name: string, code: string, diff: any, you: number, them: number }

local Autopsy = {}

local MOVE: { [string]: boolean } = { leg = true, wheel = true, hover = true }
local LABEL: { [string]: string } = {
	armL = "LEFT ARM",
	armR = "RIGHT ARM",
	legL = "LEFT LEG",
	legR = "RIGHT LEG",
	chest = "CHEST",
	core = "CORE",
}
local ORDER = { "armL", "armR", "legL", "legR", "chest", "core" }
local BIG = 1e6

function Autopsy.label(zone: string): string
	return LABEL[zone] or "CHEST"
end

-- Machines face -Z, so their own right hand is +X.
function Autopsy.zone(b: Block, kind: string): string
	if kind == "cockpit" then
		return "core"
	elseif MOVE[kind] and b.x ~= 0 then
		return if b.x < 0 then "legL" else "legR"
	elseif math.abs(b.x) >= 2 then
		return if b.x < 0 then "armL" else "armR"
	end
	return "chest"
end

local function cell(x: number, y: number, z: number): string
	return (x + 0) .. "," .. (y + 0) .. "," .. (z + 0)
end

-- Whole percentages that always add up to 100 (largest remainder first).
function Autopsy.shares(values: { number }): { number }
	local total = 0
	for _, v in values do
		total += math.max(0, v)
	end
	local out = table.create(#values, 0)
	if total <= 0 then
		return out
	end
	local rest: { { i: number, r: number } } = {}
	local sum = 0
	for i, v in values do
		local exact = math.max(0, v) / total * 100
		out[i] = math.floor(exact)
		sum += out[i]
		rest[i] = { i = i, r = exact - out[i] }
	end
	table.sort(rest, function(a: { i: number, r: number }, b: { i: number, r: number }): boolean
		if a.r == b.r then
			return a.i < b.i
		end
		return a.r > b.r
	end)
	for n = 1, 100 - sum do
		out[rest[n].i] += 1
	end
	return out
end

function Autopsy.report(blocks: { Block }, wounds: { Wound }, kindOf: (string) -> string): Report
	local zoneAt: { [string]: string } = {}
	local size: { [string]: number } = {}
	for _, b in blocks do
		local z = Autopsy.zone(b, kindOf(b.id))
		zoneAt[cell(b.x, b.y, b.z)] = z
		size[z] = (size[z] or 0) + 1
	end
	local dmg: { [string]: number } = {}
	local gone: { [string]: number } = {}
	local lastOf: { [string]: number } = {}
	local total = 0
	for _, w in wounds do
		local z = zoneAt[cell(w.x, w.y, w.z)]
		if z then
			dmg[z] = (dmg[z] or 0) + w.dmg
			total += w.dmg
			if w.lost then
				gone[z] = (gone[z] or 0) + 1
				lastOf[z] = math.max(lastOf[z] or 0, w.lost)
			end
		end
	end
	-- A limb counts as gone once two thirds of it are off; the first to get there "went first".
	local first: string? = nil
	for _, z in ORDER do
		if gone[z] and gone[z] >= size[z] * 0.66 and z ~= "chest" and z ~= "core" then
			if first == nil or lastOf[z] < lastOf[first :: string] then
				first = z
			end
		end
	end
	local values = {}
	for i, z in ORDER do
		values[i] = dmg[z] or 0
	end
	local shares = Autopsy.shares(values)
	local parts: { Part } = {}
	for i, z in ORDER do
		if size[z] then
			table.insert(parts, {
				zone = z,
				label = LABEL[z],
				dmg = values[i],
				share = shares[i],
				lost = gone[z] ~= nil and gone[z] >= size[z] * 0.66,
				first = z == first,
			})
		end
	end
	local worst: string? = nil
	local most = 0
	for _, p in parts do
		if p.dmg > most then
			worst, most = p.zone, p.dmg
		end
	end
	return { total = total, parts = parts, worst = worst, first = first, lead = first or worst }
end

function Autopsy.part(r: Report, zone: string?): Part?
	for _, p in r.parts do
		if p.zone == zone then
			return p
		end
	end
	return nil
end

-- One honest line about where it broke.
function Autopsy.line(r: Report): string
	local p = Autopsy.part(r, r.lead)
	if p == nil then
		return "NO DAMAGE."
	end
	local tail = if p.first
		then " IT BROKE FIRST."
		elseif p.lost then (if p.zone == "chest" or p.zone == "core" then " DESTROYED." else " TORN OFF.")
		else " STILL ON."
	return `{p.label} TOOK {p.share}%.{tail}`
end

local DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

-- How many hit points of blocks an enemy must chew through to part a limb's guns (or its far end)
-- from the core: the cheapest set of blocks that separates them. Also returns the core's side.
function Autopsy.strength(
	blocks: { Block },
	zone: string,
	getDef: (string) -> Def?
): (number, { [string]: boolean }, { [string]: boolean })
	local index: { [string]: number } = {}
	local cap: { number } = {}
	local sink: { [number]: boolean } = {}
	local core: number? = nil
	local far, farI = -1, nil :: number?
	local guns = false
	for i, b in blocks do
		index[cell(b.x, b.y, b.z)] = i
		local d = getDef(b.id)
		cap[i] = if d then d.hp else 1
		local kind = if d then d.kind else "frame"
		if kind == "cockpit" then
			core = i
			cap[i] = BIG
		elseif Autopsy.zone(b, kind) == zone then
			if kind == "weapon" then
				sink[i] = true
				guns = true
			end
			local reach = math.abs(b.x) * 10 + b.y
			if reach > far then
				far, farI = reach, i
			end
		end
	end
	if core == nil or farI == nil then
		return 0, {}, {}
	end
	if not guns then
		sink[farI :: number] = true
	end
	for i in sink do
		cap[i] = BIG
	end
	local n = #blocks
	-- Nodes 1..n are block entrances, n+1..2n their exits.
	local through = table.create(n, 0)
	local flow: { [number]: { [number]: number } } = {}
	local near: { { number } } = {}
	for i, b in blocks do
		near[i] = {}
		flow[i] = {}
		for _, d in DIRS do
			local j = index[cell(b.x + d[1], b.y + d[2], b.z + d[3])]
			if j then
				table.insert(near[i], j)
			end
		end
	end
	local total = 0
	local side: { [string]: boolean } = {}
	local cut: { [string]: boolean } = {}
	while total < BIG do
		local from: { [number]: number } = {}
		local source = (core :: number) + n
		from[source] = source
		local queue = { source }
		local head = 1
		local hit: number? = nil
		while head <= #queue and hit == nil do
			local v = queue[head]
			head += 1
			local function go(w: number)
				if from[w] == nil then
					from[w] = v
					table.insert(queue, w)
				end
			end
			if v > n then
				local i = v - n
				for _, j in near[i] do
					go(j)
				end
				if through[i] > 0 then
					go(i)
				end
			else
				if sink[v] then
					hit = v
				end
				if through[v] < cap[v] then
					go(v + n)
				end
				for _, j in near[v] do
					if (flow[j][v] or 0) > 0 then
						go(j + n)
					end
				end
			end
		end
		if hit == nil then
			for i, b in blocks do
				if from[i + n] then
					side[cell(b.x, b.y, b.z)] = true
				elseif from[i] then
					cut[cell(b.x, b.y, b.z)] = true
				end
			end
			break
		end
		-- Bottleneck, then push.
		local push = BIG
		local v = hit :: number
		while v ~= source do
			local u = from[v]
			if u <= n and v == u + n then
				push = math.min(push, cap[u] - through[u])
			elseif u > n and v == u - n then
				push = math.min(push, through[v])
			elseif u <= n and v > n then
				push = math.min(push, flow[v - n][u] or 0)
			end
			v = u
		end
		v = hit :: number
		while v ~= source do
			local u = from[v]
			if u <= n and v == u + n then
				through[u] += push
			elseif u > n and v == u - n then
				through[v] -= push
			elseif u > n and v <= n then
				flow[u - n][v] = (flow[u - n][v] or 0) + push
			else
				flow[v - n][u] = (flow[v - n][u] or 0) - push
			end
			v = u
		end
		total += push
	end
	return math.min(total, BIG), side, cut
end

local ARMOUR = { "bulwark", "plate", "frame" }

-- The best single part that makes `zone` harder to shoot off, or nil when nothing legal helps.
function Autopsy.brace(bp: Blueprint, zone: string, rules: Rules): Refit?
	if zone == "core" or zone == "chest" then
		return nil
	end
	local before, side, cut = Autopsy.strength(bp.blocks, zone, rules.getDef)
	if before <= 0 or before >= BIG then
		return nil
	end
	local taken: { [string]: Block } = {}
	for _, b in bp.blocks do
		taken[cell(b.x, b.y, b.z)] = b
	end
	local spots: { { x: number, y: number, z: number, swap: boolean } } = {}
	local seen: { [string]: boolean } = {}
	for _, b in bp.blocks do
		local d = rules.getDef(b.id)
		-- A stronger block in the same place.
		if d and (d.kind == "frame" or d.kind == "armor") and b.mut == nil and cut[cell(b.x, b.y, b.z)] then
			table.insert(spots, { x = b.x, y = b.y, z = b.z, swap = true })
		end
		-- An empty cell that ties the core's side to the limb.
		for _, dir in DIRS do
			local x, y, z = b.x + dir[1], b.y + dir[2], b.z + dir[3]
			local c = cell(x, y, z)
			if taken[c] == nil and not seen[c] then
				seen[c] = true
				local inner, outer = false, false
				for _, e in DIRS do
					local nc = cell(x + e[1], y + e[2], z + e[3])
					if taken[nc] then
						if side[nc] then
							inner = true
						else
							outer = true
						end
					end
				end
				if inner and outer then
					table.insert(spots, { x = x, y = y, z = z, swap = false })
				end
			end
		end
	end
	local best: Refit? = nil
	local bestGain, bestCost = 0, math.huge
	for _, id in ARMOUR do
		local def = rules.getDef(id)
		if def and rules.isUnlocked(id) then
			for _, s in spots do
				local op: Op = { x = s.x, y = s.y, z = s.z, id = id, swap = s.swap }
				local old = taken[cell(s.x, s.y, s.z)]
				if not (s.swap and old and old.id == id) then
					local after = rules.apply(bp, op)
					if after then
						local power = Autopsy.strength(after.blocks, zone, rules.getDef)
						local gain = power - before
						local cost = def.cpu + s.y * 0.01 + math.abs(s.z) * 0.1 + (if s.swap then 0.05 else 0)
						if gain > bestGain or (gain == bestGain and gain > 0 and cost < bestCost) then
							bestGain, bestCost = gain, cost
							best =
								{ kind = "brace", zone = zone :: string, op = op, before = before, after = power } :: Refit
						end
					end
				end
			end
		end
	end
	return best
end

-- A plate over the block that soaked up the most: in front if that cell is free, else beside it.
function Autopsy.cover(bp: Blueprint, zone: string, wounds: { Wound }, rules: Rules): Refit?
	local at: { [string]: Block } = {}
	for _, b in bp.blocks do
		at[cell(b.x, b.y, b.z)] = b
	end
	local worst: Wound? = nil
	for _, w in wounds do
		local b = at[cell(w.x, w.y, w.z)]
		local d = if b then rules.getDef(b.id) else nil
		if b and d and d.kind ~= "weapon" and Autopsy.zone(b, d.kind) == zone then
			if worst == nil or w.dmg > worst.dmg then
				worst = w
			end
		end
	end
	if worst == nil or worst.dmg <= 0 then
		return nil
	end
	local hurt: Wound = worst
	local own = rules.getDef(at[cell(hurt.x, hurt.y, hurt.z)].id)
	local hp = if own then own.hp else 0
	local out = if hurt.x < 0 then -1 else 1
	for _, d in { { 0, 0, -1 }, { out, 0, 0 }, { -out, 0, 0 }, { 0, 1, 0 }, { 0, 0, 1 } } do
		local x, y, z = hurt.x + d[1], hurt.y + d[2], hurt.z + d[3]
		if at[cell(x, y, z)] == nil then
			for _, id in ARMOUR do
				local def = rules.getDef(id)
				if def and def.kind == "armor" and rules.isUnlocked(id) then
					local op: Op = { x = x, y = y, z = z, id = id, swap = false }
					if rules.apply(bp, op) then
						return { kind = "cover", zone = zone, op = op, before = hp, after = hp + def.hp }
					end
				end
			end
		end
	end
	return nil
end

-- The one repair worth offering: a stronger joint for the limb that was shot off, a plate for one that
-- soaked up fire, worst first. Nil when nothing legal helps.
function Autopsy.suggest(bp: Blueprint, r: Report, wounds: { Wound }, rules: Rules): Refit?
	local order = table.clone(r.parts)
	table.sort(order, function(a: Part, b: Part): boolean
		if a.first ~= b.first and a.lost and b.lost then
			return a.first
		end
		return a.dmg > b.dmg
	end)
	for _, p in order do
		if p.dmg > 0 and p.share >= 10 then
			local fix = if p.lost then Autopsy.brace(bp, p.zone, rules) else nil
			fix = fix or Autopsy.cover(bp, p.zone, wounds, rules) or Autopsy.brace(bp, p.zone, rules)
			if fix then
				return fix
			end
		end
	end
	return nil
end

-- Fits a salvaged part over its plain twin, on the side that just got hurt when there is one.
function Autopsy.fit(bp: Blueprint, id: string, mut: string, zone: string?, rules: Rules): Refit?
	local pick: Refit? = nil
	for _, b in bp.blocks do
		if b.id == id and b.mut == nil then
			local d = rules.getDef(id)
			local z = Autopsy.zone(b, if d then d.kind else "frame")
			if pick == nil or (z == zone and pick.zone ~= zone) then
				local op: Op = { x = b.x, y = b.y, z = b.z, id = id, mut = mut, swap = true }
				if rules.apply(bp, op) then
					pick = { kind = "fit", zone = z, op = op, before = 0, after = 0 }
				end
			end
		end
	end
	return pick
end

-- The one number of the match: the kind you did best in, judged against your own best.
function Autopsy.mark(best: Best, matchesBefore: number, wrecks: number, limb: number): (Mark, Best)
	local after = { wrecks = math.max(best.wrecks, wrecks), limb = math.max(best.limb, limb) }
	local kind = if wrecks > best.wrecks
		then "wrecks"
		elseif limb > best.limb then "limb"
		elseif wrecks > 0 and wrecks / math.max(1, best.wrecks) >= limb / math.max(1, best.limb) then "wrecks"
		elseif limb > 0 then "limb"
		else "wrecks"
	local value = if kind == "wrecks" then wrecks else limb
	local old = if kind == "wrecks" then best.wrecks else best.limb
	local first = matchesBefore == 0
	local record = not first and value > old
	local top = math.max(value, old)
	return { kind = kind, value = value, best = top, record = record, first = first, next = top + 1 }, after
end

-- Adds one match to the running score with a rival. Newest first, only a few are remembered.
function Autopsy.score(list: { Rival }, r: Rival, you: number, them: number, keep: number): ({ Rival }, Rival)
	local out: { Rival } = {}
	local now: Rival =
		{ pilot = r.pilot, name = r.name, code = r.code, diff = r.diff, you = r.you + you, them = r.them + them }
	for _, old in list do
		if old.pilot == r.pilot then
			now.you = old.you + you
			now.them = old.them + them
		end
	end
	table.insert(out, now)
	for _, old in list do
		if old.pilot ~= r.pilot and #out < keep then
			table.insert(out, old)
		end
	end
	return out, now
end

-- Grafts a torn-off arm part onto a rival's blueprint so they return in the rematch visibly wearing it.
function Autopsy.wearTornArm(
	bp: Blueprint,
	tornBlockId: string,
	paint: string?,
	kindOf: (string) -> string
): (Blueprint?, string?)
	if tornBlockId == "" or #bp.blocks == 0 then
		return nil, nil
	end
	local targetIdx: number? = nil
	local targetSide = "armL"
	for index, block in bp.blocks do
		local z = Autopsy.zone(block, kindOf(block.id))
		if z == "armL" or z == "armR" then
			if kindOf(block.id) == "weapon" then
				targetIdx = index
				targetSide = z
				break
			elseif targetIdx == nil then
				targetIdx = index
				targetSide = z
			end
		end
	end
	if targetIdx == nil then
		return nil, nil
	end
	local blocks: { Block } = {}
	for index, block in bp.blocks do
		local copy = table.clone(block)
		if index == targetIdx then
			copy.id = tornBlockId
			copy.paint = paint or "gold"
		end
		table.insert(blocks, copy)
	end
	return { name = bp.name, blocks = blocks }, targetSide
end

return Autopsy
