--!strict
-- The Big Bell: one timed swing turns a weapon's real numbers into metres on the tower.
-- Same weapon and same timing always give the same height. Nothing here is random.

local Bell = {}

export type Mark = { name: string, h: number, kind: string } -- kind: "bot" | "player" | "best" | "renter"
export type Weak = { p: string, x: number, y: number, better: string, cost: number }
export type Truth = {
	h: number, -- metres reached
	q: number, -- timing, 0..1
	timingCost: number, -- metres a perfect swing would have added
	best: { p: string, gain: number }?, -- the part that gave the most
	weak: Weak?, -- the one cell where another part would give the most
}

local function tenth(n: number): number
	return math.floor(n * 10 + 0.5) / 10
end

-- The hammer lamp swings like a pendulum. Returns -1..1 (0 is dead centre over the pad).
function Bell.lamp(t: number, cfg: any): number
	return math.sin((t % cfg.Bell.Period) / cfg.Bell.Period * 2 * math.pi)
end

-- 1 inside the sweet spot, falling to 0 at the end of the swing.
function Bell.quality(t: number, cfg: any): number
	local off = math.abs(Bell.lamp(t, cfg))
	local sweet = cfg.Bell.Sweet
	if off <= sweet then
		return 1
	end
	return 1 - (off - sweet) / (1 - sweet)
end

-- Raw height in metres from the weapon's fight numbers.
function Bell.raw(st: any, q: number, cfg: any): number
	local b = cfg.Bell
	local strike = (st.damage or 0) * b.Damage
		+ (st.knock or 0) * b.Knock
		+ (st.mass or 0) * b.Mass
		+ (st.thrust or 0) * b.Thrust
		+ (st.arcs or 0) * b.Arc
		+ (st.burn or 0) * b.Burn
		+ (st.crit or 0) * b.Crit
	local tip = (st.reach or 1) / math.max(0.2, st.cooldown or 1)
	local power = math.max(0, strike) * tip
	local h = b.Scale * power ^ b.Curve
	return h * (b.Late + (1 - b.Late) * math.clamp(q, 0, 1))
end

function Bell.height(st: any, q: number, cfg: any): number
	return tenth(math.max(0.5, Bell.raw(st, q, cfg)))
end

-- Why it went that high. `statsOf(parts)` returns the numbers for a list of parts, `fits(parts)` says
-- whether this player could forge that list right now (budget, unlocks, shape).
function Bell.truth(
	parts: { any },
	q: number,
	statsOf: ({ any }) -> any,
	fits: ({ any }) -> boolean,
	allowed: { string },
	cfg: any
): Truth
	local h = Bell.raw(statsOf(parts), q, cfg)
	local gains: { [string]: number } = {}
	local best: { p: string, gain: number }? = nil
	for _, pl in parts do
		if gains[pl.p] == nil and #parts > 1 then
			local without = {}
			for _, o in parts do
				if o.p ~= pl.p then
					table.insert(without, o)
				end
			end
			local g = if #without > 0 then h - Bell.raw(statsOf(without), q, cfg) else h
			gains[pl.p] = g
			if not best or g > best.gain then
				best = { p = pl.p, gain = g }
			end
		end
	end
	local weak: Weak? = nil
	for i, pl in parts do
		for _, id in allowed do
			if id ~= pl.p then
				local swapped = table.clone(parts)
				swapped[i] = { p = id, x = pl.x, y = pl.y }
				local cost = tenth(Bell.raw(statsOf(swapped), q, cfg) - h)
				if cost >= 0.1 and (not weak or cost > weak.cost) and fits(swapped) then
					weak = { p = pl.p, x = pl.x, y = pl.y, better = id, cost = cost }
				end
			end
		end
	end
	if best then
		best.gain = tenth(best.gain)
	end
	return {
		h = tenth(math.max(0.5, h)),
		q = q,
		timingCost = tenth(math.max(0, Bell.raw(statsOf(parts), 1, cfg) - h)),
		best = best,
		weak = weak,
	}
end

-- Bot smiths chalked on the tower. Past the top they carry on up the chimney, so there is always one more.
function Bell.bots(cfg: any, upTo: number): { Mark }
	local out: { Mark } = {}
	for _, m in cfg.Bell.Marks do
		table.insert(out, { name = m.name, h = m.h, kind = "bot" })
	end
	local names = cfg.Bots.Names
	local i, h = 1, cfg.Bell.Top
	while h <= upTo do
		h = tenth(h + cfg.Bell.PastTop)
		table.insert(out, { name = names[(i - 1) % #names + 1], h = h, kind = "bot" })
		i += 1
	end
	return out
end

-- The nearest mark strictly above `h`. Never nil: bots always reach one step further.
function Bell.nextAbove(h: number, others: { Mark }, cfg: any): Mark
	local pick: Mark? = nil
	for _, list in { others, Bell.bots(cfg, h) } do
		for _, m in list do
			if m.h > h and (not pick or m.h < pick.h) then
				pick = m
			end
		end
	end
	return pick or { name = cfg.Bots.Names[1], h = tenth(h + cfg.Bell.PastTop), kind = "bot" }
end

-- Record one swing. `rec` is the saved record; returns whether it is a new best and by how much.
function Bell.record(rec: { best: number, last: number, swings: number }, h: number): (boolean, number)
	local before = rec.best
	rec.last = h
	rec.swings += 1
	if h > before then
		rec.best = h
		return before > 0, tenth(h - before)
	end
	return false, tenth(h - before)
end

-- Who rented your design while you were away, and how high they rang it. Deterministic per visit.
export type Renter = { name: string, n: number, h: number }
function Bell.renters(rents: number, seed: number, st: any, cfg: any): { Renter }
	local out: { Renter } = {}
	if rents <= 0 then
		return out
	end
	local names = cfg.Bots.Names
	local who = math.min(3, rents)
	local first = math.floor(seed) % #names
	local left = rents
	for i = 1, who do
		local n = if i == who then left else math.max(1, math.floor(left * 0.5))
		left -= n
		local q = 0.55 + ((math.floor(seed) * 7 + i * 31) % 45) / 100
		table.insert(out, { name = names[(first + i * 3) % #names + 1], n = n, h = Bell.height(st, q, cfg) })
	end
	table.sort(out, function(a: any, b: any): boolean
		return a.h > b.h
	end)
	return out
end

return Bell
