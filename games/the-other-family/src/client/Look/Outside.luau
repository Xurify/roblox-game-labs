--!strict
--[[ The house from outside, the garden, the hills and the sky, all of it in both seasons.

  Outside.front(pens)            the front wall with porch and doors, drawn into the two leaves: pens(x, y)
  Outside.build(garden, origin, tick)  everything that stays where it is; yields; returns the list of what a season changes

A Change is a part that belongs to one season. `how`: rise = snow and leaves come up out of the ground or the roof,
grow = it grows from nothing, fade = it fades. World:merge moves them. ]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Make = require(script.Parent.Make)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Models = require(script.Parent.Models)
local Rooms = require(script.Parent.Rooms)
local Shape = require(script.Parent.Shape)

local Outside = {}

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, exp = math.pi, math.sin, math.cos, math.exp
local hex, dim = Make.hex, Models.dim
local plank, turn, ball, pipe = Shape.plank, Shape.turn, Shape.ball, Shape.pipe
local BEAM, PLASTER, STONE, TEAL = hex("4A2C20"), hex("E6C695"), hex("8D7A72"), hex("2E6A66")
local BRASS, IRON, CREAM, RED = hex("E0A04A"), hex("3B363D"), hex("F1E2C0"), hex("B03A32")
local WHITE = Color3.new(1, 1, 1)

-- glowing parts come out brighter and more garish than they were painted: this gives the paint for a colour one sees
local function seen(h: string): Color3
	local k = hex(h)
	local function un(v: number): number
		return (v / 3) ^ (1 / 2.2)
	end
	return Color3.new(un(k.R), un(k.G), un(k.B))
end

export type Change = {
	part: BasePart,
	season: number,
	x: number, -- where in the house it is, for the wave
	how: string,
	cf: CFrame,
	size: Vector3,
	deep: number, -- rise: how far down it hides
	clear: number,
}

-- ---------------------------------------------------------------- the front wall
local function wallFace(x0: number, x1: number, holes: { Make.Hole }, pens: (number, number) -> Shape.Pens)
	return Rooms.face("z", 1, -0.75, x0, x1, holes, pens)
end

local function shutters(p: Shape.Pens, x: number, y: number, seed: number)
	local w = p("wood")
	local lean = A(0, 0, 0.025 * sin(seed * 7))
	local mid = C(x, y + 6.1, -1.15) * A(0, 0, 0) * lean
	-- the frame round the window
	for _, s in { -1, 1 } do
		plank(w, V(0.55, 6.9, 0.7), 0.14, mid * C(s * 2.65, 0, 0), dim(BEAM, 1.2))
		-- shutters stand open, each at its own angle
		local open = 0.18 + 0.16 * math.abs(sin(seed * 3 + s))
		local leaf = mid
			* C(s * 2.95, 0.05 * sin(seed * 5 + s), -0.1)
			* A(0, s * open, 0)
			* C(s * 1.05, 0, 0)
			* A(0, 0, 0.03 * sin(seed * 11 + s * 2))
		plank(w, V(2, 6.5, 0.16), 0.05, leaf, dim(TEAL, 0.8))
		for _, q in { -0.82, 0.82 } do
			plank(w, V(0.36, 6.5, 0.28), 0.08, leaf * C(q, 0, 0), TEAL)
		end
		for _, q in { -3, 0.4, 3 } do
			plank(w, V(1.5, 0.4, 0.28), 0.08, leaf * C(0, q, 0), TEAL)
		end
		for i = 0, 7 do
			plank(w, V(1.3, 0.16, 0.3), 0.05, leaf * C(0, -2.6 + i * 0.36, 0) * A(0.5, 0, 0), dim(TEAL, 1.15))
		end
		for _, q in { -1, 1 } do -- a heart cut into it
			p("plain"):blob(V(0.36, 0.62, 0.1), 1, leaf * C(q * 0.14, 1.9, -0.12) * A(0, 0, -q * 0.6), hex("E9B25C"))
		end
		pipe(
			p("metal"),
			{ (leaf * C(-s * 0.95, 2.6, -0.1)).Position, (leaf * C(s * 0.2, 2.6, -0.17)).Position },
			0.05,
			5,
			IRON
		)
	end
	plank(w, V(6.2, 0.6, 0.8), 0.16, mid * C(0, 3.35, -0.05), dim(BEAM, 1.2))
	-- a little roof of shingles over it
	plank(w, V(6.9, 0.2, 1.5), 0.08, mid * C(0, 3.95, -0.45) * A(-0.42, 0, 0), hex("6E3A46"))
	-- a box with plants
	plank(w, V(5.6, 0.85, 1.05), 0.12, mid * C(0, -3.6, -0.55), dim(BEAM, 1.5))
	for _, s in { -1, 1 } do
		pipe(p("metal"), {
			(mid * C(s * 2, -4, 0.1)).Position,
			(mid * C(s * 2, -4.6, -0.1)).Position,
			(mid * C(s * 2, -4.1, -0.8)).Position,
		}, 0.06, 6, IRON, 4)
	end
	local rng = Random.new(seed)
	for i = 0, 16 do
		local q = (mid * C(-2.5 + i * 0.31, -3.15, -0.55 + rng:NextNumber(-0.25, 0.25))).Position
		local col = if i % 3 == 0 then hex("A8502E") elseif i % 3 == 1 then hex("5E7442") else hex("77803E")
		p("fluff"):blob(V(0.55, rng:NextNumber(0.5, 0.95), 0.5), 1, C(q), col, Mesh.rough(0.2, 3, i))
	end
	-- asters and heather above them: from inside they hide the flat garden behind the pane
	local blooms = { hex("8E4A7C"), hex("D98A3C"), hex("B4483C"), hex("E2B45E") }
	for i = 0, 19 do
		local side = -2.6 + i * 0.274
		local tall = rng:NextNumber(0.75, 1.65)
		local root = V(side, -3.05, -0.5 + rng:NextNumber(-0.22, 0.22))
		local tip = root + V(rng:NextNumber(-0.24, 0.24), tall, rng:NextNumber(-0.2, 0.12))
		local green = dim(hex("5B6E3C"), rng:NextNumber(0.75, 1.2))
		pipe(p("fluff"), { mid * root, mid * root:Lerp(tip, 0.55), mid * tip }, 0.045, 4, green, 2)
		for k = 1, 3 do -- leaves
			local at = root:Lerp(tip, k * 0.24)
			p("fluff"):blob(
				V(0.44, 0.14, 0.2),
				1,
				mid * C(at + V((k % 2 * 2 - 1) * 0.16, 0, 0)) * A(0, i, (k % 2 * 2 - 1) * 0.55),
				green
			)
		end
		local c = blooms[(i + seed) % 4 + 1]
		p("fluff"):blob(
			V(0.4, 0.26, 0.4),
			1,
			mid * C(tip) * A(0.3 * sin(i), 0, 0.3 * sin(i * 3)),
			c,
			Mesh.rough(0.25, 5, i)
		)
		p("fluff"):blob(V(0.16, 0.12, 0.16), 1, mid * C(tip + V(0, 0.1, -0.03)), dim(hex("E9C060"), 0.9))
	end
end

-- what the winter puts on the front: snow on every edge, flowers of ice in the corners of the panes
function Outside.frost(pens: (x: number, y: number) -> Shape.Pens)
	local rng = Random.new(15)
	for _, id in House.rooms do
		for _, h in Rooms.windows(id) do
			local x, y = (h.a0 + h.a1) / 2, h.y0
			local p = pens(x, y + 2)
			local s = p("snow")
			s:blob(V(7, 0.6, 1.7), 2, C(x, y + 6.95, -1.6) * A(-0.35, 0, 0), WHITE, Mesh.rough(0.1, 3, x))
			s:blob(V(5.7, 0.75, 1.2), 2, C(x, y - 0.32, -1.72), WHITE, Mesh.rough(0.14, 3, x + 4))
			for _, q in { { h.a0, h.y0, 1, 1 }, { h.a1, h.y0, -1, 1 }, { h.a0, h.y1, 1, -1 }, { h.a1, h.y1, -1, -1 } } do
				local b = p("frost")
				for i = 0, 8 do
					local a = (i + rng:NextNumber(0.2, 0.8)) / 9 * pi / 2
					local len = rng:NextNumber(0.5, if q[4] == 1 then 1.9 else 1.1)
					local d, side = V(cos(a) * q[3], sin(a) * q[4], 0), V(-sin(a) * q[3], cos(a) * q[4], 0)
					local o = V(q[1], q[2], -0.62)
					local function blade(from: Vector3, dir: Vector3, over: Vector3, l: number, w: number)
						local v1, v2, v3 = b:vert(from - over * w), b:vert(from + over * w), b:vert(from + dir * l)
						b:tri(v1, v2, v3)
					end
					blade(o, d, side, len, 0.14)
					for k = 1, 4 do -- small feathers on it
						for _, e in { -1, 1 } do
							local dir = (d + side * e * 0.9).Unit
							blade(o + d * len * k * 0.19, dir, V(-dir.Y, dir.X, 0), len * 0.24, 0.035)
						end
					end
				end
			end
		end
	end
	-- on the roof of the porch
	for _, side in { -1, 1 } do
		local b = pens(43 + side * 3, 11)("snow")
		local base = #b.p
		for i = 0, 10 do
			for j = 0, 10 do
				local u, t = i / 10, j / 10
				local edge = math.min(1, math.min((1 - u) * 8, math.min(t, 1 - t) * 10))
				local y = 12.3 - 3.4 * (1 - (1 - t) ^ 1.6) - 0.5 * u * u
				local px, pz = 43 + side * u * 10.1, -0.9 - t * 13.6
				b:vert(V(px, y - 0.1 + edge * (0.62 + 0.3 * math.noise(px * 0.4, pz * 0.4, 4)), pz), WHITE)
			end
		end
		for i = 0, 9 do
			for j = 0, 9 do
				local o = base + i * 11 + j + 1
				if side > 0 then
					b:quad(o, o + 11, o + 12, o + 1)
				else
					b:quad(o, o + 1, o + 12, o + 11)
				end
			end
		end
	end
end

-- pens(x, y) says which leaf a place belongs to
function Outside.front(pens: (x: number, y: number) -> Shape.Pens)
	local holes: { Make.Hole } = {}
	for _, id in House.rooms do
		for _, h in Rooms.windows(id) do
			table.insert(holes, h)
		end
	end
	table.insert(holes, { a0 = 40.5, a1 = 45.5, y0 = 0, y1 = 9 })
	local low = wallFace(-1, 87, holes, pens)
	Rooms.surface(low, "plaster", -1.5, 13, 0, PLASTER, 2, 43)
	Rooms.surface(low, "plaster", 13, 26, 0, PLASTER, 14, 43)
	Rooms.surface(wallFace(28, 58, holes, pens), "plaster", 26, 39.3, 0, PLASTER, 28, 47)
	-- rough stones along the foot
	local rng = Random.new(12)
	for row = 0, 3 do
		local x = -1.2 + (row % 2) * 0.8
		while x < 87 do
			local w = rng:NextNumber(1.5, 2.9)
			local mid = x + w / 2
			if (mid < 39.4 or mid > 46.6) and not (x < 43 and x + w > 43) then
				pens(mid, 0)("plaster"):box(
					V(w - 0.1, 1.05, 0.85),
					0.24,
					C(mid, -1 + row * 1.06, -0.95 - rng:NextNumber(0, 0.12)) * A(0, 0, rng:NextNumber(-0.05, 0.05)),
					STONE:Lerp(hex("6B5148"), rng:NextNumber()):Lerp(hex("B59A84"), rng:NextNumber(0, 0.4))
				)
			end
			x += w
		end
	end
	-- crooked timber: posts, rails, braces
	local function post(x: number, y0: number, y1: number, wide: number, tilt: number?)
		plank(
			pens(x, (y0 + y1) / 2)("wood"),
			V(wide, y1 - y0, 0.6),
			0.16,
			C(x, (y0 + y1) / 2, -1.05) * A(0, 0, tilt or rng:NextNumber(-0.012, 0.012)),
			dim(BEAM, rng:NextNumber(0.9, 1.2))
		)
	end
	for _, x in { 39, 47 } do -- a clean edge for the stones beside the door
		plank(pens(x, 1)("wood"), V(1.2, 4.6, 0.8), 0.14, C(x, 0.85, -1.25), dim(BEAM, 1.3))
	end
	local function rail(x0: number, x1: number, y: number, high: number)
		plank(
			pens((x0 + x1) / 2, y)("wood"),
			V(x1 - x0, high, 0.75),
			0.18,
			C((x0 + x1) / 2, y, -1.1) * A(0, 0, rng:NextNumber(-0.006, 0.006)),
			dim(BEAM, 1.05)
		)
	end
	for _, x in { -0.6, 13.6, 28.5, 38, 48, 57.5, 72.4, 86.6 } do
		post(x, 2.6, 25.4, if x < 0 or x > 86 or x == 28.5 or x == 57.5 then 1.25 else 0.85)
	end
	for _, y in { 12.5, 25.6 } do
		for _, s in { { -1.2, 14 }, { 14, 28.5 }, { 28.5, 43 }, { 43, 57.5 }, { 57.5, 72 }, { 72, 87.2 } } do
			rail(s[1], s[2], y, 1)
		end
	end
	for _, y in { 38.4 } do
		rail(28, 47, y, 0.9)
		rail(47, 58.2, y, 0.9)
	end
	post(28.7, 25.6, 39, 1.1)
	post(57.4, 25.6, 39, 1.1)
	for _, q in
		{
			{ 2, 15, 3.2, 24 },
			{ 25.6, 15, 27.6, 24.6 },
			{ 59, 15, 60.6, 24.4 },
			{ 83, 15, 85.4, 24.6 },
			{ 31, 27.6, 37.4, 37.6 },
			{ 55, 27.6, 48.8, 37.6 },
			{ 11.4, 14, 13, 24 },
			{ 74, 14, 73, 24 },
			{ 40, 14.4, 46, 24.8 },
		}
	do -- bent braces
		local a, b = V(q[1], q[2], -1.02), V(q[3], q[4], -1.02)
		local mid = (a + b) / 2 + V((q[4] - q[2]) * 0.09 * (if q[1] < 43 then 1 else -1), 0, 0)
		pipe(pens(mid.X, mid.Y)("wood"), { a, mid, b }, 0.36, 7, BEAM, 6)
	end
	for i, w in House.windows do
		if w.cell ~= "attic" then
			shutters(pens(w.x, House.cells[w.cell].y + 5), w.x, House.cells[w.cell].y, i)
		else
			shutters(pens(w.x - 1, 30), w.x, House.cells[w.cell].y, i)
		end
	end
	-- the porch: it belongs to the front and swings away with it
	local function half(x: number): Shape.Pens
		return pens(x, 3)
	end
	for i = 0, 17 do -- boards across
		local x = 34.5 + i
		plank(
			half(x)("wood"),
			V(0.95, 0.24, 12.4),
			0.06,
			C(x, -0.13 + 0.02 * sin(i * 5), -7) * A(0, 0, 0.01 * sin(i * 3)),
			dim(hex("9A6A44"), 0.9 + 0.14 * ((i * 7) % 3))
		)
	end
	for _, s in { -1, 1 } do
		local x = 43 + s * 4.5
		plank(half(x)("wood"), V(9, 1.2, 0.4), 0.1, C(x, -0.85, -13), BEAM)
		for i = 0, 2 do
			plank(
				half(x)("wood"),
				V(4.6, 0.3, 1.5),
				0.1,
				C(43 + s * 2.3, -0.5 - i * 0.42, -13.9 - i * 1.2),
				dim(hex("9A6A44"), 1.05)
			)
		end
		for _, z in { -12.4, -1.6 } do -- turned posts
			turn(half(x)("wood"), {
				0.5,
				0,
				0.5,
				1,
				0.34,
				1.2,
				0.44,
				1.8,
				0.3,
				2.4,
				0.26,
				5.4,
				0.42,
				5.9,
				0.26,
				6.2,
				0.44,
				6.9,
				0.44,
				8.4,
			}, 12, C(43 + s * 8.3, 0, z) * A(0, 0, -s * 0.03), hex("A65238"))
		end
		turn(
			half(x)("wood"),
			{ 0.42, 0, 0.42, 1, 0.3, 1.2, 0.4, 1.8, 0.26, 2.4, 0.24, 5.4, 0.38, 5.9, 0.24, 6.2, 0.4, 6.9, 0.4, 8.4 },
			12,
			C(43 + s * 3.3, 0, -12.4) * A(0, 0, s * 0.02),
			hex("A65238")
		)
		for i = 0, 6 do
			Rooms.baluster(half(x)("wood"), V(43 + s * (3.9 + i * 0.66), 0, -12.4), 2.6, CREAM)
		end
		for i = 0, 13 do
			Rooms.baluster(half(x)("wood"), V(43 + s * 8.3, 0, -11.7 + i * 0.72), 2.6, CREAM)
		end
		pipe(half(x)("wood"), { V(43 + s * 3.4, 2.75, -12.4), V(43 + s * 8.3, 2.75, -12.4) }, 0.2, 8, hex("A65238"))
		pipe(half(x)("wood"), { V(43 + s * 8.3, 2.75, -12.4), V(43 + s * 8.3, 2.75, -1.6) }, 0.2, 8, hex("A65238"))
		plank(half(x)("wood"), V(9.4, 0.8, 0.5), 0.14, C(43 + s * 4.7, 8.5, -12.4) * A(0, 0, s * 0.012), hex("A65238"))
		pipe(
			half(x)("wood"),
			{ V(43 + s * 3.4, 6.6, -12.4), V(43 + s * 4, 7.7, -12.4), V(43 + s * 5.2, 8.2, -12.4) },
			0.2,
			7,
			hex("A65238"),
			5
		)
		pipe(
			half(x)("wood"),
			{ V(43 + s * 8.2, 6.4, -12.4), V(43 + s * 7.6, 7.6, -12.4), V(43 + s * 6.4, 8.2, -12.4) },
			0.2,
			7,
			hex("A65238"),
			5
		)
		-- half of the porch roof, bent like a hat
		local b = half(x)("shingle")
		local base = #b.p
		for i = 0, 8 do
			for j = 0, 8 do
				local u, t = i / 8, j / 8
				local px = 43 + s * u * 10
				local pz = -0.9 - t * 13.4
				local y = 12.3 - 3.4 * (1 - (1 - t) ^ 1.6) - 0.5 * u * u
				b:vert(V(px, y, pz), dim(hex("8A4452"), 0.8 + 0.3 * t))
			end
		end
		for i = 0, 7 do
			for j = 0, 7 do
				local o = base + i * 9 + j + 1
				if s > 0 then
					b:quad(o, o + 9, o + 10, o + 1)
				else
					b:quad(o, o + 1, o + 10, o + 9)
				end
			end
		end
		plank(half(x)("wood"), V(10, 0.45, 0.4), 0.14, C(43 + s * 5, 8.75, -14.3), BEAM)
		local under = half(x)("boards")
		Rooms.plate(under, math.min(43, 43 + s * 10), math.max(43, 43 + s * 10), -14.2, -0.9, 8.7, false, hex("8A6246"))
		-- pumpkins, a bench, a boot scraper
		half(x)("plain"):blob(
			V(1.7, 1.35, 1.7),
			3,
			C(43 + s * 6.8, 0.6, -10.8),
			hex("D9752B"),
			function(d: Vector3): number
				return 1 - 0.13 * math.abs(cos(math.atan2(d.Z, d.X) * 4)) * (1 - d.Y * d.Y)
			end
		)
		pipe(half(x)("plain"), { V(43 + s * 6.8, 1.15, -10.8), V(43 + s * 6.9, 1.6, -10.7) }, 0.1, 6, hex("5E6B3A"))
	end
	-- round step over the front door
	for i = -4, 4 do
		local a = i / 4 * 1.25
		half(43 + (if i < 0 then -1 else 1))("wood"):blob(
			V(0.5, 1.5, 0.4),
			1,
			C(43, 9.6, -1.2) * A(0, 0, -a) * C(0, 1.6, 0),
			dim(hex("A65238"), 1.1)
		)
	end
end

-- one half of the front door; its hinge is at the outer edge, x = 0 .. s * 2.5
function Outside.door(p: Shape.Pens, s: number)
	local w = p("wood")
	Models.panels(w, 2.48, 8.9, 0.42, C(s * 1.25, 4.5, 0), hex("8E3B32"), { 0.36, 0.64 }, hex("A3493C"))
	Models.knob(p("metal"), V(s * 2.15, 4.2, -0.2), 0.17)
	p("glass"):box(V(1.3, 3.2, 0.1), 0.02, C(s * 1.25, 6.4, -0.22), hex("F2C878"))
	for i = -1, 1 do
		plank(w, V(0.1, 3.2, 0.16), 0.03, C(s * 1.25 + i * 0.4, 6.4, -0.26), dim(BEAM, 1.3))
	end
	-- half a wreath
	for i = 0, 8 do
		local a = -pi / 2 + i / 8 * pi
		p("fluff"):blob(
			V(0.4, 0.34, 0.3),
			1,
			C(s * 2.5 - s * cos(a) * 0.85, 6.6 + sin(a) * 0.85, -0.42),
			if i % 3 == 1 then RED elseif i % 2 == 0 then hex("4F6B3C") else hex("B8702E"),
			Mesh.rough(0.25, 4, i)
		)
	end
end

-- ---------------------------------------------------------------- roofs
-- height of the roof at x; the middle part is steep, the wings lean on it
local function mainRoof(x: number): number
	local u = math.min(math.abs(x - 43) / 19.5, 1)
	return 55 - 18.6 * (1 - (1 - u) ^ 1.6)
end
local function wingRoof(x: number): number
	local d = if x < 43 then 29.5 - x else x - 56.5
	local u = math.clamp(d / 35, 0, 1)
	return 38.2 - 13.6 * (1 - (1 - u) ^ 1.28)
end
Outside.mainRoof, Outside.wingRoof = mainRoof, wingRoof

local Z0, Z1 = -3.4, 31.5
-- a bent sheet from x0 to x1; lift = how far over the roof it lies
local function roof(
	b: Mesh.Builder,
	x0: number,
	x1: number,
	at: (number) -> number,
	lift: number,
	color: (x: number, z: number) -> Color3,
	bump: number,
	up: boolean,
	inset: number?
)
	local nx, nz = 16, 20
	local base = #b.p
	local e = inset or 0
	local left = x0 < x1
	for i = 0, nx do
		for j = 0, nz do
			local x = x0 + (x1 - x0) * i / nx
			local z = Z0 + e + (Z1 - Z0 - 2 * e) * j / nz
			local rim = math.min(i, nx - i, j, nz - j)
			local soft = if bump > 0 and rim == 0 then -lift - 0.12 else 0
			local sag = -0.7 * sin((z - Z0) / (Z1 - Z0) * pi) + 0.25 * sin(x * 0.4 + z * 0.3)
			local q = V(x, at(x) + lift + sag + soft + bump * math.noise(x * 0.3, z * 0.3, 5), z)
			local n = b:vert(q, color(x, z))
			b.u[n] = V2(z / 9, i / nx * 24 / 9)
		end
	end
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local o = base + i * (nz + 1) + j + 1
			if left == up then
				b:quad(o, o + 1, o + nz + 2, o + nz + 1)
			else
				b:quad(o, o + nz + 1, o + nz + 2, o + 1)
			end
		end
	end
end
local SLOPES: { { any } } =
	{ { 43, 23.5, mainRoof }, { 43, 62.5, mainRoof }, { 29.5, -5.4, wingRoof }, { 56.5, 91.4, wingRoof } }

local function chimney(p: Shape.Pens, x: number, z: number, y0: number, y1: number, lean: number)
	local rng = Random.new(math.floor(x))
	local b = p("plaster")
	for row = 0, math.floor((y1 - y0) / 0.95) do
		local y = y0 + row * 0.95
		local off = V(lean * sin(row * 0.32), 0, 0)
		for i = 0, 1 do
			local s = i * 2 - 1
			local tone = hex("8E5548"):Lerp(hex("5E3A38"), rng:NextNumber())
			if row % 2 == 0 then
				b:box(
					V(3.4, 0.88, 1.6),
					0.18,
					C(V(x, y, z + s * 0.85) + off) * A(0, rng:NextNumber(-0.03, 0.03), 0),
					tone
				)
			else
				b:box(
					V(1.6, 0.88, 3.4),
					0.18,
					C(V(x + s * 0.85, y, z) + off) * A(0, rng:NextNumber(-0.03, 0.03), 0),
					tone
				)
			end
		end
	end
	local top = V(x + lean * sin((y1 - y0) / 0.95 * 0.32), y1 + 0.5, z)
	b:box(V(4.2, 0.6, 4.2), 0.2, C(top), hex("6B4A44"))
	for _, s in { -1, 1 } do
		turn(
			p("china"),
			{ 0.6, 0, 0.7, 0.2, 0.55, 0.5, 0.5, 1.6, 0.62, 1.8, 0.5, 1.85, 0.4, 1.6, 0, 1.5 },
			14,
			C(top + V(s * 0.9, 0.2, 0)),
			hex("A85A3C")
		)
	end
	return top
end

-- the triangles under the roofs stay when the front opens
local function gables(p: Shape.Pens)
	local b = p("plaster")
	local function fill(x0: number, x1: number, foot: number, at: (number) -> number)
		local n = 14
		for i = 0, n - 1 do
			local a, c = x0 + (x1 - x0) * i / n, x0 + (x1 - x0) * (i + 1) / n
			local function col(x: number, y: number): Color3
				return dim(PLASTER, 1 - 0.45 * exp(-(at(x) - y) / 1.4))
			end
			local rows = 4
			for r = 0, rows - 1 do
				local function q(x: number, t: number): (Vector3, Color3)
					local y = foot + (math.max(at(x) - 0.2, foot + 0.02) - foot) * t
					return V(x, y, -0.8), col(x, y)
				end
				local p1, c1 = q(a, r / rows)
				local p2, c2 = q(c, r / rows)
				local p3, c3 = q(c, (r + 1) / rows)
				local p4, c4 = q(a, (r + 1) / rows)
				b:quad(b:vert(p1, c1), b:vert(p4, c4), b:vert(p3, c3), b:vert(p2, c2))
			end
		end
	end
	fill(27, 59, 39.2, mainRoof)
	fill(-1.4, 28.2, 25.9, wingRoof)
	fill(57.8, 87.4, 25.9, wingRoof)
	-- timber in them, round windows with a light behind
	local w = p("wood")
	for _, q in
		{
			{ 35, 39.4, 40.4, 49 },
			{ 51, 39.4, 45.6, 49 },
			{ 43, 47.6, 43, 54 },
			{ 8, 26, 11, 29.5 },
			{ 27, 26, 24.6, 35 },
			{ 78, 26, 75, 29.5 },
			{ 59, 26, 61.4, 35 },
			{ 16.6, 26, 17.4, 32.6 },
			{ 69.4, 26, 68.6, 32.6 },
		}
	do
		pipe(
			w,
			{ V(q[1], q[2], -1), V((q[1] + q[3]) / 2 + 0.4, (q[2] + q[4]) / 2, -1.05), V(q[3], q[4], -1) },
			0.38,
			7,
			BEAM,
			5
		)
	end
	for _, q in { { 43, 43.4, 1.9 }, { 21.4, 29.6, 1.25 }, { 64.6, 29.6, 1.25 } } do
		local at = C(q[1], q[2], -1.05) * A(-pi / 2, 0, 0)
		local r = q[3]
		Shape.ring(w, r + 0.2, 0.27, 26, at, dim(BEAM, 1.4))
		turn(p("glow"), { 0, 0.02, r, 0.03, r, 0.05, 0, 0.06 }, 26, at, seen("F2A24E"))
		plank(w, V(0.16, r * 2, 0.2), 0.04, C(q[1], q[2], -1.25), BEAM)
		plank(w, V(r * 2, 0.16, 0.2), 0.04, C(q[1], q[2], -1.25), BEAM)
	end
	-- somebody sits behind the big one: only ears and eyes
	for _, s in { -1, 1 } do
		p("plain"):blob(V(0.5, 0.8, 0.1), 1, C(43 + s * 0.42, 43.3, -1.14) * A(0, 0, -s * 0.2), hex("241820"))
		ball(p("glow"), 0.1, V(43 + s * 0.27, 42.72, -1.24), hex("E9C25C"), 1)
	end
	p("plain"):blob(V(1.5, 1.2, 0.1), 2, C(43, 42.6, -1.13), hex("241820"))
	-- carved boards along the edges of the roofs
	for _, s in SLOPES do
		local path = {}
		local x0, x1, at = s[1] :: number, s[2] :: number, s[3] :: (number) -> number
		for i = 0, 18 do
			local x = x0 + (x1 - x0) * i / 18
			table.insert(path, V(x, at(x) - 0.25 + 0.25 * sin(x * 0.4 + Z0 * 0.3), Z0 + 0.15))
		end
		pipe(w, path, 0.5, 8, dim(BEAM, 1.25), 1)
		for i = 1, 24 do -- teeth
			local x = x0 + (x1 - x0) * i / 25
			w:blob(V(0.5, 1, 0.2), 1, C(x, at(x) - 0.95, Z0 + 0.1), hex("A65238"))
		end
		-- the end curls up
		local last = path[#path]
		local d = if x1 < x0 then -1 else 1
		pipe(w, {
			last,
			last + V(d * 0.9, -0.1, 0),
			last + V(d * 1.7, 0.5, 0),
			last + V(d * 1.5, 1.2, 0),
			last + V(d * 0.9, 1, 0),
		}, function(t: number): number
			return 0.48 - 0.3 * t
		end, 8, dim(BEAM, 1.25), 5)
	end
	-- a weather cock
	local m = p("metal")
	pipe(m, { V(43, 54.4, -1.5), V(43.2, 59.2, -1.5) }, 0.12, 7, IRON)
	pipe(m, { V(41.6, 57, -1.5), V(44.8, 57, -1.5) }, 0.07, 6, IRON)
	m:blob(V(2.2, 1.3, 0.25), 2, C(43.2, 60, -1.5), BRASS)
	m:blob(V(0.8, 0.9, 0.24), 2, C(44.3, 60.9, -1.5), BRASS)
	for i = 0, 2 do
		m:blob(V(0.5, 1.6, 0.2), 1, C(42.2, 60.4, -1.5) * A(0, 0, 0.5 + i * 0.35) * C(0, 0.6, 0), BRASS)
		m:blob(V(0.2, 0.4, 0.2), 1, C(44.1 + i * 0.18, 61.4, -1.5), RED)
	end
end

-- the edges of walls and floors that one sees when the house stands open, like the painted edges of a doll's house
local function edges(p: Shape.Pens)
	local w = p("wood")
	local c, gold = hex("6E3A2A"), hex("D9A24E")
	local function bar(size: Vector3, at: Vector3)
		plank(w, size, 0.12, C(at), c)
		local along = if size.X > size.Y then V(size.X, 0.1, 0.1) else V(0.1, size.Y, 0.1)
		p("metal"):box(along, 0.04, C(at - V(0, 0, 0.32)), gold)
	end
	for _, y in { -0.35, 12.5, 25.5 } do
		bar(V(89.4, 1.05, 0.5), V(43, y, -0.22))
	end
	bar(V(32.6, 1.7, 0.5), V(43, 38.7, -0.22))
	for _, x in { -0.75, 28.5, 57.5, 86.75 } do
		bar(V(1.1, 26.6, 0.48), V(x, 12.6, -0.24))
	end
	for _, x in { 28.2, 57.8 } do
		bar(V(1.9, 13, 0.48), V(x, 32.2, -0.24))
	end
end

-- ---------------------------------------------------------------- trees and garden
type Bough = { { Vector3 } } -- points of a branch, thick first
local function trunk(p: Shape.Pens, tall: number, seed: number, arms: number): ({ Vector3 }, Bough)
	local boughs: Bough = {}
	local rng = Random.new(seed)
	local w = p("wood")
	local bark = hex("4E352B")
	local lean = V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-0.6, 0.6))
	local top = V(0, tall, 0) + lean * 1.6
	pipe(
		w,
		{ V(0, -1, 0), V(0, 0.6, 0), lean * 0.9 + V(0, tall * 0.4, 0), lean * -0.2 + V(0, tall * 0.7, 0), top },
		function(t: number): number
			return (0.09 * tall) * (1 - t * 0.92) + 0.09 * tall * exp(-t * 14)
		end,
		10,
		bark,
		6
	)
	for i = 0, 4 do -- roots
		local a = i * 1.3 + seed
		pipe(w, {
			V(0, 0.9, 0),
			V(cos(a) * tall * 0.09, 0.4, sin(a) * tall * 0.09),
			V(cos(a) * tall * 0.2, -0.4, sin(a) * tall * 0.2),
		}, function(t: number): number
			return tall * 0.05 * (1 - t * 0.7)
		end, 7, bark, 4)
	end
	local tips = { top }
	for i = 0, arms - 1 do
		local a = i / arms * 2 * pi + rng:NextNumber(-0.4, 0.4)
		local from = tall * rng:NextNumber(0.42, 0.72)
		local reach = tall * rng:NextNumber(0.26, 0.42)
		local start = lean * 0.4 + V(0, from, 0)
		local tip = start + V(cos(a) * reach, tall * rng:NextNumber(0.12, 0.34), sin(a) * reach)
		local mid = start:Lerp(tip, 0.5) + V(0, -tall * 0.05, 0)
		pipe(w, { start, mid, tip }, function(t: number): number
			return tall * 0.036 * (1 - t * 0.75)
		end, 7, bark, 5)
		table.insert(tips, tip)
		table.insert(boughs, { start:Lerp(mid, 0.35), mid, tip })
		for q = -1, 1, 2 do -- twigs
			local to = tip + V(cos(a + q * 0.8) * reach * 0.45, tall * 0.1, sin(a + q * 0.8) * reach * 0.45)
			local out = mid:Lerp(tip, 0.6)
			local bent = out:Lerp(to, 0.5) - V(0, tall * 0.03, 0)
			pipe(w, { out, bent, to }, function(t: number): number
				return tall * 0.013 * (1 - t * 0.7)
			end, 5, bark, 4)
			table.insert(tips, to)
			table.insert(boughs, { out, bent, to })
			for o = -1, 1, 2 do -- and the thin ones that only show in winter
				local b = a + q * 0.8 + o * rng:NextNumber(0.5, 1.2)
				local root = out:Lerp(to, if o < 0 then 0.35 else 0.7) - V(0, tall * 0.02, 0)
				local ends = root + V(cos(b) * reach * 0.34, tall * rng:NextNumber(0.06, 0.13), sin(b) * reach * 0.34)
				local dip = root:Lerp(ends, 0.55) - V(0, tall * 0.02, 0)
				pipe(w, { root, dip, ends }, function(t: number): number
					return tall * 0.007 * (1 - t * 0.7)
				end, 4, bark, 3)
				table.insert(boughs, { root, dip, ends })
			end
		end
	end
	return tips, boughs
end
local TREES = 3
local treeTips: { { Vector3 } } = {}
local treeBoughs: { Bough } = {}
local function treeWood(i: number): (Shape.Pens) -> ()
	return function(p)
		treeTips[i], treeBoughs[i] = trunk(p, 17, i * 5 + 1, 5 + i)
	end
end
-- a crown of clumps, each covered with painted leaves
local function treeLeaves(i: number): (Shape.Pens) -> ()
	return function(p)
		local rng = Random.new(i * 9)
		local tones = { hex("FFFFFF"), hex("FFD9A0"), hex("FFB98A"), hex("F2E0A0") }
		for k, tip in treeTips[i] do
			if k == 1 or k % 2 == 0 or k > 12 then
				local r = rng:NextNumber(5, 8)
				p("leaves"):blob(
					V(r, r * 0.78, r),
					3,
					C(tip + V(0, r * 0.12, 0)),
					tones[(k + i) % 4 + 1],
					Mesh.rough(0.22, 2.6, k * 3 + i)
				)
			end
		end
	end
end
-- snow lies along every branch, thicker where the branch is thick
local function treeSnow(i: number): (Shape.Pens) -> ()
	return function(p)
		local rng = Random.new(i * 9)
		local b = p("snow")
		for k, bough in treeBoughs[i] do
			local thick = (k - 1) % 7 == 0 -- a branch, then twice a twig with its two thin ones
			local up = if thick then 0.36 else 0.13
			local line = {}
			for n, q in bough do
				line[n] = q + V(0, up * (1 - (n - 1) * 0.22), 0)
			end
			local r = if thick then 0.46 else 0.2
			pipe(b, line, function(t: number): number
				return r * (1 - t * 0.55) * (1 + 0.22 * sin(t * 17 + k)) * math.min(1, t * 6 + 0.25)
			end, 6, WHITE, 6)
			local fork = rng:NextNumber(0.55, 1.15) * (if thick then 1.4 else 0.8)
			b:blob(
				V(fork * 1.5, fork * 0.62, fork * 1.3),
				1,
				C(bough[1] + V(0, up + 0.05, 0)),
				WHITE,
				Mesh.rough(0.14, 2, k)
			)
		end
	end
end
local function fir(white: boolean): (Shape.Pens) -> ()
	return function(p)
		if not white then
			pipe(p("wood"), { V(0, -1, 0), V(0.2, 9, 0), V(0, 19, 0) }, function(t: number): number
				return 0.9 * (1 - t) + 0.08
			end, 8, hex("4E352B"), 4)
		end
		for i = 0, 5 do -- skirts with ragged hems
			local t = i / 5
			local y, r = 3 + t * 13.4, 5.6 * (1 - t) ^ 0.9 + 0.9
			local h = 4.6 - t * 1.4
			local rings: { { Vector3 } } = {}
			for _, s in { { r, 0 }, { r * 0.62, h * 0.42 }, { 0.12, h } } do
				local ring: { Vector3 } = {}
				for k = 1, 22 do
					local a = -k / 22 * 2 * pi
					local jag = if s[2] == 0 then (if k % 2 == 0 then 1.1 else 0.84) else 1
					table.insert(
						ring,
						V(
							cos(a) * s[1] * jag,
							y + s[2] - (if s[2] == 0 and k % 2 == 0 then 0.7 else 0) + (if white then 0.22 else 0),
							sin(a) * s[1] * jag
						)
					)
				end
				table.insert(rings, ring)
			end
			if white then -- only the upper half carries snow
				table.remove(rings, 1)
				for k, q in rings[1] do
					rings[1][k] = V(q.X * 1.22, q.Y - h * 0.16 - (if k % 2 == 0 then 0.55 else 0), q.Z * 1.22)
				end
				p("snow"):loft(rings, WHITE)
			else
				p("fluff"):loft(rings, { hex("1F4038"), hex("2F5E4C"), hex("4A7E62") })
			end
		end
	end
end

-- how high the garden is: level round the house, hills further out
local function ground(x: number, z: number): number
	local d = math.max(0, math.max(math.abs(x - 43) - 58, math.max(-z - 44, z - 44)))
	return -1.6
		+ (d * 0.05) ^ 1.7 * (1.4 + math.noise(x * 0.02, z * 0.02, 3) * 2)
		+ math.noise(x * 0.06, z * 0.06, 8) * 0.5 * math.min(1, (math.abs(x - 43) / 60 + math.abs(z) / 60))
end
Outside.ground = ground

local function strip(
	b: Mesh.Builder,
	x0: number,
	x1: number,
	lift: number,
	bump: number,
	color: (number, number) -> Color3,
	nx: number
)
	local nz = 56
	local base = #b.p
	for i = 0, nx do
		for j = 0, nz do
			local x = x0 + (x1 - x0) * i / nx
			local z = -130 + 290 * j / nz
			local y = ground(x, z) + lift + bump * (0.5 + math.noise(x * 0.09, z * 0.09, 2))
			b:vert(V(x, y, z), color(x, z))
		end
	end
	for i = 0, nx - 1 do
		for j = 0, nz - 1 do
			local o = base + i * (nz + 1) + j + 1
			b:quad(o, o + 1, o + nz + 2, o + nz + 1)
		end
	end
end
-- darker close to the walls and where one walks
local function earth(x: number, z: number): Color3
	local out = math.max(math.max(-1 - x, x - 87), math.max(-z - 1, z - 30))
	local k = 1 - 0.5 * exp(-math.max(out, 0) / 3)
	local path = if z < -13 then exp(-((x - 43 - 5 * sin(z * 0.06)) / 3.4) ^ 2) else 0
	return dim(WHITE, (0.86 + 0.2 * math.noise(x * 0.05, z * 0.05)) * k * (1 - path * 0.45))
end

-- ---------------------------------------------------------------- hills and sky
local function hills(b: Mesh.Builder, far: number, high: number, seed: number, low: Color3, top: Color3)
	local n = 90
	local base = #b.p
	for i = 0, n do
		local a = i / n * 2 * pi
		local h = high
			* (
				0.55
				+ 0.5 * math.noise(cos(a) * 3 + seed, sin(a) * 3, seed)
				+ 0.28 * math.noise(cos(a) * 9, sin(a) * 9 + seed, seed)
			)
		local x, z = 43 + cos(a) * far, 14 + sin(a) * far
		b:vert(V(x, -12, z), low)
		b:vert(V(x, math.max(h, 2) * 0.55, z), low:Lerp(top, 0.5))
		b:vert(V(x, math.max(h, 3), z), top)
	end
	for i = 0, n - 1 do
		local o = base + i * 3
		for r = 1, 2 do
			b:quad(o + r, o + r + 1, o + r + 4, o + r + 3) -- seen from inside
			b:quad(o + r, o + r + 3, o + r + 4, o + r + 1)
		end
	end
end
local SKY = {
	{ seen("EBAE66"), seen("CB7C4C"), seen("8C4E54"), seen("4E3853"), seen("282039") },
	{ seen("9FB8D0"), seen("6886AC"), seen("3E5A86"), seen("253A66"), seen("141F41") },
}
local function skyColor(season: number, t: number): Color3
	local list = SKY[season]
	local q = math.clamp(t, 0, 0.999) * (#list - 1)
	local i = math.floor(q)
	return list[i + 1]:Lerp(list[i + 2], q - i)
end
-- which: 1 autumn, 2 winter, 3 both side by side
local function sky(which: number): (Shape.Pens) -> ()
	return function(p)
		local b = p("glow")
		local R = 430
		local nu, nv = 48, 14
		local base = #b.p
		for j = 0, nv do
			for i = 0, nu do
				local a, e = i / nu * 2 * pi, -0.12 + j / nv * (pi / 2 + 0.12)
				local d = V(cos(a) * cos(e), sin(e), sin(a) * cos(e))
				local t = math.clamp(d.Y, 0, 1) ^ 0.62
				local cloud = math.max(0, math.noise(d.X * 3, d.Y * 14, d.Z * 3)) * 0.35 * (1 - t)
				local one, two = skyColor(1, t - cloud * 0.3), skyColor(2, t - cloud * 0.3)
				local m = if which == 1 then 0 elseif which == 2 then 1 else math.clamp(0.5 + d.X * 0.9, 0, 1)
				b:vert(V(43, 0, 14) + d * R, one:Lerp(two, m * m * (3 - 2 * m)))
			end
		end
		for j = 0, nv - 1 do
			for i = 0, nu - 1 do
				local o = base + j * (nu + 1) + i + 1
				b:quad(o, o + 1, o + nu + 2, o + nu + 1)
			end
		end
	end
end
local function stars(p: Shape.Pens)
	local rng = Random.new(77)
	for _ = 1, 190 do
		local a, e = rng:NextNumber(0, 2 * pi), rng:NextNumber(0.22, 1.4)
		local d = V(cos(a) * cos(e), sin(e), sin(a) * cos(e))
		local r = rng:NextNumber(0.35, 1.1)
		p("glow"):blob(V(r, r, r), 0, C(V(43, 0, 14) + d * 405), seen("DCE4EE"))
	end
end
-- a moon with a sleeping face
local function moon(p: Shape.Pens)
	local at = CFrame.lookAt(V(168, 150, 330), V(43, 20, -84))
	p("glow"):blob(V(62, 62, 6), 3, at, seen("C3CDD8"))
	for i, q in { { 12, 16, 7 }, { -14, 19, 5 }, { 11, -20, 6 }, { -9, -21, 4 }, { 0, 24, 3 } } do
		p("glow"):blob(
			V(q[3], q[3] * 0.9, 1),
			2,
			at * C(q[1], q[2], -3.2),
			seen(if i % 2 == 0 then "AEBBCA" else "BAC5D1")
		)
	end
	-- it sleeps
	local line, blush = seen("5E6F8C"), seen("D9B4B8")
	for _, s in { -1, 1 } do
		pipe(p("glow"), {
			at * V(s * 6, 5, -3.6),
			at * V(s * 9.5, 2.6, -3.6),
			at * V(s * 13.5, 2.8, -3.5),
			at * V(s * 16.5, 5.4, -3.3),
		}, 0.75, 7, line, 5)
		for i = 0, 2 do
			local x = 9 + i * 3.4
			pipe(p("glow"), { at * V(s * x, 2.7, -3.6), at * V(s * (x + 1.2), -0.2, -3.6) }, 0.4, 6, line)
		end
		p("glow"):blob(V(8, 5.4, 0.8), 2, at * C(s * 15.5, -5, -3.1), blush)
	end
	pipe(p("glow"), { at * V(-5, -8, -3.7), at * V(0, -10.4, -3.7), at * V(5, -8, -3.7) }, 0.75, 7, line, 6)
end

-- clouds cut out of paper, one behind the other
local function clouds(p: Shape.Pens, which: number, side: number)
	local rng = Random.new(60 + which)
	local top, low = seen(if which == 1 then "E2A07E" else "C2D0DE"), seen(if which == 1 then "A8606A" else "7E98B8")
	for i = 1, 11 do
		local a = pi * 0.12 + (i - 1) / 10 * pi * 0.76 + rng:NextNumber(-0.05, 0.05)
		local e = rng:NextNumber(0.1, 0.44)
		local at = V(43, 0, 14) + V(cos(a) * cos(e), sin(e), sin(a) * cos(e)) * (398 - i % 3 * 7)
		local cf = CFrame.lookAt(at, V(43, 20, -60))
		local w = rng:NextNumber(26, 52)
		for k = 0, if (at.X > 43) == (side > 0) then 6 else -1 do
			local x = (k - 3) / 3 * w
			local h = w * 0.36 * (1 - (x / w / 1.15) ^ 2) * rng:NextNumber(0.75, 1.25) + 2
			local b = p("glow")
			local first = #b.p + 1
			b:blob(V(w * 0.62, h * 1.5, 1.2), 2, cf * C(x, h * 0.32, k % 2), top, function(d)
				return if d.Y < -0.12 then 0.55 else 1
			end)
			for q = first, #b.p do
				b.c[q] = low:Lerp(top, math.clamp((cf:Inverse() * b.p[q]).Y / (w * 0.42) + 0.15, 0, 1))
			end
		end
	end
end

-- ---------------------------------------------------------------- all of it
type Spot = { x: number, z: number, kind: number, size: number, yaw: number }
local function plan(): { Spot }
	local list: { Spot } = {}
	local rng = Random.new(21)
	for _, q in
		{
			{ 101, 8, 1, 2.1 },
			{ -18, 14, 2, 1.7 },
			{ 112, -26, 3, 1.4 },
			{ -30, -20, 4, 1.25 },
			{ 122, 22, 4, 1.5 },
			{ -40, 24, 1, 1.5 },
		}
	do
		table.insert(list, { x = q[1], z = q[2], kind = q[3], size = q[4], yaw = q[1] })
	end
	for i = 1, 46 do
		local a = i / 46 * 2 * pi + rng:NextNumber(-0.05, 0.05)
		local r = rng:NextNumber(92, 150)
		local x, z = 43 + cos(a) * r * 1.15, 10 + sin(a) * r * 0.95
		if z > -70 or math.abs(x - 43) > 70 then
			table.insert(list, {
				x = x,
				z = z,
				kind = if i % 3 == 0 then i % 9 // 3 + 1 else 4,
				size = rng:NextNumber(0.9, 1.7),
				yaw = rng:NextNumber(0, 6),
			})
		end
	end
	return list
end

local function garden(p: Shape.Pens)
	-- a crooked fence with a gate
	local w = p("wood")
	local rng = Random.new(8)
	for i = -26, 26 do
		local x = 43 + i * 2.1
		if math.abs(i) > 2 then
			local z = -33 + 2 * sin(i * 0.4)
			local y = ground(x, z)
			local h = rng:NextNumber(3, 3.9)
			local lean = A(rng:NextNumber(-0.08, 0.08), 0, rng:NextNumber(-0.09, 0.09))
			plank(
				w,
				V(0.9, h, 0.24),
				0.08,
				C(x, y + h / 2 - 0.2, z) * lean,
				dim(hex("B39A7C"), rng:NextNumber(0.7, 1.05))
			)
			w:blob(V(0.85, 0.9, 0.24), 1, C(x, y + h / 2 - 0.2, z) * lean * C(0, h / 2, 0), hex("B39A7C"))
			if i % 1 == 0 and i < 26 and i ~= -3 then
				local x2 = x + 2.1
				local z2 = -33 + 2 * sin((i + 1) * 0.4)
				for _, q in { 0.9, 2.3 } do
					pipe(
						w,
						{ V(x, y + q, z + 0.2), V(x2, ground(x2, z2) + q + 0.08 * sin(i * 3), z2 + 0.2) },
						0.13,
						5,
						hex("8E785E")
					)
				end
			end
		end
	end
	-- stones on the path
	for i = 0, 15 do
		local z = -17.5 - i * 1.9
		local x = 43 + 5 * sin(z * 0.06) - 5 * sin(-17.5 * 0.06) + rng:NextNumber(-0.9, 0.9)
		p("plaster"):blob(
			V(rng:NextNumber(2.2, 3.2), 0.6, rng:NextNumber(1.5, 2.1)),
			2,
			C(x, ground(x, z) + 0.1, z) * A(0, rng:NextNumber(-0.6, 0.6), 0),
			STONE:Lerp(hex("B8A494"), rng:NextNumber())
		)
	end
	-- two lamp posts, a letter box
	for _, s in { -1, 1 } do
		local x = 43 + s * 5.4
		local at = C(x, ground(x, -33), -33) * A(0, 0, s * 0.05)
		turn(
			p("metal"),
			{ 0.5, 0, 0.5, 0.3, 0.2, 0.7, 0.16, 4, 0.3, 4.3, 0.14, 4.6, 0.13, 7.2, 0.4, 7.4, 0.55, 7.6 },
			12,
			at,
			IRON
		)
		turn(p("glow"), { 0.42, 7.7, 0.62, 8.8, 0, 8.9 }, 6, at, seen("FFC070"))
		turn(p("metal"), { 0.8, 8.85, 0.2, 9.6, 0.08, 9.8, 0.1, 10.1, 0, 10.2 }, 6, at, IRON)
	end
	plank(w, V(0.4, 3.6, 0.4), 0.1, C(34.6, 0.1, -34) * A(0, 0, 0.08), BEAM)
	w:box(V(1.6, 1.3, 2.2), 0.3, C(34.45, 2.4, -34) * A(0, 0, 0.08), hex("A65238"))
	-- a well, a wood pile, a wheelbarrow of pumpkins
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		for r = 0, 2 do
			p("plaster"):box(
				V(1.35, 0.8, 0.9),
				0.2,
				C(12 + cos(a + r * 0.26) * 2.5, -1.2 + r * 0.8, -22 + sin(a + r * 0.26) * 2.5)
					* A(0, -a - r * 0.26 + pi / 2, 0),
				STONE:Lerp(hex("6B5148"), rng:NextNumber())
			)
		end
	end
	for _, s in { -1, 1 } do
		plank(w, V(0.4, 6, 0.4), 0.1, C(12 + s * 2.6, 2.6, -22), BEAM)
		plank(p("wood"), V(3.7, 0.2, 3.4), 0.06, C(12 + s * 1.5, 6.2, -22) * A(0, 0, -s * 0.62), hex("6E3A46"))
	end
	turn(w, { 0, -2.5, 0.25, -2.5, 0.25, 2.5, 0, 2.5 }, 10, C(12, 4.6, -22) * A(0, 0, pi / 2), hex("8E785E"))
	for r = 0, 2 do
		for i = 0, 5 - r do
			turn(
				w,
				{ 0, -1.6, 0.44, -1.58, 0.44, 1.58, 0, 1.6 },
				9,
				C(68 + i * 0.92 + r * 0.46, -1.1 + r * 0.8, -5) * A(pi / 2, 0, 0),
				dim(hex("A8764A"), 0.8 + 0.1 * ((i + r) % 3))
			)
		end
	end
end

-- what only autumn has, on the left; what only winter has, on the right
local function autumnThings(p: Shape.Pens)
	local rng = Random.new(31)
	local function heap(x: number, z: number, r: number)
		p("leaves"):blob(V(r * 2, r * 0.9, r * 1.8), 3, C(x, ground(x, z), z), WHITE, Mesh.rough(0.12, 2.4, x))
	end
	heap(24, -17, 4)
	heap(1, -14, 2.8)
	heap(60, -24, 3)
	pipe(p("wood"), { V(20.4, -1.4, -19), V(21.6, 5.4, -14.6) }, 0.13, 6, hex("B08A5A"))
	for i = -4, 4 do
		pipe(
			p("metal"),
			{ V(21.6 + i * 0.28, 5.4 + i * 0.05, -14.6), V(21.7 + i * 0.4, 6.6 + i * 0.05, -14) },
			0.05,
			5,
			IRON
		)
	end
	for i, q in { { 33, -15.4, 1.2 }, { 31, -14.2, 0.8 }, { 17, -24, 1 }, { 5, -26, 1.5 }, { 53.5, -15.6, 1 } } do
		p("plain"):blob(
			V(q[3] * 2, q[3] * 1.5, q[3] * 2),
			3,
			C(q[1], ground(q[1], q[2]) + q[3] * 0.6, q[2]),
			if i % 2 == 0 then hex("E2A23E") else hex("D9752B"),
			function(d: Vector3): number
				return 1 - 0.13 * math.abs(cos(math.atan2(d.Z, d.X) * 4)) * (1 - d.Y * d.Y)
			end
		)
	end
	-- a scarecrow with a friendly face
	local at = C(-9, ground(-9, -20), -20) * A(0, 0.3, 0.06)
	plank(p("wood"), V(0.4, 8, 0.4), 0.1, at * C(0, 4, 0), BEAM)
	plank(p("wood"), V(6, 0.34, 0.34), 0.1, at * C(0, 5.6, 0), BEAM)
	turn(p("cloth"), { 1.5, 2.4, 1.1, 4, 1, 5.6, 0.5, 6.2, 0, 6.3 }, 16, at, hex("7A4A5E"))
	for _, s in { -1, 1 } do
		pipe(p("cloth"), { at * V(s * 0.6, 5.7, 0), at * V(s * 2.6, 5.5, 0) }, 0.45, 9, hex("7A4A5E"))
		for i = 0, 4 do
			pipe(
				p("fluff"),
				{ at * V(s * 2.6, 5.5, 0), at * V(s * 3.3, 5.1 + i * 0.2, (i - 2) * 0.2) },
				0.05,
				4,
				hex("E2BC62")
			)
		end
		ball(p("plain"), 0.14, at * V(s * 0.36, 7.3, -0.86), hex("2A2028"), 1)
	end
	p("cloth"):blob(V(1.9, 1.9, 1.8), 3, at * C(0, 7.1, 0), hex("E2C58A"))
	turn(
		p("cloth"),
		{ 1.9, 7.7, 1.8, 7.85, 0.9, 7.95, 0.7, 9, 0.3, 9.6, 0, 9.7 },
		18,
		at * A(0, 0, 0.08),
		hex("6B4A34")
	)
	for _ = 1, 70 do -- leaves blown on the roofs and the porch
		local s = SLOPES[rng:NextInteger(1, 4)]
		local x = (s[1] :: number) + ((s[2] :: number) - (s[1] :: number)) * rng:NextNumber(0.15, 0.95)
		local z = rng:NextNumber(Z0 + 1, 26)
		p("leaves"):blob(
			V(rng:NextNumber(1, 2.6), 0.3, rng:NextNumber(1, 2.4)),
			1,
			C(x, (s[3] :: (number) -> number)(x) - 0.45, z) * A(0, 0, if x < 43 then 0.5 else -0.5),
			WHITE
		)
	end
end
local function snowRoofs(n: number): (Shape.Pens) -> ()
	return function(p)
		local s = SLOPES[n]
		roof(p("snow"), s[1], s[2], s[3], 0.62, function(x: number): Color3
			return dim(WHITE, 0.94 + 0.06 * sin(x))
		end, 0.5, true, 0.2)
	end
end
local function icicles(n: number): (Shape.Pens) -> ()
	return function(p)
		local rng = Random.new(5 + n)
		local s = SLOPES[n]
		for _ = 1, 26 do
			local x = (s[1] :: number) + ((s[2] :: number) - (s[1] :: number)) * rng:NextNumber(0.05, 0.98)
			local h = rng:NextNumber(0.7, 2.6)
			turn(
				p("china"),
				{ 0, -h, 0.05, -h * 0.7, 0.13, -h * 0.2, 0.16, 0, 0, 0.1 },
				7,
				C(x, (s[3] :: (number) -> number)(x) - 0.75, Z0 - 0.05),
				hex("CFE6F6")
			)
		end
	end
end
local PILES = {
	{ -4, -3.5, 5 },
	{ 20, -3, 4.5 },
	{ 30, -4, 3.4 },
	{ 58, -3.6, 4 },
	{ 74, -3, 5 },
	{ 90, -2.4, 6 },
	{ 70, -32, 5 },
	{ 100, -36, 7 },
	{ -10, -34, 6 },
}
-- the seasons blow through the open house at the end and lie there: which = 1 leaves, 2 snow
local function drifts(which: number, x0: number, x1: number): (Shape.Pens) -> ()
	return function(p)
		local rng = Random.new(x0 * 3 + which)
		local kind = if which == 1 then "leaves" else "snow"
		for _, id in House.rooms do
			local k = House.cells[id]
			local a, b = math.max(k.x0, x0), math.min(k.x1, x1)
			if b - a > 4 then
				for i = 0, math.floor((b - a) / 3.4) do -- along the back wall and along the open front
					local x = math.min(a + 1.4 + i * 3.4 + rng:NextNumber(-0.8, 0.8), b - 1)
					local back = i % 2 == 0
					local r = rng:NextNumber(1.1, 2.3)
					p(kind):blob(
						V(r * 2, rng:NextNumber(0.5, 1.3), r * 1.1),
						2,
						C(x, k.y, if back then k.z1 - 0.7 else rng:NextNumber(0.8, 3)),
						WHITE,
						Mesh.rough(0.12, 2.2, x + k.y)
					)
				end
				for _ = 1, 26 do -- and loose on the floor
					local q = V(rng:NextNumber(a + 0.5, b - 0.5), k.y + 0.1, rng:NextNumber(0.4, k.z1 - 0.8))
					local s = rng:NextNumber(0.25, 0.5)
					p("fluff"):blob(
						if which == 1 then V(s, 0.06, s * 0.8) else V(s * 1.4, 0.1, s * 1.2),
						0,
						C(q) * A(0, rng:NextNumber(0, 6), 0),
						if which == 2 then WHITE elseif rng:NextNumber() < 0.5 then hex("D9762B") else hex("B8452E")
					)
				end
			end
		end
	end
end
local function piles(from: number, to: number): (Shape.Pens) -> ()
	return function(p)
		for _, q in PILES do
			if q[1] >= from and q[1] < to then
				p("snow"):blob(
					V(q[3] * 2.4, q[3] * 0.62, q[3] * 1.3),
					3,
					C(q[1], ground(q[1], q[2]), q[2]),
					WHITE,
					Mesh.rough(0.08, 1.6, q[1])
				)
			end
		end
	end
end
local function winterThings(p: Shape.Pens)
	-- a snowman with one red scarf, a sledge, drifts, tracks
	local at = C(62, ground(62, -21), -21) * A(0, 0.25, 0.03)
	for i, q in { { 0, 1.5, 1.9 }, { 0, 4, 1.4 }, { 0, 6, 1 } } do
		p("snow"):blob(V(q[3] * 2, q[3] * 1.85, q[3] * 2), 3, at * C(0, q[2], 0), WHITE, Mesh.rough(0.04, 2, i))
	end
	pipe(p("cloth"), {
		at * V(-0.85, 5.1, 0),
		at * V(0, 5, -0.95),
		at * V(0.85, 5.1, 0),
		at * V(0, 5.15, 0.9),
		at * V(-0.85, 5.1, 0),
	}, 0.24, 8, hex("C8303A"), 6)
	Shape.curtain(p("drape"), 0.75, 2.4, at * C(0.5, 5.1, -1.1) * A(0.2, 0, 0.1), hex("C8303A"), 2)
	turn(p("plain"), { 0.17, 0, 0.1, 0.6, 0, 1.1 }, 8, at * C(0, 5.95, -0.9) * A(-pi / 2, 0, 0), hex("E07A2E"))
	for _, s in { -1, 1 } do
		ball(p("plain"), 0.13, at * V(s * 0.36, 6.35, -0.88), hex("1F1A24"), 1)
		pipe(
			p("wood"),
			{ at * V(s * 1.2, 4.2, 0), at * V(s * 2.4, 5, -0.2), at * V(s * 3, 5.8, -0.1) },
			0.08,
			5,
			BEAM,
			3
		)
		-- the sledge
		pipe(
			p("wood"),
			{ V(76 + s * 0.8, -0.2, -20.6), V(76 + s * 0.8, -0.9, -19.8), V(76 + s * 0.8, -0.95, -16.4) },
			0.12,
			6,
			RED,
			4
		)
	end
	for i = 0, 3 do
		pipe(
			p("cloth"),
			{ at * V(0, 3.4 + i * 0.4, -1.36), at * V(0.01, 3.42 + i * 0.4, -1.4) },
			0.13,
			7,
			hex("1F1A24")
		)
	end
	turn(p("cloth"), { 1.4, 6.85, 1.4, 7, 0.9, 7.05, 0.86, 8.3, 0, 8.35 }, 18, at, hex("2A2632"))
	turn(p("cloth"), { 0.94, 7.06, 0.93, 7.4, 0.88, 7.42 }, 18, at, hex("C8303A"))
	for i = 0, 5 do
		plank(p("wood"), V(2, 0.12, 0.44), 0.05, C(76, -0.42, -20 + i * 0.62), hex("C08A52"))
	end
	-- white caps on the fence
	for i = -26, 26 do
		if i > 2 then
			local x, z = 43 + i * 2.1, -33 + 2 * sin(i * 0.4)
			p("snow"):blob(V(1.15, 0.55, 0.6), 1, C(x, ground(x, z) + 3.65, z), WHITE)
		end
	end
end

function Outside.build(still: Instance, origin: Vector3, tick: () -> ()): { Change }
	local changes: { Change } = {}
	local at = C(origin)
	local left = 0
	local function job(fn: () -> ())
		left += 1
		task.spawn(function()
			local ok, err = pcall(fn)
			if not ok then
				warn("[Outside] " .. tostring(err))
			end
			left -= 1
			tick()
		end)
	end
	local function season(parts: { MeshPart }, which: number, x: number, how: string, deep: number?)
		for _, p in parts do
			table.insert(changes, {
				part = p,
				season = which,
				x = x,
				how = how,
				cf = p.CFrame,
				size = p.Size,
				deep = deep or 1.4,
				clear = p.Transparency,
			})
		end
	end
	local function make(draw: (Shape.Pens) -> (), warp: boolean?): { MeshPart }
		local pens = Shape.pens()
		draw(pens)
		local parts = Shape.parts(pens, if warp then Rooms.warp else nil)
		Shape.put(parts, still, at)
		return parts
	end
	-- roofs, gables, side walls
	job(function()
		make(function(p)
			local tone = hex("8A4452")
			for _, s in SLOPES do
				roof(p("shingle"), s[1], s[2], s[3], 0, function(x: number, z: number): Color3
					return dim(tone:Lerp(hex("5E3A50"), 0.5 + math.noise(x * 0.12, z * 0.12)), 0.95)
				end, 0, true)
				roof(p("boards"), s[1], s[2], s[3], -0.5, function(): Color3
					return hex("4A3024")
				end, 0, false)
			end
			gables(p)
			edges(p)
			chimney(p, 15, 17, 30, 44, 0.7)
			chimney(p, 72, 21, 30, 42, -0.6)
			for _, s in { { -0.9, 1 }, { 86.9, -1 } } do
				local f = Rooms.face("x", s[2], s[1], -1, 30.5, {}, function()
					return p
				end)
				Rooms.surface(f, "plaster", -1.5, 25.8, 0, PLASTER, 2)
				for _, z in { 0, 10, 20, 30 } do
					plank(p("wood"), V(0.6, 27, 1), 0.16, C(s[1] - s[2] * 0.2, 12, z), BEAM)
				end
			end
			-- ivy climbs up the left corner and the porch side
			local rng = Random.new(2)
			for i = 1, 230 do
				local t = rng:NextNumber()
				local x = -1.6 + rng:NextNumber(0, 5.5) * (1 - t * 0.8)
				local q = V(x, t * 27 - 1, -1.25 - rng:NextNumber(0, 0.5))
				p("fluff"):blob(
					V(0.9, 0.2, 0.75),
					0,
					C(q) * A(rng:NextNumber(-1.2, 0), rng:NextNumber(0, 6), rng:NextNumber(-0.6, 0.6)),
					if i % 4 == 0 then hex("A8442F") elseif i % 3 == 0 then hex("6E7A3A") else hex("3F6B43")
				)
			end
		end)
	end)
	job(function()
		make(garden)
	end)
	-- the ground: leaves everywhere, and the snow over it in strips that come up one after the other
	for i = 0, 7 do
		job(function()
			make(function(p)
				strip(p("leaves"), -117 + i * 40, -77 + i * 40, 0, 0, earth, 12)
			end)
		end)
	end
	local cut = { -117, -87, -57, -27, -7, 7, 14, 19, 24, 29, 34, 39, 44, 49, 54, 59, 66, 77, 97, 127, 160, 203 }
	for i = 1, #cut - 1 do
		job(function()
			local x0, x1 = cut[i], cut[i + 1]
			season(
				make(function(p)
					strip(p("snow"), x0, x1, 0.2, 0.62, function(x: number, z: number): Color3
						local out = math.max(math.max(-1 - x, x - 87), math.max(-z - 1, z - 30))
						return dim(WHITE, 1 - 0.3 * exp(-math.max(out, 0) / 3))
					end, math.ceil((x1 - x0) / 3.4))
				end),
				2,
				(x0 + x1) / 2,
				"ground",
				0.9
			)
		end)
	end
	-- what the wind blew in under the front door
	for which = 1, 2 do
		job(function()
			season(
				make(function(p)
					local rng = Random.new(8)
					for _ = 1, 34 do
						local z = rng:NextNumber() ^ 2 * 6
						local s = rng:NextNumber(0.28, 0.5)
						p("fluff"):blob(
							if which == 1 then V(s, 0.05, s * 0.75) else V(s * 1.7, 0.09, s * 1.5),
							0,
							C(43 + rng:NextNumber(-1, 1) * (2 + z * 0.5), 0.07, 0.3 + z) * A(0, rng:NextNumber(0, 6), 0),
							if which == 2 then WHITE elseif rng:NextNumber() < 0.5 then hex("D9762B") else hex("A8442F")
						)
					end
				end),
				which,
				if which == 1 then 20 else 66,
				"fade"
			)
		end)
	end
	job(function()
		season(make(autumnThings), 1, 20, "grow")
	end)
	for n, q in SLOPES do
		local mid = ((q[1] :: number) + (q[2] :: number)) / 2
		job(function()
			season(make(snowRoofs(n)), 2, mid, "rise", 1.6)
			season(make(icicles(n)), 2, mid, "fade")
		end)
	end
	-- where both seasons lie next to each other the snow has a ragged edge
	job(function()
		season(
			make(function(p)
				local b = p("snow")
				local nx, nz = 60, 80
				local base = #b.p
				for i = 0, nx do
					for j = 0, nz do
						local x, z = 2 + 100 * i / nx, -110 + 150 * j / nz
						local edge = (x - 41) / 11 + math.noise(x * 0.11, z * 0.11, 5) * 1.5
						local on = 1 / (1 + exp(-edge * 2.4))
						local y = ground(x, z) + 0.21 + 0.62 * (0.5 + math.noise(x * 0.09, z * 0.09, 2))
						b:vert(V(x, y - (1 - on) * 1, z), WHITE)
					end
				end
				for i = 0, nx - 1 do
					for j = 0, nz - 1 do
						local o = base + i * (nz + 1) + j + 1
						b:quad(o, o + 1, o + nz + 2, o + nz + 1)
					end
				end
			end),
			8,
			43,
			"rise",
			1.2
		)
	end)
	job(function()
		season(make(winterThings), 2, 74, "rise", 9)
	end)
	for _, q in { { -20, 25, 2 }, { 25, 50, 36 }, { 50, 120, 72 } } do
		job(function()
			season(make(piles(q[1], q[2])), 2, q[3], "rise", 3)
		end)
	end
	for _, q in { { 6, -1, 28.4, 12 }, { 6, 28.6, 43, 34 }, { 7, 43, 57.4, 52 }, { 7, 57.6, 87, 74 } } do
		job(function()
			season(make(drifts(q[1] - 5, q[2], q[3])), q[1], q[4], "rise", 1.6)
		end)
	end
	-- trees
	local spots = plan()
	for kind = 1, TREES + 1 do
		job(function()
			local wood, leaves, snow
			if kind <= TREES then
				wood = Shape.keep("tree" .. kind, treeWood(kind), { low = 0.8, high = 1.1 })
				leaves = Shape.keep(
					"leaves" .. kind,
					treeLeaves(kind),
					{ low = 0.55, high = 1.15, under = 0.3, grain = 0.06, tint = hex("5A2440") }
				)
				snow = Shape.keep("snow" .. kind, treeSnow(kind), { low = 0.9, high = 1 })
			else
				wood = Shape.keep("fir", fir(false), { low = 0.75, high = 1.1 })
				leaves = {}
				snow = Shape.keep("fir snow", fir(true), { low = 0.9, high = 1 })
			end
			for _, s in spots do
				if s.kind == kind then
					local foot = at * C(s.x, ground(s.x, s.z) - 0.2, s.z) * A(0, s.yaw, 0)
					local function put(parts: { MeshPart }): { MeshPart }
						local out = {}
						for _, template in parts do
							local p = Mesh.place(template, foot, still, s.size)
							table.insert(out, p)
						end
						return out
					end
					put(wood)
					season(put(leaves), 1, s.x, "grow")
					season(put(snow), 2, s.x, "grow")
				end
			end
		end)
	end
	-- hills like cut paper, and a sky for each season and one for both
	for which = 1, 2 do
		for _, side in { -1, 1 } do
			job(function()
				season(
					make(function(p)
						clouds(p, which, side)
					end),
					which,
					43 + side * 40,
					"fade"
				)
			end)
		end
		job(function()
			local parts = make(function(p)
				local b = p("plain")
				if which == 1 then
					hills(b, 210, 34, 3, hex("8A3F2E"), hex("C46A38"))
					hills(b, 270, 62, 8, hex("7A3548"), hex("A34E48"))
					hills(b, 335, 96, 13, hex("6A3558"), hex("8E4A60"))
				else
					hills(b, 208, 34.6, 3, hex("7FA0C8"), hex("DCE9F6"))
					hills(b, 268, 62.6, 8, hex("5F82B4"), hex("B9D0EA"))
					hills(b, 333, 96.6, 13, hex("4A6AA2"), hex("93B0DA"))
				end
			end)
			for _, p in parts do
				p.CastShadow = false
			end
			season(parts, which, 43, "fade")
		end)
	end
	for which = 1, 3 do
		job(function()
			season(make(sky(which)), 2 + which, 43, "sky")
		end)
	end
	job(function()
		season(
			make(function(p)
				stars(p)
				moon(p)
			end),
			2,
			43,
			"fade"
		)
	end)
	while left > 0 do
		task.wait()
	end
	return changes
end

return Outside
