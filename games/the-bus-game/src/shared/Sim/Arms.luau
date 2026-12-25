--!strict
--!native
--[[ Arms: keeps arms outside the body. A body is a stack of rounded slices, an arm is two bones and a paw.
A pose only says where a paw would like to be; this moves the paw out of the cloth, brings the shoulder along when the way is
far, and turns the elbow outwards just as much as it takes. Pure Luau, everything in the space of the body, -Z is the front. ]]
local Arms = {}

-- slices from the top down: { y, width, depth, z }. round: 2 = ellipse, more = squarer
export type Trunk = { rows: { { number } }, round: number }
export type Limb = {
	a: number, -- upper arm, shoulder to elbow
	b: number, -- lower arm, elbow to where the pose wants the paw
	ra: number, -- how thick they are
	rb: number,
	paw: number, -- how much room the paw needs
	slide: number, -- how far the shoulder may come along
}

local sqrt, abs, max, min, clamp = math.sqrt, math.abs, math.max, math.min, math.clamp

function Arms.trunk(rows: { { number } }, round: number?, wide: number?, tall: number?, deep: number?): Trunk
	local out = {}
	for i, r in rows do
		out[i] = { r[1] * (tall or 1), r[2] * (wide or 1), r[3] * (deep or 1), (r[4] or 0) * (deep or 1) }
	end
	return { rows = out, round = round or 2 }
end

-- half the width, half the depth and the middle of the slice at that height. Nothing above the top and under the hem
local function slice(t: Trunk, y: number): (number, number, number)
	local rows = t.rows
	if y > rows[1][1] or y < rows[#rows][1] then
		return 0, 0, 0
	end
	for i = 2, #rows do
		local p, q = rows[i - 1], rows[i]
		if y >= q[1] then
			local k = if p[1] - q[1] > 1e-6 then (p[1] - y) / (p[1] - q[1]) else 0
			return (p[2] + (q[2] - p[2]) * k) / 2, (p[3] + (q[3] - p[3]) * k) / 2, p[4] + (q[4] - p[4]) * k
		end
	end
	return 0, 0, 0
end

-- how far p is outside of the cloth, straight out from the middle; below 0 it is inside
function Arms.out(t: Trunk, p: any): number
	local w, d, z = slice(t, p.Y)
	if w < 1e-3 then
		return 9
	end
	local x, f = abs(p.X), abs(p.Z - z)
	local far = sqrt(x * x + f * f)
	if far < 1e-4 then
		return -min(w, d)
	end
	local n = t.round
	local k = if n == 2 then sqrt((x / w) ^ 2 + (f / d) ^ 2) else ((x / w) ^ n + (f / d) ^ n) ^ (1 / n)
	return far - far / k
end

-- moves p straight out until it has that much room
function Arms.push(t: Trunk, p: any, room: number): any
	local lack = room - Arms.out(t, p)
	if lack <= 0 then
		return p
	end
	local _, _, z = slice(t, p.Y)
	local x, f = p.X, p.Z - z
	local far = sqrt(x * x + f * f)
	if far < 1e-3 then
		return p + vector.create(0, 0, -lack)
	end
	return p + vector.create(x / far * lack, 0, f / far * lack)
end

-- A shoulder stays in its sleeve: over the edge of the body or into it, never off it. Where the body ends above, the last slice counts
local function socket(t: Trunk, p: any, r: number): any
	local rows = t.rows
	local y = clamp(p.Y, rows[#rows][1], rows[1][1])
	local at = vector.create(p.X, y, p.Z)
	local over = Arms.out(t, at) + r * 0.3
	if abs(over) < 1e-6 then
		return at
	end
	local _, _, z = slice(t, y)
	local x, f = p.X, p.Z - z
	local far = max(sqrt(x * x + f * f), 1e-3)
	return at - vector.create(x / far * over, 0, f / far * over)
end

local function unit(v: any, other: any): any
	local m = vector.magnitude(v)
	return if m > 1e-4 then v / m else other
end

-- the least room along the arm, compared with what each place of it needs: cloth may touch cloth, the bones stay outside
local function room(t: Trunk, l: Limb, from: any, elbow: any, to: any): number
	local low = Arms.out(t, from + (elbow - from) * 0.6) - l.ra * 0.35
	low = min(low, Arms.out(t, elbow) - l.ra * 0.7)
	low = min(low, Arms.out(t, elbow + (to - elbow) * 0.35) - l.rb * 0.7)
	return min(low, Arms.out(t, elbow + (to - elbow) * 0.7) - l.rb * 0.8)
end

-- from = the shoulder, to = where the paw wants to be, pole = where the elbow would like to point.
-- Gives back shoulder, elbow and paw
function Arms.solve(t: Trunk, l: Limb, from: any, to: any, pole: any): (any, any, any)
	local long = l.a + l.b
	local side = if from.X < 0 then -1 else 1
	to = Arms.push(t, to, l.paw)
	-- the shoulder comes along over the edge of the body
	local way = to - from
	local far = vector.magnitude(way)
	local come = clamp(far - long * 0.7, 0, l.slide)
	if come > 0 then
		local flat = vector.create(way.X, way.Y * 0.3, way.Z)
		from += unit(flat, vector.create(0, 0, -1)) * come
	end
	from = socket(t, from, l.ra)
	-- too far away: it slides along the cloth towards the shoulder until the arm is long enough
	local reach = long * 0.985
	for _ = 1, 4 do
		way = to - from
		far = vector.magnitude(way)
		if far <= reach then
			break
		end
		to = Arms.push(t, from + way / far * reach, l.paw)
	end
	way = to - from
	far = vector.magnitude(way)
	local dir = unit(way, vector.create(0, -1, 0))
	local d = clamp(far, abs(l.a - l.b) + 0.02, long * 0.999)
	local along = (l.a * l.a - l.b * l.b + d * d) / (2 * d)
	local off = sqrt(max(0, l.a * l.a - along * along))
	to = from + dir * d
	local mid = from + dir * along
	local function across(v: any): any
		return v - dir * vector.dot(v, dir)
	end
	local want = unit(across(pole), unit(across(vector.create(side, -0.3, 0)), vector.create(side, 0, 0)))
	local elbow = mid + want * off
	if off < 1e-3 or room(t, l, from, elbow, to) >= 0 then
		return from, elbow, to
	end
	-- straight away from the middle of the body is the freest way; go there only as far as needed
	local _, _, z = slice(t, mid.Y)
	local free = unit(across(vector.create(mid.X, 0, mid.Z - z)), want)
	local a, b = 0, 1
	for _ = 1, 6 do
		local k = (a + b) / 2
		if room(t, l, from, mid + unit(want + (free - want) * k, free) * off, to) >= 0 then
			b = k
		else
			a = k
		end
	end
	return from, mid + unit(want + (free - want) * b, free) * off, to
end

-- for the checks: how much of an arm lies inside the body (0 to 1), how deep, and how far outside the paw is.
-- The first quarter does not count, that is the shoulder in its sleeve
function Arms.measure(t: Trunk, points: { any }): (number, number, number)
	local total = 0
	for i = 2, #points do
		total += vector.magnitude(points[i] - points[i - 1])
	end
	local inside, all, deep, gone = 0, 0, 0, 0
	for i = 2, #points do
		local p, q = points[i - 1], points[i]
		local m = vector.magnitude(q - p)
		for s = 1, 20 do
			local at = p + (q - p) * (s / 20)
			if gone + m * s / 20 >= total * 0.25 then
				all += m
				local out = Arms.out(t, at)
				if out < 0 then
					inside += m
					deep = max(deep, -out)
				end
			end
		end
		gone += m
	end
	return if all > 0 then inside / all else 0, deep, Arms.out(t, points[#points])
end

return Arms
