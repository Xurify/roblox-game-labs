--!strict
-- The toy train. It runs round the tree. With the points set it goes through the arch to the end of the hall, waits,
-- and comes back backwards. Its open wagon is only there once somebody has put it on.
local Train = {}

local R, CX, CZ = 34, 46, 140
local ROUND = 2 * math.pi * R
local LINE: { { number } } = {
	{ 80, 140 },
	{ 80, 130 },
	{ 80, 118 },
	{ 84, 108 },
	{ 94, 103 },
	{ 110, 102 },
	{ 140, 101 },
	{ 165, 96 },
	{ 185, 84 },
	{ 205, 74 },
	{ 225, 70 },
	{ 250, 70 },
	{ 330, 70 },
	{ 390, 70 },
	{ 412, 76 },
	{ 425, 92 },
	{ 428, 110 },
	{ 428, 134 },
}
-- the branch as many short pieces of the same smooth curve
local xs: { number }, zs: { number }, at: { number } = {}, {}, {}
do
	local function cr(a: number, b: number, c: number, d: number, t: number): number
		return 0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t * t * t)
	end
	local len = 0
	for i = 1, #LINE - 1 do
		local p0 = if i > 1 then LINE[i - 1] else { 80, 150 }
		local p1, p2 = LINE[i], LINE[i + 1]
		local p3 = LINE[i + 2] or { 428, 150 }
		for k = 0, 11 do
			local x, z = cr(p0[1], p1[1], p2[1], p3[1], k / 12), cr(p0[2], p1[2], p2[2], p3[2], k / 12)
			if #xs > 0 then
				len += math.sqrt((x - xs[#xs]) ^ 2 + (z - zs[#zs]) ^ 2)
			end
			table.insert(xs, x)
			table.insert(zs, z)
			table.insert(at, len)
		end
	end
	local last = LINE[#LINE]
	len += math.sqrt((last[1] - xs[#xs]) ^ 2 + (last[2] - zs[#zs]) ^ 2)
	table.insert(xs, last[1])
	table.insert(zs, last[2])
	table.insert(at, len)
end
Train.Long = at[#at]
Train.Gap = 10.4 -- from the middle of the engine to the middle of the wagon
Train.Leave = 2 -- seconds until it leaves once somebody got in
Train.Home = 25.4 -- where the engine stops so that the wagon stands at the first station

export type Train = { s: number, v: number, wait: number, goal: number? }
-- s < 0: on the circle, that far before the points. s >= 0: on the branch, on its way to `goal`
function Train.new(): Train
	return { s = -ROUND * 0.75, v = 0, wait = 0, goal = nil }
end

-- empty = the wagon is on and nobody stands in it: then it waits at the first station
function Train.step(t: Train, points: boolean, dt: number, empty: boolean?)
	if t.wait > 0 then
		t.wait = math.max(if empty and t.s == Train.Home then Train.Leave else 0, t.wait - dt)
		t.v = 0
		return
	end
	local goal = t.goal
	if not goal then
		t.v = math.min(17, t.v + 14 * dt)
		t.s += t.v * dt
		if t.s >= 0 then
			if points then
				t.goal = Train.Home
			else
				t.s -= ROUND
			end
		end
		return
	end
	local dir = if goal > t.s then 1 else -1
	local left = math.abs(goal - t.s)
	local want = math.min(if t.s < Train.Home + 6 then 17 else 30, 1.5 + math.sqrt(2 * 20 * left))
	t.v += math.clamp(want - t.v, -60 * dt, 14 * dt)
	t.s += dir * t.v * dt
	if (goal - t.s) * dir <= 0.05 then
		t.s, t.v = goal, 0
		t.goal = if goal == Train.Home then Train.Long else Train.Home
		t.wait = if goal == Train.Home then 6 else 5
	end
end
-- -1 while it goes backwards
function Train.dir(t: Train): number
	return if t.goal and t.goal < t.s then -1 else 1
end

-- place and direction of the point s on the track
function Train.at(s: number): (number, number, number, number)
	if s < 0 then
		local a = -s / R
		return CX + R * math.cos(a), CZ + R * math.sin(a), math.sin(a), -math.cos(a)
	end
	local lo, hi = 1, #at
	while hi - lo > 1 do
		local m = (lo + hi) // 2
		if at[m] <= s then
			lo = m
		else
			hi = m
		end
	end
	local d = math.max(1e-6, at[hi] - at[lo])
	local u = math.clamp((s - at[lo]) / d, 0, 1)
	local dx, dz = xs[hi] - xs[lo], zs[hi] - zs[lo]
	return xs[lo] + dx * u, zs[lo] + dz * u, dx / d, dz / d
end

-- a smoother direction, from the two axles
function Train.pose(s: number, v: number): { x: number, z: number, dx: number, dz: number, v: number }
	local ax, az = Train.at(s + 2.4)
	local bx, bz = Train.at(s - 2.4)
	local dx, dz = ax - bx, az - bz
	local d = math.sqrt(dx * dx + dz * dz)
	return { x = (ax + bx) / 2, z = (az + bz) / 2, dx = dx / d, dz = dz / d, v = v }
end

return Train
