-- King of the Yard with the plan's numbers. Torn parts take their share of damage and height away.
local Climb = require("./Sim/Climb")
local Graft = require("./Sim/Graft")
local Config = require("./Config")
local G = Config.Blocks
local function rngFrom(seed) local s = seed; return function() s = (s * 16807) % 2147483647; return s / 2147483647 end end
local KW = { armR = Climb.StartArm }
for i = 1, 5 do KW = Graft.bolt(KW, Climb.foe(i, 0, 0.5).part) end
local KSUM = Climb.dps(KW, G)
local ORDER = {}
for s, p in KW do table.insert(ORDER, { size = p.size, dps = 109 * Climb.partDps(p, G[p.gun]) / KSUM }) end
table.sort(ORDER, function(a, b) return a.dps > b.dps end) -- the best gun is torn off first
local function hullAt(h) return 450 + (700 - 450) * (h - 9) / 14 end

-- opt: n challengers, aim (theirs), kaim, limb hp, want ("body"|"arms"), back (respawn+walk, nil = no return), heal (bolt repairs fully), maxT, wear
local function fight(o, rng)
	local king = { h = 23, hull = o.hull or 700, max = 700, parts = table.clone(ORDER), limb = o.limb }
	local kf = 0.85 + 0.3 * rng()
	local cs = {}
	for i = 1, o.n do cs[i] = { hull = 450, max = 450, dps = 68, f = 0.85 + 0.3 * rng(), away = o.arrive and (i - 1) * o.arrive or 0, bolt = 0 } end
	local t, dt, torn, deaths = 0, 0.05, 0, 0
	local tgt = 1
	while t < (o.maxT or 120) do
		t += dt
		local alive = {}
		for i, c in cs do
			if c.away > 0 then c.away -= dt; if c.away <= 0 then c.hull, c.max, c.dps = 450, 450, 68 end
			elseif c.hull > 0 then table.insert(alive, i) end
		end
		local kd = 0
		for _, p in king.parts do kd += p.dps end
		-- king shoots one challenger until it drops
		if #alive > 0 then
			if cs[tgt] == nil or cs[tgt].hull <= 0 or cs[tgt].away > 0 then tgt = alive[1] end
			local c = cs[tgt]
			c.hull -= kd * o.kaim * kf * (rng() * 2) * dt
			if c.hull <= 0 then deaths += 1; c.bolt = 0; if o.back then c.away = o.back; c.hull = 1 end end
		elseif o.back == nil then return "king", t, torn, deaths end
		for _, i in alive do
			local c = cs[i]
			if c.away > 0 or c.hull <= 0 then continue end
			if c.bolt > 0 then
				c.bolt -= dt
				if c.bolt <= 0 then
					c.dps += c.gain.dps
					local add = 250 * c.gain.size / 14
					if o.heal then c.max += add; c.hull = c.max else c.hull += add end
				end
				continue
			end
			local d = c.dps * o.aim * c.f * (rng() * 2) * dt
			if o.want == "arms" and #king.parts > 0 then
				king.limb -= d
				if king.limb <= 0 then
					local p = table.remove(king.parts, 1); torn += 1
					local before = king.h; king.h -= p.size
					king.hull *= hullAt(king.h) / hullAt(before) -- hull shrinks with height, as refit does
					king.limb = o.limb * king.h / 23
					if o.wear then c.bolt = 1.2 + (o.fetch or 1); c.gain = p end
				end
			else king.hull -= d end
		end
		if king.hull <= 0 then return "crowd", t, torn, deaths end
		if #king.parts == 0 and o.want == "arms" and king.hull <= 0 then return "crowd", t, torn, deaths end
	end
	return "none", t, torn, deaths
end
local function many(o)
	local w, ts, torn, deaths, n = 0, 0, 0, 0, 2000
	for i = 1, n do
		local r, t, k, d = fight(o, rngFrom(i * 7919))
		if r == "crowd" then w += 1 end
		ts += t; torn += k; deaths += d
	end
	return w / n * 100, ts / n, torn / n, deaths / n
end
print("equal aim 0.5; bolting on repairs nothing. win % for 1 and 2 newcomers: shooting the body / tearing arms and wearing them")
for _, hull in { 700, 1000 } do
	for _, limb in { 440, 470, 500 } do
		local r = {}
		for n = 1, 2 do
			for _, want in { "body", "arms" } do
				table.insert(r, (many({ n = n, aim = 0.5, kaim = 0.5, limb = limb, want = want, wear = want == "arms", hull = hull })))
			end
		end
		print(string.format("hull %4d arm %3d | one: %3.0f / %3.0f | two: %3.0f / %3.0f", hull, limb, r[1], r[2], r[3], r[4]))
	end
end
