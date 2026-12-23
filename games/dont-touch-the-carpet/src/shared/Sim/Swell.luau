--!strict
--!native
-- Swell: the shape of the carpet over something that swims under it. Numbers in, numbers out, no Roblox globals.
-- The path runs from the nose backwards: point k lies (k - 1) * step studs behind the nose. The body follows the path
-- like a snake, and everything behind the tail is wake.
local Swell = {}

local exp, sin, abs, sqrt, max, min = math.exp, math.sin, math.abs, math.sqrt, math.max, math.min

export type Body = {
	length: number, -- nose to tail
	width: number, -- half the width of the back
	height: number,
	wake: number, -- 0 = none, 1 = normal
	knuckles: number, -- 0..1, how much of the spine shows
}
export type Path = { x: { number }, z: { number }, n: number, step: number }

function Swell.path(at: (behind: number) -> (number, number), length: number, step: number): Path
	local n = math.ceil(length / step) + 1
	local xs, zs = table.create(n, 0), table.create(n, 0)
	for k = 1, n do
		xs[k], zs[k] = at((k - 1) * step)
	end
	return { x = xs, z = zs, n = n, step = step }
end

-- How high the back is along the body, 0 to 1. Blunt head, highest behind the shoulders, long tail.
function Swell.back(u: number): number
	if u <= 0 then
		return 0.62
	elseif u >= 1 then
		return 0
	end
	local rise = min(1, 0.62 + u * 1.9)
	rise = rise * rise * (3 - 2 * rise) * 0.5 + rise * 0.5
	local fall = 1 - max(0, (u - 0.3) / 0.7) ^ 1.5
	return rise * fall
end

function Swell.girth(u: number): number
	if u <= 0 then
		return 0.72
	end
	return 0.3 + 0.7 * (1 - max(0, (min(u, 1) - 0.28) / 0.72) ^ 1.35) * min(1, 0.6 + u * 2.2)
end

-- Cloth laid over a back: round on top, then it swings out to the floor. q = 1 is the side of the body.
function Swell.drape(q: number): number
	return 0.84 * exp(-0.95 * q ^ 2.7) + 0.16 * exp(-1.5 * sqrt(q * q + 0.03))
end

-- Height of the carpet at x, z, how far the cloth is pulled sideways there, and the nearest path point (pass it back in
-- as `near` for the next vertex: neighbours share it, so the search stays short).
function Swell.at(body: Body, path: Path, x: number, z: number, near: number?): (number, number, number, number)
	local xs, zs, n = path.x, path.z, path.n
	local best, bestD = 1, math.huge
	if near then
		best = near
		local ex, ez = x - xs[best], z - zs[best]
		bestD = ex * ex + ez * ez
		for dir = -1, 1, 2 do
			local miss, k = 0, best + dir
			while k >= 1 and k <= n and miss < 3 do
				ex, ez = x - xs[k], z - zs[k]
				local d = ex * ex + ez * ez
				if d < bestD then
					best, bestD, miss = k, d, 0
				else
					miss += 1
				end
				k += dir
			end
		end
	else
		for k = 1, n do
			local ex, ez = x - xs[k], z - zs[k]
			local d = ex * ex + ez * ez
			if d < bestD then
				best, bestD = k, d
			end
		end
	end
	-- between the points, so the ridge has no steps
	local fore, aft = max(1, best - 1), min(n, best + 1)
	local tx, tz = xs[fore] - xs[aft], zs[fore] - zs[aft] -- towards the nose
	local tl = sqrt(tx * tx + tz * tz)
	if tl < 1e-6 then
		return 0, 0, 0, best
	end
	tx, tz = tx / tl, tz / tl
	local ex, ez = x - xs[best], z - zs[best]
	local along = ex * tx + ez * tz
	local s = (best - 1) * path.step - along
	local side = ex * tz - ez * tx
	local ahead = 0
	if s < 0 then
		ahead = -s
		s = 0
	end
	local d = sqrt(side * side + ahead * ahead)
	if d > 26 then
		return 0, 0, 0, best
	end
	local L, H = body.length, body.height
	local u = s / L
	local w = body.width * Swell.girth(u)
	local q = d / w
	local y = 0
	if u < 1 then
		local h = H * Swell.back(u)
		y = h * Swell.drape(q)
		if body.knuckles > 0 and u > 0.12 and u < 0.86 then
			local k = sin(s * 1.72)
			y += body.knuckles * 0.13 * H * k * k * exp(-(q * 3.4) ^ 2) * sin((u - 0.12) / 0.74 * math.pi)
		end
		-- folds where the cloth is pulled tight between the body and the floor
		local skirt = exp(-((q - 1.55) / 0.55) ^ 2)
		y += h * 0.075 * skirt * (sin(s * 1.9 + side * 0.35) + 0.6 * sin(s * 3.1 - side * 0.5 + 1.3)) * (if ahead
				> 0
			then 0.3
			else 1)
	end
	if ahead > 0 then
		-- the cloth bunches up in front of the head
		local f = d - w * 1.05
		if f > 0 then
			y += H * 0.16 * sin(f * 1.75 + 0.5) * exp(-f / 3.2) * min(1, ahead / 2)
		end
	end
	if body.wake > 0 then
		local b = s - L * 0.42
		if b > 0 then
			local tail = body.wake * H
			local arm = body.width * 0.95 + 0.36 * b
			local e = (abs(side) - arm) / (1.15 + 0.045 * b)
			y += tail * 0.3 * exp(-e * e) * exp(-b / 17) * min(1, b / 5)
			local c = s - L * 0.92
			if c > 0 then
				local inside = side / (1.6 + 0.34 * c)
				y += tail * 0.17 * (0.35 + sin(c * 1.12)) * exp(-c / 15) * exp(-inside * inside) * min(1, c / 3)
			end
		end
	end
	-- the pattern is dragged along: in towards the ridge, and forwards with the body
	local px, pz = 0, 0
	if u < 1.3 then
		local fade = if u > 0.7 then max(0, 1 - (u - 0.7) / 0.6) else 1
		local pull = H * 0.42 * q * exp(-0.5 * q * q) * fade
		local ox, oz = tz, -tx
		local inward = if d > 1e-4 then side / d else 0
		px -= ox * inward * pull
		pz -= oz * inward * pull
		local push = H * 0.4 * exp(-0.45 * q * q) * fade
		px += tx * push
		pz += tz * push
	end
	return y, px, pz, best
end

return Swell
