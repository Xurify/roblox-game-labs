--!strict
--[[ Simulated players. They play the real rules (Sim/Dream) with the senses and the hands of a person: they look around only
now and then, see so far, hear a hum without knowing exactly where, react late, and sometimes simply do not notice.
  "careful"  looks for one of them before every few steps, goes round, hides when it gets close, swaps when it is safe
  "runner"   runs from thing to thing and never looks
  "statue"   takes the first thing and then stands still
  Bots.play(deps, { seed, alarm, kind, guests, first, count }) -> { home, kind, hides, takes, first, dead, caughtAt }
]]
local Bots = {}

export type Outcome = {
	home: boolean, -- woke with something
	kind: string?,
	hides: number,
	takes: number,
	first: number?, -- seconds until the first thing was in the hands
	quiet: number, -- longest time without anything happening
	caughtAt: number?,
}

local function gap(ax: number, az: number, bx: number, bz: number): number
	return math.sqrt((ax - bx) ^ 2 + (az - bz) ^ 2)
end

type Mind = {
	id: number,
	x: number,
	z: number,
	gx: number,
	gz: number,
	pace: number, -- 0, 0.5 or 1 of full speed
	think: number, -- next decision
	seen: { [number]: { x: number, z: number, at: number } }, -- where they were when last noticed
	want: any,
	hide: any,
	wander: number,
}

local SEES = 85
local HUMS = 45 -- hears it from here, even behind the back

function Bots.careful(d: any, m: Mind, deps: any, rng: any)
	local Config, Things = deps.Config, deps.Things
	local p = d.people[m.id]
	-- a look around: the longer ago, the older the picture in the head
	for i, k in d.tuckers do
		local dist = gap(k.x, k.z, m.x, m.z)
		local notices = if dist < HUMS then 0.8 elseif dist < SEES then 0.45 else 0
		if rng:chance(notices) then
			local blur = dist * 0.1
			m.seen[i] = { x = k.x + (rng:next() - 0.5) * 2 * blur, z = k.z + (rng:next() - 0.5) * 2 * blur, at = d.t }
		elseif m.seen[i] and d.t - m.seen[i].at > 5 then
			m.seen[i] = nil
		end
	end
	local near, danger = 1e9, 0
	for _, s in m.seen do
		local dist = gap(s.x, s.z, m.x, m.z)
		near = math.min(near, dist)
		if dist < 32 then
			danger += 1
		end
	end
	local left = d.alarm - d.t
	local hold = p.hold
	local mine = if hold then Things.by[hold.id] else nil
	-- under a fold: stays while one is about
	if m.hide then
		local f = m.hide
		local seen = not p.hidden and near < Config.Seen + 2
		if
			table.find(d.folds, f)
			and f.left > 0.6
			and not seen
			and (near < 26 or not p.hidden)
			and gap(m.x, m.z, f.x, f.z) < 20
		then
			m.gx, m.gz, m.pace = f.x, f.z, 1
			return
		end
		m.hide = nil
	end
	-- too close: away, or under something
	if near < 30 then
		m.want = nil
		if near > 13 then
			for _, f in d.folds do
				local to = gap(m.x, m.z, f.x, f.z)
				if f.left > 4 and to < 16 and rng:chance(0.5) then
					local ok = true
					for _, s in m.seen do
						ok = ok and gap(s.x, s.z, f.x, f.z) > to * 0.6 + 12
					end
					if ok then
						m.hide = f
						m.gx, m.gz, m.pace = f.x, f.z, 1
						return
					end
				end
			end
		end
		-- caught with something heavy: a person lets go of it only when it gets really close
		if mine and mine.weight == "great" and near < 17 and left > 4 then
			d:use(m.id)
		end
		local best = -1e9
		for i = 1, 10 do
			local a = i / 10 * 6.2832 + rng:next() * 0.6
			local x, z = deps.Land.pushed(d.land, m.x + math.sin(a) * 26, m.z + math.cos(a) * 26, 2)
			local score = rng:next() * 6
			for _, s in m.seen do
				local to = gap(x, z, s.x, s.z)
				score += math.min(to, 45) - math.max(0, 25 - to)
				local mid = gap((x + m.x) / 2, (z + m.z) / 2, s.x, s.z)
				score -= math.max(0, 22 - mid) * 3
			end
			score -= math.max(0, gap(x, z, 0, 0) - 95) * 0.5
			for step = 1, 3 do -- a pillow in the way
				local wx, wz = m.x + (x - m.x) * step / 4, m.z + (z - m.z) * step / 4
				local ox, oz = deps.Land.pushed(d.land, wx, wz, 2)
				score -= gap(wx, wz, ox, oz) * 3
			end
			if score > best then
				best, m.gx, m.gz = score, x, z
			end
		end
		m.pace = 1
		return
	end
	-- something to fetch: better than mine, not next to one of them, and still time
	local worth = function(t: any): number
		local k = Things.by[t.id]
		return k.from + (if k.rare then 4 else 0) + (if k.weight == "great" then 0.5 else 0)
	end
	local function good(t: any): boolean
		local k = Things.by[t.id]
		if #t.by > 0 or t.tucker or t.last == m.id then
			return false
		end
		if k.weight == "great" and left > 14 and hold then
			return false
		end
		for _, s in m.seen do
			if gap(s.x, s.z, t.x, t.z) < 30 then
				return false
			end
		end
		return gap(m.x, m.z, t.x, t.z) / Config.Walk < left - 2
	end
	if m.want and (#m.want.by > 0 or not table.find(d.things, m.want) or not good(m.want)) then
		m.want = nil
	end
	if not m.want then
		local best = if hold then worth(hold) + 0.6 else -1e9
		for _, t in d.things do
			local to = gap(m.x, m.z, t.x, t.z)
			if good(t) and to < SEES then
				local v = worth(t) - (if hold then to / 45 else to / 14)
				if v > best then
					best, m.want = v, t
				end
			end
		end
	end
	if m.want then
		m.gx, m.gz, m.pace = m.want.x, m.want.z, 1
		if gap(m.x, m.z, m.gx, m.gz) < 4 then
			d:use(m.id)
			m.want = nil
		end
		return
	end
	-- nothing to do: looks about, quietly
	if near < 60 then
		m.pace = 0.5
		m.gx, m.gz = m.x, m.z
	elseif d.t > m.wander then
		m.wander = d.t + 3 + rng:next() * 4
		m.gx, m.gz = deps.Land.pushed(d.land, m.x + (rng:next() - 0.5) * 70, m.z + (rng:next() - 0.5) * 70, 2)
		m.gx *= 0.85
		m.gz *= 0.85
		m.pace = if rng:chance(0.5) then 1 else 0.5
	end
end

function Bots.runner(d: any, m: Mind, deps: any, rng: any)
	local p = d.people[m.id]
	m.pace = 1
	for _, k in d.tuckers do -- not blind: turns round in front of one, most of the time
		local to = gap(m.x, m.z, k.x, k.z)
		if to < 15 and rng:chance(0.6) then
			m.gx, m.gz = m.x + (m.x - k.x) / to * 30, m.z + (m.z - k.z) / to * 30
			m.wander = d.t + 2
			return
		end
	end
	if d.t < m.wander and m.wander < d.t + 2 and p.hold then
		return
	end
	local best, found = 1e9, nil :: any
	for _, t in d.things do
		local to = gap(m.x, m.z, t.x, t.z)
		if #t.by == 0 and not t.tucker and t.last ~= m.id and to < best and (not p.hold or to < 20) then
			best, found = to, t
		end
	end
	if found and (not p.hold or deps.Things.by[found.id].from > deps.Things.by[p.hold.id].from) then
		m.gx, m.gz = found.x, found.z
		if best < 4 then
			d:use(m.id)
		end
	elseif gap(m.x, m.z, m.gx, m.gz) < 5 or d.t > m.wander then
		m.wander = d.t + 6
		local a, r = rng:next() * 6.2832, math.sqrt(rng:next()) * 110
		m.gx, m.gz = math.cos(a) * r, math.sin(a) * r
	end
end

function Bots.statue(d: any, m: Mind, deps: any, rng: any)
	if d.people[m.id].hold then
		m.pace = 0
	else
		Bots.runner(d, m, deps, rng)
	end
end

function Bots.play(deps: any, o: any): Outcome
	local rng = deps.Rng.new(o.seed * 7919 + 13)
	local count = o.count or 1
	local ids = {}
	for i = 1, count do
		ids[i] = i
	end
	local d =
		deps.Dream.new(deps, { seed = o.seed, alarm = o.alarm, guests = o.guests or 0, first = o.first, ids = ids })
	local mind = (Bots :: any)[o.kind]
	local minds: { Mind } = {}
	for i = 1, count do
		local x, z = deps.Dream.bed(i)
		d.people[i].x, d.people[i].z = x, z
		minds[i] = {
			id = i,
			x = x,
			z = z,
			gx = x,
			gz = z,
			pace = 0,
			think = 1 + rng:next(),
			seen = {},
			want = nil,
			hide = nil,
			wander = 0,
		}
	end
	local out: Outcome = { home = false, kind = nil, hides = 0, takes = 0, first = nil, quiet = 0, caughtAt = nil }
	local dt, last = 1 / 20, 0
	while not d.over do
		for _, m in minds do
			local p = d.people[m.id]
			if p and not p.caught then
				if d.t >= m.think then
					m.think = d.t + 0.35 + rng:next() * 0.4 -- a person decides about twice a second
					mind(d, m, deps, rng)
				end
				local dx, dz = m.gx - m.x, m.gz - m.z
				local far = math.sqrt(dx * dx + dz * dz)
				if far > 0.5 and m.pace > 0 then
					local go = math.min(far, d:fastest(p) * m.pace * dt)
					local wx, wz = m.x + dx / far * go, m.z + dz / far * go
					local nx, nz = deps.Land.pushed(d.land, wx, wz, 1.5)
					local off = gap(wx, wz, nx, nz)
					if off > 0.02 then -- along the pillow, not into it
						local side = if (nx - wx) * dz - (nz - wz) * dx > 0 then 1 else -1
						nx, nz = nx - (nz - wz) / off * side * go * 0.8, nz + (nx - wx) / off * side * go * 0.8
					end
					m.x, m.z = nx, nz
				end
				d:move(m.id, m.x, m.z, false, dt)
			end
		end
		for _, e in d:step(dt) do
			if e.what == "hide" or e.what == "caught" or e.what == "layer" or e.what == "ring" or e.what == "heard" then
				out.quiet = math.max(out.quiet, d.t - last)
				last = d.t
			end
			if e.what == "hide" then
				out.hides += 1
			elseif e.what == "thing" and #e.thing.by > 0 then
				out.takes += 1
				out.first = out.first or d.t
				out.quiet = math.max(out.quiet, d.t - last)
				last = d.t
			elseif e.what == "caught" and not out.caughtAt then
				out.caughtAt = d.t
			end
		end
	end
	local r = d:results()[1]
	out.home = r ~= nil and r.kind ~= nil
	out.kind = r and r.kind
	return out
end

return Bots
