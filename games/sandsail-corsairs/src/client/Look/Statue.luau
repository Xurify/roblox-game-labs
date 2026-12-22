--!strict
--!native
-- The Drowned Colossus: a half-buried stone giant. Its head and raised hand carry the pirate port.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Ink = require(script.Parent.Ink)

local Statue = {}
local V, C = Vector3.new, Color3.fromRGB
local STONE, SHADE, PALE = C(246, 196, 150), C(206, 128, 118), C(255, 222, 184)

local function bump(x: number, at: number, w: number): number
	local d = (x - at) / w
	return math.exp(-d * d)
end

-- The face as a height field: angle a (0 = straight ahead, + = giant's left), height y (0 chin .. 1 crown).
-- Returns the radius multiplier in studs around the neck axis.
local W, D, H = 46, 54, 150
local function skull(y: number): (number, number)
	local top = math.clamp((y - 0.72) / 0.28, 0, 1)
	local low = math.clamp((0.3 - y) / 0.3, 0, 1)
	local k = math.sqrt(math.max(0.02, 1 - top ^ 2.4)) * (1 - 0.3 * low ^ 1.5)
	return W * k * (1 - 0.1 * low), D * k * (1 - 0.16 * low)
end

local function face(a: number, y: number): Vector3
	local w, d = skull(y)
	local x, z = math.sin(a) * w, -math.cos(a) * d
	local aa = math.abs(a)
	local out = 0
	-- flatten the front plane so features read as carved stone
	local front = bump(a, 0, 0.75)
	out -= 7 * front
	-- brow ridge, sockets, nose, cheeks, lips, chin
	out += 9 * bump(y, 0.665, 0.035) * bump(aa, 0.34, 0.3)
	out -= 9 * bump(y, 0.585, 0.05) * bump(aa, 0.4, 0.17)
	out += 6.5 * bump(y, 0.575, 0.03) * bump(aa, 0.41, 0.13)
	local nose = math.clamp((0.66 - y) / 0.24, 0, 1)
	if y > 0.4 and y < 0.67 then
		out += (5 + 17 * nose ^ 1.3) * bump(a, 0, 0.09 + 0.09 * nose)
	elseif y <= 0.4 then
		out += 22 * bump(y, 0.4, 0.018) * bump(a, 0, 0.18)
	end
	out += 6 * bump(y, 0.46, 0.07) * bump(aa, 0.62, 0.22)
	out += 7 * bump(y, 0.325, 0.017) * bump(a, 0, 0.27)
	out += 8 * bump(y, 0.278, 0.02) * bump(a, 0, 0.23)
	out -= 4 * bump(y, 0.301, 0.01) * bump(a, 0, 0.3)
	out += 12 * bump(y, 0.15, 0.07) * bump(a, 0, 0.3)
	local dir = V(math.sin(a), 0, -math.cos(a))
	return V(x, y * H, z) + dir * out
end

local function strokes(b: Ink.Builder, pts: { { number } }, r: number, lift: number?, col: Color3?)
	local ctrl = {}
	for _, p in pts do
		local at = face(p[1], p[2])
		table.insert(ctrl, at + V(math.sin(p[1]), 0, -math.cos(p[1])) * (lift or 0.1))
	end
	local path = Mesh.curve(ctrl, 5)
	b:tube(path, function(t: number)
		return r * (0.25 + 1.1 * math.sin(math.pi * math.clamp(t * 0.94 + 0.03, 0, 1)))
	end, 5, col or Ink.C.ink)
end

function Statue.head(): MeshPart?
	local b = Mesh.new()
	local rows, cols = 74, 62
	local ids: { { number } } = {}
	for r = 0, rows do
		local y = r / rows
		local row = {}
		for i = 0, cols - 1 do
			-- more columns across the face than round the back
			local u = i / cols * 2 - 1
			local a = math.pi * (0.62 * u + 0.38 * u ^ 3)
			local col = if y > 0.9 then PALE else STONE
			if math.noise(a * 2.2, y * 5, 3) > 0.28 then
				col = col:Lerp(SHADE, 0.35)
			end
			table.insert(row, b:vert(face(a, y), col))
		end
		table.insert(ids, row)
	end
	for r = 1, rows do
		for i = 1, cols do
			local j = i % cols + 1
			b:quad(ids[r][j], ids[r][i], ids[r + 1][i], ids[r + 1][j])
		end
	end
	return Ink.done(b, { line = 0.9, smooth = 50, low = 0.86, high = 1.03 })
end

-- Head-dress, ears and the drawn lines of the face.
function Statue.crown(): MeshPart?
	local b = Mesh.new()
	-- banded cap
	local function band(y0: number, y1: number, grow: number, col: Color3)
		local rings = {}
		for _, y in { y0, y0 + 0.004, y1 - 0.004, y1 } do
			local ring = {}
			local edge = if y == y0 or y == y1 then -3 else grow
			for i = 0, 39 do
				local a = -i / 40 * math.pi * 2
				local w, d = skull(y)
				table.insert(ring, V(math.sin(a) * (w + edge), y * H, -math.cos(a) * (d + edge)))
			end
			table.insert(rings, ring)
		end
		b:loft(rings, col, false, false)
	end
	band(0.725, 0.8, 5, Ink.C.saffron)
	band(0.8, 0.835, 2.6, STONE)
	band(0.835, 0.875, 4.4, Ink.C.teal)
	-- rays of a broken sun crown
	for i = -4, 4 do
		if i == 2 then
			continue
		end
		local a = i * 0.36
		local w, d = skull(a)
		local base = V(math.sin(a) * (w - 2), 0.8 * H, -math.cos(a) * (d - 2))
		local long = if i == -3 then 20 else 46 - math.abs(i) * 4
		local cf = CFrame.lookAt(base, base + V(math.sin(a), 0, -math.cos(a))) * CFrame.Angles(math.rad(-14), 0, 0)
		b:extrude({
			Vector2.new(-6.5, 0),
			Vector2.new(6.5, 0),
			Vector2.new(5, long * 0.72),
			Vector2.new(if long < 30 then 4 else 0, long),
			Vector2.new(-5, long * (if long < 30 then 0.8 else 0.72)),
		}, 5, 1, cf, if i % 2 == 0 then Ink.C.saffron else PALE)
	end
	-- ears with ring earrings
	for _, s in { -1, 1 } do
		b:blob(V(9, 30, 17), 2, CFrame.new(s * 45, 0.52 * H, 4) * CFrame.Angles(0, s * 0.3, 0), STONE)
		b:blob(V(5, 18, 9), 1, CFrame.new(s * 49.5, 0.525 * H, 1), SHADE)
		local ring = {}
		for i = 0, 16 do
			local t = i / 16 * math.pi * 2
			table.insert(ring, V(s * 48, 0.42 * H - 12 + math.cos(t) * 11, 2 + math.sin(t) * 11))
		end
		b:tube(ring, 1.9, 6, Ink.C.saffron)
	end
	-- the ink drawing: closed lids, brows, nose, mouth, cracks
	for _, s in { -1, 1 } do
		strokes(b, { { s * 0.2, 0.572 }, { s * 0.32, 0.553 }, { s * 0.46, 0.55 }, { s * 0.62, 0.572 } }, 1.15)
		strokes(b, { { s * 0.24, 0.602 }, { s * 0.4, 0.618 }, { s * 0.58, 0.602 } }, 0.55)
		for k = 0, 3 do
			local a = s * (0.3 + k * 0.085)
			strokes(b, { { a, 0.551 }, { a + s * 0.02, 0.538 }, { a + s * 0.045, 0.527 } }, 0.5)
		end
		strokes(b, { { s * 0.14, 0.648 }, { s * 0.36, 0.688 }, { s * 0.66, 0.655 } }, 1.25)
		strokes(b, { { s * 0.13, 0.62 }, { s * 0.15, 0.5 }, { s * 0.25, 0.42 }, { s * 0.18, 0.392 } }, 0.6)
		strokes(b, { { s * 0.4, 0.44 }, { s * 0.47, 0.37 }, { s * 0.42, 0.3 } }, 0.5)
	end
	strokes(b, { { -0.34, 0.31 }, { -0.16, 0.299 }, { 0, 0.303 }, { 0.16, 0.299 }, { 0.34, 0.31 } }, 1.05)
	strokes(b, { { -0.16, 0.238 }, { 0, 0.232 }, { 0.16, 0.238 } }, 0.6)
	strokes(b, { { -0.72, 0.71 }, { -0.62, 0.62 }, { -0.78, 0.55 }, { -0.66, 0.47 }, { -0.82, 0.36 } }, 0.7)
	strokes(b, { { -0.68, 0.58 }, { -0.9, 0.53 }, { -1.02, 0.45 } }, 0.5)
	strokes(b, { { 0.86, 0.42 }, { 0.74, 0.33 }, { 0.84, 0.22 }, { 0.72, 0.12 } }, 0.65)
	return Ink.done(b, { line = 0.75, smooth = 42, low = 0.9, high = 1.02 })
end

-- A colossal raised hand. Fingers are piers: scaffolds and lanterns hang between them.
function Statue.hand(): MeshPart?
	local b = Mesh.new()
	local rings = {}
	for i = 0, 9 do
		local t = i / 9
		local y = -12 + t * 66
		local w = 26 + 22 * math.clamp(t * 1.4 - 0.2, 0, 1)
		local d = 24 - 4 * t
		table.insert(rings, Mesh.ring(CFrame.new(0, y, 0) * CFrame.Angles(math.rad(90), 0, 0), w, d, 22, 2.8))
	end
	b:loft(rings, STONE)
	local fingers = {
		{ x = -18.5, len = 34, lean = -0.2, r = 5.4, bend = 0.5 },
		{ x = -6.6, len = 46, lean = -0.05, r = 5.9, bend = 0.24 },
		{ x = 6, len = 49, lean = 0.05, r = 6.1, bend = 0.16 },
		{ x = 18, len = 42, lean = 0.17, r = 5.7, bend = 0.42 },
	}
	for _, f in fingers do
		local base = V(f.x, 50, 0)
		local up = V(math.sin(f.lean), math.cos(f.lean), 0)
		local p1 = base + up * f.len * 0.42
		local p2 = p1 + (up + V(0, 0, -f.bend)).Unit * f.len * 0.34
		local p3 = p2 + (up + V(0, 0, -f.bend * 2.4)).Unit * f.len * 0.3
		local path = Mesh.curve({ base, p1, p2, p3 }, 6)
		b:tube(path, function(t: number)
			local knuckle = 1 + 0.12 * bump(t, 0.36, 0.05) + 0.1 * bump(t, 0.68, 0.05)
			return f.r * knuckle * (if t > 0.86 then math.sqrt(math.max(0.05, 1 - ((t - 0.86) / 0.15) ^ 2)) else 1)
		end, 14, STONE)
		for _, t in { 0.36, 0.68 } do
			local i = math.floor(t * (#path - 1)) + 1
			local p = path[i]
			for _, o in { -0.7, 0.9 } do
				b:tube({
					p + V(-f.r * 0.8, o, -f.r * 0.78),
					p + V(0, o + 0.6, -f.r * 1.12),
					p + V(f.r * 0.8, o, -f.r * 0.78),
				}, 0.36, 5, Ink.C.ink)
			end
		end
	end
	-- thumb
	local thumb = Mesh.curve({ V(20, 22, -4), V(33, 34, -9), V(37, 48, -13), V(34, 62, -16) }, 6)
	b:tube(thumb, function(t: number)
		return 7 * (1 - 0.18 * t) * (if t > 0.86 then math.sqrt(math.max(0.05, 1 - ((t - 0.86) / 0.15) ^ 2)) else 1)
	end, 14, STONE)
	-- palm lines
	b:tube(Mesh.curve({ V(-19, 40, -9.4), V(-4, 34, -11.4), V(12, 38, -10.8), V(20, 45, -9.4) }, 5), 0.5, 5, Ink.C.ink)
	b:tube(Mesh.curve({ V(18, 30, -10), V(6, 26, -11.8), V(-2, 14, -11.8), V(-1, 2, -11.6) }, 5), 0.5, 5, Ink.C.ink)
	-- bracelet
	for _, k in { { 4, 3.2, Ink.C.teal }, { 10, 2.4, Ink.C.saffron } } do
		local cf = CFrame.new(0, k[1] :: number, 0) * CFrame.Angles(math.rad(90), 0, 0)
		local h = k[2] :: number
		b:loft({
			Mesh.ring(cf, 30, 25, 22, 2.8),
			Mesh.ring(cf, 34, 29, 22, 2.8),
			Mesh.ring(cf * CFrame.new(0, 0, -h), 34, 29, 22, 2.8),
			Mesh.ring(cf * CFrame.new(0, 0, -h), 30, 25, 22, 2.8),
		}, k[3] :: Color3, false, false)
	end
	return Ink.done(b, { line = 0.75, smooth = 48, low = 0.84, high = 1.03 })
end

return Statue
