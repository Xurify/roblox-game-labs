--!strict
--!native
--[[ Gifts: what somebody holds out to you in Lou's hall (Sim/Hand), and what belongs to the three stories after trip 20 (Sim/Small).
Pieces for Stories/Things: held things have their middle at the origin, look along -Z and are about as wide as two paws. ]]
local Digits = require(script.Parent.Parent.Kit.Digits)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Office = require(script.Parent.Parent.Places.Workshop.Office)

local Gifts = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
type B = Mesh.Builder

local CREAM, INK, WHITE = c(252, 240, 214), c(70, 62, 78), c(255, 250, 238)
local WOOD, DARKWOOD, TIN, STEEL = c(196, 142, 92), c(140, 94, 64), c(176, 182, 188), c(122, 128, 138)
local CORAL, TEAL, YELLOW, GREEN, BLUE =
	c(214, 96, 78), c(62, 134, 132), c(240, 190, 78), c(118, 160, 104), c(84, 128, 176)
local WOOL = c(96, 146, 198)

local function one(make: (B) -> ()): { any }
	return { { key = "soft", make = make } }
end
-- a rod between two points
local function rod(b: B, p: Vector3, q: Vector3, r: number, col: Color3)
	b:tube({ p, q }, r, 9, col)
end

-- ---------------------------------------------------------------- handed over, trips 1 to 19
Gifts.MAKE = {
	-- a clipboard with the kids of today: a face, a line, a box to tick
	list = one(function(b)
		b:box(v3(1.1, 1.44, 0.1), 0.05, cf(0, 0, 0), WOOD)
		b:box(v3(0.94, 1.2, 0.05), 0.01, cf(0, -0.04, -0.06), WHITE)
		b:box(v3(0.46, 0.18, 0.16), 0.05, cf(0, 0.64, -0.06), STEEL)
		for i = 0, 3 do
			local y = 0.36 - i * 0.26
			b:blob(v3(0.18, 0.18, 0.05), 2, cf(0.3, y, -0.09), ({ CORAL, YELLOW, TEAL, GREEN })[i + 1])
			b:box(v3(0.36, 0.05, 0.03), 0.01, cf(-0.02, y, -0.09), INK)
			b:box(v3(0.14, 0.14, 0.03), 0.02, cf(-0.33, y, -0.09), c(206, 196, 184))
		end
	end),
	-- a foot pump: a cylinder, a handle across, a hose
	pump = one(function(b)
		b:box(v3(0.8, 0.12, 0.5), 0.05, cf(0, -0.7, 0), INK)
		b:lathe({ v2(0, -0.66), v2(0.2, -0.66), v2(0.2, 0.18), v2(0.13, 0.24), v2(0, 0.24) }, 18, nil, CORAL)
		rod(b, v3(0, 0.2, 0), v3(0, 0.62, 0), 0.05, TIN)
		rod(b, v3(-0.42, 0.64, 0), v3(0.42, 0.64, 0), 0.085, DARKWOOD)
		b:tube(
			Mesh.curve({ v3(0.18, -0.52, 0), v3(0.6, -0.5, -0.1), v3(0.62, -0.05, -0.1), v3(0.36, 0.06, -0.12) }, 5),
			0.055,
			7,
			INK
		)
	end),
	-- a flat tin with six pencils
	pencils = one(function(b)
		b:box(v3(1.36, 0.94, 0.16), 0.06, cf(0, 0, 0.04), TEAL)
		b:box(v3(1.22, 0.8, 0.06), 0.03, cf(0, 0, -0.05), CREAM)
		for i, col in { CORAL, YELLOW, GREEN, BLUE, c(150, 112, 168), DARKWOOD } do
			local x = (i - 3.5) * 0.19
			rod(b, v3(x, -0.32, -0.1), v3(x, 0.18, -0.1), 0.07, col)
			b:lathe({ v2(0.07, 0), v2(0.025, 0.14), v2(0, 0.17) }, 8, cf(x, 0.18, -0.1), c(236, 206, 160))
			b:blob(Vector3.one * 0.05, 1, cf(x, 0.34, -0.1), col)
		end
	end),
	-- clothespins on a piece of line
	pegs = one(function(b)
		b:tube(
			Mesh.curve({ v3(-0.78, 0.36, 0), v3(-0.3, 0.2, 0), v3(0.3, 0.2, 0), v3(0.78, 0.36, 0) }, 6),
			0.03,
			6,
			INK
		)
		for i = -2, 2 do
			local at = cf(i * 0.29, 0.02 + i * i * 0.02, -0.02) * ang(0, 0, i * 0.05)
			for _, s in { -1, 1 } do
				b:box(v3(0.08, 0.62, 0.11), 0.03, at * cf(s * 0.055, 0, 0) * ang(0, 0, s * 0.06), WOOD)
			end
			b:tube({ at * v3(-0.1, 0.06, -0.06), at * v3(0.1, 0.06, -0.06) }, 0.028, 5, STEEL)
		end
	end),
	thermos = one(function(b)
		b:lathe(
			{ v2(0, -0.66), v2(0.3, -0.66), v2(0.33, -0.6), v2(0.33, 0.24), v2(0.24, 0.36), v2(0, 0.36) },
			20,
			nil,
			GREEN
		)
		b:lathe({ v2(0.335, -0.34), v2(0.345, -0.34), v2(0.345, -0.14), v2(0.335, -0.14) }, 20, nil, CREAM)
		b:lathe({ v2(0.27, 0.32), v2(0.27, 0.66), v2(0.22, 0.72), v2(0, 0.72) }, 20, nil, CREAM)
		b:tube(
			Mesh.curve({ v3(0.3, 0.12, 0), v3(0.56, 0.06, 0), v3(0.56, -0.34, 0), v3(0.32, -0.42, 0) }, 5),
			0.055,
			7,
			INK
		)
	end),
	-- two toggle switches on a small plate, with their wires
	key = one(function(b)
		b:box(v3(1.1, 0.72, 0.12), 0.06, cf(0, 0, 0), TIN)
		for i, col in { CORAL, BLUE } do
			local x = (i - 1.5) * 0.5
			b:lathe({ v2(0.15, 0), v2(0.15, 0.06), v2(0, 0.08) }, 14, cf(x, 0, -0.05) * ang(-pi / 2, 0, 0), INK)
			rod(b, v3(x, 0, -0.1), v3(x, 0.18, -0.3), 0.055, STEEL)
			b:blob(Vector3.one * 0.17, 2, cf(x, 0.2, -0.32), col)
			b:tube(
				Mesh.curve({ v3(x, -0.32, 0.02), v3(x + 0.1, -0.56, 0), v3(x - 0.06, -0.76, 0.04) }, 4),
				0.035,
				6,
				col
			)
		end
	end),
	-- a rubber stamp with a round head, and its pad
	stamp = one(function(b)
		b:box(v3(0.86, 0.14, 0.56), 0.05, cf(0, -0.4, 0), INK)
		b:box(v3(0.72, 0.05, 0.44), 0.02, cf(0, -0.32, 0), c(150, 60, 58))
		b:box(v3(0.52, 0.16, 0.34), 0.04, cf(0, -0.2, 0), DARKWOOD)
		b:lathe({ v2(0.1, -0.14), v2(0.09, 0.14), v2(0.21, 0.3), v2(0.2, 0.44), v2(0, 0.52) }, 18, nil, WOOD)
	end),
	broom = one(function(b)
		local at = cf(0, 0, 0) * ang(0, 0, 0.5)
		rod(b, at * v3(0, -0.5, 0), at * v3(0, 1.5, 0), 0.055, WOOD)
		b:box(v3(0.9, 0.2, 0.26), 0.07, at * cf(0, -0.56, 0), CORAL)
		for i = -4, 4 do
			for _, z in { -0.06, 0.06 } do
				b:box(v3(0.085, 0.42, 0.085), 0.02, at * cf(i * 0.095, -0.84, z) * ang(0, 0, i * 0.03), YELLOW)
			end
		end
	end),
	-- four corks of different sizes in a tin
	corks = one(function(b)
		b:lathe(
			{ v2(0, -0.4), v2(0.56, -0.4), v2(0.6, 0.02), v2(0.55, 0.03), v2(0.52, -0.3), v2(0, -0.3) },
			22,
			nil,
			BLUE
		)
		for i, q in { { -0.24, 0.02, 0.2 }, { 0.22, 0, 0.17 }, { 0, 0.05, -0.24 }, { 0.02, 0.2, 0.06 } } do
			b:lathe(
				{ v2(0, -0.22), v2(0.16, -0.22), v2(0.21, 0.2), v2(0, 0.21) },
				14,
				cf(q[1], q[2], q[3]) * ang(i * 0.22, 0, 0.25 - i * 0.14),
				if i % 2 == 0 then c(214, 168, 118) else c(196, 148, 100)
			)
		end
	end),
	-- a watering can without its rose: for the radiator
	can = one(function(b)
		b:lathe(
			{ v2(0, -0.5), v2(0.44, -0.5), v2(0.4, 0.2), v2(0.3, 0.3), v2(0.26, 0.28), v2(0.34, 0.16), v2(0, 0.1) },
			22,
			nil,
			TEAL
		)
		b:tube({ v3(-0.36, -0.3, 0), v3(-0.72, 0.1, 0), v3(-0.92, 0.42, 0) }, function(t)
			return 0.12 - t * 0.05
		end, 9, TEAL)
		b:tube(
			Mesh.curve({ v3(0.38, -0.3, 0), v3(0.72, -0.1, 0), v3(0.6, 0.42, 0), v3(0.2, 0.32, 0) }, 6),
			0.05,
			7,
			CREAM
		)
	end),
	-- two straps, rolled up, with buckles
	straps = one(function(b)
		for i, col in { CORAL, BLUE } do
			local at = cf((i - 1.5) * 0.66, 0, 0)
			local roll = {}
			for k = 0, 34 do
				local a, r = k / 34 * 5 * pi, 0.08 + k / 34 * 0.24
				roll[k + 1] = at * v3(cos(a) * r, sin(a) * r, 0)
			end
			for k = 1, 34 do
				local p, q = roll[k], roll[k + 1]
				b:box(
					v3(0.05, (q - p).Magnitude * 1.3, 0.3),
					0.015,
					CFrame.lookAt((p + q) / 2, q, Vector3.zAxis) * ang(pi / 2, 0, 0),
					col
				)
			end
			b:box(v3(0.07, 0.56, 0.3), 0.02, at * cf(0.33, -0.22, 0), col)
			b:box(v3(0.1, 0.24, 0.42), 0.04, at * cf(0.34, -0.44, 0), TIN)
		end
	end),
	oil = one(function(b)
		b:lathe(
			{ v2(0, -0.44), v2(0.4, -0.44), v2(0.42, -0.36), v2(0.3, 0), v2(0.1, 0.16), v2(0.08, 0.3) },
			20,
			nil,
			GREEN
		)
		b:tube(Mesh.curve({ v3(0, 0.26, 0), v3(0, 0.5, 0), v3(-0.3, 0.72, 0), v3(-0.6, 0.78, 0) }, 5), function(t)
			return 0.07 - t * 0.04
		end, 8, TIN)
		b:lathe({ v2(0.36, -0.3), v2(0.4, -0.3), v2(0.35, -0.16), v2(0.33, -0.16) }, 20, nil, CREAM)
	end),
	-- a headlamp: a bowl, a glass
	lamp = one(function(b)
		local at = ang(-pi / 2, 0, 0)
		b:lathe({ v2(0, -0.3), v2(0.3, -0.24), v2(0.52, 0.04), v2(0.56, 0.12), v2(0.5, 0.16) }, 26, at, TIN)
		b:lathe({ v2(0.5, 0.14), v2(0.34, 0.22), v2(0, 0.26) }, 26, at, c(255, 240, 200))
		for i = -1, 1 do
			b:box(v3(0.025, 0.7, 0.02), 0.005, cf(i * 0.2, 0, -0.24), c(214, 200, 168))
		end
		b:box(v3(0.2, 0.3, 0.16), 0.05, cf(0, -0.6, 0.06), INK)
	end),
	-- a jug of water
	jug = one(function(b)
		b:lathe({
			v2(0, -0.6),
			v2(0.34, -0.6),
			v2(0.46, -0.3),
			v2(0.4, 0.2),
			v2(0.28, 0.4),
			v2(0.36, 0.6),
			v2(0.31, 0.6),
			v2(0.24, 0.42),
			v2(0, 0.36),
		}, 24, nil, c(236, 240, 238))
		b:lathe({ v2(0.462, -0.34), v2(0.468, -0.24), v2(0.44, -0.04) }, 24, nil, BLUE)
		b:blob(v3(0.24, 0.12, 0.26), 2, cf(-0.38, 0.56, 0), c(236, 240, 238))
		b:tube(
			Mesh.curve({ v3(0.3, 0.46, 0), v3(0.7, 0.4, 0), v3(0.66, -0.16, 0), v3(0.42, -0.28, 0) }, 6),
			0.06,
			8,
			BLUE
		)
	end),
	syrup = one(function(b)
		b:lathe(
			{ v2(0, -0.56), v2(0.32, -0.56), v2(0.34, -0.5), v2(0.34, 0.14), v2(0.14, 0.32), v2(0.13, 0.5) },
			20,
			nil,
			c(150, 74, 52)
		)
		b:lathe({ v2(0.17, 0.46), v2(0.17, 0.66), v2(0, 0.68) }, 16, nil, CREAM)
		b:box(v3(0.5, 0.42, 0.06), 0.03, cf(0, -0.16, -0.33), CREAM)
		b:box(v3(0.26, 0.08, 0.03), 0.01, cf(0, -0.16, -0.37), CORAL)
		b:box(v3(0.08, 0.26, 0.03), 0.01, cf(0, -0.16, -0.372), CORAL)
		-- the spoon
		rod(b, v3(0.5, -0.5, -0.1), v3(0.5, 0.3, -0.1), 0.035, TIN)
		b:blob(v3(0.2, 0.3, 0.08), 2, cf(0.5, 0.42, -0.1), TIN)
	end),
	-- the lid that was screwed over the red button
	cover = one(function(b)
		local at = ang(-pi / 2, 0, 0)
		b:lathe({
			v2(0, 0.24),
			v2(0.34, 0.2),
			v2(0.46, 0.04),
			v2(0.48, -0.08),
			v2(0.6, -0.08),
			v2(0.6, -0.16),
			v2(0, -0.16),
		}, 26, at, c(206, 62, 54))
		for i = 0, 3 do
			local a = i * pi / 2 + pi / 4
			b:lathe({ v2(0.055, 0), v2(0.05, 0.03), v2(0, 0.04) }, 8, cf(cos(a) * 0.54, sin(a) * 0.54, 0.07) * at, TIN)
		end
	end),
	-- a big needle and a reel of yarn
	needle = one(function(b)
		b:lathe({
			v2(0, -0.46),
			v2(0.4, -0.46),
			v2(0.4, -0.36),
			v2(0.27, -0.3),
			v2(0.27, 0.2),
			v2(0.4, 0.26),
			v2(0.4, 0.36),
			v2(0, 0.36),
		}, 22, cf(0.16, 0, 0), WOOD)
		b:lathe({ v2(0.3, -0.3), v2(0.35, -0.2), v2(0.35, 0.1), v2(0.3, 0.2) }, 22, cf(0.16, 0, 0), YELLOW)
		b:tube({ v3(-0.52, -0.6, -0.06), v3(-0.42, 0.62, -0.06) }, function(t)
			return 0.02 + t * 0.03
		end, 8, STEEL)
		b:tube(
			Mesh.curve({ v3(-0.42, 0.56, -0.06), v3(-0.2, 0.8, -0.1), v3(0.2, 0.62, -0.2), v3(0.1, 0.1, -0.34) }, 6),
			0.02,
			5,
			YELLOW
		)
	end),
	-- a glass fuse as long as a paw
	fuse = one(function(b)
		local at = ang(0, 0, pi / 2)
		b:lathe({ v2(0.2, -0.4), v2(0.2, 0.4) }, 20, at, c(206, 226, 226))
		for _, s in { -1, 1 } do
			b:lathe(
				{ v2(0, 0), v2(0.23, 0), v2(0.23, 0.26), v2(0.16, 0.3), v2(0, 0.3) },
				20,
				at * cf(0, if s > 0 then 0.36 else -0.66, 0),
				TIN
			)
		end
		b:box(v3(0.36, 0.2, 0.03), 0.01, cf(0, 0, -0.2), CREAM)
		for _, l in Digits.lines("4", 0.16) do
			for i = 2, #l do
				rod(b, v3(-l[i - 1].X, l[i - 1].Y, -0.22), v3(-l[i].X, l[i].Y, -0.22), 0.014, INK)
			end
		end
	end),
	-- a bar with a hook at each end: over the rim of the wheel, against the board
	lock = one(function(b)
		rod(b, v3(-0.66, -0.14, 0), v3(0.62, 0.14, 0), 0.1, CORAL)
		b:tube(
			Mesh.curve({ v3(-0.62, -0.13, 0), v3(-0.86, -0.12, 0), v3(-0.86, 0.2, 0), v3(-0.66, 0.24, 0) }, 5),
			0.06,
			8,
			STEEL
		)
		b:tube(
			Mesh.curve({ v3(0.6, 0.14, 0), v3(0.86, 0.14, 0), v3(0.84, -0.2, 0), v3(0.64, -0.22, 0) }, 5),
			0.06,
			8,
			STEEL
		)
		b:box(v3(0.36, 0.42, 0.24), 0.07, cf(0.06, 0, 0) * ang(0, 0, 0.21), YELLOW)
		b:blob(v3(0.1, 0.1, 0.04), 2, cf(0.06, 0.05, -0.13), INK)
		b:box(v3(0.045, 0.14, 0.03), 0.01, cf(0.06, -0.04, -0.13), INK)
	end),

	-- ------------------------------------------------------------ the three stories
	-- crooked: two bends where there should be none
	plank = one(function(b)
		local path = { v3(-1.5, -0.1, 0), v3(-0.6, 0.12, 0), v3(0.3, -0.06, 0), v3(1.5, 0.16, 0) }
		local l = Mesh.curve(path, 6)
		for i = 1, #l - 1 do
			local p, q = l[i], l[i + 1]
			b:box(
				v3((q - p).Magnitude * 1.12, 0.46, 0.13),
				0.03,
				cf((p + q) / 2) * ang(0, 0, math.atan2(q.Y - p.Y, q.X - p.X)),
				WOOD:Lerp(DARKWOOD, i % 3 * 0.1)
			)
		end
		b:blob(v3(0.16, 0.12, 0.04), 1, cf(-0.7, 0.12, -0.07), DARKWOOD)
	end),
	-- the name of the boat, painted by eleven kids
	board = one(function(b)
		b:box(v3(1.9, 0.62, 0.12), 0.06, cf(0, 0, 0), TEAL)
		b:box(v3(1.74, 0.48, 0.03), 0.02, cf(0, 0, -0.06), CREAM)
		-- N E A R L Y, every letter by somebody else
		local LETTERS: { { { number } } } = {
			{ { -1, -1, -1, 1 }, { -1, 1, 1, -1 }, { 1, -1, 1, 1 } },
			{ { -1, -1, -1, 1 }, { -1, 1, 0.9, 1 }, { -1, 0, 0.6, 0 }, { -1, -1, 0.9, -1 } },
			{ { -1, -1, 0, 1 }, { 0, 1, 1, -1 }, { -0.55, -0.2, 0.55, -0.2 } },
			{
				{ -1, -1, -1, 1 },
				{ -1, 1, 0.6, 0.9 },
				{ 0.6, 0.9, 0.7, 0.2 },
				{ 0.7, 0.2, -1, 0 },
				{ -0.4, 0, 0.9, -1 },
			},
			{ { -1, 1, -1, -1 }, { -1, -1, 0.9, -1 } },
			{ { -1, 1, 0, 0 }, { 1, 1, 0, 0 }, { 0, 0, 0, -1 } },
		}
		for i, letter in LETTERS do
			-- it looks along -Z, so the first letter is on the +X side
			local at = cf((3.5 - i) * 0.275, (i % 2 - 0.5) * 0.05, -0.085) * ang(0, 0, (i % 3 - 1) * 0.1)
			local k = 0.085 + i % 3 * 0.008
			local col = ({ CORAL, BLUE, GREEN, INK, c(214, 140, 52), c(142, 104, 160) })[i]
			for _, l in letter do
				rod(b, at * v3(-l[1] * k, l[2] * k * 1.7, 0), at * v3(-l[3] * k, l[4] * k * 1.7, 0), 0.026, col)
			end
		end
	end),
	-- a ball of blue wool with a loose end
	yarn = one(function(b)
		b:blob(Vector3.one * 0.84, 3, nil, WOOL)
		for i = 0, 7 do
			local ring = {}
			local at = ang(i * 0.9, i * 1.7, i * 0.6)
			for k = 0, 16 do
				local a = k / 16 * 2 * pi
				ring[k + 1] = at * v3(cos(a) * 0.42, sin(a) * 0.42, 0.06)
			end
			b:tube(ring, 0.032, 5, WOOL:Lerp(if i % 2 == 0 then WHITE else INK, 0.16))
		end
		b:tube(
			Mesh.curve({ v3(0.3, -0.3, 0), v3(0.6, -0.5, 0), v3(0.5, -0.9, 0), v3(0.7, -1.1, 0) }, 5),
			0.032,
			5,
			WOOL
		)
	end),
	crumbs = one(function(b)
		for i = 0, 8 do
			local a = i * 2.4
			local r = 0.1 + i * 0.045
			b:box(v3(0.1, 0.08, 0.1), 0.03, cf(cos(a) * r, 0.04, sin(a) * r) * ang(0, i, 0), c(222, 172, 110))
		end
	end),
	pigeon = {
		{ key = "soft", make = Office.body },
		{
			key = "soft",
			make = function(b: B)
				local h = Mesh.new()
				Office.head(h)
				b:add(h, cf(0, 1.4, 0.42))
			end,
		},
	},
	-- blue wool, two small ones in it, and the old one beside them
	nest = one(function(b)
		for k = 0, 2 do
			local ring = {}
			for i = 0, 26 do
				local a = i / 26 * 2 * pi
				ring[i + 1] =
					v3(cos(a) * (1.05 - k * 0.06), 0.16 + k * 0.2 + sin(a * 5 + k) * 0.05, sin(a) * (0.8 - k * 0.05))
			end
			b:tube(ring, 0.17, 7, if k == 1 then WOOL:Lerp(WHITE, 0.2) else WOOL)
		end
		b:blob(v3(1.8, 0.3, 1.4), 2, cf(0, 0.14, 0), WOOL:Lerp(INK, 0.14))
		b:tube(
			Mesh.curve({ v3(0.9, 0.2, 0.5), v3(1.3, 0.02, 0.8), v3(1.1, -0.5, 1), v3(1.3, -1, 0.9) }, 6),
			0.05,
			5,
			WOOL
		)
		for _, s in { -1, 1 } do
			local small = Mesh.new()
			Office.body(small)
			local h = Mesh.new()
			Office.head(h)
			small:add(h, cf(0, 1.4, 0.42) * ang(-0.1, s * 0.3, 0))
			for i, p in small.p do
				small.p[i] = p * 0.52
			end
			b:add(small, cf(s * 0.4, 0.22, 0) * ang(0, s * 0.35, 0))
		end
	end),
	-- a ticket of cardboard, with a hole
	ticket = one(function(b)
		b:box(v3(0.94, 0.52, 0.045), 0.012, cf(0, 0, 0), c(232, 208, 158))
		b:box(v3(0.84, 0.05, 0.03), 0.005, cf(0, 0.17, -0.02), CORAL)
		b:box(v3(0.84, 0.05, 0.03), 0.005, cf(0, -0.17, -0.02), CORAL)
		for i = 0, 1 do
			b:box(v3(0.42 - i * 0.14, 0.05, 0.03), 0.005, cf(0.14 + i * 0.07, 0.05 - i * 0.11, -0.02), INK)
		end
		b:blob(v3(0.17, 0.17, 0.02), 2, cf(-0.28, 0, -0.026), INK)
	end),
} :: { [string]: { any } }

return Gifts
