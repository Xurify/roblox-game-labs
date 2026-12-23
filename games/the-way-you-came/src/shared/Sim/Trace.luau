--!strict
--!optimize 2
-- What you did, written down, so that it can be done again one minute later. Same places, same speed, same stops.
-- The one behind you only ever reads this. It has no other thoughts.
export type Sample = { t: number, x: number, y: number, z: number, yaw: number, pitch: number }
export type Use = { t: number, what: string, id: number, on: boolean }
export type Trace = {
	owner: number, -- who walked this
	began: number, -- when the first step was taken
	delay: number,
	samples: { Sample },
	uses: { Use },
	cursor: number, -- index the replay has reached, so that reading stays cheap
	useCursor: number,
}

local Trace = {}

function Trace.new(owner: number, delay: number, began: number): Trace
	return { owner = owner, began = began, delay = delay, samples = {}, uses = {}, cursor = 1, useCursor = 1 }
end

function Trace.add(tr: Trace, s: Sample)
	local last = tr.samples[#tr.samples]
	if last and s.t <= last.t then
		return
	end
	table.insert(tr.samples, s)
end

function Trace.use(tr: Trace, t: number, what: string, id: number, on: boolean)
	table.insert(tr.uses, { t = t, what = what, id = id, on = on })
end

local function turn(a: number, b: number, k: number): number
	local d = (b - a + math.pi) % (math.pi * 2) - math.pi
	return a + d * k
end

local function mix(a: Sample, b: Sample, t: number): Sample
	local k = if b.t > a.t then math.clamp((t - a.t) / (b.t - a.t), 0, 1) else 0
	return {
		t = t,
		x = a.x + (b.x - a.x) * k,
		y = a.y + (b.y - a.y) * k,
		z = a.z + (b.z - a.z) * k,
		yaw = turn(a.yaw, b.yaw, k),
		pitch = a.pitch + (b.pitch - a.pitch) * k,
	}
end

-- Where the walker was at time t. nil before the first step or after the last one written down.
function Trace.at(tr: Trace, t: number): Sample?
	local list = tr.samples
	local n = #list
	if n == 0 or t < list[1].t or t > list[n].t then
		return nil
	end
	local i = tr.cursor
	if i > n or list[i].t > t then
		-- looking back: search for it
		local lo, hi = 1, n
		while lo < hi do
			local m = (lo + hi + 1) // 2
			if list[m].t <= t then
				lo = m
			else
				hi = m - 1
			end
		end
		i = lo
	end
	while i < n and list[i + 1].t <= t do
		i += 1
	end
	tr.cursor = i
	return if i < n then mix(list[i], list[i + 1], t) else list[n]
end

-- Where the one behind you is now. nil while it has not arrived yet.
function Trace.behind(tr: Trace, now: number): Sample?
	return Trace.at(tr, now - tr.delay)
end

-- Uses that fall due up to now, in order. Each is returned once.
function Trace.due(tr: Trace, now: number): { Use }
	local out = {}
	while tr.uses[tr.useCursor] and tr.uses[tr.useCursor].t + tr.delay <= now do
		table.insert(out, tr.uses[tr.useCursor])
		tr.useCursor += 1
	end
	return out
end

-- When the walker next goes through a doorway after time t, within `within` seconds. For doors that wait until it is through.
function Trace.passes(
	tr: Trace,
	t: number,
	within: number,
	x: number,
	z: number,
	nx: number,
	nz: number,
	half: number
): number?
	local before: Sample? = nil
	local list = tr.samples
	local lo, hi = 1, #list
	while lo < hi do
		local m = (lo + hi) // 2
		if list[m].t < t then
			lo = m + 1
		else
			hi = m
		end
	end
	for i = lo, #list do
		local s = list[i]
		if s.t > t + within then
			break
		end
		if before then
			local a = (before.x - x) * nx + (before.z - z) * nz
			local b = (s.x - x) * nx + (s.z - z) * nz
			if a * b <= 0 and a ~= b then
				local side = math.abs((s.x - x) * nz) + math.abs((s.z - z) * nx)
				if side < half then
					return s.t
				end
			end
		end
		before = s
	end
	return nil
end

export type Closest = { d: number, t: number, me: Sample, it: Sample, owner: number }

-- The closest the walker came to any of the ones behind them. flat distance, in studs.
function Trace.closest(me: Trace, behind: { Trace }, step: number): Closest?
	local best: Closest? = nil
	local n = #me.samples
	if n == 0 then
		return nil
	end
	for _, tr in behind do
		if #tr.samples > 0 then
			local save = tr.cursor
			tr.cursor = 1
			local mine = me.cursor
			me.cursor = 1
			local t = math.max(me.samples[1].t, tr.samples[1].t + tr.delay)
			local last = me.samples[n].t
			while t <= last do
				local a, b = Trace.at(me, t), Trace.at(tr, t - tr.delay)
				if a and b then
					local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
					if best == nil or d < (best :: Closest).d then
						best = { d = d, t = t, me = a, it = b, owner = tr.owner }
					end
				end
				t += step
			end
			tr.cursor = save
			me.cursor = mine
		end
	end
	return best
end

-- A lighter copy for the dollhouse: few points, times from zero.
function Trace.thin(tr: Trace, step: number): { { number } }
	local out = {}
	local n = #tr.samples
	if n == 0 then
		return out
	end
	local t0 = tr.began
	local save = tr.cursor
	tr.cursor = 1
	local t = tr.samples[1].t
	while t <= tr.samples[n].t do
		local s = Trace.at(tr, t)
		if s then
			table.insert(
				out,
				{ math.floor((s.t - t0) * 100) / 100, math.floor(s.x * 10) / 10, math.floor(s.z * 10) / 10 }
			)
		end
		t += step
	end
	tr.cursor = save
	return out
end

return Trace
