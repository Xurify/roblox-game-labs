--!strict
--!native
--[[ Brush: paints what has been carved, as with a broad brush. It goes over a finished builder, after everything is in its place.
  Brush.paint(b, o)   every piece (all triangles that hang together) gets a lighter upper edge and a cooler, darker foot, in the
                      corners it has already: no triangle more. Then the large upright walls get a few flat strokes, and here and
                      there some bricks look through. o.strokes = false: none of them. o.wear: how strong, 1 is a house
Never noise: blotches and speckles were the first thing the owner disliked. What has fewer than 8 triangles is a leaf, a petal or
a blade of grass, and keeps its colour. ]]
local Mesh = require(script.Parent.Mesh)
local Pace = require(script.Parent.Pace)

local Brush = {}
type B = Mesh.Builder
export type Options = { strokes: boolean?, wear: number? }

local v3 = Vector3.new
local clamp, noise, floor = math.clamp, math.noise, math.floor
local COOL, WARM = Color3.fromRGB(96, 80, 128), Color3.fromRGB(255, 236, 200)
local BRICK = Color3.fromRGB(176, 98, 78)

local function times(c: Color3, k: number): Color3
	return Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k))
end

local function edges(b: B, wear: number): { number }
	local n = #b.p
	local up = table.create(n, 0)
	for i = 1, n do
		up[i] = i
	end
	local function root(i: number): number
		while up[i] ~= i do
			up[i] = up[up[i]]
			i = up[i]
		end
		return i
	end
	local f = b.f
	for i = 1, #f, 3 do
		local x = root(f[i])
		up[root(f[i + 1])] = x
		up[root(f[i + 2])] = x
		if i % 1500 == 1 then
			Pace.rest()
		end
	end
	local low, high = table.create(n, math.huge), table.create(n, -math.huge)
	local faces: { number } = table.create(n, 0) -- by corner: how many triangles its piece has
	for i, p in b.p do
		local r = root(i)
		up[i] = r
		low[r], high[r] = math.min(low[r], p.Y), math.max(high[r], p.Y)
	end
	for i = 1, #f, 3 do
		faces[up[f[i]]] += 1
	end
	Pace.rest()
	for i, p in b.p do
		local r = up[i]
		local tall = high[r] - low[r]
		if faces[r] < 8 or tall < 0.06 then
			continue
		end
		local t = (p.Y - low[r]) / tall
		-- a small thing gets all of it, a whole wall less: it has the light of the house on it as well
		local k = wear * clamp(1.15 - tall * 0.03, 0.5, 1)
		local c = times(b.c[i], 1 + k * (t * 0.3 - 0.17 + (if t > 0.96 then 0.06 else 0)))
		b.c[i] = if t < 0.5 then c:Lerp(COOL, k * 0.36 * (0.5 - t)) else c:Lerp(WARM, k * 0.24 * (t - 0.5))
		if i % 700 == 0 then
			Pace.rest()
		end
	end
	for i = 1, n do
		faces[i] = faces[up[i]]
	end
	return faces
end

local function strokes(b: B, wear: number, faces: { number })
	local f, p = b.f, b.p
	local last = #f - 5
	local i = 1
	while i <= last do
		-- Mesh.quad: a b c, a c d
		if f[i] ~= f[i + 3] or f[i + 2] ~= f[i + 4] then
			i += 3
			continue
		end
		if faces[f[i]] < 8 then
			i += 6 -- a card: the pane of a window
			continue
		end
		local a, q, c, d = p[f[i]], p[f[i + 1]], p[f[i + 2]], p[f[i + 5]]
		local col, top = b.c[f[i]], b.c[f[i + 2]]
		i += 6
		local e, u = q - a, d - a
		local n = e:Cross(u)
		if n.Magnitude < 34 or math.abs(n.Unit.Y) > 0.3 then
			continue
		end
		if math.abs(e.Unit.Y) > 0.5 then
			-- it was begun at another corner: along the wall first, then up
			a, q, c, d = q, c, d, a
			e, u = q - a, d - a
			if math.abs(e.Unit.Y) > 0.5 then
				continue
			end
		end
		if u.Y < 0 then
			a, q, c, d = c, d, a, q
			e, u = q - a, d - a
			col, top = top, col
		end
		local wide, tall = e.Magnitude, u.Magnitude
		-- larger than any wall: a hill, and hills far away took 16,000 triangles of strokes
		if wide < 5 or tall < 4.5 or wide > 60 or tall > 45 then
			continue
		end
		local out = n.Unit * 0.045
		-- a place on the wall, exactly on its two triangles, however crooked the house is
		local function on(s: number, t: number): Vector3
			return (if t <= s then a + e * s + (c - q) * t else a + u * t + (c - d) * s) + out
		end
		local seed = a.X * 0.37 + a.Y * 0.73 + a.Z * 0.51
		local function dice(k: number): number
			return clamp(noise(seed + 0.31, k * 3.7 + 0.13, seed * 0.7) + 0.5, 0, 1)
		end
		local function poly(s: number, t: number, w: number, h: number, tilt: number, tint: Color3, cut: number)
			local ids = {}
			for k, corner in
				{ { -1, -cut }, { -0.72, -1 }, { 0.8, -1 }, { 1, cut }, { 0.7, 1 }, { -0.84, 1 } } :: { { number } }
			do
				local x, y = corner[1] * w / 2, corner[2] * h / 2
				ids[k] = b:vert(on(clamp(s + x / wide, 0.01, 0.99), clamp(t + (y + x * tilt) / tall, 0.01, 0.99)), tint)
			end
			for k = 2, 5 do
				b:tri(ids[1], ids[k], ids[k + 1])
			end
		end
		for k = 1, math.min(8, floor(wide * tall / 18)) do
			-- spread evenly in both directions: with the golden ratio in both they stood on one slanted line
			local s, t = 0.08 + 0.84 * ((k * 0.7549 + dice(1)) % 1), 0.06 + 0.88 * ((k * 0.5698 + dice(2)) % 1)
			local here = col:Lerp(top, t)
			local tint = if (k + floor(dice(3) * 7)) % 3 == 0
				then times(here, 1 - 0.12 * wear):Lerp(COOL, 0.08 * wear)
				else times(here, 1 + 0.1 * wear):Lerp(WARM, 0.1 * wear)
			poly(s, t, 1.6 + dice(k + 4) * 3.4, 0.34 + dice(k + 14) * 0.4, dice(k + 24) * 0.12 - 0.06, tint, 0.2)
		end
		if dice(40) > 0.45 and tall > 6 and wide > 8 then
			-- the plaster has come off at a corner
			local s0, t0 = if dice(41) > 0.5 then 0.05 else 0.95 - 4 / wide, 0.08 + dice(42) * 0.5
			for k = 0, 5 do
				local row = k // 2
				poly(
					s0 + ((k % 2) * 1.35 + (row % 2) * 0.6 + 0.7) / wide,
					t0 + row * 0.62 / tall,
					1.2,
					0.48,
					0,
					times(col:Lerp(BRICK, 0.42), 0.88 + dice(50 + k) * 0.16),
					0.9
				)
			end
		end
		Pace.rest()
	end
end

function Brush.paint(b: B, o: Options?)
	local q: Options = o or {}
	local wear = q.wear or 1
	local faces = edges(b, wear)
	if q.strokes ~= false then
		strokes(b, wear, faces)
	end
end

return Brush
