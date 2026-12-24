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

local Hall = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set
type B = Craft.B

local F = -1.5 -- the floor
-- lamplight in here is honey, not orange: a hall in which everything is orange has no warm corner any more
Hall.WARM = c(255, 190, 126)
Hall.X0, Hall.X1, Hall.Z0, Hall.Z1 = -34, 42, -55, 44
Hall.EAVE, Hall.RIDGE, Hall.MID = 25.5, 44, 4
Hall.GATE_WIDE, Hall.GATE_HIGH = 28, 26
-- the middle of the ways out (the calm one is left) and of the way in
Hall.EASY = v3(-15.5, F, Hall.Z0)
Hall.PAY = v3(15.5, F, Hall.Z0)
Hall.IN = v3(0, F, Hall.Z1)
local X0, X1, Z0, Z1 = Hall.X0, Hall.X1, Hall.Z0, Hall.Z1

local PINE, RIB, CREAM, TEAL = c(204, 170, 130), c(138, 98, 76), c(228, 214, 186), c(70, 122, 126)
local CORAL, BRASS, IRON, GOLD = c(204, 84, 62), c(226, 168, 84), c(58, 66, 74), c(226, 166, 70)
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
	for i = 0, 9 do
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
		b:box(v3(w + 1.2, 1.7, 0.9), 0.12, at * cf(0, h / 2 + 0.6, -0.3), CREAM)
		b:box(v3(w + 1.7, 0.36, 1.4), 0.1, at * cf(0, h / 2 + 1.5, -0.2), CREAM)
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
	for i = 0, 8 do
		local x = -long / 2 + 5.5 + i * 11
		table.insert(lights, { x - 4, x + 4, 5.4, 22.4 })
		table.insert(high, { x - 3.6, x + 3.6, 17.4, 23.4 })
	end
	local function full(): (number, number)
		return -long / 2, long / 2
	end
	boards(s, left, Hall.EAVE - F, full, lights, CREAM, TEAL)
	boards(s, right, Hall.EAVE - F, full, high, CREAM, TEAL)
	for i = 0, 8 do
		local x = -long / 2 + 5.5 + i * 11
		window(s, left * cf(x, 13.9, 0), 8, 17, 3, 5)
		window(s, right * cf(x, 20.4, 0), 7.2, 6, 3, 2)
	end
	-- a band of teal boards along the foot of the walls, with a rail
	s:put("wood", function(b)
		for _, w in { left, right } do
			for i = 0, 48 do
				b:box(
					v3(1.98, 4.4, 0.24),
					0.04,
					w * cf(-long / 2 + 1 + i * 2.02, 2.2, 0.4),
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
		-- it is the wheel of the ship: eight grips stand out
		for i = 0, 7 do
			local a = i / 8 * 2 * pi
			local function on(r: number): Vector3
				return v3(Hall.MID + cos(a) * r, F + 34.5 + sin(a) * r * 0.86, Z1 - 0.4)
			end
			b:tube({ on(4), on(4.7), on(5.2), on(5.7), on(5.9) }, function(t)
				return 0.18 + 0.14 * sin(t * pi)
			end, 7, RIB)
		end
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
		for j = 0, 49 do
			local z = Z0 + 0.5 + j * 2
			local x = X0
			local k = 0
			while x < X1 do
				k += 1
				local l = math.min(10 + hash(j, k) * 12, X1 - x)
				local t = hash(j * 3, k * 7)
				local ids = {}
				for i, q in { v2(0.04, -0.97), v2(l - 0.04, -0.97), v2(l - 0.04, 0.97), v2(0.04, 0.97) } do
					ids[i] = b:vert(
						v3(x + q.X, F, z + q.Y),
						vary(c(170, 138, 110):Lerp(c(150, 128, 116), hash(k, j)), 0.84 + t * 0.26)
					)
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
						return v3(to * w + e, F + 0.03, -25 - 30 * t)
					end
					local a, d = at(i / n), at((i + 1) / n)
					-- where the two inner lines cross each other there is only one
					if math.abs(a.X) < 9 and a.Z > -44 and (a.X - e) * e < 0 then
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
		-- paw prints of all who went before you: to the counter, to the parts, to the stove
		for w, path in
			{
				{ v3(15.6, 0, -17.5), v3(20, 0, -24), v3(26.6, 0, -30) },
				{ v3(15.8, 0, -15), v3(23, 0, -13.6), v3(31.6, 0, -11) },
				{ v3(15.4, 0, -13), v3(20, 0, -5), v3(26, 0, -1.4) },
			}
		do
			local line = Mesh.curve(path, 12)
			for i = 1, #line - 1, 2 do
				local dir = (line[i + 1] - line[i]).Unit
				local e = if i % 4 == 1 then 0.62 else -0.62
				local at = CFrame.lookAt(line[i], line[i] + dir)
					* cf(e, F + 0.02, 0)
					* ang(0, (hash(i, w) - 0.5) * 0.3, 0)
				local col = vary(({ CREAM, GOLD, CORAL })[w], 0.84 + hash(w, i) * 0.12)
				b:lathe({ v2(0.36, 0), v2(0.3, 0.02), v2(0, 0.02) }, 10, at * cf(0, 0, 0.12), col)
				for k = 0, 3 do
					local a = (k - 1.5) * 0.52
					b:lathe(
						{ v2(0.14, 0), v2(0.1, 0.02), v2(0, 0.02) },
						7,
						at * cf(sin(a) * 0.52, 0, 0.1 - cos(a) * 0.52),
						col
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

-- a frame on the right wall: x to the right as you look at it, z into the hall
function Hall.right(y: number, z: number, off: number?): CFrame
	return CFrame.fromMatrix(v3(X1 - (off or 0.9), y, z), Vector3.zAxis, Vector3.yAxis, -Vector3.xAxis)
end

-- a tyre, its axle along the y axis of `at`
function Hall.tyre(b: B, at: CFrame, r: number, wide: number)
	b:lathe({
		v2(r * 0.6, -wide / 2),
		v2(r * 0.93, -wide / 2),
		v2(r, -wide * 0.3),
		v2(r, wide * 0.3),
		v2(r * 0.93, wide / 2),
		v2(r * 0.6, wide / 2),
		v2(r * 0.54, 0),
		v2(r * 0.6, -wide / 2),
	}, 22, at, c(74, 68, 78))
	for i = 0, 15 do
		local a = i / 16 * 2 * pi
		b:box(v3(0.12, wide * 0.82, r * 0.17), 0.02, at * ang(0, -a, 0) * cf(r, 0, 0), c(58, 54, 64))
	end
end

-- a lamp with an enamel shade on a bent arm; at = where it is screwed to the wall, z out of the wall
function Hall.gooseneck(s: Set, at: CFrame, reach: number, col: Color3, r: number?)
	local R = r or 1.5
	s:put("metal", function(b)
		b:lathe({ v2(0.5, 0), v2(0.5, 0.16), v2(0, 0.24) }, 12, at * ang(pi / 2, 0, 0), BRASS)
		b:tube(
			Mesh.curve({
				at * v3(0, 0, 0),
				at * v3(0, 1.1, reach * 0.3),
				at * v3(0, 1.2, reach * 0.75),
				at * v3(0, 0.2, reach),
			}, 5),
			0.13,
			6,
			BRASS
		)
		b:lathe({
			v2(R * 0.94, -1.02 * R),
			v2(R, -0.98 * R),
			v2(R * 0.72, -0.46 * R),
			v2(R * 0.26, -0.12 * R),
			v2(R * 0.2, 0.06),
			v2(0, 0.1),
		}, 18, at * cf(0, 0.2, reach), { CREAM, col, col, vary(col, 0.9), BRASS, BRASS })
	end)
	s:put("glow", function(b)
		b:blob(v3(R * 0.8, R * 0.7, R * 0.8), 1, at * cf(0, 0.2 - R * 0.72, reach), c(255, 214, 146))
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	s:lamp((at * cf(0, 0.2 - R * 1.1, reach)).Position, 13 * R / 1.5, Hall.WARM, 0.8)
end

-- left of the bus: the long bench under the evening windows, and the boat that Lou has been building for years
function Hall.left(s: Set)
	local z0, z1 = -44, -4
	local mid, long = (z0 + z1) / 2, z1 - z0
	s:put("wood", function(b)
		b:box(v3(5.2, 0.55, long), 0.12, cf(X0 + 4.2, F + 3.7, mid), c(196, 142, 94))
		b:box(v3(4.4, 0.3, long - 2), 0.06, cf(X0 + 4.2, F + 1, mid), vary(RIB, 1.2))
		for i = 0, 6 do
			for _, x in { 2, 6.4 } do
				b:box(v3(0.6, 3.5, 0.6), 0.1, cf(X0 + x, F + 1.75, z0 + 0.8 + i * (long - 1.6) / 6), RIB)
			end
		end
		for i = 0, 9 do
			local w = 2.4 + hash(i, 2) * 1.1
			b:box(
				v3(3.4, 1.5 + hash(i, 3) * 0.7, w),
				0.12,
				cf(X0 + 4.4, F + 2.05, z0 + 2.4 + i * 3.9),
				vary(({ CORAL, TEAL, GOLD, c(150, 160, 110) })[1 + i % 4], 0.86)
			)
		end
		-- the vice, and a plank that is being planed
		b:box(v3(1.1, 0.5, 11), 0.05, cf(X0 + 5.4, F + 4.3, -15), PINE)
		b:box(v3(0.8, 0.7, 1.9), 0.12, cf(X0 + 5.4, F + 4.9, -17), CORAL)
		-- trestles
		for _, z in { 9, 25 } do
			for _, e in { -1, 1 } do
				for _, k in { -1, 1 } do
					b:box(
						v3(0.45, 4.5, 0.45),
						0.06,
						cf(-23 + e * 2.4, F + 2.1, z + k * 0.9) * ang(k * 0.2, 0, e * 0.2),
						RIB
					)
				end
			end
			b:box(v3(6.6, 0.6, 0.6), 0.1, cf(-23, F + 4.2, z), RIB)
		end
		-- the boat. Half of it is painted already
		local rows: { { number } }, inner: { { number } } = {}, {}
		local n, m = 18, 12
		for j = 0, n do
			local t = j / n * 2 - 1
			local w = 3.8 * (1 - math.abs(t) ^ 2.6) + 0.12
			local rise = 1.3 * t * t
			rows[j], inner[j] = {}, {}
			for i = 0, m do
				local a = pi + i / m * pi
				local p = v3(-23 + cos(a) * w, F + 7.6 + rise + sin(a) * 3 * (1 - t * t * 0.3), 17 + t * 12)
				local wet = p.Z < 15 + sin(p.Y * 3) * 0.6
				rows[j][i] = b:vert(
					p,
					vary(
						if i == 0 or i == m then CREAM elseif wet then CORAL else c(214, 176, 132),
						0.9 + hash(i, 3) * 0.14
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
			b:box(v3(5.8, 0.3, 1.2), 0.06, cf(-23, F + 7.1, z), PINE)
		end
		-- two oars lean on the wall
		for i, z in { 3.4, 4.8 } do
			local at = cf(X0 + 2.6, F + 6.6, z) * ang(0, 0, 0.16) * ang(0.05 * i, 0, 0)
			b:box(v3(0.32, 11, 0.32), 0.08, at, PINE)
			b:box(v3(0.2, 3.6, 1.2), 0.08, at * cf(0, 6.6, 0), if i == 1 then CORAL else CREAM)
		end
	end)
	-- tins, brushes and pots on the bench
	s:put("plain", function(b)
		for i = 0, 18 do
			local z = z0 + 1.4 + i * 2.1
			local t = hash(i, 8)
			local col = ({ CORAL, GOLD, TEAL, CREAM, c(150, 160, 110), c(120, 100, 140) })[1 + i % 6]
			local r, h = 0.5 + t * 0.3, 1 + hash(i, 9) * 0.8
			local at = cf(X0 + 2.8 + hash(i, 1) * 1.6, F + 3.95, z)
			if i % 4 == 3 then
				b:lathe({ v2(0.5, 0), v2(0.75, 1), v2(0.85, 1), v2(0.85, 1.25), v2(0, 1.25) }, 11, at, c(206, 120, 82))
			else
				b:lathe({ v2(r, 0), v2(r, h), v2(r * 1.06, h), v2(r * 1.06, h + 0.12), v2(0, h + 0.12) }, 12, at, col)
				if i % 4 == 1 then
					for k = -1, 1 do
						b:tube({ at * v3(k * 0.1, h, 0), at * v3(k * 0.5, h + 1.8, k * 0.2) }, 0.07, 4, PINE)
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
		-- paint tins under the boat, one of them has run over
		for i, q in { { -20.4, 5.6, CORAL }, { -18.9, 7.2, CREAM } } do
			local at = cf(q[1] :: number, F, q[2] :: number)
			b:lathe({ v2(0.8, 0), v2(0.8, 1.7), v2(0.86, 1.8), v2(0.74, 1.8), v2(0.74, 1.6), v2(0, 1.6) }, 14, at, {
				IRON,
				IRON,
				c(190, 190, 186),
				c(190, 190, 186),
				q[3] :: Color3,
				q[3] :: Color3,
			})
			if i == 1 then
				b:lathe({ v2(1.7, 0.02), v2(1.5, 0.08), v2(0, 0.1) }, 12, at * cf(0.7, 0, 0.5), CORAL)
			end
		end
		-- ring buoys on the ribs
		for i, z in { -44, -22, 0 } do
			local at = cf(X0 + 1.7, 14, z) * ang(0, 0, pi / 2)
			local ring = {}
			for k = 0, 24 do
				local a = k / 24 * 2 * pi
				ring[k + 1] = at * v3(cos(a) * 1.5, 0, sin(a) * 1.5)
			end
			for q = 0, 3 do
				local part = {}
				for k = 0, 6 do
					part[k + 1] = ring[q * 6 + k + 1]
				end
				b:tube(part, 0.44, 8, if (q + i) % 2 == 0 then CORAL else CREAM)
			end
		end
	end)
	s:put("leaf", function(b)
		for i = 0, 18 do
			if i % 4 == 3 then
				local at = cf(X0 + 2.8 + hash(i, 1) * 1.6, F + 5.6, z0 + 1.4 + i * 2.1)
				b:blob(v3(2.4, 2, 2.4), 1, at, vary(c(110, 146, 84), 0.9 + hash(i, 2) * 0.2), Mesh.rough(0.3, 2.4, i))
			end
		end
	end)
	for _, z in { -36, -14 } do
		Hall.gooseneck(s, cf(X0 + 1.4, 15.4, z) * ang(0, pi / 2, 0), 3.6, TEAL)
	end
end

-- a row of flags from rib to rib
function Hall.flags(s: Set)
	s:put("soft", function(b)
		for k, z in { -44, -11, 22 } do
			local a, d = v3(X0 + 1.4, 22, z), v3(X1 - 1.4, 22, z)
			local n = 34
			local function at(t: number): Vector3
				return a:Lerp(d, t) + v3(0, 5 * (1 - 4 * t * (1 - t)), 0)
			end
			local path = {}
			for i = 0, 24 do
				path[i + 1] = at(i / 24)
			end
			b:tube(path, 0.06, 4, CREAM)
			for i = 0, n - 1 do
				local p, q = at((i + 0.1) / n), at((i + 0.9) / n)
				local tip = (p + q) / 2 + v3(0, -2, (hash(i, k) - 0.5) * 0.5)
				local col = vary(({ CORAL, CREAM, TEAL, GOLD })[1 + (i + k) % 4], 0.9 + hash(k, i) * 0.16)
				local i1, i2, i3 = b:vert(p, col), b:vert(q, col), b:vert(tip, vary(col, 0.9))
				b:tri(i1, i2, i3)
				b:tri(i1, i3, i2)
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.03 })
end

-- strings of bulbs: one along the parts, one over the way in
function Hall.bulbs(s: Set)
	local lines = {}
	for i = 0, 5 do
		local z = -33 + i * 11
		table.insert(lines, { v3(31, 21.4, z), v3(31, 21.4, z + 11), 1.7 } :: { any })
	end
	for _, e in { -1, 1 } do
		table.insert(lines, { v3(0, 25.6, Z1 - 1.4), v3(e * 16, 25.6, Z1 - 1.4), 1.5 } :: { any })
		table.insert(lines, { v3(e * 16, 25.6, Z1 - 1.4), v3(e * 16.4, 6, Z1 - 1.4), 0 } :: { any })
	end
	for _, q in lines do
		local a, d, sag = q[1] :: Vector3, q[2] :: Vector3, q[3] :: number
		local n = math.floor((a - d).Magnitude / 1.55)
		local path = {}
		for i = 0, n do
			local t = i / n
			path[i + 1] = a:Lerp(d, t) - v3(0, sag * 4 * t * (1 - t), 0)
		end
		s:put("soft", function(b)
			b:tube(path, 0.05, 4, IRON)
		end)
		s:put("glow", function(b)
			for i = 1, #path - 1 do
				b:blob(v3(0.34, 0.44, 0.34), 1, cf(path[i] - v3(0, 0.3, 0)), c(255, 206, 128))
			end
		end, nil, { low = 1, high = 1, under = 0, grain = 0 })
		s:lamp((a + d) / 2 - v3(0, sag + 1, 0), 9, Hall.WARM, 0.4)
	end
end

-- what is outside in front of both ends: lanterns and barrels at the way in
function Hall.outside(s: Set)
	-- cobbles before both ends, so that the hall stands in a yard
	s:put("cobble", function(b)
		for _, z in { Z0 - 14.4, Z1 + 14.4 } do
			b:sheet(88, 28, 16, 6, function(x, y)
				return -0.06, c(142, 122, 122):Lerp(c(116, 104, 116), math.noise(x * 0.1, y * 0.1) + 0.5)
			end, cf(4, F, z))
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0.05 })
	for _, e in { -1, 1 } do
		local p = v3(e * 17, F + 15, Z1 + 1.4)
		s:put("metal", function(b)
			b:tube(Mesh.curve({ p + v3(0, 1, -1.8), p + v3(0, 2.6, 0), p + v3(0, 1.6, 1.4) }, 4), 0.16, 5, IRON)
			b:lathe({ v2(1.2, 0), v2(1, 0.3), v2(0.3, 1), v2(0, 1.6) }, 10, cf(p + v3(0, 0, 1.4)), IRON)
		end)
		s:put("glow", function(b)
			b:lathe({ v2(0, -2), v2(0.7, -1.9), v2(0.95, 0) }, 10, cf(p + v3(0, 0, 1.4)), c(255, 206, 128))
		end, nil, { low = 1, high = 1, under = 0, grain = 0 })
		s:lamp(p + v3(0, -1, 2), 16, Hall.WARM, 0.6)
	end
end

-- lamps that hang from the ribs: their light is painted on floor, bench and ribs
Hall.LAMPS = { v3(-20, 17, -30), v3(-20, 17, 0), v3(-20, 17, 30), v3(22, 18, -28), v3(22, 18, 2), v3(22, 18, 32) }

function Hall.carve(s: Set)
	Hall.floor(s)
	Hall.walls(s)
	Hall.roof(s)
	Hall.left(s)
	Hall.flags(s)
	Hall.bulbs(s)
	Hall.outside(s)
	-- over the two gates
	for _, x in { Hall.EASY.X, Hall.PAY.X } do
		for _, e in { -7, 7 } do
			Hall.gooseneck(s, cf(x + e, F + 29.6, Z0 + 0.9), 4.4, CORAL, 1.8)
		end
	end
	for _, q in Hall.LAMPS do
		s:lamp(q - v3(0, 3, 0), 28, Hall.WARM, 0.6)
	end
end

return Hall
