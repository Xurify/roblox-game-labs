--!strict
--!native
--[[ Hall: Lou's workshop (plc_04). What you remember: it is a big wooden ship that lies upside down on its walls. You drive in
under the ribs, evening light comes in through high windows, and two gates lead out again.
Everything is in the world as the bus stands: bus in the middle, floor at -1.5, front to -Z. Right of the bus are the parts,
Lou's counter and the stove; left of it the long bench under the windows. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Pane = require(Places.Kit.Pane)

local Hall = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, noise = math.pi, math.sin, math.cos, math.noise
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local F = -1.5 -- the floor
Hall.X0, Hall.X1, Hall.Z0, Hall.Z1 = -34, 42, -66, 44
Hall.EAVE, Hall.RIDGE, Hall.MID = 25.5, 44, 4
Hall.GATE_WIDE, Hall.GATE_HIGH = 28, 26
-- the middle of the ways out (the calm one is left) and of the way in
Hall.EASY, Hall.PAY, Hall.IN = v3(-15.5, F, Hall.Z0), v3(15.5, F, Hall.Z0), v3(0, F, Hall.Z1)
local X0, X1, Z0, Z1 = Hall.X0, Hall.X1, Hall.Z0, Hall.Z1

local PINE, RIB, CREAM, TEAL = c(208, 162, 116), c(146, 98, 70), c(232, 212, 176), c(78, 126, 126)
local CORAL, BRASS, IRON, GOLD = c(200, 88, 66), c(226, 168, 84), c(58, 66, 74), c(226, 166, 70)
Hall.COLOURS =
	{ pine = PINE, rib = RIB, cream = CREAM, teal = TEAL, coral = CORAL, brass = BRASS, iron = IRON, gold = GOLD }

-- the line of the hull: t = 0 at the wall, 1 at the keel
local function hull(side: number, t: number): (number, number)
	local wall = if side < 0 then X0 else X1
	return wall + (Hall.MID - wall) * t ^ 1.2, Hall.EAVE + (Hall.RIDGE - Hall.EAVE) * (1 - (1 - t) ^ 2.1)
end
Hall.hull = hull
-- from where to where a wall across the hall goes at the height y
local function across(y: number): (number, number)
	if y <= Hall.EAVE then
		return X0, X1
	end
	local t = 1 - (1 - math.min((y - Hall.EAVE) / (Hall.RIDGE - Hall.EAVE), 1)) ^ (1 / 2.1)
	local a = hull(-1, t)
	local d = hull(1, t)
	return a, d
end

function Hall.roof(s: Set)
	local ribs = {}
	for i = 0, 10 do
		ribs[i + 1] = Z0 + i * 11
	end
	local N = 13
	s:put("wood", function(b)
		for _, z in ribs do
			for _, e in { -1, 1 } do
				-- a post with a stone foot, the rib in short pieces, a knee
				local wall = if e < 0 then X0 else X1
				b:box(v3(1.5, Hall.EAVE - F + 1, 1.3), 0.16, cf(wall - e * 0.4, (Hall.EAVE + F) / 2, z), RIB)
				for j = 0, 8 do
					local ax, ay = hull(e, j / 9)
					local dx, dy = hull(e, (j + 1) / 9)
					local a, d = v3(ax - e * 0.5, ay, z), v3(dx - e * (if j == 8 then 0 else 0.5), dy, z)
					b:box(
						v3(1, 1.9 - j * 0.08, (a - d).Magnitude + 0.5),
						0.12,
						CFrame.lookAt((a + d) / 2, d) * cf(0, -0.5, 0),
						vary(RIB, 0.94 + hash(j, z) * 0.14)
					)
				end
				b:tube(
					Mesh.curve(
						{ v3(wall - e * 0.6, 17.5, z), v3(wall - e * 2.4, 22.4, z), v3(wall - e * 6.4, 27, z) },
						4
					),
					0.55,
					6,
					vary(RIB, 1.1)
				)
			end
		end
		-- the keel, inside and out
		b:box(v3(1.4, 1.6, Z1 - Z0 + 3), 0.2, cf(Hall.MID, Hall.RIDGE - 0.6, (Z0 + Z1) / 2), RIB)
		b:box(v3(1.8, 3.4, Z1 - Z0 + 9), 0.3, cf(Hall.MID, Hall.RIDGE + 1.6, (Z0 + Z1) / 2), c(120, 74, 62))
		-- strakes: long planks that lie over each other like on a boat
		for _, e in { -1, 1 } do
			for j = 0, N - 1 do
				local t0, t1 = j / N, (j + 1) / N
				local ax, ay = hull(e, t0)
				local dx, dy = hull(e, t1)
				local a, d = v3(ax, ay, 0), v3(dx, dy, 0)
				local up = (d - a).Unit
				local out = v3(up.Y, -up.X, 0) * e
				local wide = (d - a).Magnitude + 0.35
				local glass = j == 6 or j == 7
				local z = Z0 - 1
				local k = 0
				while z < Z1 + 1 do
					k += 1
					local long = math.min(if glass then 11 else 13 + hash(j * 3 + k, e) * 12, Z1 + 1 - z)
					-- every second field of the row under the keel is glass
					if not (glass and k % 2 == 0) then
						local mid = (a + d) / 2 + v3(0, 0, z + long / 2)
						local frame = CFrame.fromMatrix(mid, up, out)
						b:box(
							v3(wide, 0.22, long - 0.06),
							0.03,
							frame * cf(0, 0.1, 0) * ang(0, 0, -0.05),
							vary(PINE, 0.82 + hash(j + k * 5, e * 3) * 0.24)
						)
						-- the painted outside: coral, a cream line, teal below
						b:box(
							v3(wide, 0.2, long + 0.02),
							0.03,
							frame * cf(0, 0.42, 0) * ang(0, 0, -0.06),
							vary(if j < 4 then TEAL elseif j == 4 then CREAM else CORAL, 0.86 + hash(j, k) * 0.2)
						)
					else
						local mid = (a + d) / 2 + v3(0, 0, z + long / 2)
						local frame = CFrame.fromMatrix(mid, up, out)
						for _, x in { -0.33, 0, 0.33 } do
							b:box(v3(wide, 0.3, 0.24), 0.04, frame * cf(0, 0.2, x * long), CREAM)
						end
						b:box(v3(0.26, 0.4, long), 0.04, frame * cf(-wide / 2, 0.2, 0), CREAM)
						b:box(v3(0.26, 0.4, long), 0.04, frame * cf(wide / 2, 0.2, 0), CREAM)
					end
					z += long
				end
			end
		end
	end, nil, { low = 0.86, high = 1.04, under = 0.1, grain = 0.06 })
end

-- boards on both sides of a wall
local function boards(
	s: Set,
	at: CFrame,
	y1: number,
	edge: (number) -> (number, number),
	holes: { House.Hole },
	inn: Color3,
	out: Color3
)
	s:put("wood", function(b)
		House.clap(b, at, 0, y1, edge, holes, inn, 1.25)
	end, nil, { low = 0.86, high = 1.03, under = 0.12, grain = 0.05 })
	s:put("wood", function(b)
		local back = {}
		for i, h in holes do
			back[i] = { -h[2], -h[1], h[3], h[4] }
		end
		House.clap(b, at * cf(0, 0, -0.7) * ang(0, pi, 0), 0, y1, function(y)
			local a, d = edge(y)
			return -d, -a
		end, back, out, 1.7)
	end, nil, { low = 0.84, high = 1.03, under = 0.14, grain = 0.05 })
end

-- a window in a wall: frame, bars, a sill; the evening stands behind it
local function window(s: Set, at: CFrame, w: number, h: number, nx: number, ny: number)
	s:put("wood", function(b)
		for _, e in { -1, 1 } do
			b:box(v3(0.7, h + 0.9, 1.1), 0.12, at * cf(e * w / 2, 0, -0.3), CREAM)
			-- the corners are cut: it looks like an arch
			b:extrude(
				{ v2(0, 0), v2(0, -w * 0.24), v2(-e * w * 0.24, 0) },
				0.5,
				0.05,
				at * cf(e * w / 2, h / 2, -0.3),
				CREAM
			)
		end
		b:box(v3(w + 1.2, 0.7, 1.2), 0.12, at * cf(0, h / 2 + 0.1, -0.3), CREAM)
		b:box(v3(w + 1.6, 0.4, 2), 0.12, at * cf(0, -h / 2 - 0.1, 0.1), CREAM)
		for i = 1, nx - 1 do
			b:box(v3(0.26, h, 0.34), 0.04, at * cf(-w / 2 + w * i / nx, 0, -0.35), CREAM)
		end
		for j = 1, ny - 1 do
			b:box(v3(w, 0.22, 0.34), 0.04, at * cf(0, -h / 2 + h * j / ny, -0.35), CREAM)
		end
	end)
	s:put("glass", function(b)
		b:box(v3(w, h, 0.05), 0.01, at * cf(0, 0, -0.4), c(250, 226, 196))
	end)
end

function Hall.walls(s: Set)
	local G = Hall.GATE_WIDE / 2
	local long = Z1 - Z0
	-- left: a wall of windows, low boards below
	local left = cf(X0, F, (Z0 + Z1) / 2) * ang(0, pi / 2, 0)
	local right = cf(X1, F, (Z0 + Z1) / 2) * ang(0, -pi / 2, 0)
	local lights: { House.Hole }, high: { House.Hole } = {}, {}
	for i = 0, 9 do
		local x = -long / 2 + 5.5 + i * 11
		table.insert(lights, { x - 4, x + 4, 5.4, 22.4 })
		table.insert(high, { x - 3.6, x + 3.6, 17.4, 23.4 })
	end
	local function full(): (number, number)
		return -long / 2, long / 2
	end
	boards(s, left, Hall.EAVE - F, full, lights, CREAM, TEAL)
	boards(s, right, Hall.EAVE - F, full, high, CREAM, TEAL)
	for i = 0, 9 do
		local x = -long / 2 + 5.5 + i * 11
		window(s, left * cf(x, 13.9, 0), 8, 17, 3, 5)
		window(s, right * cf(x, 20.4, 0), 7.2, 6, 3, 2)
	end
	-- a band of teal boards along the foot of the walls, with a rail
	s:put("wood", function(b)
		for _, w in { left, right } do
			for i = 0, 54 do
				b:box(
					v3(1.94, 4.4, 0.24),
					0.04,
					w * cf(-long / 2 + 1 + i * 2, 2.2, 0.4),
					vary(TEAL, 0.84 + hash(i, w.X) * 0.24)
				)
			end
			b:box(v3(long, 0.5, 0.7), 0.12, w * cf(0, 4.5, 0.5), CREAM)
			b:box(v3(long, 0.6, 0.6), 0.12, w * cf(0, 0.3, 0.5), RIB)
		end
	end)
	-- the two ends
	local front = cf(0, F, Z0)
	local back = cf(0, F, Z1) * ang(0, pi, 0)
	local top = Hall.RIDGE - F - 1.6
	local E, P = Hall.EASY.X, Hall.PAY.X
	boards(s, front, top, function(y)
		return across(y + F)
	end, { { E - G, E + G, 0, 26 }, { P - G, P + G, 0, 26 } }, CREAM, TEAL)
	boards(s, back, top, function(y)
		local a, d = across(y + F)
		return -d, -a
	end, { { -G, G, 0, 26 }, { -5 - Hall.MID, 5 - Hall.MID, 31, 38 } }, CREAM, TEAL)
	-- frames of the gates: thick posts and a beam with braces in the corners. They leave 28 x 26 free
	s:put("wood", function(b)
		for _, q in { { E, Z0 }, { P, Z0 }, { 0, Z1 } } do
			for _, side in { -0.5, 0.5 } do
				local z = q[2] - 0.35 + side * 1.5
				for _, e in { -1, 1 } do
					b:box(v3(1.4, 27, 0.7), 0.14, cf(q[1] + e * (G + 0.72), F + 13.4, z), RIB)
				end
				b:box(v3(G * 2 + 3.2, 1.5, 0.8), 0.16, cf(q[1], F + 26.8, z), RIB)
			end
		end
	end)
	-- the round window over the way in
	s:put("wood", function(b)
		local ring = {}
		for i = 0, 28 do
			local a = i / 28 * 2 * pi
			ring[i + 1] = v3(Hall.MID + cos(a) * 4, F + 34.5 + sin(a) * 3.4, Z1 - 0.4)
		end
		b:tube(ring, 0.6, 7, CREAM)
		for i = 0, 3 do
			local a = i / 4 * pi
			b:tube({
				v3(Hall.MID + cos(a) * 4, F + 34.5 + sin(a) * 3.4, Z1 - 0.4),
				v3(Hall.MID - cos(a) * 4, F + 34.5 - sin(a) * 3.4, Z1 - 0.4),
			}, 0.16, 5, CREAM)
		end
	end)
end

function Hall.floor(s: Set)
	s:put("boards", function(b)
		-- wide planks across the hall, each with its own tone
		for j = 0, 54 do
			local z = Z0 + 1 + j * 2
			local x = X0
			local k = 0
			while x < X1 do
				k += 1
				local l = math.min(10 + hash(j, k) * 12, X1 - x)
				local t = hash(j * 3, k * 7)
				local ids = {}
				for i, q in { v2(0.04, -0.97), v2(l - 0.04, -0.97), v2(l - 0.04, 0.97), v2(0.04, 0.97) } do
					ids[i] = b:vert(v3(x + q.X, F, z + q.Y), vary(c(186, 138, 98), 0.84 + t * 0.26))
				end
				Carve.face(b, ids[1], ids[2], ids[3], ids[4], Vector3.yAxis)
				x += l
			end
		end
		b:box(v3(X1 - X0, 0.4, Z1 - Z0), 0.01, cf((X0 + X1) / 2, F - 0.24, (Z0 + Z1) / 2), c(84, 58, 48))
	end, nil, { low = 1, high = 1, under = 0, grain = 0.07 })
	-- painted on the planks: two ways out, worn where the tyres roll
	s:put("plain", function(b)
		for _, to in { Hall.EASY.X, Hall.PAY.X } do
			for _, e in { -10.4, 10.4 } do
				local n = 26
				for i = 0, n - 1 do
					if i % 3 == 2 then
						continue
					end
					local function at(t: number): Vector3
						local w = t * t * (3 - 2 * t)
						return v3(to * w + e, F + 0.03, -25 - 41 * t)
					end
					local a, d = at(i / n), at((i + 1) / n)
					-- where the two inner lines cross each other there is only one
					if math.abs(a.X) < 9 and a.Z > -52 and (a.X - e) * e < 0 then
						continue
					end
					b:box(
						v3(0.55, 0.04, (a - d).Magnitude * 1.02),
						0.01,
						CFrame.lookAt((a + d) / 2, d),
						vary(GOLD, 0.76 + hash(i, e) * 0.24)
					)
				end
			end
		end
		-- where the bus stands: a frame, so that you see where to stop
		for _, e in { -1, 1 } do
			for i = 0, 8 do
				b:box(
					v3(0.5, 0.04, 4),
					0.01,
					cf(e * 10.4, F + 0.03, -22 + i * 5.6),
					vary(GOLD, 0.78 + hash(i, e) * 0.2)
				)
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.14 })
end

-- a tyre lying or standing
local function tyre(b: B, at: CFrame, r: number, wide: number)
	local ring: { Vector2 } = {
		v2(r * 0.62, -wide / 2),
		v2(r * 0.94, -wide / 2),
		v2(r, -wide * 0.3),
		v2(r, wide * 0.3),
		v2(r * 0.94, wide / 2),
		v2(r * 0.62, wide / 2),
		v2(r * 0.56, 0),
		v2(r * 0.62, -wide / 2),
	}
	b:lathe(ring, 22, at, c(66, 62, 70))
	for i = 0, 15 do
		local a = i / 16 * 2 * pi
		b:box(v3(0.1, wide * 0.8, r * 0.16), 0.02, at * ang(0, -a, 0) * cf(r, 0, 0), c(52, 48, 56))
	end
end
Hall.tyre = tyre

function Hall.things(s: Set)
	-- ------------------------------------------------ left: the long bench under the windows, a boat on trestles
	s:put("wood", function(b)
		b:box(v3(5, 0.5, 46), 0.12, cf(X0 + 4, F + 3.6, -22), c(190, 136, 90))
		for i = 0, 6 do
			for _, x in { 2, 6 } do
				b:box(v3(0.6, 3.5, 0.6), 0.1, cf(X0 + x, F + 1.75, -43 + i * 7), RIB)
			end
		end
		b:box(v3(4.2, 0.3, 44), 0.06, cf(X0 + 4, F + 1, -22), vary(RIB, 1.2))
		for i = 0, 10 do
			-- drawers and boxes below
			local w = 2.4 + hash(i, 2) * 1.2
			b:box(
				v3(3.4, 1.6 + hash(i, 3) * 0.6, w),
				0.12,
				cf(X0 + 4, F + 2.1, -42 + i * 4),
				vary(({ CORAL, TEAL, GOLD, c(150, 160, 110) })[1 + i % 4], 0.8)
			)
		end
		-- trestles
		for _, z in { 9, 25 } do
			for _, e in { -1, 1 } do
				for _, k in { -1, 1 } do
					b:box(
						v3(0.4, 4.4, 0.4),
						0.06,
						cf(-23 + e * 2.4, F + 2, z + k * 0.9) * ang(k * 0.2, 0, e * 0.2),
						RIB
					)
				end
			end
			b:box(v3(6.6, 0.6, 0.6), 0.1, cf(-23, F + 4.1, z), RIB)
		end
	end)
	-- the boat: half of it is painted already
	s:put("wood", function(b)
		local rows: { { number } }, inner: { { number } } = {}, {}
		local n, m = 14, 10
		for j = 0, n do
			local t = j / n * 2 - 1
			local w = 3.7 * (1 - math.abs(t) ^ 2.6) + 0.12
			local rise = 1.1 * t * t
			rows[j], inner[j] = {}, {}
			for i = 0, m do
				local a = pi + i / m * pi
				local p = v3(-23 + cos(a) * w, F + 7.4 + rise + sin(a) * 2.9 * (1 - t * t * 0.3), 17 + t * 12)
				local wet = p.Z < 15 + sin(p.Y * 3) * 0.5
				rows[j][i] = b:vert(
					p,
					vary(
						if i == 0 or i == m then CREAM elseif wet then CORAL else c(206, 168, 126),
						0.92 + hash(i, 3) * 0.12
					)
				)
				inner[j][i] = b:vert(p + v3(-cos(a) * 0.2, 0.2, 0), vary(PINE, 0.8))
			end
		end
		for j = 0, n - 1 do
			for i = 0, m - 1 do
				local a = pi + (i + 0.5) / m * pi
				local out = v3(cos(a), sin(a), 0)
				Carve.face(b, rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i], out)
				Carve.face(b, inner[j][i], inner[j][i + 1], inner[j + 1][i + 1], inner[j + 1][i], -out)
			end
		end
		for _, z in { 11, 17, 23 } do
			b:box(v3(5.6, 0.3, 1.2), 0.06, cf(-23, F + 6.9, z), PINE)
		end
	end)
	-- tools on the wall between the windows, tins on the bench, plants on the sills
	s:put("plain", function(b)
		for i = 0, 21 do
			local z = -43.5 + i * 2.05
			local t = hash(i, 8)
			local col = ({ CORAL, GOLD, TEAL, CREAM, c(150, 160, 110), c(120, 100, 140) })[1 + i % 6]
			local r, h = 0.5 + t * 0.3, 1 + hash(i, 9) * 0.8
			local at = cf(X0 + 3 + hash(i, 1) * 2.4, F + 3.85, z)
			if i % 4 == 3 then
				-- a pot with a plant that hangs over the edge
				b:lathe({ v2(0.5, 0), v2(0.75, 1), v2(0.85, 1), v2(0.85, 1.25), v2(0, 1.25) }, 11, at, c(206, 120, 82))
			else
				b:lathe({ v2(r, 0), v2(r, h), v2(r * 1.06, h), v2(r * 1.06, h + 0.12), v2(0, h + 0.12) }, 12, at, col)
				if i % 4 == 1 then
					for k = -1, 1 do
						b:tube({ at * v3(k * 0.1, h, 0), at * v3(k * 0.5, h + 1.8, k * 0.2) }, 0.07, 4, c(190, 136, 90))
						b:box(
							v3(0.36, 0.7, 0.16),
							0.04,
							at * cf(k * 0.55, h + 2, k * 0.2),
							if k == 0 then CORAL else CREAM
						)
					end
				end
			end
		end
	end)
	s:put("leaf", function(b)
		for i = 0, 21 do
			if i % 4 == 3 then
				local at = cf(X0 + 3 + hash(i, 1) * 2.4, F + 5.4, -43.5 + i * 2.05)
				b:blob(v3(2.4, 2, 2.4), 1, at, vary(c(110, 146, 84), 0.9 + hash(i, 2) * 0.2), Mesh.rough(0.3, 2.4, i))
			end
		end
		-- baskets of green that hang between the ribs on the right
		for i, z in { -22, 0, 22 } do
			local at = cf(X1 - 2.4, F + 16, z)
			b:blob(v3(3.4, 2.4, 3.4), 2, at, c(110, 146, 84), Mesh.rough(0.24, 2.4, i))
			for k = 0, 6 do
				local a = k / 7 * 2 * pi
				local o = v3(cos(a) * 1.4, 0, sin(a) * 1.4)
				b:tube(
					Mesh.curve(
						{ at * o, at * (o * 1.3 - v3(0, 1.8, 0)), at * (o * 1.1 - v3(0, 3.4 + hash(k, i) * 2, 0)) },
						3
					),
					0.17,
					4,
					vary(c(132, 160, 92), 0.8 + hash(k, 3) * 0.3)
				)
			end
		end
	end)
	-- ------------------------------------------------ right: rails where the parts hang
	s:put("wood", function(b)
		for i = 0, 5 do
			local z = -27.5 + i * 11
			-- a panel of pale boards in each bay, so that a part stands out
			for k = 0, 4 do
				b:box(
					v3(0.3, 11.4, 1.86),
					0.05,
					cf(X1 - 0.8, F + 10.4, z - 3.8 + k * 1.9),
					vary(c(214, 176, 128), 0.88 + hash(i, k) * 0.18)
				)
			end
			b:box(v3(0.7, 0.6, 10), 0.12, cf(X1 - 0.95, F + 16.2, z), RIB)
			b:box(v3(0.7, 0.6, 10), 0.12, cf(X1 - 0.95, F + 4.8, z), RIB)
		end
	end)
	s:put("metal", function(b)
		for i = 0, 5 do
			local z = -27.5 + i * 11
			-- a lamp on a bent arm over each bay
			b:tube(
				Mesh.curve({ v3(X1 - 1, F + 16.6, z), v3(X1 - 2.6, F + 17.6, z), v3(X1 - 4.4, F + 16.4, z) }, 4),
				0.13,
				5,
				BRASS
			)
			b:lathe(
				{ v2(1.2, -1), v2(0.7, -0.3), v2(0.3, 0), v2(0, 0.1) },
				12,
				cf(X1 - 4.5, F + 16.3, z) * ang(0, 0, -0.34),
				TEAL
			)
		end
	end)
	s:put("glow", function(b)
		for i = 0, 5 do
			b:blob(v3(1.5, 0.5, 1.5), 1, cf(X1 - 4.8, F + 15.3, -27.5 + i * 11), c(255, 214, 146))
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	for i = 0, 5 do
		s:lamp(v3(X1 - 5, F + 14.4, -27.5 + i * 11), 13, House.WARM, 0.75)
	end
	-- ------------------------------------------------ Lou's counter: one long board, drawers, a till
	s:put("wood", function(b)
		b:box(v3(3.6, 0.5, 14), 0.16, cf(30, F + 3.7, -39), c(200, 146, 96))
		b:box(v3(2.6, 3.4, 13), 0.14, cf(30.2, F + 1.8, -39), vary(TEAL, 1.05))
		for i = 0, 3 do
			b:box(v3(0.24, 2.5, 2.7), 0.08, cf(28.8, F + 1.8, -44 + i * 3.3), vary(TEAL, 0.86))
			b:blob(Vector3.one * 0.34, 1, cf(28.6, F + 2.4, -44 + i * 3.3), BRASS)
		end
		-- a small roof with a striped cloth over it
		for _, z in { -45.6, -32.4 } do
			b:box(v3(0.44, 9.4, 0.44), 0.1, cf(28.8, F + 4.7, z), CREAM)
			b:box(v3(0.44, 11, 0.44), 0.1, cf(33.6, F + 5.5, z), CREAM)
		end
	end)
	s:put("soft", function(b)
		for i = 0, 11 do
			local z = -45.7 + (i + 0.5) * 13.4 / 12
			local col = if i % 2 == 0 then CORAL else CREAM
			b:box(v3(6.6, 0.18, 13.4 / 12), 0.03, cf(31, F + 10.4, z) * ang(0, 0, 0.3), col)
			b:lathe({ v2(0.56, 0), v2(0.56, 0.12), v2(0, 0.12) }, 10, cf(27.86, F + 9, z) * ang(0, 0, pi / 2), col)
		end
	end)
	-- shelves behind him, full of jars and boxes
	s:put("wood", function(b)
		for j = 0, 3 do
			b:box(v3(1.9, 0.3, 16), 0.06, cf(X1 - 1.8, F + 4.6 + j * 2.9, -39), c(180, 126, 86))
		end
		for _, z in { -47, -39, -31 } do
			b:box(v3(1.9, 12, 0.4), 0.06, cf(X1 - 1.8, F + 9, z), vary(RIB, 1.1))
		end
	end)
	s:put("plain", function(b)
		for j = 0, 3 do
			local z = -46.2
			local k = 0
			while z < -32 do
				k += 1
				local t = hash(k, j)
				local col = ({ CORAL, GOLD, TEAL, CREAM, c(150, 160, 110), c(120, 100, 140), c(206, 150, 120) })[1 + math.floor(
					t * 6.99
				)]
				local at = cf(X1 - 1.9, F + 4.75 + j * 2.9, z)
				if k % 3 == 0 then
					b:box(v3(1.3, 0.9 + t * 0.8, 1.3), 0.08, at * cf(0, 0.45 + t * 0.4, 0), vary(col, 0.9))
					z += 1.7
				else
					b:lathe({
						v2(0.42, 0),
						v2(0.46, 0.9 + t * 0.6),
						v2(0.3, 1.1 + t * 0.6),
						v2(0.34, 1.3 + t * 0.6),
						v2(0, 1.3 + t * 0.6),
					}, 9, at, col)
					z += 1.05
				end
			end
		end
	end)
	-- ------------------------------------------------ the warm corner: stove, two old chairs, a rug, a kettle
	local W = v3(24, F, 21)
	s:put("soft", function(b)
		for i, r in { 7.4, 6.6, 5.2, 4.2, 2.4 } do
			b:lathe(
				{ v2(r, 0), v2(r, 0.05 + i * 0.03), v2(0, 0.05 + i * 0.03) },
				30,
				cf(W),
				({ CORAL, CREAM, TEAL, GOLD, CREAM })[i]
			)
		end
		for i, q in { { -3.6, 1.6, -0.7, c(150, 98, 118) }, { 1.6, -4.4, 0.5, c(104, 138, 108) } } do
			local at = cf(W + v3(q[1] :: number, 0, q[2] :: number))
				* ang(0, (q[3] :: number) + (if i == 1 then -pi / 2 else pi), 0)
			local col = q[4] :: Color3
			Carve.cushion(b, v3(4, 1.3, 3.6), at * cf(0, 1.6, 0), col, 4, 16)
			Carve.cushion(b, v3(4.2, 4.6, 1.2), at * cf(0, 3.4, -1.6) * ang(-0.16, 0, 0), vary(col, 0.94), 4, 16)
			for _, e in { -1, 1 } do
				Carve.cushion(b, v3(1, 2.4, 3.6), at * cf(e * 2.1, 2, 0), vary(col, 1.06), 4, 14)
			end
			Carve.cushion(
				b,
				v3(2, 1.8, 0.7),
				at * cf(0.4, 3.1, -0.8) * ang(-0.3, 0, 0.2),
				if i == 1 then GOLD else CORAL,
				4,
				14
			)
		end
	end)
	s:put("metal", function(b)
		local at = cf(W + v3(4.6, 0, 3.6))
		b:lathe({
			v2(1.5, 0.9),
			v2(1.8, 1),
			v2(1.9, 1.4),
			v2(1.7, 2),
			v2(1.7, 4.4),
			v2(1.95, 4.7),
			v2(1.95, 5),
			v2(0.9, 5.4),
			v2(0.55, 5.5),
			v2(0.55, 24),
			v2(0, 24),
		}, 16, at, IRON)
		for i = 0, 2 do
			local a = i / 3 * 2 * pi
			b:tube({ at * v3(cos(a) * 1.4, 1.1, sin(a) * 1.4), at * v3(cos(a) * 1.8, 0, sin(a) * 1.8) }, 0.2, 5, IRON)
		end
		for _, y in { 9, 15 } do
			b:lathe({ v2(0.7, y), v2(0.7, y + 0.4) }, 12, at, BRASS)
		end
	end)
	s:put("glow", function(b)
		-- the fire behind the little door
		local at = cf(W + v3(4.6, 0, 3.6)) * ang(0, -2.5, 0)
		Pane.lit(b, at * cf(0, 3, 1.76), 1.7, 1.5, { warm = c(255, 170, 80) })
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	s:put("wood", function(b)
		local t = cf(W + v3(-0.4, 0, -1))
		b:lathe({ v2(1.7, 1.9), v2(1.8, 2), v2(1.8, 2.2), v2(0, 2.2) }, 18, t, c(196, 140, 92))
		b:lathe({ v2(0.9, 0), v2(0.4, 0.3), v2(0.3, 1.9) }, 10, t, RIB)
	end)
	s:put("plain", function(b)
		-- mugs, a plate with something that was a cake
		for i, q in { { -0.8, 0.3 }, { 0.5, 0.8 }, { 0.6, -0.7 } } do
			local at = cf(W + v3(-0.4 + q[1], 2.2, -1 + q[2]))
			b:lathe(
				{ v2(0.24, 0), v2(0.28, 0.5), v2(0.22, 0.5), v2(0.2, 0.36), v2(0, 0.36) },
				10,
				at,
				({ CORAL, CREAM, TEAL })[i]
			)
		end
		b:lathe({ v2(0.4, 0), v2(0.6, 0.08), v2(0, 0.06) }, 14, cf(W + v3(-0.9, 2.2, -1.7)), CREAM)
		b:blob(v3(0.5, 0.4, 0.4), 1, cf(W + v3(-0.9, 2.4, -1.7)), c(190, 122, 72))
	end)
	s:lamp(W + v3(3, 3, 2), 13, c(255, 120, 50), 0.8)
	-- ------------------------------------------------ tyres with room for a cat, a ladder, barrels, a clock
	s:put("plain", function(b)
		for i = 0, 2 do
			tyre(b, cf(20 + hash(i, 1) * 0.5, F + 0.8 + i * 1.6, 37 + hash(i, 2) * 0.5), 3, 1.6)
		end
		tyre(b, cf(25, F + 3, 40.6) * ang(1.32, 0, 0), 3, 1.6)
		for i, q in { { 15.4, 40.4, CORAL }, { 15.8, 36.8, TEAL } } do
			b:lathe({
				v2(1.4, 0),
				v2(1.6, 0.4),
				v2(1.6, 1.4),
				v2(1.5, 1.5),
				v2(1.6, 1.6),
				v2(1.6, 3),
				v2(1.4, 3.6),
				v2(0, 3.6),
			}, 16, cf(q[1] :: number, F, q[2] :: number), vary(q[3] :: Color3, 0.86 + i * 0.04))
		end
	end)
	-- the clock on the front wall, right of the gates
	local C = cf(36, F + 19.5, Z0 + 0.6)
	s:put("wood", function(b)
		b:lathe({ v2(3.2, 0), v2(3.4, 0.4), v2(3, 0.8), v2(2.8, 0.5), v2(0, 0.5) }, 30, C * ang(pi / 2, 0, 0), {
			RIB,
			RIB,
			BRASS,
			c(248, 234, 204),
			c(248, 234, 204),
		})
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			b:box(
				v3(0.18, if i % 3 == 0 then 0.6 else 0.34, 0.1),
				0.02,
				C * cf(sin(a) * 2.35, cos(a) * 2.35, 0.55) * ang(0, 0, -a),
				IRON
			)
		end
		-- a cork board below it: here hang the photographs
		b:box(v3(10.4, 8, 0.4), 0.12, cf(36, F + 10.4, Z0 + 0.7), CREAM)
		b:box(v3(9.6, 7.2, 0.3), 0.06, cf(36, F + 10.4, Z0 + 0.86), c(190, 140, 96))
	end)
	-- ------------------------------------------------ the round stand for the thing under the sheet
	s:put("wood", function(b)
		b:lathe({ v2(4.8, 0), v2(4.8, 0.8), v2(4.4, 1), v2(0, 1) }, 26, cf(35, F, -56), c(150, 104, 76))
		b:lathe({ v2(4.9, 0.3), v2(4.9, 0.6) }, 26, cf(35, F, -56), BRASS)
	end)
	-- strings of flags from rib to rib
	s:put("soft", function(b)
		for k, z in { -44, -11, 22 } do
			local a, d = v3(X0 + 1.4, 21, z), v3(X1 - 1.4, 21, z)
			local n = 30
			local function at(t: number): Vector3
				return a:Lerp(d, t) + v3(0, -5.4 * 4 * t * (1 - t) + 5.4, 0)
			end
			local path = {}
			for i = 0, 24 do
				path[i + 1] = at(i / 24)
			end
			b:tube(path, 0.06, 4, CREAM)
			for i = 0, n - 1 do
				local p, q = at((i + 0.1) / n), at((i + 0.9) / n)
				local tip = (p + q) / 2 - v3(0, 2, 0) + v3(0, 0, (hash(i, k) - 0.5) * 0.5)
				local col = ({ CORAL, CREAM, TEAL, GOLD })[1 + (i + k) % 4]
				local i1, i2, i3 = b:vert(p, col), b:vert(q, col), b:vert(tip, vary(col, 0.9))
				b:tri(i1, i2, i3)
				b:tri(i1, i3, i2)
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.03 })
end

-- what is outside in front of both ends: lanterns and barrels at the way in
function Hall.outside(s: Set)
	for _, e in { -1, 1 } do
		local p = v3(e * 17, F + 15, Z1 + 1.4)
		s:put("metal", function(b)
			b:tube(Mesh.curve({ p + v3(0, 1, -1.8), p + v3(0, 2.6, 0), p + v3(0, 1.6, 1.4) }, 4), 0.16, 5, IRON)
			b:lathe({ v2(1.2, 0), v2(1, 0.3), v2(0.3, 1), v2(0, 1.6) }, 10, cf(p + v3(0, 0, 1.4)), IRON)
		end)
		s:put("glow", function(b)
			b:lathe({ v2(0, -2), v2(0.7, -1.9), v2(0.95, 0) }, 10, cf(p + v3(0, 0, 1.4)), c(255, 206, 128))
		end, nil, { low = 1, high = 1, under = 0, grain = 0 })
		s:lamp(p + v3(0, -1, 2), 16, House.WARM, 0.6)
	end
end

function Hall.carve(s: Set)
	Hall.floor(s)
	Hall.walls(s)
	Hall.roof(s)
	Hall.things(s)
	Hall.outside(s)
	-- the lamps in the middle of the hall: their light is painted on floor, bench and ribs
	for _, q in Hall.LAMPS do
		s:lamp(q - v3(0, 3, 0), 26, House.WARM, 0.55)
	end
end
Hall.LAMPS = { v3(-21, 17, -38), v3(-21, 17, -6), v3(-21, 17, 26), v3(25, 18, -22), v3(25, 18, 6), v3(24, 18, 32) }

-- one half of a gate: hinge at the origin, 13.9 wide along +x, 25.8 high
function Hall.leaf(b: B, col: Color3, right: boolean)
	local w, h = Hall.GATE_WIDE / 2 - 0.1, Hall.GATE_HIGH - 0.2
	local sash = { x0 = 2, x1 = w - 1.6, y0 = 13, y1 = 22.6 }
	for i = 0, 8 do
		local x = (i + 0.5) * w / 9
		if x > sash.x0 and x < sash.x1 then
			b:box(v3(w / 9 - 0.05, sash.y0, 0.4), 0.05, cf(x, sash.y0 / 2, 0), vary(col, 0.88 + hash(i, 1) * 0.2))
			b:box(
				v3(w / 9 - 0.05, h - sash.y1, 0.4),
				0.05,
				cf(x, (h + sash.y1) / 2, 0),
				vary(col, 0.88 + hash(i, 1) * 0.2)
			)
		else
			b:box(v3(w / 9 - 0.05, h, 0.4), 0.05, cf(x, h / 2, 0), vary(col, 0.88 + hash(i, 2) * 0.2))
		end
	end
	for _, side in { -1, 1 } do
		local z = side * 0.36
		for _, y in { 0.9, 12.4, 23.2, h - 0.6 } do
			b:box(v3(w - 0.2, 1.1, 0.34), 0.1, cf(w / 2, y, z), CREAM)
		end
		for _, x in { 0.6, w - 0.6 } do
			b:box(v3(1.1, h - 0.2, 0.34), 0.1, cf(x, h / 2, z), CREAM)
		end
		local a, d = v3(if right then 1 else w - 1, 1.4, z), v3(if right then w - 1 else 1, 11.9, z)
		b:box(v3(0.9, 0.3, (a - d).Magnitude), 0.08, CFrame.lookAt((a + d) / 2, d) * ang(0, 0, pi / 2 * 0), CREAM)
	end
	-- the window: four by three
	for i = 0, 4 do
		b:box(v3(0.3, 10, 0.44), 0.05, cf(sash.x0 + (sash.x1 - sash.x0) * i / 4, 17.8, 0), CREAM)
	end
	for j = 1, 2 do
		b:box(v3(sash.x1 - sash.x0, 0.3, 0.44), 0.05, cf((sash.x0 + sash.x1) / 2, 13 + j * 3.2, 0), CREAM)
	end
	-- iron hinges
	for _, y in { 3, 21 } do
		for _, side in { -1, 1 } do
			b:box(v3(5, 0.5, 0.12), 0.04, cf(2.6, y, side * 0.58), IRON)
			b:blob(v3(0.9, 0.9, 0.3), 1, cf(5.2, y, side * 0.56), IRON)
		end
	end
end

-- the pictures over the two ways out: calm hills with a sun; crooked houses in the rain and coins
function Hall.picture(b: B, pay: boolean)
	local at = CFrame.identity
	b:lathe({ v2(5.6, 0), v2(5.8, 0.3), v2(5.4, 0.7), v2(5, 0.4), v2(0, 0.4) }, 34, at * ang(pi / 2, 0, 0), {
		BRASS,
		BRASS,
		BRASS,
		if pay then c(84, 92, 130) else c(240, 190, 120),
		if pay then c(104, 112, 150) else c(246, 206, 138),
	})
	local function z(i: number): CFrame
		return at * cf(0, 0, 0.42 + i * 0.05)
	end
	if not pay then
		b:blob(v3(2.6, 2.6, 0.4), 2, z(1) * cf(1.4, 1.2, 0), c(250, 226, 150))
		for i, q in { { -1.6, -3.4, 4, 3.4, c(150, 160, 84) }, { 2.4, -4, 3.4, 3, c(118, 142, 78) } } do
			Pane.oval(
				b,
				q[1] :: number,
				q[2] :: number,
				q[3] :: number,
				q[4] :: number,
				z(2 + i),
				q[5] :: Color3,
				0,
				24
			)
		end
		-- the road, and a little house
		b:tube(
			Mesh.curve(
				{ z(6) * v3(-0.6, -4.6, 0), z(6) * v3(0.6, -3, 0), z(6) * v3(-0.8, -1.4, 0), z(6) * v3(-0.2, -0.3, 0) },
				4
			),
			function(t)
				return 0.5 - t * 0.36
			end,
			6,
			CREAM
		)
		b:box(v3(1.2, 1, 0.3), 0.05, z(6) * cf(-2.6, 0.2, 0), CREAM)
		b:extrude({ v2(-0.9, 0), v2(0.9, 0), v2(0, 0.9) }, 0.4, 0.04, z(6) * cf(-2.6, 0.7, 0), CORAL)
	else
		for i, q in { { -2.6, 2.2, 4.6, -0.12 }, { 0, 1.8, 5.6, 0.06 }, { 2.4, 2, 4, 0.16 } } do
			local p = z(1 + i) * cf(q[1], -1.6, 0) * ang(0, 0, q[4])
			b:box(v3(q[2], q[3], 0.3), 0.05, p, vary(c(66, 70, 104), 0.9 + i * 0.1))
			b:extrude(
				{ v2(-q[2] * 0.62, 0), v2(q[2] * 0.62, 0), v2(0, 1.7) },
				0.34,
				0.04,
				p * cf(0, q[3] / 2, 0),
				c(56, 56, 84)
			)
			b:box(v3(0.46, 0.7, 0.2), 0.03, p * cf(0, q[3] * 0.2, 0.14), GOLD)
		end
		for i, q in { { -3, -3.4 }, { -1.8, -4 }, { 2.6, -3.6 }, { 1.2, -4.2 }, { 0, -3.4 } } do
			b:lathe(
				{ v2(0.7, 0), v2(0.7, 0.2), v2(0.5, 0.24), v2(0, 0.24) },
				14,
				z(7 + i) * cf(q[1], q[2], 0) * ang(pi / 2, 0, 0),
				BRASS
			)
		end
	end
end

return Hall
