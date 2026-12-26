--!strict
--!native
--[[ Far: what stands behind everything. Rows of hills all round, each paler than the one before, so that the land ends in the
sky and never in a line. And Bell Tower on its hill, the one thing you see from every bend. ]]
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local House = require(Kit.House)
local Green = require(script.Parent.Green)

local Far = {}
local v3, cf, ang, v2 = Vector3.new, CFrame.new, CFrame.Angles, Vector2.new
local c = Color3.fromRGB
local pi, cos, sin, clamp, noise = math.pi, math.cos, math.sin, math.clamp, math.noise
local WHITE = Color3.new(1, 1, 1)
local tone = House.tone
type B = Carve.Builder

Far.SECTORS = 6
export type Ridge = {
	r: number,
	base: number,
	wave: number,
	top: Color3,
	foot: Color3,
	rough: number,
	trees: Color3?,
	cloth: number?,
}

-- light on the crest, its own colour, and mist at the foot. A high hill catches more of the light than a low one
local SUNNY = c(255, 222, 176)
local function shade(q: Ridge, y: number, h: number): Color3
	local high = clamp((h - q.base) / q.wave, 0, 1)
	local top = q.top:Lerp(SUNNY, (0.16 + 0.16 * high) * clamp(1 - y / 0.2, 0, 1))
	return top:Lerp(q.foot, clamp(y * 1.5, 0, 1))
end

-- one sixth of the ring. Every row of hills is dark at its edge and lost in mist at its foot
function Far.ring(sector: number, rows: { Ridge }): B
	local b = Mesh.new()
	local steps = 60
	for n, q in rows do
		local ids: { { number } } = {}
		for i = 0, steps do
			local a = (sector + i / steps) / Far.SECTORS * pi * 2
			-- the same at both ends of the circle, because it is read on a circle
			local x, z = cos(a), sin(a)
			local h = q.base
				+ q.wave
					* (noise(x * q.rough + n * 7, z * q.rough, 3) + 0.4 * noise(
						x * q.rough * 3.1,
						z * q.rough * 3.1 + n,
						8
					))
			local out = v3(x * q.r, 0, z * q.r)
			ids[i] = {}
			for k, y in { 0, 0.16, 0.45, 1 } do
				local low = -160 + (h + 160) * (1 - y)
				local back = if k == 1 then 60 else 0
				local patch = 1 + noise(x * 21, z * 21, k * 3 + n) * (q.cloth or 0)
				ids[i][k] = b:vert(out + v3(x * back, low, z * back), tone(shade(q, y, h), patch))
			end
			if q.trees and i % 2 == 0 and noise(x * 9, z * 9, n) > 0 then
				b:lathe(
					{ v2(5, -4), v2(6.5, 4), v2(4, 13), v2(0, 19) },
					6,
					cf(out * 0.997 + v3(0, h - 2, 0)),
					tone(q.trees, 0.9 + (i % 3) * 0.1)
				)
			end
		end
		for i = 0, steps - 1 do
			for k = 1, 3 do
				local p = b.p[ids[i][k]]
				Carve.face(b, ids[i][k], ids[i + 1][k], ids[i + 1][k + 1], ids[i][k + 1], v3(-p.X, 200, -p.Z))
			end
		end
	end
	return b
end

-- The town on its hill, with the tower on top. Its front looks towards +Z. lit: glows always. dusk: comes on in the dark
function Far.bell(): (B, B, B, B)
	local b, lit, dusk = Mesh.new(), Mesh.new(), Mesh.new()
	local hill = b
	local rng = Random.new(5)
	local R, H = 250, 150
	local function height(x: number, z: number): number
		local r = math.sqrt(x * x + z * z) / R
		if r >= 1 then
			return -20
		end
		local y = cos(r * pi / 2) ^ 1.3 * H * (1 + noise(x * 0.008 + 5, z * 0.008, 2) * 0.3)
		local step = 15
		local f = y / step % 1
		return (y // step + clamp((f - 0.5) * 3 + 0.5, 0, 1)) * step * 0.55 + y * 0.45
	end
	local cloth =
		{ c(168, 166, 82), c(206, 178, 88), c(134, 152, 88), c(222, 160, 84), c(186, 184, 104), c(200, 128, 90) }
	local rings, segs = 6, 16
	for i = 0, rings - 1 do
		for j = 0, segs - 1 do
			local col = cloth[(i * 5 + j * 3 + (if noise(i * 3.3, j * 1.7, 5) > 0 then 1 else 0)) % 6 + 1]
			local rows: { { number } } = {}
			local n = 3
			for q = 0, n do
				rows[q] = {}
				for w = 0, n do
					local r, a = (i + q / n) / rings, (j + w / n + (i % 2) * 0.4) / segs * pi * 2
					local x, z = cos(a) * r * R, sin(a) * r * R
					local puff = (sin(q / n * pi) * sin(w / n * pi)) ^ 0.6
					rows[q][w] = b:vert(v3(x, height(x, z) + puff * 2.6, z), tone(col, 0.68 + 0.4 * puff))
				end
			end
			for q = 0, n - 1 do
				for w = 0, n - 1 do
					Carve.face(b, rows[q][w], rows[q][w + 1], rows[q + 1][w + 1], rows[q + 1][w], Vector3.yAxis)
				end
			end
		end
	end
	-- streets that climb up in turns, lined with houses, lamps between them
	for i = 0, 54 do
		local t = i / 54
		local a = t * pi * 2 * 3.2 + 0.4
		local r = (0.92 - t * 0.7) * R + rng:NextNumber(-7, 7)
		local x, z = cos(a) * r, sin(a) * r
		if z > -110 then
			local k = rng:NextNumber(2.5, 3.6)
			Green.cottage(
				b,
				if i % 3 == 0 then lit else dusk,
				cf(x, height(x, z) + 1, z) * ang(0, pi / 2 - a + rng:NextNumber(-0.35, 0.35), 0),
				k,
				i * 3,
				0.3
			)
		end
	end
	for i = 0, 36 do
		local t = i / 36
		local a = t * pi * 2 * 3.2 + 0.25
		local r = (0.97 - t * 0.7) * R
		local x, z = cos(a) * r, sin(a) * r
		if z > -90 then
			local at = v3(x, height(x, z), z)
			if i % 2 == 0 then
				local s = rng:NextNumber(6, 10)
				b:blob(
					v3(s, s * 1.2, s) * 1.5,
					1,
					cf(at + v3(0, s * 0.7, 0)),
					Green.LEAVES[i % 4 + 1],
					Mesh.rough(0.14, 2, i)
				)
			else
				dusk:blob(Vector3.one * 3, 1, cf(at + v3(0, 11, 0)), WHITE)
			end
		end
	end
	-- the tower
	b = Mesh.new()
	local top = cf(0, height(0, 0) - 6, 0)
	local wall, trim, slate = c(250, 230, 196), c(255, 244, 220), c(74, 104, 142)
	b:box(v3(64, 34, 44), 1, top * cf(0, 14, 0), wall)
	for _, q in { -1, 1 } do
		local red = c(200, 96, 70)
		local function p(x: number, y: number, z: number): number
			return b:vert(top * v3(x, y, z), tone(red, 0.8 + y / 200))
		end
		Carve.face(b, p(-36, 29, q * 26), p(36, 29, q * 26), p(36, 56, 0), p(-36, 56, 0), v3(0, 1, q))
		Carve.tri(
			b,
			b:vert(top * v3(q * 32, 31, -22), wall),
			b:vert(top * v3(q * 32, 31, 22), wall),
			b:vert(top * v3(q * 32, 55, 0), wall),
			v3(q, 0, 0)
		)
	end
	b:box(v3(40, 150, 40), 1.4, top * cf(0, 70, 4), wall)
	for _, y in { 40, 84, 128, 148 } do
		b:box(v3(44, 3, 44), 0.8, top * cf(0, y, 4), trim)
	end
	for _, s in { -1, 1 } do
		for _, z in { -1, 1 } do
			b:box(v3(5, 150, 5), 0.6, top * cf(s * 19, 70, 4 + z * 19), trim)
			b:lathe(
				{ v2(4.4, 0), v2(4.4, 8), v2(5.4, 9), v2(0, 28) },
				8,
				top * cf(s * 19, 149, 4 + z * 19),
				{ wall, wall, slate, slate }
			)
		end
	end
	-- open arches with the bell in them
	for i = 0, 3 do
		local at = top * cf(0, 0, 4) * ang(0, i * pi / 2, 0) * cf(0, 0, 20.2)
		for _, x in { -8.5, 8.5 } do
			b:box(v3(11, 20, 0.6), 0.1, at * cf(x, 136, 0) * cf(0, 0, 0.1), c(98, 66, 84))
			b:lathe(
				{ v2(5.5, 0), v2(5.5, 0.6), v2(0, 0.6) },
				16,
				at * cf(x, 146, -0.2) * ang(pi / 2, 0, 0),
				c(98, 66, 84)
			)
			lit:box(v3(7, 12, 0.4), 0.05, at * cf(x, 133, 0.5), tone(WHITE, 0.86))
		end
		-- the clock
		b:lathe(
			{ v2(19, 0), v2(19, 1.4), v2(16.4, 2.2), v2(0, 2.2) },
			32,
			at * cf(0, 106, -0.4) * ang(pi / 2, 0, 0),
			c(200, 142, 76)
		)
		b:lathe(
			{ v2(16.2, 2.2), v2(16.2, 2.4), v2(0, 2.4) },
			32,
			at * cf(0, 106, -0.4) * ang(pi / 2, 0, 0),
			c(255, 246, 222)
		)
		dusk:lathe({ v2(16, 2.4), v2(16, 2.6), v2(0, 2.6) }, 32, at * cf(0, 106, -0.4) * ang(pi / 2, 0, 0), WHITE)
		for k = 0, 11 do
			b:box(
				v3(1.6, if k % 3 == 0 then 4 else 2.4, 0.5),
				0.1,
				at * cf(0, 106, 2.4) * ang(0, 0, k * pi / 6) * cf(0, 13, 0),
				c(92, 58, 66)
			)
		end
		b:box(v3(2, 13, 0.6), 0.2, at * cf(0, 106, 2.8) * ang(0, 0, -0.9) * cf(0, 5, 0), c(92, 58, 66))
		b:box(v3(2.6, 9, 0.6), 0.2, at * cf(0, 106, 2.8) * ang(0, 0, 1.4) * cf(0, 3.4, 0), c(92, 58, 66))
		for _, y in { 54, 72 } do
			b:box(v3(6, 11, 0.6), 0.1, at * cf(0, y, 0), trim)
			dusk:box(v3(4, 9, 0.5), 0.05, at * cf(0, y, 0.3), WHITE)
		end
	end
	b:lathe(
		{ v2(29, 149), v2(22, 158), v2(14, 178), v2(6, 208), v2(1.4, 236), v2(0, 240) },
		4,
		top * cf(0, 0, 4) * ang(0, pi / 4, 0),
		slate
	)
	b:blob(Vector3.one * 7, 2, top * cf(0, 240, 4), c(250, 206, 104))
	b:box(v3(1.4, 14, 1.4), 0.2, top * cf(0, 249, 4), c(250, 206, 104))
	b:box(v3(16, 6, 1.2), 0.3, top * cf(3, 254, 4), c(250, 206, 104))
	for _, q in { b, hill } do
		q:paint(function(p, col)
			return tone(col, 0.78 + 0.26 * clamp(p.Y / 120, 0, 1))
		end)
	end
	return b, lit, dusk, hill
end

return Far
