--!strict
--!native
--[[ Benno Buckley as he turns up before trip 20 (docs/kyuti-story.md, "Benno"): Elfi's little brother, a calf, dressed by the aliens
the way they think a kid or a driver looks. Under everything he is the kid of Kids/Cow with his own look, so whoever knows his patch can
know him. Nobody says so. f = Folk.new(parent, "trainee", look):
1 rubber boots for ears, 2 on duty: a coat of shopping bags, a cardboard cap, a paper plate to steer with, 3 a pile of lunch boxes,
4 the spare raincoat, 5 the assistant of the boss: grey paper coat, paper beak, a tiny clipboard. f:start("salute", 1.6) at every stop. ]]
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Cow = require(Folk.Kids.Cow)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, min, max = math.sin, math.cos, math.pi, math.clamp, math.min, math.max

local BLACK = Shape.BLACK
local LOOK = 58 * 7 + 3 -- kid_58, as in Sim/Plan
local OWN: { [string]: Shape.Job } = Cow.jobs(LOOK)
local FUR = Cow.coat(LOOK)
local SKULL: Shape.Skull = Cow.SKULL
local SIZE = SKULL.size
local BASE = Cow.rig
local TAPE, CARD, CARD2 = hex("C9CDD2"), hex("C99B63"), hex("A87A45")
-- a place on the skin of his head in the direction d
local function skin(d: Vector3, out: number): Vector3
	local n = d.Unit
	local r = 1
	for _, u in SKULL.bumps do
		r += u.a * Shape.near(n, u.d, u.w)
	end
	return SKULL.at * (n * r * SIZE / 2 + n * out)
end
-- a strip of tape along a path
local function tape(b: Mesh.Builder, path: { CFrame }, wide: number, c: Color3?)
	Shape.strap(b, path, wide, 0.02, c or TAPE)
end
local COAT = {
	{ 0.78, 0.6, 0.56, 0.0 },
	{ 0.68, 0.88, 0.82, 0.0 },
	{ 0.46, 1.14, 1.06, -0.01 },
	{ 0.16, 1.32, 1.22, -0.03 },
	{ -0.06, 1.42, 1.32, -0.02 },
	{ -0.2, 1.48, 1.38, -0.01 },
	{ -0.24, 1.22, 1.12 },
}
-- both halves of a sleeve, with his own paw at the end
local function sleeves(name: string, c: Color3, cuff: Color3): { [string]: () -> BasePart? }
	return {
		arm = function()
			local b = Mesh.new()
			Shape.upper(b, BASE.arm, 0.185, 0.16, c)
			return Shape.felt(b, name)
		end,
		fore = function()
			local b = Mesh.new()
			Shape.fore(b, BASE.foreLong, 0.16, c, cuff, FUR.fur, FUR.inner)
			return Shape.felt(b, name)
		end,
	}
end
local function badge(b: Mesh.Builder, at: CFrame)
	-- made of cardboard and tape: his own little bus, drawn in crayon. No wheel with three spokes: that is the star of a car maker
	b:box(v3(0.36, 0.27, 0.03), 0.012, at, hex("FFF6E0"))
	for i = -1, 1, 2 do
		b:box(v3(0.15, 0.07, 0.03), 0.01, at * cf(i * 0.17, i * 0.12, -0.006) * ang(0, 0, 0.7), hex("E9C98A"))
	end
	local red, blue, ink = hex("D9443A"), hex("3F6FB0"), hex("2F3547")
	b:box(v3(0.25, 0.115, 0.024), 0.011, at * cf(0, 0.012, -0.018), red)
	b:box(v3(0.21, 0.03, 0.02), 0.009, at * cf(0, 0.078, -0.018), blue)
	for i = -1, 1 do
		b:box(v3(0.054, 0.046, 0.012), 0.005, at * cf(i * 0.072, 0.03, -0.031), hex("FFF6E0"))
	end
	for i = -1, 1, 2 do
		b:blob(v3(0.074, 0.074, 0.03), 2, at * cf(i * 0.07, -0.05, -0.026), ink)
		b:blob(v3(0.028, 0.028, 0.012), 1, at * cf(i * 0.07, -0.05, -0.042), hex("F6C52F"))
	end
end

local WEAR: { { [string]: () -> BasePart? } } = {}
WEAR[1] = {
	head_string = function()
		local b = Mesh.new()
		-- the string that holds the boots, tied under the chin
		local way = {}
		for i = 0, 24 do
			-- from boot to boot, round the cheeks and under the chin, always in front of the ears
			local a = pi * (-0.24 + 1.48 * i / 24)
			way[i + 1] = skin(v3(cos(a), -sin(a), 0.1), 0.012)
		end
		b:tube(way, 0.02, 5, hex("F4E8CE"))
		return Shape.felt(b, "String")
	end,
	body_badge = function()
		local b = Mesh.new()
		badge(b, Dress.on(Carve.slices(BASE.trunk), 0.34, 0.42, 0.05) * ang(0, 0, 0.16))
		return Shape.felt(b, "Badge")
	end,
}
for s = -1, 1, 2 do
	WEAR[1][if s < 0 then "bootL" else "bootR"] = function()
		local b = Mesh.new()
		local c = if s < 0 then hex("DB4A3E") else hex("3F86C4")
		b:lathe({
			v2(0, -0.12),
			v2(0.185, -0.12),
			v2(0.2, -0.1),
			v2(0.185, -0.05),
			v2(0.165, 0.05),
			v2(0.155, 0.35),
			v2(0.17, 0.5),
			v2(0.12, 0.62),
			v2(0, 0.66),
		}, 18, nil, c)
		b:blob(v3(0.35, 0.33, 0.7), 3, cf(0, 0.52, -0.17) * ang(0.1, 0, 0), c)
		b:blob(v3(0.38, 0.12, 0.76), 3, cf(0, 0.68, -0.18) * ang(0.1, 0, 0), hex("F4E8CE"))
		Shape.ring(b, -0.02, 0.18, 0.18, 0.022, hex("F4E8CE"), 0, 0, 6)
		return Shape.shine(b, "Boot", 0.08)
	end
end
WEAR[2] = {
	-- two shopping bags, a yellow and a white one, held together with a lot of tape
	body_coat = function()
		local b = Mesh.new()
		local yellow, white = hex("F6C52F"), hex("F5F1E6")
		local s = Carve.flow(Carve.slices(COAT), 3)
		Carve.skin(b, s, 40, yellow)
		for i, p in b.p do
			local a = math.atan2(p.X, -p.Z)
			local crease = 0.02 * sin(a * 13 + p.Y * 9) + 0.016 * sin(a * 7 - p.Y * 17)
			local out = v3(p.X, 0, p.Z)
			b.p[i] = p + (if out.Magnitude > 0.05 then out.Unit * crease else Vector3.zero)
			b.c[i] = (if a > 0.05 and a < pi - 0.05 then white else yellow):Lerp(BLACK, clamp(-crease * 5, 0, 0.14))
		end
		-- the seam in front and behind, taped
		for side = 0, 1 do
			local path = {}
			for i = 0, 8 do
				path[i + 1] = Dress.on(s, 0.66 - i * 0.095, 0.06 + side * pi, 0.03)
			end
			tape(b, path, 0.12)
		end
		for i, q in { { 0.5, 0.55, 0.5 }, { 0.16, 0.9, -0.4 }, { 0.02, -0.75, 0.3 }, { 0.42, -1.2, 0.8 } } do
			b:box(v3(0.32, 0.09, 0.02), 0.008, Dress.on(s, q[1], q[2], 0.035) * ang(0, 0, q[3] + i * 0.01), TAPE)
		end
		-- the handles stand up at the shoulders
		for _, x in { -1, 1 } do
			local way = {}
			for i = 0, 12 do
				local a = i / 12 * pi
				way[i + 1] = v3(x * (0.42 + 0.1 * sin(a)), 0.62 + 0.27 * sin(a), cos(a) * 0.2)
			end
			b:tube(way, 0.024, 6, if x > 0 then white else yellow)
		end
		-- what is printed on the bag: an apple
		local p = Dress.on(s, 0.2, -0.52, 0.035)
		b:blob(v3(0.3, 0.27, 0.02), 3, p, hex("D9443A"))
		b:blob(v3(0.11, 0.055, 0.02), 2, p * cf(0.05, 0.17, 0) * ang(0, 0, 0.5), hex("4F9A54"))
		badge(b, Dress.on(s, 0.36, 0.44, 0.06) * ang(0, 0, 0.2))
		return Shape.shine(b, "Bags", 0.06)
	end,
	-- a cap like the ones of the kids, but out of a box, with a gold star of sweet paper
	head_cap = function()
		local b = Mesh.new()
		local at = cf(0.03, 1.1, 0.0) * ang(0.05, 0, -0.12)
		b:lathe({
			v2(0, 0.36),
			v2(0.56, 0.36),
			v2(0.58, 0.33),
			v2(0.565, 0.26),
			v2(0.47, 0.17),
			v2(0.46, 0),
			v2(0.44, 0),
		}, 26, at, CARD)
		for i = 0, 25 do -- the waves of the cardboard show at the edge
			local a = i / 26 * 2 * pi
			b:blob(
				v3(0.05, 0.05, 0.03),
				1,
				at * cf(cos(a) * 0.578, 0.325, sin(a) * 0.578) * ang(0, -a + pi / 2, 0),
				CARD2
			)
		end
		Carve.sheet(b, 16, 4, CARD2, function(u, v)
			local a = pi * (1.12 + 0.76 * u)
			local r = 0.44 + 0.27 * v * sin(pi * u) ^ 0.5
			return at * v3(cos(a) * r, 0.03 - 0.09 * v, sin(a) * r)
		end)
		local path = {}
		for i = 0, 26 do
			local a = i / 26 * 2 * pi
			path[i + 1] = at * CFrame.lookAt(v3(cos(a) * 0.475, 0.08, sin(a) * 0.475), v3(cos(a), 0.08, sin(a)))
		end
		tape(b, path, 0.1, hex("D9443A"))
		local p = at * cf(0, 0.16, -0.545) * ang(0.35, 0, 0)
		local mid = p.Position + p.LookVector * 0.03
		local rim = {}
		for i = 0, 9 do
			local a, m = i * pi / 5 + pi / 2, if i % 2 == 0 then 0.17 else 0.08
			rim[i + 1] = p * v3(cos(a) * m, sin(a) * m, 0)
		end
		for i = 1, 10 do
			local c0, c1, c2 =
				b:vert(mid, hex("FFE08A")), b:vert(rim[i], hex("E5B23C")), b:vert(rim[i % 10 + 1], hex("E5B23C"))
			b:quad(c0, c1, c2, c2)
			b:quad(c0, c2, c1, c1)
		end
		for i, q in b.p do
			b.p[i] = at.Position + (q - at.Position) * 0.9 -- the buds of his horns look out beside it
		end
		return Shape.felt(b, "Cardboard")
	end,
	-- a paper plate with a steering wheel painted on it
	wheel = function()
		local b = Mesh.new()
		b:lathe({
			v2(0, 0.0),
			v2(0.3, 0.0),
			v2(0.36, 0.035),
			v2(0.44, 0.05),
			v2(0.445, 0.035),
			v2(0.36, 0.01),
			v2(0.3, -0.02),
			v2(0, -0.02),
		}, 30, cf() * ang(-pi / 2, 0, 0), hex("FFFBF0"))
		for side = -1, 1, 2 do
			local z = if side < 0 then -0.012 else 0.03
			local ring = {}
			for i = 0, 28 do
				local a = i / 28 * 2 * pi
				ring[i + 1] = v3(cos(a) * 0.29, sin(a) * 0.29 + 0.008 * sin(a * 5), z)
			end
			b:tube(ring, 0.034, 5, hex("2F3547"))
			-- six spokes, like a wagon wheel
			for i = 0, 5 do
				local a = i * pi / 3 + pi / 6
				b:tube({ v3(0, 0, z), v3(cos(a) * 0.28, sin(a) * 0.28, z) }, 0.021, 5, hex("2F3547"))
			end
			b:blob(v3(0.18, 0.18, 0.09), 2, cf(0, 0, z), hex("D9443A"))
		end
		return Shape.felt(b, "Plate")
	end,
}
-- one lunch box: rounded tin, a lid with an edge, a latch and a handle
local function tin(b: Mesh.Builder, at: CFrame, size: Vector3, c: Color3, stripe: Color3)
	-- round corners and a round edge above and below
	local rows, r = {}, 0.15
	for i = 0, 9 do
		local a = (if i < 5 then i / 4 else (i - 5) / 4) * pi / 2
		local inset = r * (1 - (if i < 5 then sin(a) else cos(a)))
		local y = if i < 5 then -size.Y / 2 + r * (1 - cos(a)) else size.Y / 2 - r * (1 - sin(a))
		rows[i + 1] = Mesh.ring(at * cf(0, y, 0) * ang(pi / 2, 0, 0), size.X - inset * 2, size.Z - inset * 2, 36, 5)
	end
	b:loft(rows, c, true, true)
	-- the edge of the lid goes round the corners as the tin does
	local edge = {}
	for i, y in { -0.025, -0.012, 0.012, 0.025 } do
		local out = if i == 1 or i == 4 then 0.02 else 0.045
		edge[i] = Mesh.ring(at * cf(0, size.Y * 0.16 + y, 0) * ang(pi / 2, 0, 0), size.X + out, size.Z + out, 36, 5)
	end
	b:loft(edge, stripe, true, true)
	b:box(v3(0.17, 0.2, 0.06), 0.025, at * cf(0, size.Y * 0.16, -size.Z / 2 - 0.02), hex("B9BEC8"))
	local way = {}
	for i = 0, 10 do
		local a = i / 10 * pi
		way[i + 1] = at * v3(cos(a) * 0.24, size.Y / 2 - 0.02 + sin(a) ^ 0.6 * 0.15, 0)
	end
	b:tube(way, 0.032, 6, stripe)
end
WEAR[3] = {
	body_box = function()
		local b = Mesh.new()
		tin(b, cf(0, 0.2, 0), v3(1.42, 0.84, 1.42), hex("DB4A3E"), hex("F4E8CE"))
		badge(b, cf(0.38, 0.06, -0.74) * ang(0, 0, 0.18))
		return Shape.shine(b, "Tin", 0.1)
	end,
	head_boxes = function()
		local b = Mesh.new()
		tin(b, cf(0.05, 1.42, 0.02) * ang(0, 0.12, 0.05), v3(1.5, 0.56, 1.36), hex("3E8F88"), hex("F6C52F"))
		local top = cf(-0.05, 1.92, 0) * ang(0, -0.16, -0.07)
		tin(b, top, v3(1.26, 0.52, 1.14), hex("F6C52F"), hex("DB4A3E"))
		-- two buttons for eyes, so that nobody notices; one of them is coming off
		for i = -1, 1, 2 do
			local p = top * cf(i * 0.3, if i < 0 then 0.06 else -0.02, -0.59) * ang(if i < 0 then 0 else 0.22, 0, 0)
			b:blob(v3(0.17, 0.19, 0.04), 3, p, Shape.INK)
		end
		local grin = {}
		for i = 0, 10 do
			local t = i / 10 * 2 - 1
			grin[i + 1] = top * v3(t * 0.24, -0.17 + 0.07 * t * t, -0.578)
		end
		b:tube(grin, 0.02, 5, hex("D9443A"))
		return Shape.shine(b, "Tins", 0.1)
	end,
}
WEAR[4] = {
	body_coat = function()
		local b = Mesh.new()
		local yellow = hex("F2BE2C")
		local s = Dress.body(b, COAT, {
			cloth = "leather",
			base = yellow,
			second = yellow,
			trim = hex("D99A1E"),
			collar = "none",
			front = "buttons",
			button = hex("3F6FB0"),
			bare = true,
		})
		b:shade({ low = 0.86, high = 1.05, grain = 0.02, under = 0.2 })
		badge(b, Dress.on(s, 0.36, 0.5, 0.05) * ang(0, 0, 0.18))
		return Shape.shine(b, "Raincoat", 0.12)
	end,
	-- the hood, far too big
	head_hood = function()
		local b = Mesh.new()
		local yellow, size, mid = hex("F2BE2C"), v3(1.8, 1.54, 1.5), v3(0, 0.62, 0.06)
		b:blob(size, 4, cf(mid), yellow)
		local keep: { number } = {}
		for i = 1, #b.f, 3 do
			local d = ((b.p[b.f[i]] + b.p[b.f[i + 1]] + b.p[b.f[i + 2]]) / 3 - mid) / (size / 2)
			if d.Z > -0.36 and d.Y > -0.95 then
				table.insert(keep, b.f[i])
				table.insert(keep, b.f[i + 1])
				table.insert(keep, b.f[i + 2])
			end
		end
		b.f = keep
		-- the lining, a little darker
		local whole = #keep
		local lining: { [number]: number } = {}
		for i = 1, whole, 3 do
			local three = {}
			for j = 0, 2 do
				local from = keep[i + j]
				if not lining[from] then
					lining[from] = b:vert(mid + (b.p[from] - mid) * 0.965, yellow:Lerp(hex("8A5A1E"), 0.35))
				end
				three[j + 1] = lining[from]
			end
			for _, id in { three[1], three[3], three[2] } do
				table.insert(b.f, id)
			end
		end
		local rim = {}
		for i = 0, 36 do
			local a = i / 36 * 2 * pi
			rim[i + 1] = mid + v3(cos(a) * 0.925, max(-0.8, sin(a) * 0.925), -0.36) * size / 2
		end
		b:tube(rim, 0.055, 7, yellow:Lerp(hex("D99A1E"), 0.4))
		b:tube(
			{ mid + v3(0, 0.5, 0) * size, mid + v3(0, 0.55, 0.12) * size, mid + v3(0, 0.5, 0.26) * size },
			function(t)
				return 0.12 * (1 - t) + 0.02
			end,
			8,
			yellow
		)
		return Shape.shine(b, "Hood", 0.12)
	end,
}
WEAR[5] = {
	body_coat = function()
		local b = Mesh.new()
		local grey = hex("8B919E")
		local s = Dress.body(b, COAT, {
			cloth = "cord",
			base = grey,
			second = grey,
			trim = hex("565C6B"),
			collar = "none",
			front = "none",
			bare = true,
		})
		b:shade({ low = 0.84, high = 1.05, grain = 0.03, under = 0.2 })
		local from = #b.p
		-- buttons, pockets and a tie: all of them painted on paper and stuck on
		local k = Dress.on(s, 0.66, 0, 0.05)
		b:blob(v3(0.15, 0.12, 0.06), 2, k, hex("A83A44"))
		b:box(v3(0.17, 0.4, 0.025), 0.01, k * cf(0.02, -0.22, -0.03) * ang(0.1, 0, 0.06), hex("A83A44"))
		for side = -1, 1, 2 do
			local edge = {}
			for i = 0, 5 do
				edge[i + 1] = Dress.on(s, 0.72 - i * 0.07, side * (0.75 - 0.1 * i), 0.03)
			end
			Shape.strap(b, edge, 0.14, 0.03, hex("565C6B"))
		end
		for i = 0, 1 do
			b:blob(v3(0.1, 0.1, 0.03), 2, Dress.on(s, 0.2 - i * 0.18, 0.05, 0.03), hex("E0B054"))
		end
		badge(b, Dress.on(s, 0.34, 0.62, 0.05) * ang(0, 0, 0.2))
		Shape.plain(b, from)
		return Shape.wear(b, "Coat", "cord", 1.2)
	end,
	-- a paper beak on a string and two paper feathers: just like the boss
	head_beak = function()
		local b = Mesh.new()
		local p = Shape.spot(SKULL, 0, 0.47, 0)
		local rows, colors = {}, {}
		for i = 0, 5 do
			local t = i / 5
			rows[i + 1] = Mesh.ring(
				cf(p.Position + v3(0, -0.02 * t, 0.04 - t * 0.72)),
				0.27 * (1 - t) + 0.012,
				0.21 * (1 - t) + 0.012,
				14
			)
			colors[i + 1] = hex("F2A33A"):Lerp(hex("E08226"), t * 0.5)
		end
		b:loft(rows, colors, true, true)
		b:tube({
			v3(0.03, 0.55, p.Position.Z + 0.02),
			v3(0.02, 0.485, p.Position.Z - 0.38),
			v3(0, 0.46, p.Position.Z - 0.66),
		}, 0.008, 4, hex("B9641C"))
		for side = -1, 1, 2 do
			local way = {}
			for i = 0, 12 do
				local a = i / 12 * pi
				way[i + 1] = skin(v3(side * sin(a), -0.4 + 0.5 * (i / 12), -cos(a)), 0.008)
			end
			b:tube(way, 0.014, 5, hex("F4E8CE"))
		end
		for i = -1, 1, 2 do
			local at = cf(i * 0.1, 1.12, 0.26) * ang(0.95, i * 0.25, 0)
			b:blob(v3(0.17, 0.85, 0.025), 3, at * cf(0, 0.36, 0), hex("2F3547"))
			b:tube({ at * v3(0, 0, -0.016), at * v3(0, 0.7, -0.016) }, 0.01, 4, hex("6F7890"))
		end
		b:box(v3(0.36, 0.09, 0.02), 0.008, cf(0, 1.2, 0.22) * ang(-1.2, 0, 0.06), hex("E9C98A"))
		return Shape.felt(b, "Paper")
	end,
	board = function()
		local b = Mesh.new()
		b:box(v3(0.36, 0.46, 0.035), 0.015, cf(0, 0.1, 0), hex("8A5733"))
		b:box(v3(0.31, 0.38, 0.02), 0.006, cf(0, 0.085, -0.02), hex("FFFDF2"))
		b:box(v3(0.15, 0.05, 0.05), 0.015, cf(0, 0.3, -0.02), hex("B9BEC8"))
		-- a sun and a bus, in crayon
		b:tube({
			v3(-0.1, 0.0, -0.034),
			v3(-0.1, 0.09, -0.034),
			v3(0.09, 0.09, -0.034),
			v3(0.1, 0.0, -0.034),
			v3(-0.1, 0.0, -0.034),
		}, 0.01, 4, hex("D9443A"))
		for i = -1, 1, 2 do
			b:blob(v3(0.045, 0.045, 0.02), 1, cf(i * 0.055, -0.01, -0.034), hex("2F3547"))
		end
		b:blob(v3(0.07, 0.07, 0.02), 2, cf(0.08, 0.2, -0.03), hex("F6C52F"))
		return Shape.felt(b, "TinyBoard")
	end,
	crayon = function()
		local b = Mesh.new()
		b:tube({ v3(0, 0.2, 0), v3(0, -0.09, 0) }, 0.036, 8, hex("D9443A"))
		b:tube({ v3(0, -0.09, 0), v3(0, -0.15, 0) }, function(t)
			return 0.034 * (1 - t) + 0.008
		end, 8, hex("D9443A"))
		b:tube({ v3(0, 0.12, 0), v3(0, -0.03, 0) }, 0.039, 8, hex("F4E8CE"))
		return Shape.felt(b, "Crayon")
	end,
}

for look, q in
	{
		[2] = { "F6C52F", "C9CDD2" },
		[4] = { "F2BE2C", "D99A1E" },
		[5] = { "8B919E", "565C6B" },
	}
do
	for name, fn in sleeves("Sleeve", hex(q[1]), hex(q[2])) do
		WEAR[look][name] = fn
	end
end
-- what of his own is not seen: ears under a hood, the tail under a long coat
local HIDDEN: { { string } } = {
	{},
	{ "bag", "body", "brush" },
	{ "bag", "brush" },
	{ "bag", "body", "brush", "earL", "earR" },
	{ "bag", "body", "brush" },
}

local RIG = table.clone(BASE) :: any
RIG.cap, RIG.capSize = nil, nil
RIG.trunk = table.clone(COAT) :: { { number } }
table.insert(RIG.trunk, { -0.5, 1.2, 1.1 }) -- no paw goes in under the hem
RIG.dangle = table.clone(BASE.dangle)
for s = -1, 1, 2 do
	RIG.dangle[if s < 0 then "bootL" else "bootR"] = {
		parent = "head",
		at = cf(s * 0.37, 1.1, 0.04) * ang(0, -s * 0.2, -s * 0.2),
		stiff = 40 - s * 4,
		damp = 3.8,
		gain = 1.3,
		droop = 0.5,
		side = s,
	}
end

local Trainee = {
	kind = "trainee",
	voice = Cow.voice,
	looks = 5,
	rig = RIG,
	mouths = Cow.mouths,
	mouthKey = Cow.mouthKey,
	long = { salute = 1.6 },
	jobs = function(look: number): { [string]: Shape.Job }
		local out: { [string]: Shape.Job } = table.clone(OWN)
		for _, name in HIDDEN[look] do
			out[name] = nil :: any
		end
		for name, fn in WEAR[look] do
			out[name] = { key = "trainee" .. look .. name, make = fn }
		end
		return out
	end,
	extra = function(self: any, P: any, _: number)
		if self.holder or self.item then
			return
		end
		local t: number = self.t
		if self.bit == "salute" then
			local k = clamp(min(self.bitT * 5, (self.bitLong - self.bitT) * 5), 0, 1)
			P.R = P.R:Lerp(v3(0.6, 1.0, -0.5), k)
			if self.look == 5 then
				P.L = v3(-0.26, 0.4, -0.6)
			end
			P.rise += 0.06 * k
			P.pitch += 0.12 * k
			P.browUp, P.gazeCam = 0.6, true
			P.quick = 240
		elseif self.look == 2 and self.waving <= 0 then
			-- drives: both paws on the plate, leans into the bends, and the motor is his mouth
			local turn = 0.55 * sin(t * 0.9) + 0.25 * sin(t * 2.3)
			local c, s = cos(turn) * 0.34, sin(turn) * 0.34
			P.L, P.R = v3(-c, 0.44 - s, -0.76), v3(c, 0.44 + s, -0.76)
			P.quick = 200
			P.tilt += turn * 0.09
			P.roll += turn * 0.12 + (if t % 6 < 3.2 then sin(t * 60) * 0.012 else 0)
		elseif self.look == 3 and self.waving <= 0 then
			P.L, P.R = v3(-0.92, 0.12, -0.28), v3(0.92, 0.12, -0.28) -- clear of the tin
		elseif self.look == 5 and self.waving <= 0 then
			P.L = v3(-0.26, 0.4, -0.6)
			P.R = v3(0.32, 0.38, -0.56)
			P.frown = 0.4 -- as strict as the boss
			if (t + self.n) % 7 < 2 then
				P.R = v3(0.0 + 0.07 * sin(t * 11), 0.5 + 0.05 * cos(t * 17), -0.66)
				P.quick, P.gazeYaw, P.gazePitch = 260, 0.25, -0.4
			end
		end
	end,
	after = function(self: any)
		local J = self.J
		local body: CFrame = J.body
		local grip = v3(0, -BASE.foreLong * 0.9, 0)
		if self.look == 2 then
			local l: Vector3, r: Vector3 = J.foreL * grip, J.foreR * grip
			local x = r - l
			x = if x.Magnitude > 0.1 then x.Unit else body.RightVector
			local back = -body.LookVector
			back = (back - x * back:Dot(x)).Unit
			J.wheel = if self.waving > 0 or self.bit == "salute"
				then cf(l) * body.Rotation * cf(0.3, 0.1, 0)
				else CFrame.fromMatrix((l + r) / 2, x, back:Cross(x), back) * ang(-0.25, 0, 0)
		elseif self.look == 5 then
			J.board = cf(J.foreL * grip) * body.Rotation * ang(-0.6, -0.15, 0) * ang(0, pi, 0) * cf(0, 0, 0.03)
			J.crayon = cf(J.foreR * (grip + v3(0, 0, -0.03))) * body.Rotation * ang(0.7, 0, 0.4)
		end
	end,
}

return { Trainee }
