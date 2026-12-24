--!strict
--!native
--[[ Coat: the yellow raincoat and what goes with it, made once and worn by all five animals.
All of it is modelled around a figure that stands on 0,0,0 and looks to -Z; limbs hang from their own joint along -Y.
What takes the colour of the stripe is nearly white here and gets its colour as part.Color.

  Coat.get() -> Set               builds it all, yields the first time
  Coat.front(y) -> z              how far the cloth of the chest stands out at that height (before the coat is stretched)
  Coat.BUTTONS                    the five heights, 1 at the bottom ]]
local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Paint = require(client.Road.Kit.Paint)
local Art = require(client.Bus.Inside.Art)

local Coat = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, abs = math.pi, math.sin, math.cos, math.abs
local C = Art.colour

local YELLOW, DEEP, LINING = c(252, 202, 48), c(232, 166, 34), c(206, 128, 40)
local THREAD, WHITE = c(255, 240, 200), Color3.new(1, 1, 1)
Coat.YELLOW = YELLOW

-- from the hem of the jacket up to the neck: height, width, depth
local BODY: { { number } } = {
	{ 1.42, 2.6, 2.34 },
	{ 1.5, 2.66, 2.4 },
	{ 1.9, 2.58, 2.36 },
	{ 2.35, 2.46, 2.26 },
	{ 2.8, 2.28, 2.04 },
	{ 3.15, 2.06, 1.76 },
	{ 3.42, 1.72, 1.48 },
	{ 3.62, 1.26, 1.18 },
	{ 3.72, 1.06, 1.04 },
}
local ROUND = 2.3 -- a little squarer than an ellipse
Coat.BUTTONS = { 1.72, 2.12, 2.52, 2.9, 3.24 }

local function size(y: number): (number, number)
	for i = 2, #BODY do
		local a, b = BODY[i - 1], BODY[i]
		if y <= b[1] or i == #BODY then
			local t = math.clamp((y - a[1]) / (b[1] - a[1]), 0, 1)
			return a[2] + (b[2] - a[2]) * t, a[3] + (b[3] - a[3]) * t
		end
	end
	return 1, 1
end

local function flat(y: number): CFrame
	return cf(0, y, 0) * ang(pi / 2, 0, 0)
end

-- where the cloth is, `out` studs off it, at x across and y up. side -1 = the front
local function surf(x: number, y: number, out: number, side: number): Vector3
	local w, d = size(y)
	local k = math.clamp(abs(x) / (w / 2), 0, 0.985)
	local z = d / 2 * (1 - k ^ ROUND) ^ (1 / ROUND)
	local n = v3(x / (w * w), 0, side * z / (d * d)).Unit
	return v3(x, y, side * z) + n * out
end
function Coat.front(y: number): number
	local _, d = size(y)
	return -d / 2
end

-- another piece of cloth sewn on the coat, following its shape, with a soft edge and stitches
local function sewn(
	b: Mesh.Builder,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	lift: number,
	side: number,
	color: Color3,
	thread: Color3?,
	round: number?
)
	local nx, ny = 6, math.max(3, math.ceil((y1 - y0) / 0.14))
	local ids: { { number } } = {}
	local r = round or 0
	for j = 0, ny + 2 do
		ids[j] = {}
		local v = math.clamp(j - 1, 0, ny) / ny
		for i = 0, nx + 2 do
			local u = math.clamp(i - 1, 0, nx) / nx
			local edge = i == 0 or i == nx + 2 or j == 0 or j == ny + 2
			local y = y0 + (y1 - y0) * v
			local x = x0 + (x1 - x0) * u
			-- rounded lower corners
			if r > 0 and v < 0.34 then
				local q = 1 - v / 0.34
				local mid = (x0 + x1) / 2
				x = mid + (x - mid) * (1 - r * q * q)
			end
			ids[j][i] = b:vert(surf(x, y, if edge then -0.02 else lift, side), color)
		end
	end
	for j = 1, ny + 2 do
		for i = 1, nx + 2 do
			Carve.face(b, ids[j - 1][i - 1], ids[j - 1][i], ids[j][i], ids[j][i - 1], v3(0, 0, side))
		end
	end
	if thread then
		local inset = 0.055
		local function row(xa: number, ya: number, xb: number, yb: number)
			local len = math.max(abs(xb - xa), abs(yb - ya))
			local n = math.max(1, math.floor(len / 0.15))
			for k = 1, n do
				local t = (k - 0.5) / n
				local p = surf(xa + (xb - xa) * t, ya + (yb - ya) * t, lift + 0.012, side)
				local q = surf(xa + (xb - xa) * (t + 0.02), ya + (yb - ya) * (t + 0.02), lift + 0.012, side)
				b:box(v3(0.026, 0.026, 0.085), 0.008, CFrame.lookAt(p, q, v3(0, 0.01, side)), thread)
			end
		end
		row(x0 + inset, y1 - inset, x1 - inset, y1 - inset)
		row(x0 + inset, y0 + (if r > 0 then 0.1 else inset), x0 + inset, y1 - inset)
		row(x1 - inset, y0 + (if r > 0 then 0.1 else inset), x1 - inset, y1 - inset)
	end
end

local function jacket(): Mesh.Builder
	local b = Mesh.new()
	local rings, cols = {}, {}
	-- turned in at the hem, so that nobody looks into it
	rings[1] = Mesh.ring(flat(1.62), 2.3, 2.04, 40, ROUND)
	cols[1] = LINING
	rings[2] = Mesh.ring(flat(1.44), 2.48, 2.22, 40, ROUND)
	cols[2] = LINING
	for _, q in BODY do
		table.insert(rings, Mesh.ring(flat(q[1]), q[2], q[3], 40, ROUND))
		table.insert(cols, YELLOW)
	end
	b:loft(rings, cols)
	-- the yoke over chest and back, its edge stands off
	local yoke = {}
	for i, y in { 2.94, 2.98, 3.15, 3.42, 3.62, 3.72 } do
		local w, d = size(y)
		local o = if i == 1 then -0.02 else 0.075
		yoke[i] = Mesh.ring(flat(y), w + o * 2, d + o * 2, 40, ROUND)
	end
	b:loft(yoke, YELLOW, false, false)
	for i = 0, 43 do
		local a = i / 44 * 2 * pi
		local w, d = size(3.03)
		local x, z = cos(a), sin(a)
		x = math.sign(x) * abs(x) ^ (2 / ROUND) * (w / 2 + 0.085)
		z = math.sign(z) * abs(z) ^ (2 / ROUND) * (d / 2 + 0.085)
		if z > 0 or abs(x) > 0.36 then
			b:box(
				v3(0.03, 0.03, 0.095),
				0.008,
				CFrame.lookAt(v3(x, 3.04, z), v3(x - sin(a) * 0.1, 3.04, z + cos(a) * 0.1)),
				THREAD
			)
		end
	end
	-- the flap down the front that carries the buttons, and the dark rings they sit in
	sewn(b, -0.35, 0.35, 1.44, 3.5, 0.1, -1, YELLOW:Lerp(WHITE, 0.08), THREAD)
	for _, y in Coat.BUTTONS do
		local p = surf(0, y, 0.1, -1)
		local w0, d0 = size(y - 0.1)
		local _, d1 = size(y + 0.1)
		local tilt = math.atan2((d0 - d1) / 2, 0.2) + w0 * 0
		b:lathe(
			{ v2(0.2, -0.02), v2(0.225, 0.035), v2(0.19, 0.075), v2(0.15, 0.05), v2(0, 0.05) },
			16,
			cf(p) * ang(tilt, 0, 0) * Art.FACE,
			{ C.bark, C.bark, C.brass, C.bark, C.bark }
		)
	end
	-- two pockets with flaps, something always sticks out of one
	for s = -1, 1, 2 do
		local a, z = s * 0.5, s * 0.97
		sewn(b, math.min(a, z), math.max(a, z), 1.6, 2.06, 0.05, -1, YELLOW, THREAD, 0.24)
		sewn(b, math.min(a, z) - 0.03, math.max(a, z) + 0.03, 2.0, 2.2, 0.1, -1, DEEP:Lerp(YELLOW, 0.5), nil, 0.1)
		b:lathe(
			{ v2(0.05, 0), v2(0.04, 0.03), v2(0, 0.035) },
			8,
			CFrame.lookAt(surf(s * 0.82, 2.08, 0.1, -1), surf(s * 0.82, 2.08, 1, -1)) * Art.FACE,
			C.brass
		)
	end
	-- a patch on the back, sewn on by somebody who was in a hurry, and the vent
	sewn(b, 0.25, 0.86, 1.86, 2.36, 0.04, 1, C.coral, C.cream)
	sewn(b, -0.62, -0.3, 1.5, 1.94, 0.035, 1, DEEP, THREAD)
	-- the hem
	for i = 0, 59 do
		local a = i / 60 * 2 * pi
		local w, d = size(1.55)
		local x = math.sign(cos(a)) * abs(cos(a)) ^ (2 / ROUND) * (w / 2 + 0.01)
		local z = math.sign(sin(a)) * abs(sin(a)) ^ (2 / ROUND) * (d / 2 + 0.01)
		if z > 0 or abs(x) > 0.36 then
			b:box(
				v3(0.028, 0.028, 0.09),
				0.008,
				CFrame.lookAt(v3(x, 1.56, z), v3(x - sin(a) * 0.1, 1.56, z + cos(a) * 0.1)),
				THREAD
			)
		end
	end
	return b
end

-- the lower part swings on its own under the jacket. Its joint is the belt, 1.9 up
local function skirt(): Mesh.Builder
	local b = Mesh.new()
	local rings: { { Vector3 } } = {}
	local rows = {
		{ 0.0, 1.9, 1.74, 0, YELLOW },
		{ -0.3, 2.2, 1.98, 0.01, YELLOW },
		{ -0.62, 2.42, 2.16, 0.035, YELLOW },
		{ -0.94, 2.62, 2.32, 0.06, YELLOW },
		{ -1.0, 2.6, 2.3, 0.06, DEEP },
		{ -0.94, 2.46, 2.18, 0.05, LINING },
		{ -0.5, 2.2, 1.94, 0.02, LINING },
	} :: { { any } }
	local cols = {}
	for i, q in rows do
		-- soft folds that open towards the hem
		local ring = Mesh.ring(cf(0, q[1], 0) * ang(-pi / 2, 0, 0), q[2], q[3], 44, ROUND)
		for k, p in ring do
			local a = math.atan2(p.Z, p.X)
			local f = 1 + sin(a * 9 + 0.6) * q[4]
			ring[k] = v3(p.X * f, p.Y + sin(a * 3) * q[4] * 0.4, p.Z * f)
		end
		rings[i] = ring
		cols[i] = q[5]
	end
	b:loft(rings, cols, false, false)
	return b
end

local function strip(): Mesh.Builder
	-- the coloured band around the jacket and the collar, one mesh
	local b = Mesh.new()
	local rings, cols = {}, {}
	for i, q in { { 2.34, -0.01 }, { 2.36, 0.045 }, { 2.47, 0.05 }, { 2.7, 0.05 }, { 2.76, 0.045 }, { 2.78, -0.01 } } do
		local w, d = size(q[1])
		rings[i] = Mesh.ring(flat(q[1]), w + q[2] * 2, d + q[2] * 2, 40, ROUND)
		cols[i] = if i == 2 or i == 5 then c(200, 200, 200) else WHITE
	end
	b:loft(rings, cols, false, false)
	-- a fat collar, open in front, its two points lie on the chest
	local path = {}
	for i = 0, 22 do
		local a = -pi / 2 + 0.42 + i / 22 * (2 * pi - 0.84)
		path[i + 1] = v3(cos(a) * 0.72, 3.7 + 0.05 * sin(a) + 0.05, sin(a) * 0.66)
	end
	b:tube(path, function(t)
		return 0.17 + 0.03 * sin(t * pi)
	end, 9, WHITE)
	for s = -1, 1, 2 do
		local at = surf(s * 0.36, 3.48, 0.12, -1)
		b:extrude(
			{ v2(-0.24, 0.24), v2(-0.2, -0.16), v2(0.0, -0.3), v2(0.24, 0.0), v2(0.22, 0.26) },
			0.12,
			0.04,
			CFrame.lookAt(at, at + v3(s * 0.28, 0.62, -1)) * ang(0, 0, s * 0.3),
			WHITE
		)
	end
	return b
end

-- Mesh.lathe wants its profile from the bottom up; limbs are thought from the joint down. The wrong way round one sees the inside
local function hanging(b: Mesh.Builder, profile: { Vector2 }, sides: number, color: any)
	local points, cols = {}, {}
	for i = #profile, 1, -1 do
		table.insert(points, profile[i])
		if type(color) == "table" then
			table.insert(cols, color[i])
		end
	end
	b:lathe(points, sides, nil, if type(color) == "table" then cols else color)
end

local function upper(): Mesh.Builder
	local b = Mesh.new()
	hanging(b, {
		v2(0, 0.34),
		v2(0.24, 0.28),
		v2(0.38, 0.12),
		v2(0.41, -0.1),
		v2(0.385, -0.45),
		v2(0.355, -0.78),
		v2(0.33, -0.96),
		v2(0.27, -1.1),
		v2(0.14, -1.18),
		v2(0, -1.2),
	}, 20, YELLOW)
	for i = 0, 15 do
		local a = i / 16 * 2 * pi
		b:box(v3(0.024, 0.024, 0.085), 0.008, cf(cos(a) * 0.405, -0.1, sin(a) * 0.405) * ang(0, -a, 0), THREAD)
	end
	return b
end

local function fore(): Mesh.Builder
	local b = Mesh.new()
	hanging(b, {
		v2(0, 0.36),
		v2(0.24, 0.32),
		v2(0.36, 0.18),
		v2(0.38, -0.04),
		v2(0.385, -0.4),
		v2(0.39, -0.76),
		v2(0.35, -0.82),
		v2(0.22, -0.72),
		v2(0, -0.66),
	}, 20, { YELLOW, YELLOW, YELLOW, YELLOW, YELLOW, YELLOW, LINING, LINING, LINING })
	return b
end

local function cuff(): Mesh.Builder
	local b = Mesh.new()
	-- Cozy rolled raincoat cuff that hugs the plump paw wrist tightly with zero hollow gap.
	hanging(b, {
		v2(0.375, -0.5),
		v2(0.435, -0.53),
		v2(0.455, -0.62),
		v2(0.45, -0.78),
		v2(0.415, -0.86),
		v2(0.355, -0.87),
		v2(0.315, -0.82),
		v2(0.295, -0.72),
	}, 20, { WHITE, WHITE, WHITE, WHITE, c(224, 220, 214), c(194, 188, 182), c(154, 146, 142), c(126, 118, 116) })
	for i = 0, 15 do
		local a = i / 16 * 2 * pi
		b:box(v3(0.022, 0.022, 0.08), 0.008, cf(cos(a) * 0.448, -0.58, sin(a) * 0.448) * ang(0, -a, 0), THREAD)
	end
	return b
end

-- a rubber boot; its joint is at the top, 1.15 over the ground
local function boot(): Mesh.Builder
	local b = Mesh.new()
	local rubber, sole = WHITE, c(70, 60, 66)
	hanging(b, {
		v2(0.3, 0.1),
		v2(0.42, 0.08),
		v2(0.44, 0),
		v2(0.4, -0.08),
		v2(0.38, -0.5),
		v2(0.4, -0.8),
	}, 18, { c(110, 100, 104), c(224, 224, 224), WHITE, c(224, 224, 224), rubber, rubber })
	-- the foot goes straight down into the sole, or the sole would show in jags on the toe
	local function foot(d: Vector3): number
		return if d.Y < 0 then math.min(1 / math.max(math.sqrt(d.X * d.X + d.Z * d.Z), 0.05), 0.8 / -d.Y) else 1
	end
	b:blob(v3(0.86, 0.72, 1.2), 2, cf(0, -0.78, -0.2), rubber, foot)
	b:blob(v3(0.82, 0.72, 0.8), 2, cf(0, -0.78, 0.1), rubber, foot)
	-- a sole with a heel
	local under = {}
	for i = 0, 19 do
		local a = i / 20 * 2 * pi
		under[i + 1] = v2(cos(a) * (0.46 + 0.02 * sin(a)), sin(a) * 0.72 + 0.14)
	end
	b:extrude(under, 0.14, 0.03, cf(0, -1.07, 0) * ang(-pi / 2, 0, 0), sole)
	b:box(v3(0.66, 0.12, 0.4), 0.04, cf(0, -1.09, 0.3), sole)
	return b
end

-- one half of an egg with its opening to -Z. Its foot is the neck; up, it wraps the head
local function hood(): Mesh.Builder
	local b = Mesh.new()
	local mid = v3(0, 0.82, -0.14)
	local rx, ry, rz = 1.14, 1.16, 1.16
	local function shell(k: number, color: Color3, flip: boolean)
		local rings = {}
		for i = 0, 9 do
			local t = i / 9 -- 0 the pole at the back, 1 the rim
			local z = 1 - t * 1.62
			local r = math.sqrt(math.max(0.001, 1 - z * z))
			if z < -0.3 then
				r *= 1 - (abs(z) - 0.3) * 0.1
			end
			local ring =
				Mesh.ring(cf(mid + v3(0, (1 - t) * 0.12, z * rz * k)), r * rx * 2 * k, r * ry * 2 * k, 30, 2.15)
			rings[i + 1] = ring
		end
		if flip then
			local other = {}
			for i = #rings, 1, -1 do
				table.insert(other, rings[i])
			end
			rings = other
			b:loft(rings, color, false, true)
		else
			b:loft(rings, color, true, false)
		end
	end
	shell(1, YELLOW, false)
	shell(0.95, LINING, true)
	-- the rim, thick, with a cord in it and two ends that hang down
	local rim, cord = {}, {}
	local z = mid.Z - 0.62 * rz
	local r = math.sqrt(1 - 0.62 ^ 2) * 0.955
	for i = 0, 30 do
		local a = i / 30 * 2 * pi
		rim[i + 1] = v3(sin(a) * r * rx, mid.Y - cos(a) * r * ry, z)
		cord[i + 1] = v3(sin(a) * r * rx * 0.95, mid.Y - cos(a) * r * ry * 0.95, z - 0.08)
	end
	b:tube(rim, 0.1, 8, YELLOW)
	b:tube(cord, 0.035, 5, C.cream)
	-- the seam from front to back
	local seam = {}
	for i = 0, 14 do
		local a = -0.6 + i / 14 * 2.2
		seam[i + 1] = mid + v3(0, cos(a) * ry * 1.02 + 0.05, sin(a) * rz * 1.02)
	end
	b:tube(seam, 0.045, 5, DEEP)
	return b
end

-- the driver's cap: a soft crown, a shiny peak, a brass badge with a star
local function cap(): Mesh.Builder
	local b = Mesh.new()
	local cloth, piping = c(44, 74, 124), C.coral
	local rows = {
		{ 0, 1.02 },
		{ 0.2, 1.06 },
		{ 0.3, 1.18 },
		{ 0.4, 1.42 },
		{ 0.47, 1.42 },
		{ 0.53, 1.24 },
		{ 0.57, 0.7 },
		{ 0.57, 0.02 },
	}
	local rings = {}
	for i, q in rows do
		-- pushed back a bit, higher in front
		local tip = if i > 3 then 0.12 else 0
		local ring = Mesh.ring(cf(0, q[1], if i > 3 then 0.06 else 0) * ang(pi / 2, 0, 0), q[2], q[2] * 1.02, 30, 2.1)
		for k, p in ring do
			ring[k] = v3(p.X, p.Y - p.Z * tip, p.Z)
		end
		rings[i] = ring
	end
	b:loft(rings, { c(30, 50, 92), c(30, 50, 92), cloth, cloth, cloth, cloth, cloth, cloth })
	local pipe = {}
	for i = 0, 30 do
		local a = i / 30 * 2 * pi
		local z = sin(a) * 0.725 + 0.06
		pipe[i + 1] = v3(cos(a) * 0.715, 0.435 - z * 0.12, z)
	end
	b:tube(pipe, 0.032, 5, piping)
	-- the peak
	local ids: { { number } } = {}
	for i = 0, 14 do
		local a = -pi / 2 - 1.12 + i / 14 * 2.24
		local dx, dz = cos(a), sin(a)
		ids[i] = {
			b:vert(v3(dx * 0.5, 0.1, dz * 0.5), c(36, 30, 42)),
			b:vert(v3(dx * 0.72, 0.05, dz * 0.76 - 0.02), c(48, 42, 58)),
			b:vert(v3(dx * 0.82, -0.05, dz * 0.94 - 0.03), c(66, 60, 80)),
			b:vert(v3(dx * 0.8, -0.09, dz * 0.92 - 0.03), c(30, 26, 36)),
			b:vert(v3(dx * 0.5, 0.0, dz * 0.5), c(30, 26, 36)),
		}
	end
	for i = 1, 14 do
		for k = 1, 4 do
			Carve.face(
				b,
				ids[i - 1][k],
				ids[i][k],
				ids[i][k + 1],
				ids[i - 1][k + 1],
				if k <= 2 then v3(0, 1, -0.4) else v3(0, -1, -0.3)
			)
		end
	end
	-- the badge
	local at = cf(0, 0.24, -0.6) * ang(-0.12, 0, 0)
	b:lathe({ v2(0.17, 0), v2(0.18, 0.03), v2(0.13, 0.055), v2(0, 0.05) }, 14, at * Art.FACE, C.brass)
	Art.star(b, at * cf(0, 0, -0.055), 0.1, 5, C.bark, 0.02)
	return b
end

local function button(): Mesh.Builder
	-- looks to -Z. A thick drop of glass
	local b = Mesh.new()
	b:lathe(
		{ v2(0.165, 0.03), v2(0.16, 0.075), v2(0.115, 0.12), v2(0.05, 0.14), v2(0, 0.142) },
		16,
		Art.FACE,
		{ c(214, 176, 120), c(240, 214, 160), WHITE, WHITE, WHITE }
	)
	return b
end

-- a strap sewn along my own left sleeve, with a dark cup for each of the five small buttons. It lies on -Z, 1 is nearest the paw
Coat.STRAP = { -0.42, -0.27, -0.12, 0.03, 0.18 }
local function strap(): Mesh.Builder
	local b = Mesh.new()
	b:box(v3(0.2, 0.84, 0.05), 0.02, cf(0, -0.12, 0), C.bark)
	for s = -1, 1, 2 do
		for i = 0, 7 do
			b:box(v3(0.016, 0.055, 0.012), 0.004, cf(s * 0.08, -0.47 + i * 0.1, -0.028), THREAD)
		end
	end
	for _, y in Coat.STRAP do
		b:lathe(
			{ v2(0.078, 0), v2(0.076, 0.022), v2(0.06, 0.034), v2(0.052, 0.02), v2(0, 0.018) },
			14,
			cf(0, y, -0.024) * Art.FACE,
			{ C.brass, C.brass, C.brass, C.bark, C.bark }
		)
	end
	return b
end

-- ---------------------------------------------------------------- the ball
Coat.BALL = 1.32 -- how thick it is, from the middle
local HOLE = 0.6 -- the angle of its opening, seen from the middle
local function ball(): Mesh.Builder
	local b = Mesh.new()
	local R: number = Coat.BALL
	local n, rows = 48, 16
	local ids: { { number } } = {}
	for j = 0, rows do
		local a = pi - (pi - HOLE) * j / rows -- from the back to the hole in front
		ids[j] = {}
		for i = 1, n do
			local t = i / n * 2 * pi
			-- the cloth is gathered around the hole
			local near = math.clamp(1 - (a - HOLE) / 0.95, 0, 1) ^ 1.6
			local r = R
				* (
					1
					+ sin(t * 13) * 0.045 * near
					- near * 0.02
					+ math.noise(sin(t) * 1.6, cos(t) * 1.6, a * 1.4) * 0.03
				)
			local fold = 0.5 + 0.5 * sin(t * 13)
			local col = YELLOW:Lerp(DEEP, near * (1 - fold) * 0.9)
			ids[j][i] = b:vert(v3(sin(a) * cos(t) * r, sin(a) * sin(t) * r * 0.97, -cos(a) * r), col)
		end
	end
	for j = 1, rows do
		for i = 1, n do
			local k = i % n + 1
			local p = b.p[ids[j][i]]
			Carve.face(b, ids[j - 1][i], ids[j - 1][k], ids[j][k], ids[j][i], p)
		end
	end
	-- the dark inside
	local dark, mid = {}, {}
	for i = 1, n do
		local t = i / n * 2 * pi
		dark[i] =
			b:vert(v3(sin(HOLE) * cos(t) * R * 0.98, sin(HOLE) * sin(t) * R * 0.95, -cos(HOLE) * R * 0.98), LINING)
		mid[i] = b:vert(
			v3(sin(HOLE) * cos(t) * R * 0.94, sin(HOLE) * sin(t) * R * 0.92, -cos(HOLE) * R + 0.62),
			c(70, 36, 30)
		)
	end
	local deep = b:vert(v3(0, 0, -cos(HOLE) * R + 0.86), c(36, 20, 24))
	for i = 1, n do
		local k = i % n + 1
		local p = b.p[dark[i]]
		Carve.face(b, dark[i], dark[k], mid[k], mid[i], v3(-p.X, -p.Y, 0))
		Carve.tri(b, mid[i], mid[k], deep, v3(0, 0, -1))
	end
	-- the rim, the cord in it and a bow with two wooden beads
	local rim = {}
	for i = 0, 39 do
		local t = i / 39 * 2 * pi
		local r = R * (1.01 + 0.03 * sin(t * 13))
		rim[i + 1] = v3(sin(HOLE) * cos(t) * r, sin(HOLE) * sin(t) * r, -cos(HOLE) * r)
	end
	b:tube(rim, 0.1, 8, YELLOW)
	local cord = {}
	for i, p in rim do
		cord[i] = p * v3(1.13, 1.13, 1) + v3(0, 0, 0.03)
	end
	b:tube(cord, 0.05, 6, C.cream)
	local knot = v3(0, -sin(HOLE) * R * 1.13, -cos(HOLE) * R - 0.04)
	b:blob(v3(0.17, 0.15, 0.15), 1, cf(knot), C.cream)
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({
				knot,
				knot + v3(s * 0.26, 0.09, -0.1),
				knot + v3(s * 0.4, -0.02, -0.08),
				knot + v3(s * 0.2, -0.08, -0.04),
				knot,
			}, 5),
			0.036,
			5,
			C.cream
		)
		b:tube(
			Mesh.curve({ knot, knot + v3(s * 0.12, -0.2, 0.0), knot + v3(s * 0.2, -0.36, 0.14) }, 4),
			0.034,
			5,
			C.cream
		)
		b:blob(Vector3.one * 0.13, 1, cf(knot + v3(s * 0.2, -0.4, 0.16)), C.coral)
	end
	-- the patch from the back of the coat and two seams
	for s = -1, 1, 2 do
		local seam = {}
		for i = 0, 24 do
			local a = -0.5 + i / 24 * 3.4
			local x = s * 0.62
			local r = math.sqrt(R * R - x * x) * 1.005
			seam[i + 1] = v3(x, cos(a) * r * 0.97, sin(a) * r)
		end
		b:tube(seam, 0.03, 5, DEEP)
	end
	local at = CFrame.lookAt(v3(0.3, 0.75, 0.98), v3(0.62, 1.55, 2)) * ang(0, 0, 0.3)
	Art.patch(b, at * cf(0, 0, -0.08), 0.6, 0.55, C.coral, C.cream, 1)
	return b
end

-- the stripe on the ball: a ring behind the hole
local function belt(): Mesh.Builder
	local b = Mesh.new()
	local R: number = Coat.BALL
	local rings = {}
	for i, q in { { 0.1, 0.985 }, { 0.12, 1.03 }, { 0.3, 1.035 }, { 0.48, 1.03 }, { 0.5, 0.985 } } do
		local r = math.sqrt(R * R - q[1] * q[1]) * q[2]
		rings[#{ 0.1, 0.12, 0.3, 0.48, 0.5 } + 1 - i] = Mesh.ring(cf(0, 0, q[1]), r * 2, r * 1.94, 48, 2)
	end
	b:loft(rings, WHITE, false, false)
	return b
end

export type Set = {
	jacket: MeshPart?,
	skirt: MeshPart?,
	strip: MeshPart?,
	upper: MeshPart?,
	fore: MeshPart?,
	cuff: MeshPart?,
	boot: MeshPart?,
	hood: MeshPart?,
	cap: MeshPart?,
	button: MeshPart?,
	ball: MeshPart?,
	belt: MeshPart?,
	strap: MeshPart?,
}

-- a picture hides the colour of a part, so whatever takes the stripe goes without (plain)
-- waxed cloth: broad soft strokes, and hardly visible lines where it folds
local function wax(): Content?
	return Art.once("wax", function()
		return Paint.image(256, 256, function(px: number, py: number)
			local a = Paint.fbm(px * 0.018, py * 0.03, 3, 3)
			local crack = abs(math.noise(px * 0.035 + a, py * 0.028, 8))
			local k = 0.98 + a * 0.07
			k *= 0.975 + 0.025 * Paint.smooth(0, 0.08, crack)
			return k, k * 0.995, k * 0.97, 1
		end)
	end)
end
Coat.wax = wax

local set: Set? = nil
local busy = false
function Coat.get(): Set
	while busy do
		task.wait()
	end
	if set then
		return set
	end
	busy = true
	local cloth = wax()
	local function cut(
		name: string,
		make: () -> Mesh.Builder,
		o: { low: number?, shine: number?, plain: boolean?, material: Enum.Material? }?
	)
		return function(): MeshPart?
			local q = o or {} :: any
			local b = make()
			b:shade({ low = q.low or 0.86, high = 1.03, under = 0.25, grain = 0.05 })
			local p = b:build({
				smooth = 62,
				name = name,
				uv = 2.2,
				reflectance = q.shine or 0,
				material = q.material,
			})
			if not q.plain then
				Carve.dress(p, cloth)
			end
			return p
		end
	end
	local got = Mesh.all({
		jacket = cut("Jacket", jacket, { low = 0.8 }),
		skirt = cut("Skirt", skirt, { low = 0.8 }),
		strip = cut("Stripe", strip, { low = 0.92, plain = true }),
		upper = cut("SleeveUp", upper, { low = 0.9, shine = 0, material = Enum.Material.Fabric }),
		fore = cut("SleeveLow", fore, { low = 0.89, shine = 0, material = Enum.Material.Fabric }),
		cuff = cut("Cuff", cuff, { low = 0.9, shine = 0, plain = true }),
		boot = cut("Boot", boot, { low = 0.8, shine = 0.08, plain = true }),
		hood = cut("Hood", hood),
		cap = cut("Cap", cap, { low = 0.9 }),
		ball = cut("Ball", ball, { low = 0.8 }),
		strap = cut("Strap", strap, { low = 0.94, plain = true }),
		belt = cut("BallStripe", belt, { low = 0.86, plain = true }),
		button = function()
			return button():build({ smooth = 70, name = "Button", material = Enum.Material.Neon })
		end,
	})
	set = got :: any
	busy = false
	return got :: any
end

return Coat
