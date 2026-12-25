--!strict
--!native
--[[ Blimp: the balloon the bus hangs under in the air. Lou has sewn it from raincoats, curtains and a tablecloth. Rolled up it lies
across the back of the roof; the lever fills it. Where a street hangs in the air or houses stand near it ducks: soft and flat on the
roof, inside CLEAR_WIDE x CLEAR_HIGH. Inside the bus a small stove hangs under a hole in the roof, and behind it is the roof hatch.
  local b = Blimp.build(skin, model)   yields for a moment
  b:show(on)                           there or not
  b:set(k, room)                       k: 0 a roll, 1 full. room: 0 ducked, 1 upright (SkyWay.spread)
  b:know(state.blimp, state.sacks)     fire, hole, sand as the rules have it, at once
  b:event(what, n?)                    "fed" "sewn" "sack": what is to be seen of it once
  b:step(dt, time, steer, speed)       it sways slowly behind the bus, fills, flickers ]]
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan) :: any
local Road = script.Parent.Parent.Road
local Carve = require(Road.Kit.Carve)
local Mesh = require(Road.Kit.Mesh)
local Paints = require(script.Parent.Paints)
local Skin = require(script.Parent.Skin)

local Blimp = {}
Blimp.__index = Blimp

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, clamp = math.pi, math.sin, math.cos, math.clamp

-- the balloon in its own frame: its middle is 0,0,0, its nose looks along -Z
local LONG, WIDE, HIGH = 58, 11.2, 10.4 -- from end to end; half of the other two
local MID = 3 -- z of its middle over the bus
local REST = 17.9 -- under it, resting on the luggage
local FLAT = v3(0.96, 0.36, 0.84) -- ducked
local GORES = 12
local ROPES = { 0.27, 0.5, 0.73 } -- of its length: where the rope rings lie
local FIRE_Z: number, HATCH_Z: number = BusPlan.BURNER.Z, BusPlan.HATCH.Z
local ROLL_X, ROLL_Z = 1.1, 21.4 -- clear of the chimney of the cocoa machine
local CEILING = 12.4

local YELLOW, CREAM, GREEN, RED = c(246, 190, 62), c(250, 236, 204), c(62, 142, 104), c(214, 84, 64)
local ROPE, IRON, WOOD, WOOD2 = c(232, 206, 156), c(66, 68, 84), c(196, 132, 74), c(166, 106, 60)
local SAND = { c(214, 184, 134), c(200, 166, 116) }

type Sack = { part: BasePart, home: CFrame, t: number? }
export type Blimp = typeof(setmetatable(
	{} :: {
		folder: Folder,
		model: Model,
		body: { BasePart }, -- everything that grows with the balloon
		patches: { BasePart },
		neck: BasePart?,
		roll: BasePart?,
		ropes: { { part: BasePart, foot: Vector3, at: Vector3 } },
		sacks: { Sack },
		flame: BasePart?,
		core: BasePart?,
		glow: PointLight,
		cord: BasePart?,
		lid: BasePart?,
		ladder: BasePart?,
		rip: BasePart?,
		darn: BasePart?,
		hiss: ParticleEmitter,
		puff: ParticleEmitter,
		k: number,
		room: number,
		shown: boolean,
		heat: number,
		heatNow: number,
		hole: boolean,
		heavy: number,
		open: number, -- the roof hatch
		sag: number, -- a gust sits on it
		pull: number, -- the cord
		burst: number, -- the flame after feeding
		sewn: number,
		sway: Vector3, -- x to the side, y how far it leans, z along
		speed: Vector3,
		last: number,
	},
	Blimp
))

local function tone(col: Color3, k: number): Color3
	return Color3.new(math.min(col.R * k, 1), math.min(col.G * k, 1), math.min(col.B * k, 1))
end

-- a closed ring that lies flat in its frame
local function hoop(b: Carve.Builder, at: CFrame, x: number, z: number, thick: number, col: Color3)
	local pts = {}
	for i = 0, 24 do
		local a = i / 24 * 2 * pi
		pts[i + 1] = at * v3(cos(a) * x, 0, sin(a) * z)
	end
	b:tube(pts, thick, 7, col)
end

-- ---------------------------------------------------------------- its shape
-- 0 to 1: how thick it is at u of its length. Round in front, slimmer at the back
local function thick(u: number): number
	return math.max(sin(pi * clamp(u, 0, 1) ^ 0.86), 0) ^ 0.62
end
-- the cloth swells a little between two seams
local function skin(u: number, a: number, over: number?): Vector3
	local part = (a / (2 * pi) * GORES) % 1
	local r = thick(u)
	local k = 1 + 0.035 * sin(part * pi)
	local o = over or 0
	return v3(cos(a) * (WIDE * r * k + o), sin(a) * (HIGH * r * k + o), (u - 0.5) * LONG)
end
local function outward(u: number, a: number): Vector3
	local d = 0.01
	local along = skin(math.min(u + d, 0.995), a) - skin(math.max(u - d, 0.005), a)
	local round = skin(u, a + d) - skin(u, a - d)
	local n = round:Cross(along)
	local p = skin(u, a)
	n = if n.Magnitude > 1e-5 then n.Unit else v3(0, 0, if u < 0.5 then -1 else 1)
	return if n:Dot(v3(p.X, p.Y, (u - 0.5) * 6)) < 0 then -n else n
end

-- what each panel was before. u along, v across, both 0 to 1
local CLOTH: { (number, number, number) -> Color3 } = {
	function(i, _, v) -- a raincoat, with the strip where its buttons were
		return if i % 3 == 0 and math.abs(v - 0.5) < 0.09 then tone(YELLOW, 0.86) else YELLOW
	end,
	function(_, _, v) -- a curtain with two thin stripes
		return if math.abs(v - 0.25) < 0.09 or math.abs(v - 0.75) < 0.09 then c(236, 206, 150) else CREAM
	end,
	function(i, u) -- another curtain: green, a broad paler band now and then
		return if i % 3 == 1 and math.floor(u * 26) % 4 == 0 then tone(GREEN, 1.18) else GREEN
	end,
	function(i, u, v) -- the tablecloth
		if i % 3 == 2 then
			return RED
		end
		local x, y = math.floor(v * 6), math.floor(u * 52)
		return if x % 2 == 0 and y % 2 == 0 then RED elseif x % 2 == 0 or y % 2 == 0 then c(236, 146, 118) else CREAM
	end,
}

local function balloon(): Carve.Builder
	local b = Mesh.new()
	local rings, across = 52, 6
	for g = 0, GORES - 1 do
		local cloth = CLOTH[g % 4 + 1]
		for i = 0, rings - 1 do
			for j = 0, across - 1 do
				local u0, u1 = 0.004 + i / rings * 0.992, 0.004 + (i + 1) / rings * 0.992
				local a0, a1 = (g + j / across) / GORES * 2 * pi, (g + (j + 1) / across) / GORES * 2 * pi
				local um, am = (u0 + u1) / 2, (a0 + a1) / 2
				local col = cloth(g // 4, um, (j + 0.5) / across)
				Carve.face(
					b,
					b:vert(skin(u0, a0), col),
					b:vert(skin(u0, a1), col),
					b:vert(skin(u1, a1), col),
					b:vert(skin(u1, a0), col),
					outward(um, am)
				)
			end
		end
	end
	b:shade({ low = 0.8, high = 1.05, under = 0.2, grain = 0.03 })
	return b
end

-- a piece of cloth that lies on the balloon, sewn on with big stitches
local function patch(b: Carve.Builder, u: number, a: number, long: number, wide: number, turn: number, col: Color3)
	local n = 5
	local function at(x: number, y: number, over: number): Vector3
		local px, py = x * cos(turn) - y * sin(turn), x * sin(turn) + y * cos(turn)
		return skin(u + px * long / LONG, a + py * wide / WIDE, over)
	end
	local out = outward(u, a)
	for i = 0, n - 1 do
		for j = 0, n - 1 do
			local x0, x1, y0, y1 = i / n - 0.5, (i + 1) / n - 0.5, j / n - 0.5, (j + 1) / n - 0.5
			Carve.face(
				b,
				b:vert(at(x0, y0, 0.27), col),
				b:vert(at(x0, y1, 0.27), col),
				b:vert(at(x1, y1, 0.27), col),
				b:vert(at(x1, y0, 0.27), col),
				out
			)
		end
	end
	local thread = c(92, 62, 52)
	for i = 0, 5 do
		local t = i / 5 - 0.5
		for _, q in { { t, -0.5, 0, 1 }, { t, 0.5, 0, 1 }, { -0.5, t, 1, 0 }, { 0.5, t, 1, 0 } } do
			b:tube(
				{ at(q[1] - q[3] * 0.09, q[2] - q[4] * 0.09, 0.32), at(q[1] + q[3] * 0.09, q[2] + q[4] * 0.09, 0.32) },
				0.07,
				5,
				thread
			)
		end
	end
end

-- a fin: a cushion of cloth that stands in the wind, with piping round its edge
local function fin(b: Carve.Builder, turn: number, col: Color3)
	local at = ang(0, 0, turn)
	local n, m = 9, 8
	-- u from the tail out, v from front to back
	local function edge(u: number): (number, number)
		return 15.4 + 4.6 * u ^ 1.4, 27.6 + 2.6 * sin(u * pi * 0.62) - 1.4 * u ^ 6
	end
	local function point(u: number, v: number, side: number): Vector3
		local z0, z1 = edge(u)
		local z = z0 + (z1 - z0) * v
		local base = WIDE * thick(clamp(z / LONG + 0.5, 0, 0.99)) * 0.8
		local far = 13.2 - 1.4 * (2 * v - 1) ^ 2
		local soft = (math.max(0, 1 - (2 * v - 1) ^ 4) * math.max(0, 1 - u ^ 5)) ^ 0.5
		return at * v3(side * 0.85 * soft, base + (far - base) * u, z)
	end
	for _, side in { -1, 1 } do
		for i = 0, n - 1 do
			for j = 0, m - 1 do
				local u0, u1, v0, v1 = i / n, (i + 1) / n, j / m, (j + 1) / m
				local k = if j == 2 or j == 5 then tone(col, 0.9) else col
				Carve.face(
					b,
					b:vert(point(u0, v0, side), k),
					b:vert(point(u0, v1, side), k),
					b:vert(point(u1, v1, side), k),
					b:vert(point(u1, v0, side), k),
					at * v3(side, 0, 0)
				)
			end
		end
	end
	local rim = {}
	for i = 0, 8 do
		rim[#rim + 1] = point(i / 8, 0, 0)
	end
	for j = 1, 7 do
		rim[#rim + 1] = point(1, j / 8, 0)
	end
	for i = 8, 0, -1 do
		rim[#rim + 1] = point(i / 8, 1, 0)
	end
	b:tube(rim, 0.17, 6, CREAM)
end

-- seams, rope rings, patches, the button on the nose, fins
local function trimmings(): Carve.Builder
	local b = Mesh.new()
	for g = 0, GORES - 1 do
		local a = g / GORES * 2 * pi
		local line = {}
		for i = 0, 30 do
			line[i + 1] = skin(0.02 + i / 30 * 0.95, a, -0.03)
		end
		b:tube(line, 0.1, 5, c(122, 84, 62))
		for i = 0, 43 do
			local u = 0.05 + i / 43 * 0.88
			local w = 0.42 / math.max(WIDE * thick(u), 2)
			b:tube(
				{ skin(u - 0.002, a - w, 0.08), skin(u, a, 0.16), skin(u + 0.002, a + w, 0.08) },
				0.055,
				3,
				c(255, 246, 222)
			)
		end
	end
	for _, u in ROPES do
		local ring = {}
		for i = 0, 72 do
			ring[i + 1] = skin(u, i / 72 * 2 * pi, 0.14)
		end
		b:tube(ring, 0.21, 7, ROPE)
	end
	patch(b, 0.38, 0.9, 4.4, 3.6, 0.3, CREAM)
	patch(b, 0.6, 2.55, 3.8, 3.8, -0.35, RED)
	patch(b, 0.36, -0.35, 3.4, 3, 0.15, GREEN)
	b:lathe(
		{ v2(1.9, 0), v2(1.75, 0.5), v2(1.1, 0.85), v2(0, 0.95) },
		18,
		cf(0, 0, -LONG / 2 + 0.72) * ang(-pi / 2, 0, 0),
		{ CREAM, CREAM, RED, RED }
	)
	b:lathe({ v2(1.3, 0), v2(1.2, 0.35), v2(0, 0.6) }, 16, cf(0, 0, LONG / 2 - 0.5) * ang(pi / 2, 0, 0), CREAM)
	for i = 0, 3 do
		fin(b, pi / 4 + i * pi / 2, if i % 2 == 0 then RED else GREEN)
	end
	b:shade({ low = 0.84, high = 1.05, under = 0.18, grain = 0.03 })
	return b
end

-- the sleeve that leads the warm air up. One stud high here, stretched to where the balloon is; wide end up
local function neck(): Carve.Builder
	local b = Mesh.new()
	local n = 20
	for i = 0, n - 1 do
		local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
		local col = ({ YELLOW, CREAM, RED, CREAM })[i // 2 % 4 + 1]
		for j = 0, 3 do
			local function at(a: number, y: number): Vector3
				local r = 1.25 + 1.75 * y ^ 1.7
				return v3(cos(a) * r, y - 0.5, sin(a) * r)
			end
			local m = (a0 + a1) / 2
			Carve.face(
				b,
				b:vert(at(a0, j / 4), col),
				b:vert(at(a1, j / 4), col),
				b:vert(at(a1, (j + 1) / 4), col),
				b:vert(at(a0, (j + 1) / 4), col),
				v3(cos(m), -0.4, sin(m))
			)
		end
	end
	b:shade({ low = 0.86, high = 1, under = 0.1 })
	return b
end

-- before it is filled: rolled up, tied with two belts, on two blocks of wood
local function rolled(): Carve.Builder
	local b = Mesh.new()
	local cols = { YELLOW, YELLOW, CREAM, CREAM, GREEN, GREEN, RED, RED, YELLOW, YELLOW, CREAM, CREAM }
	local rings = {}
	local paint = {}
	for i, col in cols do
		local x = -5.4 + (i - 1) // 2 * 2.16 + (if i % 2 == 0 then 2.16 else 0)
		local loose = 1 + 0.05 * sin(i * 2.3)
		rings[i] = Mesh.ring(cf(x, 0, 0) * ang(0, -pi / 2, 0), 2.7 * loose, 2.5 * loose, 20, 2.3)
		paint[i] = col
	end
	b:loft(rings, paint, true, true)
	-- the end of the cloth, seen as a spiral on both sides
	for _, s in { -1, 1 } do
		local x = if s < 0 then -5.44 else 7.6
		local turns = {}
		for i = 0, 40 do
			local t = i / 40
			local r = 1.12 * (1 - t) + 0.08
			turns[i + 1] = v3(x, sin(t * 6 * pi) * r, cos(t * 6 * pi) * r)
		end
		b:tube(turns, 0.09, 5, c(150, 104, 72))
	end
	for _, x in { -2.6, 4.8 } do
		hoop(b, cf(x, 0, 0) * ang(0, 0, pi / 2), 1.36, 1.46, 0.16, c(122, 74, 50))
	end
	b:shade({ low = 0.78, high = 1.06, under = 0.25 })
	return b
end

-- everything on the roof that stays: hooks for the ropes, the collar round the hole, the frame of the hatch, blocks under the roll
local function frame(s: Skin.Skin, feet: { Vector3 }): Carve.Builder
	local b = Mesh.new()
	for _, f in feet do
		local out = if f.X > 0 then 1 else -1
		local lean = math.atan2(s:roof(math.abs(f.X) - 0.3) - s:roof(math.abs(f.X) + 0.3), 0.6)
		local at = cf(f) * ang(0, 0, -out * lean)
		b:box(v3(0.95, 0.16, 1.15), 0.05, at * cf(0, 0.02, 0), IRON)
		local eye = {}
		for i = 0, 12 do
			local t = i / 12 * pi
			eye[i + 1] = (at * cf(0, 0.05, 0)) * v3(0, sin(t) * 0.62, cos(t) * 0.32)
		end
		b:tube(eye, 0.11, 7, IRON)
	end
	local top = s:roof(0)
	b:lathe(
		{ v2(1.62, -0.35), v2(1.62, 0.1), v2(1.3, 0.22), v2(1.3, 0.75), v2(1.42, 0.8), v2(1.42, 0.95), v2(1.16, 0.95) },
		24,
		cf(0, top, FIRE_Z),
		IRON
	)
	for _, q in { { 0, -1.45, 3.3, 0.4 }, { 0, 1.45, 3.3, 0.4 }, { -1.45, 0, 0.4, 2.5 }, { 1.45, 0, 0.4, 2.5 } } do
		b:box(v3(q[3], 0.7, q[4]), 0.08, cf(q[1], top + 0.1, HATCH_Z + q[2]), WOOD2)
	end
	-- its lid, seen from outside: boards under a strip of cloth
	for i = 0, 4 do
		b:box(
			v3(0.5, 0.14, 2.6),
			0.04,
			cf(-1.02 + i * 0.51, top + 0.36, HATCH_Z),
			if i % 2 == 0 then WOOD else tone(WOOD, 0.93)
		)
	end
	b:box(v3(0.7, 0.05, 2.64), 0.02, cf(0, top + 0.45, HATCH_Z), RED)
	for _, x in { ROLL_X - 3.4, ROLL_X + 4.6 } do
		b:box(v3(0.8, 1.3, 2.6), 0.12, cf(x, s:roof(x) + 0.3, ROLL_Z), WOOD2)
	end
	b:shade({ low = 0.86, high = 1.05 })
	return b
end

local function sack(): Carve.Builder
	local b = Mesh.new()
	b:blob(v3(1.5, 1.9, 1.3), 3, cf(0, 0, 0), SAND[1], function(d)
		return 1 + (if d.Y < -0.6 then -0.12 else 0) + 0.05 * math.noise(d.X * 2, d.Y * 2, d.Z * 2)
	end)
	b:lathe({ v2(0.26, 0), v2(0.2, 0.2), v2(0.42, 0.55), v2(0.3, 0.6) }, 12, cf(0, 0.82, 0), SAND[2])
	hoop(b, cf(0, 1.02, 0), 0.25, 0.25, 0.07, ROPE)
	b:shade({ low = 0.76, high = 1.05, under = 0.3 })
	return b
end
-- two of them are old suitcases. A strap and a line of sand at the lid tell what is in them
local function trunk(): Carve.Builder
	local b = Mesh.new()
	b:box(v3(0.95, 1.4, 1.9), 0.14, cf(0, 0, 0), c(142, 90, 60))
	for _, z in { -0.55, 0.55 } do
		b:box(v3(1.03, 1.46, 0.2), 0.04, cf(0, 0, z), c(92, 58, 44))
	end
	b:box(v3(1, 0.12, 1.94), 0.03, cf(0, 0.36, 0), SAND[1])
	b:tube(Mesh.curve({ v3(0, 0.68, -0.32), v3(0, 0.98, 0), v3(0, 0.68, 0.32) }, 4), 0.08, 6, c(92, 58, 44))
	b:shade({ low = 0.78, high = 1.05, under = 0.3 })
	return b
end

-- ---------------------------------------------------------------- inside
-- What one sees through a hole in the ceiling: the coloured cloth of the sleeve, darker towards the middle
local function funnel(): Carve.Builder
	local b = Mesh.new()
	local n = 24
	for i = 0, n - 1 do
		local a0, a1 = i / n * 2 * pi, (i + 1) / n * 2 * pi
		local col = ({ YELLOW, CREAM, RED, CREAM })[i // 3 % 4 + 1]
		for j = 0, 3 do
			local r0, r1 = 0.12 + j * 0.27, 0.12 + (j + 1) * 0.27
			local k = tone(col, 0.5 + j * 0.13)
			-- it rises a little to the middle: a mesh without any height has no size to stretch
			local y0, y1 = 0.05 * (4 - j) / 4, 0.05 * (3 - j) / 4
			Carve.face(
				b,
				b:vert(v3(cos(a0) * r0, y0, sin(a0) * r0), k),
				b:vert(v3(cos(a1) * r0, y0, sin(a1) * r0), k),
				b:vert(v3(cos(a1) * r1, y1, sin(a1) * r1), k),
				b:vert(v3(cos(a0) * r1, y1, sin(a0) * r1), k),
				v3(0, -1, 0)
			)
		end
	end
	return b
end

-- a small iron stove that hangs from the ceiling on three rods
local function stove(): Carve.Builder
	local b = Mesh.new()
	hoop(b, cf(0, -0.08, 0), 1.25, 1.25, 0.17, IRON)
	for i = 0, 2 do
		local a = i / 3 * 2 * pi + 0.5
		b:tube({ v3(cos(a) * 1.24, -0.1, sin(a) * 1.24), v3(cos(a) * 0.74, -1.75, sin(a) * 0.74) }, 0.085, 6, IRON)
	end
	b:lathe({
		v2(0, -3.06),
		v2(0.5, -3.02),
		v2(0.8, -2.72),
		v2(0.86, -2.2),
		v2(0.82, -1.78),
		v2(0.92, -1.72),
		v2(0.92, -1.58),
		v2(0.62, -1.56),
		v2(0.58, -1.8),
	}, 20, cf(0, 0, 0), tone(IRON, 1.12))
	-- a small door that looks along the aisle, with a warm slit
	b:box(v3(0.72, 0.56, 0.12), 0.04, cf(0, -2.34, -0.83), tone(IRON, 0.8))
	b:box(v3(0.72, 0.56, 0.12), 0.04, cf(0, -2.34, 0.83), tone(IRON, 0.8))
	b:shade({ low = 0.86, high = 1.08, under = 0.1 })
	return b
end
local function slits(): Carve.Builder
	local b = Mesh.new()
	for _, z in { -0.9, 0.9 } do
		for i = -1, 1 do
			b:box(v3(0.5, 0.07, 0.03), 0, cf(0, -2.34 + i * 0.15, z), c(255, 166, 74))
		end
	end
	return b
end
local function flame(high: number, wide: number, col: Color3): Carve.Builder
	local b = Mesh.new()
	b:lathe({
		v2(0.05, 0),
		v2(0.72 * wide, 0.16 * high),
		v2(wide, 0.36 * high),
		v2(0.7 * wide, 0.62 * high),
		v2(0.3 * wide, 0.85 * high),
		v2(0, high),
	}, 10, nil, col)
	return b
end
local function cord(): Carve.Builder
	local b = Mesh.new()
	b:tube({ v3(0, 0, 0), v3(0, -1.9, 0) }, 0.055, 5, ROPE)
	b:lathe({ v2(0, -2.5), v2(0.17, -2.46), v2(0.21, -2.2), v2(0.13, -1.9), v2(0, -1.86) }, 12, nil, WOOD)
	return b
end

-- the frame of the hatch under the ceiling, and the cloth of the balloon that one sees through it
local function opening(): (Carve.Builder, Carve.Builder)
	local b = Mesh.new()
	for _, q in { { 0, -1.28, 2.9, 0.34 }, { 0, 1.28, 2.9, 0.34 }, { -1.28, 0, 0.34, 2.24 }, { 1.28, 0, 0.34, 2.24 } } do
		b:box(v3(q[3], 0.3, q[4]), 0.06, cf(q[1], -0.12, q[2]), WOOD2)
	end
	b:shade({ low = 0.9, high = 1.03, under = 0.1 })
	local view = Mesh.new()
	for i = 0, 7 do
		for j = 0, 7 do
			local x0, z0 = -1.12 + i * 0.28, -1.12 + j * 0.28
			local col = if i < 4 then GREEN elseif (i + j) % 2 == 0 then RED else CREAM
			local k = tone(col, 0.72)
			local function at(x: number, z: number): number
				return view:vert(v3(x, 0.06 * cos(x) * cos(z), z), k) -- the belly of the balloon, nearly flat
			end
			Carve.face(view, at(x0, z0), at(x0 + 0.28, z0), at(x0 + 0.28, z0 + 0.28), at(x0, z0 + 0.28), v3(0, -1, 0))
		end
	end
	return b, view
end
-- hinge at the front edge; it hangs down when it is open
local function lid(): Carve.Builder
	local b = Mesh.new()
	for i = 0, 3 do
		b:box(
			v3(0.55, 0.14, 2.2),
			0.04,
			cf(-0.84 + i * 0.56, -0.02, 1.12),
			if i % 2 == 0 then WOOD else tone(WOOD, 0.93)
		)
	end
	for _, z in { 0.45, 1.8 } do
		b:box(v3(2.2, 0.1, 0.28), 0.03, cf(0, -0.13, z), WOOD2)
	end
	b:tube(Mesh.curve({ v3(-0.25, -0.12, 2.02), v3(0, -0.34, 2.02), v3(0.25, -0.12, 2.02) }, 4), 0.05, 6, IRON)
	b:shade({ low = 0.9, high = 1.03, under = 0.05 })
	return b
end
-- the seam that has come open, and the same place with a patch on it
local function tear(): Carve.Builder
	local b = Mesh.new()
	local up: { Vector3 }, low: { Vector3 } = {}, {}
	for i = 0, 8 do
		local t = i / 8
		local w = sin(t * pi) * 0.3
		up[i + 1], low[i + 1] = v3(-0.06 + w, -0.02, -0.92 + t * 1.84), v3(-0.06 - w, -0.02, -0.92 + t * 1.84)
	end
	local sky = c(255, 214, 170)
	for i = 1, 8 do
		Carve.face(
			b,
			b:vert(up[i], sky),
			b:vert(low[i], sky),
			b:vert(low[i + 1], sky),
			b:vert(up[i + 1], sky),
			v3(0, -1, 0)
		)
	end
	b:tube(up, 0.05, 5, CREAM)
	b:tube(low, 0.05, 5, CREAM)
	return b
end
local function darning(): Carve.Builder
	local b = Mesh.new()
	b:box(v3(1.25, 0.06, 1.7), 0.02, cf(-0.05, -0.05, 0) * ang(0, 0.14, 0), YELLOW)
	for i = 0, 5 do
		for _, s in { -1, 1 } do
			local at = cf(-0.05, -0.1, 0) * ang(0, 0.14, 0) * cf(s * 0.6, 0, -0.7 + i * 0.28)
			b:box(v3(0.22, 0.04, 0.06), 0, at, c(92, 62, 52))
		end
	end
	return b
end
local function steps(): Carve.Builder
	local b = Mesh.new()
	for _, x in { -0.62, 0.62 } do
		b:tube({ v3(x, 0, 0), v3(x, -6.2, 0) }, 0.085, 6, ROPE)
	end
	for i = 1, 5 do
		b:tube({ v3(-0.78, -i * 1.2, 0), v3(0.78, -i * 1.2, 0) }, 0.13, 8, WOOD)
	end
	b:shade({ low = 0.94, high = 1.02, under = 0.05 })
	return b
end

local function emitter(parent: Instance, name: string): (BasePart, ParticleEmitter)
	local p = Carve.part(parent, Vector3.one * 0.3, cf(0, 20, 0), Color3.new(1, 1, 1))
	p.Name = name
	p.Transparency = 1
	p.CastShadow = false
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(c(255, 248, 236))
	e.LightInfluence = 0.8
	e.Rate = 0
	e.Rotation = NumberRange.new(0, 360)
	e.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 2.4) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.45), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(0.5, 0.9)
	e.Speed = NumberRange.new(8, 13)
	e.SpreadAngle = Vector2.new(10, 10)
	e.Parent = p
	return p, e
end

function Blimp.build(s: Skin.Skin, model: Model): Blimp
	local folder = Instance.new("Folder")
	folder.Name = "Blimp"
	local weave = Paints.weave()
	local function put(b: Carve.Builder, name: string, at: CFrame?, o: Mesh.BuildOptions?): BasePart?
		local q: Mesh.BuildOptions = o or { smooth = 45, uv = 3 }
		q.name = name
		local part = b:build(q)
		if part then
			if not q.material then
				Carve.dress(part, weave)
			end
			part.Name = name
			part:SetAttribute("Full", part.Size)
			if at then
				part.CFrame = at * cf(part:GetAttribute("Offset") :: Vector3)
			end
			part.Parent = folder
		end
		return part
	end
	local body, patches = {}, {}
	for name, make in { Balloon = balloon, Trimmings = trimmings } :: { [string]: () -> Carve.Builder } do
		local part = put(make(), name, nil, { smooth = if name == "Balloon" then 60 else 40, uv = 4 })
		if part then
			table.insert(body, part)
		end
	end
	-- what a crew sews on in the air stays to be seen until Lou has the bus back
	for i, q in
		{ { 0.6, -1.15, YELLOW }, { 0.66, -1.95, RED }, { 0.5, -0.8, CREAM }, { 0.42, -2.2, GREEN } } :: { { any } }
	do
		local b = Mesh.new()
		patch(b, q[1], q[2], 3.2, 3, 0.2 * i, q[3])
		local part = put(b, "Sewn" .. i, nil)
		if part then
			part.Transparency = 1
			table.insert(patches, part)
			table.insert(body, part)
		end
	end

	local ropes: { { part: BasePart, foot: Vector3, at: Vector3 } } = {}
	local feet: { Vector3 } = {}
	for i, u in ROPES do
		local z = -8.5 + (i - 1) * 12.5
		for _, x in { -1, 1 } do
			-- from the side of the ring down to two hooks
			local a = if x > 0 then -0.52 else pi + 0.52
			for _, off in { -2.6, 2.6 } do
				local foot = v3(x * 7.2, s:roof(7.2), z + off)
				table.insert(feet, foot)
				local line = Carve.part(folder, v3(1, 0.2, 0.2), CFrame.identity, ROPE, Enum.Material.Fabric)
				line.Name = "Rope"
				line.Shape = Enum.PartType.Cylinder
				line.CastShadow = false
				table.insert(ropes, { part = line, foot = foot + v3(0, 0.55, 0), at = skin(u, a, 0.14) })
			end
		end
	end
	put(frame(s, feet), "Hooks", CFrame.identity)
	local sleeve = put(neck(), "Sleeve")
	local roll = put(rolled(), "Roll", cf(ROLL_X, s:roof(0) + 1.75, ROLL_Z))

	local sacks: { Sack } = {}
	local bag, case = put(sack(), "Sack"), put(trunk(), "Sack")
	for i = 1, BusPlan.SACKS do
		local side = if i % 2 == 0 then 1 else -1
		local template = if i % 4 == 3 then case else bag
		if template then
			local part = template:Clone()
			local x = side * 6.15
			local home = cf(x, s:roof(6.6) + (if template == case then 0.95 else 1.1), -12.2 + (i - 1) // 2 * 5.2)
				* ang(0, i * 0.7 % 0.5 - 0.25, side * 0.08)
			part.CFrame = home
			part.Parent = folder
			table.insert(sacks, { part = part, home = home, t = nil })
		end
	end
	for _, p in { bag, case } do
		if p then
			p:Destroy()
		end
	end

	local PLAIN: Mesh.BuildOptions = { smooth = 45, material = Enum.Material.SmoothPlastic }
	local METAL: Mesh.BuildOptions = { smooth = 45, material = Enum.Material.Metal }
	local NEON: Mesh.BuildOptions = { smooth = 60, material = Enum.Material.Neon }
	local function plain(o: Mesh.BuildOptions): Mesh.BuildOptions
		return table.clone(o :: any) :: any
	end
	local over = cf(0, CEILING - 0.06, FIRE_Z)
	put(funnel(), "Funnel", over, plain(PLAIN))
	put(stove(), "Stove", over, plain(METAL))
	put(slits(), "Slits", over, plain(NEON))
	local outer = put(flame(1.5, 0.46, c(240, 140, 52)), "Flame", nil, plain(NEON))
	local core = put(flame(1, 0.24, c(255, 224, 150)), "Core", nil, plain(NEON))
	local line = put(cord(), "Cord", nil, plain(PLAIN))
	local rim, view = opening()
	local hole = cf(0, CEILING - 0.06, HATCH_Z)
	put(rim, "HatchFrame", hole, plain(PLAIN))
	put(view, "HatchView", hole * cf(0, -0.1, 0), plain(PLAIN))
	local rip = put(tear(), "Tear", hole * cf(0, -0.16, 0), plain(PLAIN))
	local darn = put(darning(), "Darning", hole * cf(0, -0.12, 0), plain(PLAIN))
	local door = put(lid(), "HatchLid", nil, plain(PLAIN))
	local ladder = put(steps(), "HatchLadder", nil, plain(PLAIN))

	local lamp = Carve.part(folder, Vector3.one * 0.2, over * cf(0, -1.2, 0), Color3.new(1, 1, 1))
	lamp.Transparency = 1
	lamp.Name = "FireLight"
	local glow = Instance.new("PointLight")
	glow.Color = c(255, 176, 98)
	glow.Range, glow.Brightness, glow.Shadows = 13, 0, false
	glow.Parent = lamp
	local _, hiss = emitter(folder, "Hiss")
	local _, puff = emitter(folder, "Fill")
	for _, p in folder:GetDescendants() do
		if
			p:IsA("BasePart")
			and p.Name ~= "Balloon"
			and p.Name ~= "Trimmings"
			and p.Name ~= "Roll"
			and p.Name ~= "Sack"
		then
			p.CastShadow = false
		end
	end

	local self: Blimp = setmetatable({
		folder = folder,
		model = model,
		body = body,
		patches = patches,
		neck = sleeve,
		roll = roll,
		ropes = ropes,
		sacks = sacks,
		flame = outer,
		core = core,
		glow = glow,
		cord = line,
		lid = door,
		ladder = ladder,
		rip = rip,
		darn = darn,
		hiss = hiss,
		puff = puff,
		k = 0,
		room = 1,
		shown = false,
		heat = 1,
		heatNow = 1,
		hole = false,
		heavy = 0,
		open = 0,
		sag = 0,
		pull = 0,
		burst = 0,
		sewn = 0,
		sway = Vector3.zero,
		speed = Vector3.zero,
		last = 0,
	}, Blimp)
	self:step(0, 0, 0, 0)
	return self
end

function Blimp.show(self: Blimp, on: boolean)
	if on ~= self.shown then
		self.shown = on
		self.folder.Parent = if on then self.model else nil
		if not on then
			self.sewn = 0
			for _, p in self.patches do
				p.Transparency = 1
			end
		end
	end
end
function Blimp.set(self: Blimp, k: number, room: number)
	self.k, self.room = clamp(k, 0, 1), clamp(room, 0, 1)
end
function Blimp.know(self: Blimp, state: any?, sacks: number?)
	self.heat = if state then state.heat else 1
	self.hole = state ~= nil and state.hole == true
	self.heavy = if state then state.heavy else 0
	for i, q in self.sacks do
		if i <= (sacks or #self.sacks) then
			q.t = nil
			q.part.Transparency, q.part.CFrame = 0, q.home
		elseif not q.t then
			q.part.Transparency = 1
		end
	end
end
function Blimp.event(self: Blimp, what: string?, n: number?)
	if what == "fed" then
		self.burst = 1
	elseif what == "sewn" then
		self.sewn = math.min(self.sewn + 1, #self.patches)
		local p = self.patches[self.sewn]
		if p then
			p.Transparency = 0
		end
	elseif (what == "sack" or what == "light") and n and self.sacks[n] then
		local q = self.sacks[n]
		q.t, q.part.Transparency = 0, 0
	end
end

local function soft(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
-- a little too much, and back
local function swell(x: number): number
	x = clamp(x, 0, 1)
	return if x >= 1 then 1 else 1 - (1 - x) ^ 2.2 * cos(x * 6.5)
end
-- how big it is and where, in the frame of the bus. Used by the tests too: they walk through it with the clear space of the roads
function Blimp.shape(k: number, room: number): (Vector3, Vector3)
	local grown, up = swell((k - 0.08) / 0.92), soft(room)
	local wide = FLAT:Lerp(Vector3.one, up)
	local size = v3(
		wide.X * (0.34 + 0.66 * grown),
		math.max(wide.Y * (0.06 + 0.94 * grown), 0.02),
		wide.Z * (0.16 + 0.84 * soft((k - 0.1) / 0.75))
	)
	-- it swells out of its roll at the back of the roof and creeps forward over the bus
	local z = ROLL_Z - 6 + (MID - ROLL_Z + 6) * soft((k - 0.12) / 0.7)
	return size, v3(0, REST + (HIGH + 0.75) * size.Y + 1.1 * up * grown, z)
end

function Blimp.step(self: Blimp, dt: number, time: number, steer: number, speed: number)
	if not self.shown and dt > 0 then
		return
	end
	local k = self.k
	local near = 1 - math.exp(-dt * 4)
	self.heatNow += (self.heat - self.heatNow) * near
	self.sag += ((if self.heavy > 0 then 1 else 0) - self.sag) * (1 - math.exp(-dt * 2.2))

	-- ------------------------------------------------ the balloon hangs behind what the bus does, like something heavy and slow
	local push = if dt > 0 then clamp((speed - self.last) / dt, -60, 30) else 0
	self.last = speed
	local want = v3(
		-steer * 1.5,
		(if self.hole then 0.07 else 0) - steer * 0.05,
		clamp(-push * 0.045, -1.4, 1.6) + speed / 46 * 0.5
	)
	local step = math.min(dt, 0.05)
	self.speed += ((want - self.sway) * 2.1 - self.speed * 1.5) * step
	self.sway += self.speed * step
	local size, at = Blimp.shape(k, self.room)
	local free = soft(self.room) * k
	local breath = 1 + sin(time * 0.9) * 0.008 + (1 - k) * sin(time * 7) * 0.03 * math.min(k * 6, 1)
	size *= v3(1, breath * (1 - 0.07 * (1 - self.heatNow) * free), 1)
	local pose = cf(at)
		* cf(
			self.sway.X * free + sin(time * 0.43) * 0.35 * free,
			-self.sag * 1.1 * free + sin(time * 0.61) * 0.25 * free,
			self.sway.Z * free
		)
		* ang(
			(sin(time * 0.37 + 1) * 0.012 - self.sway.Z * 0.012) * free,
			(sin(time * 0.29) * 0.02 - steer * 0.03) * free,
			(self.sway.Y + sin(time * 0.51) * 0.014) * free
		)
	local there = k > 0.02
	for _, p in self.body do
		local off = p:GetAttribute("Offset") :: Vector3
		p.Size = (p:GetAttribute("Full") :: Vector3) * size
		-- far below the clouds while it is still a roll
		p.CFrame = if there then pose * cf(off * size) else cf(0, -900, 0)
	end
	local roll = self.roll
	if roll then
		local left = 1 - soft(k / 0.22)
		roll.Transparency = if left < 0.02 then 1 else 0
		roll.Size = (roll:GetAttribute("Full") :: Vector3) * v3(1, math.max(left, 0.05), math.max(left, 0.05))
	end
	for _, r in self.ropes do
		local on = pose * (r.at * size)
		local far = (on - r.foot).Magnitude
		r.part.Transparency = if k > 0.3 then 0 else 1
		r.part.Size = v3(far, 0.2, 0.2)
		r.part.CFrame = CFrame.lookAt((on + r.foot) / 2, on) * ang(0, pi / 2, 0)
	end
	local sleeve = self.neck
	if sleeve then
		-- from the collar on the roof into the belly
		local foot = v3(0, 14.4, FIRE_Z)
		local inside = pose:PointToObjectSpace(v3(0, at.Y, FIRE_Z))
		local thickHere = HIGH * thick(clamp(inside.Z / (LONG * size.Z) + 0.5, 0, 1)) * size.Y
		local up = pose * v3(0, -thickHere * 0.93, inside.Z)
		local high = math.max(up.Y - foot.Y, 0.3)
		sleeve.Transparency = if k > 0.35 then 0 else 1
		sleeve.Size = (sleeve:GetAttribute("Full") :: Vector3) * v3(1, high, 1)
		sleeve.CFrame = cf((up + foot) / 2)
	end
	for _, q in self.sacks do
		local t = q.t
		if t then
			t += dt
			q.t = t
			local side = if q.home.X > 0 then 1 else -1
			local rise = 7 * t - 17 * t * t
			q.part.CFrame = (q.home + v3(side * (7.5 * t), rise, speed * 0.12 * t)) * ang(t * 1.4, t * 0.8, 0)
			if t > 3 then
				q.t, q.part.Transparency = nil, 1
			end
		end
	end

	-- ------------------------------------------------ the stove and the hatch
	self.burst = math.max(0, self.burst - dt * 0.7)
	self.pull = math.max(0, self.pull - dt * 3)
	local lit = if k > 0.05 then 1 else 0
	local flick = 1 + math.noise(time * 5, 3.1) * 0.35
	local fire = lit * (0.3 + 0.7 * self.heatNow + self.burst * 0.8) * flick
	for i, p in { self.flame or false, self.core or false } :: { any } do
		if p then
			local full = p:GetAttribute("Full") :: Vector3
			local wide = 0.55 + 0.45 * math.min(fire, 1.2)
			p.Transparency = if lit == 0 then 1 elseif i == 1 then 0.25 else 0
			p.Size = full * v3(wide, math.max(fire, 0.05), wide)
			p.CFrame = cf(0, CEILING - 1.72, FIRE_Z)
				* cf((p:GetAttribute("Offset") :: Vector3) * v3(wide, math.max(fire, 0.05), wide))
		end
	end
	self.glow.Brightness = 0.9 * fire
	local line = self.cord
	if line then
		line.CFrame = cf(0.98, CEILING - 1.66 - self.pull * 0.35, FIRE_Z)
			* ang(sin(time * 1.3) * 0.03, 0, sin(time * 1.1) * 0.04)
			* cf(line:GetAttribute("Offset") :: Vector3)
	end
	local opens = if (self.hole or self.heavy > 0) and k > 0.5 then 1 else 0
	self.open += clamp(opens - self.open, -dt * 1.4, dt * 1.8)
	local wide = soft(self.open)
	if self.lid then
		self.lid.CFrame = cf(0, CEILING - 0.2, HATCH_Z - 1.12)
			* ang(wide * 1.72, 0, 0)
			* cf(self.lid:GetAttribute("Offset") :: Vector3)
	end
	local ladder = self.ladder
	if ladder then
		local down = soft((self.open - 0.35) / 0.65)
		ladder.Transparency = if down < 0.02 then 1 else 0
		ladder.Size = (ladder:GetAttribute("Full") :: Vector3) * v3(1, math.max(down, 0.02), 1)
		ladder.CFrame = cf(0, CEILING - 0.25, HATCH_Z + 1.02)
			* ang(sin(time * 1.2) * 0.02, 0, sin(time * 0.9) * 0.02)
			* cf((ladder:GetAttribute("Offset") :: Vector3) * v3(1, math.max(down, 0.02), 1))
	end
	if self.rip and self.darn then
		self.rip.Transparency = if self.hole then 0 else 1
		self.darn.Transparency = if self.sewn > 0 and not self.hole then 0 else 1
	end
	local jet = self.hiss.Parent :: BasePart
	jet.CFrame = pose
		* CFrame.lookAt(skin(0.66, -0.75) * size, skin(0.66, -0.75) * size + outward(0.66, -0.75))
		* ang(-pi / 2, 0, 0)
	self.hiss.Rate = if self.hole and k > 0.6 then 26 else 0
	local fill = self.puff.Parent :: BasePart
	fill.CFrame = cf(0, 15, FIRE_Z)
	self.puff.Rate = if k > 0.05 and k < 0.95 then 14 else 0
end
-- a paw is on the cord
function Blimp.tug(self: Blimp)
	self.pull = 1
end

return Blimp
