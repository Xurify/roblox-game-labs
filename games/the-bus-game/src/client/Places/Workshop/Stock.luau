--!strict
--!native
--[[ Stock: what Lou sells, in full size. Every part knows three places: where it hangs in the hall, where it belongs on the
bus, and its chalk line there.
  Stock.PARTS[id] = { wall, bus, size, chalk, small?, make }
  Stock.build(id) -> Model?      its pivot is the middle of its back, it looks along +z
Origin of every part: the middle of its back; x to the right as you look at it, y up, z towards you. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Places = script.Parent.Parent
local Client = Places.Parent
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Hall = require(script.Parent.Hall)
local Nook = require(script.Parent.Nook)

local Stock = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type B = Craft.B

local F = -1.5
local K = Hall.COLOURS
local CORAL, CREAM, TEAL, BRASS, IRON, GOLD, PINE = K.coral, K.cream, K.teal, K.brass, K.iron, K.gold, K.pine
local COPPER, SEAT = c(204, 118, 78), c(64, 128, 104)

type Maker = { [string]: (B) -> () }
export type Part = {
	wall: CFrame,
	bus: CFrame,
	size: Vector3,
	chalk: { { Vector3 } }, -- in the world, as the bus stands
	small: boolean?, -- for the next trip only
	make: Maker,
}

-- a hexagon bolt, looking along +z
local function bolt(b: B, x: number, y: number, z: number, r: number?)
	local k = r or 0.16
	b:lathe(
		{ v2(k * 1.5, 0), v2(k * 1.5, 0.05), v2(k, 0.06), v2(k, 0.2), v2(0, 0.22) },
		6,
		cf(x, y, z) * ang(pi / 2, 0, 0),
		BRASS
	)
end
-- a cloth that hangs in folds from y = top to low; gathered in the middle when `tie` is set
local function drape(b: B, x0: number, x1: number, top: number, low: number, z: number, side: number, tie: boolean)
	local n, m = 26, 12
	local rows: { { number } }, back: { { number } } = {}, {}
	for j = 0, m do
		rows[j], back[j] = {}, {}
		local t = j / m
		local y = top + (low - top) * t
		-- drawn aside: narrow at the band
		local pull = if tie then math.exp(-((t - 0.62) ^ 2) / 0.018) * 0.62 + t * 0.12 else 0
		for i = 0, n do
			local k = i / n
			local x = x0 + (x1 - x0) * k
			local edge = if side < 0 then x0 else x1
			x = x + (edge - x) * pull
			local wave = sin(k * 5.5 * 2 * pi) * 0.17 * (1 - pull * 0.5)
			-- red with cream spots, as they hang in our bus
			local u, w = k * 6, t * 9 + (math.floor(k * 6) % 2) * 0.5
			local dot = v2(u % 1 - 0.5, (w % 1) - 0.5).Magnitude < 0.3
			local col =
				vary(if j == m then CREAM elseif dot then c(244, 222, 184) else c(200, 58, 44), 0.94 + wave * 0.9)
			rows[j][i] = b:vert(v3(x, y, z + wave), col)
			back[j][i] = b:vert(v3(x, y, z + wave - 0.05), vary(col, 0.7))
		end
	end
	for j = 0, m - 1 do
		for i = 0, n - 1 do
			Carve.face(b, rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i], v3(0, 0, 1))
			Carve.face(b, back[j][i], back[j][i + 1], back[j + 1][i + 1], back[j + 1][i], v3(0, 0, -1))
		end
	end
	if tie then
		local edge = if side < 0 then x0 else x1
		local mid = edge - side * (x1 - x0) * 0.16
		b:lathe(
			{ v2(0.42, -0.14), v2(0.48, 0), v2(0.42, 0.14) },
			12,
			cf(mid, top + (low - top) * 0.62, z) * ang(0, 0, side * 0.2),
			GOLD
		)
	end
end
local function trumpet(b: B, at: CFrame, long: number, r: number, col: Color3)
	b:lathe({
		v2(0.12, 0),
		v2(0.14, long * 0.5),
		v2(0.26, long * 0.74),
		v2(r * 0.5, long * 0.9),
		v2(r, long),
		v2(r * 1.04, long + 0.03),
		v2(r * 0.84, long - 0.04),
		v2(r * 0.4, long - 0.24),
		v2(0, long - 0.5),
	}, 22, at, { col, col, col, col, vary(col, 1.1), vary(col, 1.15), vary(col, 0.8), vary(col, 0.45), vary(col, 0.3) })
end
-- the frame of a drying rack: two sides and rods
local function rods(b: B, w: number, deep: number, n: number, y: number)
	for _, e in { -1, 1 } do
		b:box(v3(0.26, 0.34, deep + 0.3), 0.07, cf(e * w / 2, y, deep / 2), PINE)
		b:tube({ v3(e * w / 2, y - 1.3, 0.12), v3(e * w / 2, y, deep * 0.8) }, 0.07, 5, BRASS)
		b:lathe({ v2(0.24, 0), v2(0.24, 0.1), v2(0, 0.12) }, 10, cf(e * w / 2, y - 1.3, 0) * ang(pi / 2, 0, 0), BRASS)
		b:lathe({ v2(0.24, 0), v2(0.24, 0.1), v2(0, 0.12) }, 10, cf(e * w / 2, y, 0) * ang(pi / 2, 0, 0), BRASS)
	end
	for i = 0, n - 1 do
		local z = 0.4 + (deep - 0.5) * i / (n - 1)
		b:tube({ v3(-w / 2, y, z), v3(w / 2, y, z) }, 0.1, 7, vary(c(230, 190, 136), 0.94 + i % 2 * 0.1))
	end
end
local function towel(b: B, x: number, y: number, z: number, w: number, long: number, col: Color3, two: Color3)
	for _, e in { -1, 1 } do
		local h = if e > 0 then long else long * 0.72
		for i = 0, 4 do
			b:box(
				v3(w, h / 5 + 0.01, 0.07),
				0.01,
				cf(x, y - (i + 0.5) * h / 5, z + e * (0.12 + i * 0.012)),
				if i == 3 then two else vary(col, 1 - i * 0.03)
			)
		end
	end
	b:box(v3(w, 0.1, 0.34), 0.03, cf(x, y + 0.08, z), col)
end

local make: { [string]: Maker } = {}
make.curtains = {
	soft = function(b: B)
		drape(b, -2.5, -0.35, 2.1, -2.35, 0.5, -1, true)
		drape(b, 0.35, 2.5, 2.1, -2.35, 0.5, 1, true)
		-- the short one along the top
		local n = 8
		for i = 0, n - 1 do
			local w = 5.3 / n
			b:lathe(
				{ v2(w * 0.52, 0), v2(w * 0.52, 0.12), v2(0, 0.12) },
				12,
				cf(-2.65 + (i + 0.5) * w, 1.7, 0.72) * ang(pi / 2, 0, 0),
				if i % 2 == 0 then CREAM else c(200, 58, 44)
			)
		end
		b:box(v3(5.3, 0.6, 0.14), 0.04, cf(0, 1.98, 0.78), CREAM)
	end,
	metal = function(b: B)
		b:tube({ v3(-2.9, 2.32, 0.5), v3(2.9, 2.32, 0.5) }, 0.11, 8, BRASS)
		for _, e in { -1, 1 } do
			b:blob(Vector3.one * 0.46, 2, cf(e * 3, 2.32, 0.5), BRASS)
			b:tube({ v3(e * 2.6, 2.32, 0), v3(e * 2.6, 2.32, 0.5) }, 0.08, 6, BRASS)
		end
	end,
}
make.horns = {
	metal = function(b: B)
		b:box(v3(3.2, 0.5, 0.4), 0.12, cf(0, -0.5, 0.2), IRON)
		trumpet(b, cf(-0.95, -0.1, 0.5) * ang(0, 0, 0.16) * ang(pi / 2, 0, 0), 2.6, 0.62, BRASS)
		trumpet(b, cf(0, 0.25, 0.4) * ang(pi / 2, 0, 0), 3.3, 0.84, COPPER)
		trumpet(b, cf(1, -0.05, 0.5) * ang(0, 0, -0.16) * ang(pi / 2, 0, 0), 2.1, 0.7, BRASS)
		for _, x in { -0.95, 0, 1 } do
			b:tube({ v3(x, -0.5, 0.5), v3(x, 0, 0.6) }, 0.12, 6, IRON)
		end
		for _, e in { -1.4, 1.4 } do
			bolt(b, e, -0.5, 0.4)
		end
	end,
	soft = function(b: B)
		b:blob(v3(0.9, 0.9, 1.1), 2, cf(-1.9, -0.6, 0.7), CORAL)
		b:tube({ v3(-1.5, -0.6, 0.6), v3(-1.2, -0.5, 0.5) }, 0.1, 6, IRON)
	end,
}
make.lamps = {
	metal = function(b: B)
		b:box(v3(4.6, 0.36, 0.5), 0.1, cf(0, 1.7, 0.3), PINE)
		for _, x in { -1.45, 1.45 } do
			b:tube({ v3(x, 1.7, 0.6), v3(x, 0.9, 1.2) }, 0.08, 6, BRASS)
			b:lathe(
				{
					v2(1.24, -0.86),
					v2(1.32, -0.8),
					v2(1.2, -0.3),
					v2(0.6, 0.12),
					v2(0.3, 0.2),
					v2(0.24, 0.5),
					v2(0, 0.56),
				},
				22,
				cf(x, 0.5, 1.3),
				{
					CREAM,
					BRASS,
					TEAL,
					TEAL,
					BRASS,
					BRASS,
					BRASS,
				}
			)
			-- a cage around the bulb
			for i = 0, 5 do
				local a = i / 6 * 2 * pi
				b:tube(
					Mesh.curve({
						v3(x + cos(a) * 0.8, -0.3, 1.3 + sin(a) * 0.8),
						v3(x + cos(a) * 0.74, -0.9, 1.3 + sin(a) * 0.74),
						v3(x, -1.3, 1.3),
					}, 3),
					0.045,
					4,
					BRASS
				)
			end
		end
	end,
	glow = function(b: B)
		for _, x in { -1.45, 1.45 } do
			b:blob(v3(1.1, 1.2, 1.1), 2, cf(x, -0.42, 1.3), c(255, 222, 158))
		end
	end,
}
make.cocoa2 = {
	metal = function(b: B)
		b:lathe({
			v2(1.25, -1.5),
			v2(1.35, -1.3),
			v2(1.3, 0.9),
			v2(1.36, 1),
			v2(1.2, 1.3),
			v2(0.8, 1.66),
			v2(0.5, 1.76),
			v2(0.42, 2),
			v2(0, 2.06),
		}, 24, cf(0, 0, 1.5), { COPPER, COPPER, vary(COPPER, 1.08), BRASS, BRASS, COPPER, COPPER, BRASS, BRASS })
		for _, y in { -0.8, 0.3 } do
			b:lathe({ v2(1.35, y), v2(1.4, y + 0.09), v2(1.35, y + 0.18) }, 24, cf(0, 0, 1.5), BRASS)
		end
		for _, x in { -0.62, 0.62 } do
			-- the two taps
			b:tube(Mesh.curve({ v3(x, -0.4, 2.6), v3(x, -0.36, 3.1), v3(x, -0.75, 3.24) }, 4), 0.13, 8, BRASS)
			b:tube({ v3(x - 0.3, 0, 2.98), v3(x + 0.3, 0, 2.98) }, 0.08, 6, IRON)
			b:tube({ v3(x, -0.36, 2.98), v3(x, 0, 2.98) }, 0.07, 5, BRASS)
		end
		-- a dial
		b:lathe(
			{ v2(0.4, 0), v2(0.42, 0.14), v2(0.34, 0.17), v2(0, 0.14) },
			16,
			cf(0, 0.62, 2.76) * ang(pi / 2, 0, 0),
			{ BRASS, BRASS, CREAM, CREAM }
		)
		b:box(v3(0.05, 0.3, 0.04), 0.01, cf(0.07, 0.7, 2.96) * ang(0, 0, -0.6), CORAL)
		b:tube(
			Mesh.curve({ v3(1.2, 0.8, 1.5), v3(1.9, 1, 1.4), v3(1.9, 2.2, 1.2), v3(1.6, 2.6, 0.4) }, 5),
			0.14,
			7,
			BRASS
		)
	end,
	wood = function(b: B)
		b:box(v3(4, 0.34, 3.6), 0.12, cf(0, -1.75, 1.8), PINE)
		for _, x in { -1.5, 1.5 } do
			b:box(v3(0.3, 1.2, 1.8), 0.1, cf(x, -2.4, 0.95), K.rib)
		end
	end,
	plain = function(b: B)
		for i, x in { -0.62, 0.62 } do
			b:lathe(
				{ v2(0.32, 0), v2(0.38, 0.72), v2(0.3, 0.72), v2(0.28, 0.5), v2(0, 0.5) },
				14,
				cf(x, -1.58, 3.2),
				if i == 1 then CORAL else TEAL
			)
		end
	end,
}
make.seats = {
	soft = function(b: B)
		for _, e in { -1.36, 1.36 } do
			Carve.cushion(b, v3(2.6, 0.72, 2.3), cf(e, 0.1, 1.5), vary(SEAT, 0.94 + hash(e, 1) * 0.1), 5, 20)
			Carve.cushion(
				b,
				v3(2.6, 2.3, 0.7),
				cf(e, 1.5, 0.5) * ang(-0.1, 0, 0),
				vary(SEAT, 1.02 + hash(e, 2) * 0.1),
				5,
				20
			)
			for i = 0, 2 do
				b:blob(v3(0.18, 0.18, 0.1), 1, cf(e - 0.7 + i * 0.7, 1.6, 0.9), BRASS)
			end
		end
		-- one patch, sewn on by Lou
		b:box(v3(0.8, 0.7, 0.1), 0.03, cf(-1.9, 0.9, 0.94) * ang(-0.1, 0, 0.2), CORAL)
		for i = -1, 1 do
			b:box(v3(0.16, 0.05, 0.04), 0.01, cf(-1.9 + i * 0.26, 1.28, 0.96), CREAM)
			b:box(v3(0.16, 0.05, 0.04), 0.01, cf(-1.9 + i * 0.26, 0.56, 1.02), CREAM)
		end
	end,
	metal = function(b: B)
		b:tube(
			Mesh.curve({
				v3(-2.75, 0, 0.6),
				v3(-2.75, 2.6, 0.3),
				v3(-2.4, 2.86, 0.3),
				v3(2.4, 2.86, 0.3),
				v3(2.75, 2.6, 0.3),
				v3(2.75, 0, 0.6),
			}, 5),
			0.12,
			7,
			BRASS
		)
		for _, e in { -2.4, 2.4 } do
			b:tube(Mesh.curve({ v3(e, -0.2, 0.6), v3(e, -1, 0.8), v3(e * 1.05, -1.66, 0.5) }, 3), 0.13, 6, IRON)
			b:tube(Mesh.curve({ v3(e, -0.2, 2.3), v3(e, -1, 2.2), v3(e * 1.05, -1.66, 2.5) }, 3), 0.13, 6, IRON)
		end
		b:box(v3(5.3, 0.2, 2.1), 0.06, cf(0, -0.3, 1.5), IRON)
	end,
}
make.winch = {
	metal = function(b: B)
		b:box(v3(3.4, 0.4, 1.9), 0.1, cf(0, -1.1, 1), IRON)
		for _, e in { -1.3, 1.3 } do
			b:lathe(
				{ v2(1.12, -0.12), v2(1.16, 0), v2(1.12, 0.12), v2(0, 0.14) },
				20,
				cf(e, 0, 1.1) * ang(0, 0, pi / 2),
				CORAL
			)
			b:lathe({ v2(1.12, -0.12), v2(0, -0.14) }, 20, cf(e, 0, 1.1) * ang(0, 0, pi / 2), CORAL)
			b:box(v3(0.24, 1.6, 1), 0.06, cf(e * 1.16, -0.4, 1.1), IRON)
		end
		-- a gear on its side, and the crank
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			b:box(v3(0.3, 0.3, 0.24), 0.04, cf(1.78, sin(a) * 0.86, 1.1 + cos(a) * 0.86) * ang(-a, 0, 0), BRASS)
		end
		b:lathe({ v2(0.8, -0.12), v2(0.8, 0.12), v2(0, 0.14) }, 18, cf(1.78, 0, 1.1) * ang(0, 0, -pi / 2), BRASS)
		b:tube({ v3(1.8, 0, 1.1), v3(2.2, 0, 1.1), v3(2.2, 1.1, 1.3), v3(2.7, 1.1, 1.3) }, 0.12, 6, IRON)
		-- the hook
		b:tube(
			Mesh.curve(
				{ v3(-0.3, -1, 2.3), v3(-0.3, -1.6, 2.3), v3(0, -2, 2.3), v3(0.32, -1.76, 2.3), v3(0.26, -1.5, 2.3) },
				4
			),
			function(t: number)
				return 0.15 - t * 0.07
			end,
			7,
			BRASS
		)
	end,
	soft = function(b: B)
		-- the rope, turn beside turn
		for i = 0, 8 do
			b:lathe(
				{ v2(0.66, -0.15), v2(0.8, -0.07), v2(0.8, 0.07), v2(0.66, 0.15) },
				16,
				cf(-1.05 + i * 0.262, 0, 1.1) * ang(0, 0, pi / 2),
				vary(c(222, 190, 132), 0.9 + i % 2 * 0.14)
			)
		end
		b:tube(
			Mesh.curve({ v3(-0.3, 0.3, 1.86), v3(-0.3, -0.4, 2.2), v3(-0.3, -1, 2.3) }, 3),
			0.12,
			6,
			c(222, 190, 132)
		)
	end,
}
make.door = {
	wood = function(b: B)
		-- two leaves of a folding door with tall round windows
		for i, e in { -1.72, 1.72 } do
			local at = cf(e, 0, 0.5) * ang(0, if i == 1 then 0.12 else -0.12, 0)
			for _, x in { -1.45, 1.45 } do
				b:box(v3(0.5, 9.2, 0.42), 0.12, at * cf(x, 0, 0), TEAL)
			end
			for _, y in { -4.35, -1.9, 4.35 } do
				b:box(v3(3, if y == -1.9 then 0.5 else 0.56, 0.4), 0.12, at * cf(0, y, 0), TEAL)
			end
			for k = 0, 3 do
				b:box(v3(0.62, 2.2, 0.24), 0.05, at * cf(-0.93 + k * 0.62, -3.1, 0), if k % 2 == 0 then GOLD else CREAM)
			end
			for _, q in { { -1.2, 4.1, 1 }, { 1.2, 4.1, -1 }, { -1.2, -1.65, 1 }, { 1.2, -1.65, -1 } } do
				local up = if q[2] > 0 then -1 else 1
				b:extrude({ v2(0, 0), v2(0.62 * q[3], 0), v2(0, 0.62 * up) }, 0.3, 0.04, at * cf(q[1], q[2], 0), TEAL)
			end
		end
	end,
	glass = function(b: B)
		for _, e in { -1.72, 1.72 } do
			b:box(v3(2.5, 5.8, 0.06), 0.01, cf(e, 1.2, 0.5), c(206, 226, 220))
		end
	end,
	metal = function(b: B)
		b:tube({ v3(-3.5, 4.86, 0.4), v3(3.5, 4.86, 0.4) }, 0.13, 7, BRASS)
		for _, e in { -0.34, 0.34 } do
			b:tube(Mesh.curve({ v3(e, -1, 0.7), v3(e, -0.7, 1.1), v3(e, 1.6, 1.1), v3(e, 1.9, 0.7) }, 4), 0.1, 6, BRASS)
		end
		b:box(v3(6.6, 0.2, 0.5), 0.05, cf(0, -4.7, 0.5), BRASS)
	end,
}
make.paint = {
	wood = function(b: B)
		-- a small cart
		b:box(v3(5.2, 0.4, 3), 0.1, cf(0, -1.5, 1.8), PINE)
		for i = 0, 5 do
			b:box(v3(0.16, 0.9, 3), 0.04, cf(-2.5 + i, -1.1, 0.4) * ang(0, pi / 2, 0) * cf(0, 0, 0), PINE)
		end
		b:tube({ v3(2.5, -1.4, 0.8), v3(3.7, 0.5, 0.8) }, 0.12, 6, K.rib)
		b:tube({ v3(2.5, -1.4, 2.8), v3(3.7, 0.5, 2.8) }, 0.12, 6, K.rib)
		b:tube({ v3(3.7, 0.5, 0.7), v3(3.7, 0.5, 2.9) }, 0.13, 6, CORAL)
		for _, x in { -1.7, 1.7 } do
			for _, z in { 0.2, 3.4 } do
				b:lathe(
					{ v2(0.7, -0.12), v2(0.76, 0), v2(0.7, 0.12), v2(0, 0.14) },
					16,
					cf(x, -1.9, z) * ang(pi / 2, 0, 0),
					{ IRON, IRON, CORAL, CORAL }
				)
				b:lathe({ v2(0.7, -0.12), v2(0, -0.14) }, 16, cf(x, -1.9, z) * ang(pi / 2, 0, 0), CORAL)
			end
		end
		-- the wide brush lies across the tins
		b:tube({ v3(-0.2, 0.66, 2.6), v3(1.6, 0.9, 1.4) }, 0.16, 7, PINE)
	end,
	plain = function(b: B)
		local tin = c(196, 196, 190)
		for i, q in
			{
				{ -1.6, 1.2, GOLD },
				{ 0.1, 1.1, CORAL },
				{ 1.6, 1.2, TEAL },
				{ -0.8, 2.6, CREAM },
				{ 0.9, 2.5, c(150, 110, 150) },
			}
		do
			local col = q[3] :: Color3
			local at = cf(q[1] :: number, -1.3, q[2] :: number)
			b:lathe({
				v2(0.74, 0),
				v2(0.74, 1.6),
				v2(0.82, 1.66),
				v2(0.82, 1.78),
				v2(0.66, 1.78),
				v2(0.66, 1.56),
				v2(0, 1.56),
			}, 18, at, { tin, tin, tin, tin, tin, col, col })
			b:lathe({ v2(0.755, 0.4), v2(0.755, 1.1) }, 18, at, col)
			-- it ran down on one side
			for k = 0, 2 do
				local a = i + k * 0.4
				local h = 0.5 + hash(i, k) * 0.8
				b:tube(
					{ at * v3(cos(a) * 0.8, 1.74, sin(a) * 0.8), at * v3(cos(a) * 0.8, 1.74 - h, sin(a) * 0.8) },
					0.1,
					5,
					col
				)
			end
		end
		b:box(v3(0.9, 0.24, 0.6), 0.05, cf(-0.42, 0.62, 2.76) * ang(0, 0.6, 0.13), BRASS)
		b:box(v3(0.9, 0.2, 0.6), 0.05, cf(-0.85, 0.57, 3.05) * ang(0, 0.6, 0.13), GOLD)
	end,
}
make.rack5 = {
	wood = function(b: B)
		rods(b, 5.2, 2.6, 5, 0.6)
	end,
	soft = function(b: B)
		towel(b, -1.4, 0.7, 0.9, 1.5, 1.9, CORAL, CREAM)
		towel(b, 0.9, 0.7, 2, 1.7, 2.1, CREAM, TEAL)
	end,
}
make.rackfan = {
	wood = function(b: B)
		rods(b, 4, 2.2, 3, 0.9)
	end,
	metal = function(b: B)
		-- a fan in a brass cage under the rods, blowing up
		local at = cf(0, -0.7, 1.3)
		for i = 0, 2 do
			local ring, r = {}, 0.5 + i * 0.36
			for k = 0, 20 do
				local a = k / 20 * 2 * pi
				ring[k + 1] = at * v3(cos(a) * r, 0.4, sin(a) * r)
			end
			b:tube(ring, 0.05, 4, BRASS)
		end
		for k = 0, 7 do
			local a = k / 8 * 2 * pi
			b:tube(
				Mesh.curve({
					at * v3(cos(a) * 0.3, 0.44, sin(a) * 0.3),
					at * v3(cos(a) * 1.25, 0.36, sin(a) * 1.25),
					at * v3(cos(a) * 1.1, -0.4, sin(a) * 1.1),
				}, 3),
				0.045,
				4,
				BRASS
			)
		end
		for k = 0, 3 do
			b:box(v3(0.95, 0.06, 0.5), 0.02, at * ang(0, k * pi / 2, 0) * cf(0.55, 0.12, 0) * ang(0.5, 0, 0), CREAM)
		end
		b:lathe({ v2(0.44, -0.7), v2(0.5, -0.2), v2(0.2, 0.2), v2(0, 0.26) }, 14, at, CORAL)
		b:box(v3(0.4, 0.3, 1.4), 0.06, cf(0, -1.1, 0.6), IRON)
	end,
}
make.fuse4 = {
	wood = function(b: B)
		b:box(v3(2.5, 1.9, 0.3), 0.14, cf(0, 0, 0.15), PINE)
		b:box(v3(2.2, 0.8, 0.12), 0.05, cf(0, 0.32, 0.34), TEAL)
		b:box(v3(1.1, 0.42, 0.1), 0.045, cf(0, -0.5, 0.33), CREAM)
	end,
	metal = function(b: B)
		-- three small lamps and the new one, bigger than them all
		for i = 0, 3 do
			local r = if i == 3 then 0.3 else 0.19
			b:lathe(
				{ v2(r, 0), v2(r, 0.1), v2(r * 0.8, 0.2), v2(r * 0.4, 0.28), v2(0, 0.3) },
				16,
				cf(-0.8 + i * 0.48 + (if i == 3 then 0.12 else 0), 0.32, 0.4) * ang(pi / 2, 0, 0),
				if i == 3 then GOLD else CORAL
			)
		end
	end,
}
make.rackup = {
	wood = function(b: B)
		-- hangs flat on two ropes that run over a wheel
		for _, e in { -2.2, 2.2 } do
			b:box(v3(0.26, 0.3, 2.6), 0.07, cf(e, 0, 1.3), PINE)
		end
		for i = 0, 3 do
			b:tube({ v3(-2.4, 0, 0.2 + i * 0.73), v3(2.4, 0, 0.2 + i * 0.73) }, 0.1, 7, c(230, 190, 136))
		end
	end,
	metal = function(b: B)
		for _, e in { -2.2, 2.2 } do
			b:tube({ v3(e, 0.1, 0.1), v3(e * 0.96, 2, 1.3), v3(e, 0.1, 2.5) }, 0.05, 4, CREAM)
			b:tube({ v3(e * 0.96, 2, 1.3), v3(e * 0.96, 3.4, 1.3) }, 0.06, 4, CREAM)
			b:lathe(
				{ v2(0.4, -0.12), v2(0.3, 0), v2(0.4, 0.12), v2(0, 0.14) },
				14,
				cf(e * 0.96, 3.5, 1.3) * ang(pi / 2, 0, 0),
				BRASS
			)
			b:lathe({ v2(0.4, -0.12), v2(0, -0.14) }, 14, cf(e * 0.96, 3.5, 1.3) * ang(pi / 2, 0, 0), BRASS)
		end
		b:tube(
			Mesh.curve({ v3(-2.1, 3.8, 1.3), v3(0, 3.6, 1.3), v3(2.1, 3.8, 1.3), v3(2.8, 3, 1.3), v3(2.9, 0, 1.3) }, 4),
			0.05,
			4,
			CREAM
		)
		b:blob(Vector3.one * 0.36, 1, cf(2.9, -0.1, 1.3), CORAL)
	end,
	soft = function(b: B)
		towel(b, -0.9, 0.1, 0.9, 1.5, 1.7, GOLD, CREAM)
		towel(b, 1, 0.1, 1.66, 1.3, 1.5, TEAL, CREAM)
	end,
}
-- the small shelf
make.spare = {
	plain = function(b: B)
		Hall.tyre(b, cf(0, 0.92, 0.5) * ang(pi / 2 - 0.16, 0, 0), 0.92, 0.5)
		b:lathe(
			{ v2(0.56, -0.16), v2(0.5, 0.1), v2(0.2, 0.16), v2(0, 0.2) },
			14,
			cf(0, 0.92, 0.5) * ang(pi / 2 - 0.16, 0, 0),
			{ CORAL, CREAM, BRASS, BRASS }
		)
	end,
}
make.can = {
	plain = function(b: B)
		b:box(v3(1.2, 1.4, 0.7), 0.14, cf(0, 0.7, 0.5), CORAL)
		b:box(v3(0.7, 0.2, 0.2), 0.06, cf(0, 1.6, 0.5), CORAL)
		for _, e in { -0.32, 0.32 } do
			b:box(v3(0.14, 0.3, 0.2), 0.04, cf(e, 1.46, 0.5), CORAL)
		end
		b:tube({ v3(0.5, 1.36, 0.5), v3(0.76, 1.7, 0.5) }, 0.12, 8, BRASS)
		b:tube({ v3(-0.4, 0.3, 0.87), v3(0.4, 1.1, 0.87) }, 0.05, 4, CREAM)
		b:tube({ v3(0.4, 0.3, 0.87), v3(-0.4, 1.1, 0.87) }, 0.05, 4, CREAM)
	end,
}
make.thermos = {
	plain = function(b: B)
		b:lathe({
			v2(0.4, 0),
			v2(0.42, 0.1),
			v2(0.42, 1.15),
			v2(0.36, 1.3),
			v2(0.38, 1.32),
			v2(0.34, 1.76),
			v2(0, 1.8),
		}, 18, cf(0, 0, 0.5), { BRASS, TEAL, TEAL, BRASS, CREAM, CREAM, CREAM })
		b:lathe({ v2(0.43, 0.4), v2(0.43, 0.56) }, 18, cf(0, 0, 0.5), CREAM)
		b:tube(
			Mesh.curve({ v3(0.4, 1, 0.5), v3(0.74, 0.96, 0.5), v3(0.74, 0.4, 0.5), v3(0.4, 0.34, 0.5) }, 4),
			0.06,
			6,
			BRASS
		)
	end,
}
make.bread = {
	soft = function(b: B)
		b:blob(v3(1.5, 0.84, 0.86), 2, cf(0, 0.62, 0.5) * ang(0, 0.3, 0), c(206, 142, 78), function(d: Vector3)
			return 1 + math.max(0, d.Y) * 0.12
		end)
		for i = -1, 1 do
			b:box(v3(0.1, 0.06, 0.5), 0.02, cf(i * 0.36, 1.06, 0.5) * ang(0, 0.7, 0), c(244, 212, 156))
		end
		-- in a checked cloth
		b:lathe(
			{ v2(0.92, 0), v2(1, 0.24), v2(0.8, 0.3), v2(0, 0.2) },
			14,
			cf(0, 0, 0.5),
			{ CORAL, CREAM, CORAL, CREAM }
		)
	end,
}
make.bell = {
	metal = function(b: B)
		b:lathe({ v2(0.66, 0), v2(0.66, 0.14), v2(0, 0.16) }, 20, cf(0, 0, 0.5), K.rib)
		b:lathe(
			{ v2(0.54, 0.2), v2(0.52, 0.34), v2(0.34, 0.64), v2(0.1, 0.74), v2(0.06, 0.86), v2(0.13, 0.94), v2(0, 1) },
			20,
			cf(0, 0, 0.5),
			BRASS
		)
	end,
}

-- ---------------------------------------------------------------- places
local wall = Hall.right
local OUT = Nook.DEEP - 0.1
-- on the right side of the bus, looking out to the right
local function side(x: number, y: number, z: number): CFrame
	return CFrame.fromMatrix(v3(x, y, z), -Vector3.zAxis, Vector3.yAxis, Vector3.xAxis)
end
local function rect(at: CFrame, w: number, h: number, r: number?): { Vector3 }
	-- drawn by hand: the corners are round and it closes a little too late
	local k = r or 0.5
	local out = {}
	for q = 0, 3 do
		local cx, cy = ({ 1, -1, -1, 1 })[q + 1] * (w / 2 - k), ({ 1, 1, -1, -1 })[q + 1] * (h / 2 - k)
		for i = 0, 4 do
			local a = (q + i / 4) * pi / 2
			table.insert(out, at * v3(cx + cos(a) * k, cy + sin(a) * k, 0))
		end
	end
	table.insert(out, out[1])
	table.insert(out, out[2] + v3(0.12, 0.1, 0.05))
	return out
end
local function circle(at: CFrame, r: number): { Vector3 }
	local out = {}
	for i = 0, 21 do
		local a = i / 20 * 2 * pi
		out[i + 1] = at * v3(cos(a) * r, sin(a) * r, 0)
	end
	return out
end

local windows, lamps, benches = {}, {}, {}
for i = 6, 10 do
	windows[i - 5] = rect(side(9.35, 6.7, BusPlan.WINDOWS[i].at.Position.Z), 5.6, 5.2, 0.8)
end
for _, p in BusPlan.LAMPS do
	table.insert(lamps, circle(CFrame.lookAt(p, p + Vector3.xAxis), 1.1))
	table.insert(lamps, circle(CFrame.lookAt(p, p + Vector3.zAxis), 1.1))
end
for _, q in { { 1, 4 }, { -1, 4 }, { -1, 5 } } do
	local at = CFrame.lookAt(v3(q[1] * 5.9, 2.4, BusPlan.ROW_Z[q[2]]), v3(q[1] * 20, 2.4, BusPlan.ROW_Z[q[2]]))
	table.insert(benches, rect(at, 5.4, 3.6))
end

local RACK = cf(-7.6, 7.2, -9.5) * ang(0, pi / 2, 0) -- over the benches on the left (contract.md, Bus/Inside.rack)
Stock.PARTS = {
	curtains = { wall = wall(F + 13.2, -19, OUT), bus = side(8.3, 6.8, -9), size = v3(5.6, 5, 1), chalk = windows },
	horns = {
		wall = wall(F + 13.4, -13.9, OUT),
		bus = cf(4.4, 14.2, -20.6) * ang(0, pi, 0),
		size = v3(3.4, 2, 3.4),
		chalk = { rect(cf(4.4, 14.3, -24.4), 3.6, 2.6, 0.9), circle(cf(4.4, 14.4, -24.6), 0.8) },
	},
	seats = {
		wall = wall(F + 7, -18.7, OUT),
		bus = side(5.4, 1.9, 10.5) * ang(0, pi, 0) * cf(0, 0, -3),
		size = v3(5.6, 4.6, 2.6),
		chalk = benches,
	},
	winch = {
		wall = wall(F + 7.2, -13.6, OUT),
		bus = cf(0, 1.1, -24.4) * ang(0, pi, 0),
		size = v3(4.4, 3.4, 2.4),
		chalk = { rect(cf(0, 1, -25.6), 4.6, 3.2, 0.7) },
	},
	lamps = { wall = wall(F + 13, -8.6, OUT), bus = cf(3.4, 8.6, -10.2), size = v3(4.8, 3.4, 2.6), chalk = lamps },
	cocoa2 = {
		wall = wall(F + 7.4, -8.6, OUT),
		bus = cf(-6.4, 4.9, 23.6) * ang(0, pi, 0),
		size = v3(4, 5, 3.6),
		chalk = { rect(cf(-6.4, 5, 19.6), 4, 5, 1) },
	},
	door = {
		wall = wall(F + 9.6, -3, OUT),
		bus = side(9.1, 4.7, -16),
		size = v3(7, 9.6, 1.2),
		chalk = { rect(side(9.5, 4.8, -16), 7.4, 9.8, 0.6) },
	},
	paint = {
		wall = wall(F + 2.7, -4.6, 6.6),
		bus = side(10.5, 1.2, 12),
		size = v3(6, 3, 3.6),
		chalk = {
			rect(side(9.5, 2, 5), 36, 3.6, 1.2),
			rect(side(9.5, 11.6, 5), 36, 1.8, 0.8),
		},
	},
	rack5 = {
		wall = wall(F + 12.4, 1.9, 1),
		bus = RACK,
		size = v3(5.4, 2.6, 2.8),
		chalk = { rect(RACK * cf(0, -0.4, 2.9), 5.6, 3.4) },
	},
	rackfan = {
		wall = wall(F + 12.2, 9.4, 1),
		bus = RACK,
		size = v3(4.2, 3, 2.4),
		chalk = { rect(RACK * cf(0, -0.2, 2.5), 4.6, 3.6) },
	},
	fuse4 = {
		wall = wall(F + 10.6, -13.7, OUT),
		bus = BusPlan.PANEL * cf(0, 0.7, 0),
		size = v3(2.6, 2, 0.8),
		chalk = { rect(side(9.5, 5.4, -21), 2.4, 1.6, 0.4) },
	},
	rackup = {
		wall = cf(28.4, F + 15.4, 5.5) * ang(0, -pi / 2, 0),
		bus = RACK * cf(0, 2.4, 0),
		size = v3(5.8, 4.4, 2.8),
		chalk = { rect(RACK * cf(0, 2.4, 2.8), 5.6, 3.6) },
	},
} :: { [string]: any }

for i, id in { "spare", "can", "thermos", "bread", "bell" } do
	Stock.PARTS[id] = {
		wall = Nook.SHELF[i],
		bus = side(9.6, -1.5, 18),
		size = v3(1.8, 1.8, 1.2),
		chalk = {},
		small = true,
	}
end
for id, p in Stock.PARTS do
	p.make = make[id]
end

function Stock.build(id: string): Model?
	local p = Stock.PARTS[id]
	if not p then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = id
	m.WorldPivot = CFrame.identity
	for key, fn in p.make :: Maker do
		local shade: Mesh.Shade? = if key == "glass"
			then { low = 1, high = 1, under = 0, grain = 0 }
			else { low = 0.8, high = 1.06, under = 0.2, grain = 0.03 }
		local part = Craft.piece(id .. "_" .. key, key, fn, shade)
		if part then
			part.CFrame = cf(part:GetAttribute("Offset") :: Vector3)
			if key == "glass" then
				part.Transparency, part.CastShadow = 0.7, false
			end
			part.Parent = m
		end
	end
	return m
end

-- the chalk line on the bus: a wobbly thread of white, a little broken where the hand jumped
function Stock.chalk(id: string): MeshPart?
	local p = Stock.PARTS[id]
	if not p or #p.chalk == 0 then
		return nil
	end
	return Craft.piece("Chalk_" .. id, "glow", function(b)
		local col = c(250, 240, 220)
		for k, path in p.chalk :: { { Vector3 } } do
			local long, seen = 0, 0
			for i = 2, #path do
				long += (path[i] - path[i - 1]).Magnitude
			end
			for i = 2, #path do
				local a, d = path[i - 1], path[i]
				local m = (d - a).Magnitude
				local n = math.max(1, math.ceil(m / 0.9))
				for j = 0, n - 1 do
					seen += m / n
					-- every so often the chalk jumps
					if hash(i * 7 + j, k) < 0.1 then
						continue
					end
					local function w(t: number): Vector3
						local q = a:Lerp(d, t)
						return q + v3(0, sin(q.Z * 2 + q.X * 3 + k) * 0.05, sin(q.Y * 2.4) * 0.05)
					end
					b:tube(
						{ w(j / n), w((j + 1) / n) },
						0.075 + hash(j, i) * 0.03,
						4,
						vary(col, 0.86 + hash(i, j) * 0.16)
					)
				end
			end
		end
	end)
end

return Stock
