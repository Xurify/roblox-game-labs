--!strict
--!native
--[[ Front: what you see of Lou's hall when you drive home to it: a red boathouse gable, white trim, bulbs along the keel line,
two lit windows, the propeller of the ship still on top and its rudder in the air.
Everything stands on the outside of the wall with the way in (Hall.Z1), and looks to +Z. ]]
local Places = script.Parent.Parent
local Client = Places.Parent
local Mesh = require(Client.Kit.Mesh)
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(Places.Kit.Craft)
local House = require(Places.Kit.House)
local Yard = require(Places.Kit.Yard)
local Hall = require(script.Parent.Hall)

local Front = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
local vary, hash = Craft.vary, House.hash
type Set = Craft.Set

local K = Hall.COLOURS
local F = -1.5
local Z = Hall.Z1 + 1.15 -- the boards lie on this plane
local RED, WHITE = c(168, 72, 58), c(232, 220, 204)
local GATE, LINTEL = 14.9, 27.2
local EYE = v2(4, 34.6) -- the round window, height above the floor
Front.PROP = v3(4, F + 42.2, Z + 1.5)

-- from where to where the boards go at a height above the floor, without the gate and the round window
local function spans(y0: number, y1: number): { Vector2 }
	local a, d = Hall.across((y0 + y1) / 2 + F)
	local list = { v2(a, d) }
	local function cut(x0: number, x1: number)
		local new = {}
		for _, s in list do
			if x1 <= s.X or x0 >= s.Y then
				table.insert(new, s)
			else
				if x0 - s.X > 0.1 then
					table.insert(new, v2(s.X, x0))
				end
				if s.Y - x1 > 0.1 then
					table.insert(new, v2(x1, s.Y))
				end
			end
		end
		list = new
	end
	if y0 < LINTEL then
		cut(-GATE, GATE)
	end
	local dy = math.max(0, math.abs((y0 + y1) / 2 - EYE.Y))
	if dy < 3.9 then
		local r = math.sqrt(3.9 * 3.9 - dy * dy)
		cut(EYE.X - r, EYE.X + r)
	end
	return list
end

local function boards(s: Set)
	s:put("wood", function(b)
		local top = Hall.RIDGE - F - 0.4
		local n = 29
		local h = top / n
		for j = 0, n - 1 do
			local y0, y1 = j * h, (j + 1) * h
			for _, q in spans(y0, y1) do
				local x = q.X
				local first = true
				while x < q.Y - 0.05 do
					-- short boards, so that the lamps can paint on them
					local long = if first then 1.4 + hash(j, 3) * 2.6 else 3 + hash(j, x) * 1.6
					local e = math.min(x + long, q.Y)
					if q.Y - e < 0.8 then
						e = q.Y
					end
					local col = vary(RED, 0.84 + hash(j * 1.7, x) * 0.26)
					local low = vary(col, 0.9)
					local a1 = b:vert(v3(x + 0.03, F + y0, Z + 0.34), low)
					local a2 = b:vert(v3(e - 0.03, F + y0, Z + 0.34), low)
					local a3 = b:vert(v3(e - 0.03, F + y1 + 0.08, Z + 0.04), col)
					local a4 = b:vert(v3(x + 0.03, F + y1 + 0.08, Z + 0.04), col)
					Carve.face(b, a1, a2, a3, a4, Vector3.zAxis)
					local dark = vary(RED, 0.4)
					local l1 = b:vert(v3(x + 0.03, F + y0, Z + 0.34), dark)
					local l2 = b:vert(v3(e - 0.03, F + y0, Z + 0.34), dark)
					local l3 = b:vert(v3(e - 0.03, F + y0, Z), dark)
					local l4 = b:vert(v3(x + 0.03, F + y0, Z), dark)
					Carve.face(b, l1, l2, l3, l4, -Vector3.yAxis)
					x = e
					first = false
				end
			end
		end
	end, nil, { low = 0.86, high = 1.02, under = 0, grain = 0.04 })
end

local function trim(s: Set)
	s:put("plain", function(b)
		-- posts at the corners, a stone foot below, then the line of the keel in short pieces
		for _, x in { Hall.X0 + 0.3, Hall.X1 - 0.3 } do
			b:box(v3(1.7, Hall.EAVE - F + 0.8, 1), 0.12, cf(x, (Hall.EAVE + F) / 2, Z + 0.4), WHITE)
		end
		for _, e in { -1, 1 } do
			local n = 15
			for j = 0, n - 1 do
				local ax, ay = Hall.hull(e, j / n)
				local dx, dy = Hall.hull(e, (j + 1) / n)
				local a, d = v3(ax, ay, Z + 0.7), v3(dx, dy, Z + 0.7)
				local up = (d - a).Unit
				local at = CFrame.fromMatrix((a + d) / 2, up, v3(-up.Y, up.X, 0) * -e)
				local long = (d - a).Magnitude
				b:box(v3(long + 0.34, 1.7, 1.1), 0.12, at * cf(0, -0.6, 0), vary(WHITE, 0.95 + hash(j, e) * 0.08))
				b:box(v3(long + 0.3, 0.5, 1.7), 0.1, at * cf(0, 0.4, 0.1), K.coral)
			end
			-- the gate: broad white boards, a block at the foot, a small bracket under the beam
			b:box(v3(2.2, LINTEL, 0.9), 0.12, cf(e * 16, F + LINTEL / 2, Z + 0.5), WHITE)
			b:box(v3(2.7, 2.6, 1.3), 0.16, cf(e * 16, F + 1.3, Z + 0.6), vary(WHITE, 0.9))
			b:extrude(
				{ v2(0, 0), v2(-e * 2.6, 0), v2(-e * 0.7, -0.9), v2(0, -3) },
				0.6,
				0.06,
				cf(e * 15, F + LINTEL, Z + 0.6),
				WHITE
			)
		end
		b:box(v3(35.2, 2.2, 1.1), 0.14, cf(0, F + LINTEL + 1.1, Z + 0.55), WHITE)
		b:box(v3(36.4, 0.5, 2), 0.12, cf(0, F + LINTEL + 2.4, Z + 0.9), WHITE)
		for i = 0, 16 do
			b:box(v3(0.8, 0.9, 0.5), 0.08, cf(-16 + i * 2, F + LINTEL + 1.7, Z + 1.2), K.coral)
		end
		-- the round window and the wheel of the ship in front of it
		local ring = {}
		for i = 0, 30 do
			local a = i / 30 * 2 * pi
			ring[i + 1] = v3(EYE.X + cos(a) * 4.1, F + EYE.Y + sin(a) * 4.1, Z + 0.5)
		end
		b:tube(ring, 0.62, 8, WHITE)
	end)
	s:put("wood", function(b)
		local o = v3(EYE.X, F + EYE.Y, Z + 0.95)
		local ring = {}
		for i = 0, 26 do
			local a = i / 26 * 2 * pi
			ring[i + 1] = o + v3(cos(a), sin(a), 0) * 2.5
		end
		b:tube(ring, 0.3, 7, c(150, 98, 68))
		for i = 0, 7 do
			local a = i / 8 * 2 * pi + pi / 8
			local d = v3(cos(a), sin(a), 0)
			b:tube({ o + d * 0.4, o + d * 2.4, o + d * 2.9, o + d * 3.2, o + d * 3.5 }, function(t)
				return if t < 0.6 then 0.15 else 0.15 + 0.16 * sin((t - 0.6) / 0.4 * pi)
			end, 6, c(166, 112, 78))
		end
		b:lathe({ v2(0.8, -0.2), v2(0.8, 0.2), v2(0.4, 0.5), v2(0, 0.55) }, 14, cf(o) * ang(pi / 2, 0, 0), K.brass)
	end)
	s:put("glow", function(b)
		-- lamplight behind the wheel, and the bulbs that follow the line of the ship
		local mid = b:vert(v3(EYE.X, F + EYE.Y - 0.8, Z + 0.3), c(255, 214, 140))
		local last: number? = nil
		for i = 0, 26 do
			local a = i / 26 * 2 * pi
			local now = b:vert(v3(EYE.X + cos(a) * 3.8, F + EYE.Y + sin(a) * 3.8, Z + 0.3), c(236, 138, 66))
			if last then
				Carve.tri(b, mid, last, now, Vector3.zAxis)
			end
			last = now
		end
		for _, e in { -1, 1 } do
			for j = 0, 20 do
				local x, y = Hall.hull(e, (j + 0.5) / 21.4)
				local x2, y2 = Hall.hull(e, (j + 1.2) / 21.4)
				local up = v3(x2 - x, y2 - y, 0).Unit
				local at = v3(x, y, Z + 1.3) + v3(up.Y, -up.X, 0) * -e * 1.9
				b:lathe({ v2(0, -0.44), v2(0.3, -0.2), v2(0.28, 0.12), v2(0.1, 0.36) }, 7, cf(at), c(255, 206, 128))
			end
			for i = 0, 4 do
				b:lathe(
					{ v2(0, -0.44), v2(0.3, -0.2), v2(0.28, 0.12), v2(0.1, 0.36) },
					7,
					cf(e * 33.9 + 4 - 4 * e + (if e > 0 then 4 else -4), F + 5 + i * 4.4, Z + 1.3),
					c(255, 206, 128)
				)
			end
		end
	end, nil, { low = 1, high = 1, under = 0, grain = 0 })
	-- the bulbs paint a warm edge under the roof
	for _, e in { -1, 1 } do
		for _, t in { 0.1, 0.36, 0.62, 0.88 } do
			local x, y = Hall.hull(e, t)
			s:lamp(v3(x - e * 2, y - 1.8, Z + 2.4), 9, Hall.WARM, 0.42)
		end
	end
	s:lamp(v3(EYE.X, F + EYE.Y, Z + 3), 9, Hall.WARM, 0.4)
end

local function windows(s: Set)
	local list = {
		{ -25.4, 11, 8.4, 8.6, "mouse", 3 },
		{ 24.4, 11, 6.6, 8.6, "duckling", 6 },
		{ 34.8, 11, 6.6, 8.6, nil, 2 },
	} :: { { any } }
	for i, q in list do
		local x, y, w, h = q[1], q[2], q[3], q[4]
		s:put("plain", function(b)
			b:box(v3(w + 0.9, h + 0.9, 0.7), 0.08, cf(x, F + y, Z + 0.32), WHITE)
			-- a gabled board over it
			b:extrude(
				{ v2(-w / 2 - 1, 0), v2(w / 2 + 1, 0), v2(w / 2 + 0.7, 0.5), v2(0, 1.7), v2(-w / 2 - 0.7, 0.5) },
				0.9,
				0.08,
				cf(x, F + y + h / 2 + 0.6, Z + 0.9),
				WHITE
			)
		end)
		House.window(s, cf(x, F + y, Z + 1.14), w, h, {
			frame = WHITE,
			shutter = K.teal,
			box = true,
			bloom = if i == 2 then K.gold else c(226, 110, 96),
			bars = 2,
			seed = q[6],
			pane = { who = q[5], seed = q[6], lamp = v2(0.4, h * 0.24) },
		})
		s:lamp(v3(x, F + y - 5, Z + 4.5), 8, Hall.WARM, 0.34)
	end
end

-- what hangs on the wall and what stands in front of it
local function things(s: Set)
	-- the sign of the house: an old tyre, in it our bus
	local at = cf(-25.4, F + 21.4, Z + 0.9)
	s:put("soft", function(b)
		Hall.tyre(b, at * ang(pi / 2, 0, 0), 3.5, 1.3)
	end)
	s:put("plain", function(b)
		b:lathe({ v2(2.3, 0), v2(2.2, 0.16), v2(0, 0.16) }, 22, at * ang(pi / 2, 0, 0), c(238, 206, 142))
		local p = at * cf(0, 0, 0.2)
		b:box(v3(3.2, 1.5, 0.24), 0.12, p * cf(0, 0.1, 0), K.teal)
		b:box(v3(3.3, 0.34, 0.28), 0.08, p * cf(0, 0.9, 0), WHITE)
		for i = 0, 3 do
			b:box(v3(0.54, 0.5, 0.28), 0.06, p * cf(-1.12 + i * 0.74, 0.34, 0.02), c(255, 226, 150))
		end
		for _, x in { -0.9, 0.9 } do
			b:lathe({ v2(0.4, 0), v2(0.4, 0.2), v2(0, 0.26) }, 12, p * cf(x, -0.7, 0) * ang(pi / 2, 0, 0), K.iron)
		end
	end)
	s:put("metal", function(b)
		-- it hangs on an iron arm; a spanner as long as an arm lies across below
		for _, e in { -1, 1 } do
			b:tube({ at * v3(e * 1.7, 3, 0), at * v3(e * 1.2, 5.2, 0) }, 0.1, 5, K.iron)
		end
		b:tube(
			{ at * v3(-3, 5.3, -0.6), at * v3(-3, 5.3, 0.1), at * v3(3, 5.3, 0.1), at * v3(3, 5.3, -0.6) },
			0.2,
			6,
			K.iron
		)
	end)
	-- on the right two oars and a ring
	s:put("plain", function(b)
		local o = cf(29.6, F + 21.6, Z + 0.8)
		for _, e in { -1, 1 } do
			local q = o * ang(0, 0, e * 0.86) * cf(0, 0, 0.1 * e)
			b:box(v3(0.34, 11, 0.3), 0.08, q, K.pine)
			b:box(v3(1.4, 3.4, 0.24), 0.1, q * cf(0, 5.4, 0), if e > 0 then K.gold else WHITE)
			b:box(v3(1.4, 0.7, 0.28), 0.08, q * cf(0, 5.6, 0), K.coral)
		end
		for i = 0, 3 do
			local part = {}
			for k = 0, 6 do
				local a = (i * 6 + k) / 24 * 2 * pi + pi / 4
				part[k + 1] = o * v3(cos(a) * 2.1, sin(a) * 2.1, 0.5)
			end
			b:tube(part, 0.6, 8, if i % 2 == 0 then K.coral else WHITE)
		end
	end)
	-- two lanterns at the gate
	for _, e in { -1, 1 } do
		local p = v3(e * 18.8, F + 14.6, Z + 2.4)
		s:put("metal", function(b)
			b:tube(
				Mesh.curve({ p + v3(0, 0.6, -2.4), p + v3(0, 3.4, -1.8), p + v3(0, 3.4, 0), p + v3(0, 1.8, 0) }, 4),
				0.2,
				6,
				K.iron
			)
			b:lathe(
				{ v2(1.5, 0), v2(1.3, 0.3), v2(0.4, 1.2), v2(0.2, 1.3), v2(0.24, 1.7), v2(0, 1.9) },
				6,
				cf(p),
				K.iron
			)
			b:lathe({ v2(0, -3.3), v2(0.7, -3), v2(0.9, -2.7), v2(0, -2.7) }, 6, cf(p), K.iron)
			for i = 0, 5 do
				local a = i / 6 * 2 * pi
				local d = v3(cos(a), 0, sin(a))
				b:tube({ p + d * 1.24, p + d * 0.86 - v3(0, 2.8, 0) }, 0.09, 4, K.iron)
			end
		end)
		s:put("glow", function(b)
			b:lathe({ v2(0, -2.7), v2(0.74, -2.68), v2(1.1, 0) }, 6, cf(p), c(255, 206, 128))
		end, nil, { low = 1, high = 1, under = 0, grain = 0 })
		s:lamp(p + v3(0, -1, 1.6), 15, Hall.WARM, 0.7)
	end
	-- left: barrels, one is a flower pot, a crate with tins
	s:put("wood", function(b)
		for i, q in { { -20.4, 3.2, 1 }, { -23.6, 4.4, 0.86 }, { 20.6, 3, 0.95 } } do
			local k = q[3]
			local p = cf(q[1], F, Z + q[2])
			b:lathe({
				v2(1.4 * k, 0),
				v2(1.75 * k, 1.2 * k),
				v2(1.8 * k, 1.9 * k),
				v2(1.72 * k, 2.7 * k),
				v2(1.42 * k, 3.8 * k),
				v2(1.2 * k, 3.8 * k),
				v2(1.2 * k, 3.5 * k),
				v2(0, 3.5 * k),
			}, 14, p, vary(c(150, 98, 66), 0.9 + i * 0.06))
		end
		b:box(v3(3.4, 2.2, 2.6), 0.14, cf(-28.6, F + 1.1, Z + 3.4) * ang(0, 0.2, 0), K.pine)
		b:box(v3(2.4, 1.7, 2), 0.14, cf(-28.2, F + 3, Z + 3.3) * ang(0, -0.24, 0), vary(K.teal, 1.1))
		-- a rowing boat that carries flowers now
		local n, m = 12, 8
		local rows: { { number } } = {}
		local where = cf(31, F + 0.2, Z + 5) * ang(0, pi / 2 + 0.12, 0)
		for j = 0, n do
			local t = j / n * 2 - 1
			local w = 2.1 * (1 - math.abs(t) ^ 2.6) + 0.1
			rows[j] = {}
			for i = 0, m do
				local a = pi + i / m * pi
				local p = where * v3(cos(a) * w, 2.1 + 0.8 * t * t + sin(a) * 1.9 * (1 - t * t * 0.35), t * 5.6)
				rows[j][i] = b:vert(p, vary(if i <= 1 or i >= m - 1 then WHITE else K.teal, 0.9 + hash(i, j) * 0.14))
			end
		end
		for j = 0, n - 1 do
			for i = 0, m - 1 do
				local a = pi + (i + 0.5) / m * pi
				local out = where:VectorToWorldSpace(v3(cos(a), sin(a), 0))
				Carve.face(b, rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i], out)
				Carve.face(b, rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i], -out)
			end
		end
	end)
	House.flowers(s, cf(31, F + 2.1, Z + 5) * ang(0, 0.12, 0), 8.6, c(238, 150, 84), 5)
	House.flowers(s, cf(31, F + 2.3, Z + 4.4) * ang(0, 0.12, 0), 7.4, c(222, 104, 110), 8)
	House.flowers(s, cf(-20.4, F + 3.9, Z + 3.2), 1.6, K.gold, 4)
	s:put("soft", function(b)
		for i, q in { { 21.4, 6.6, 0 }, { 21, 6.9, 1 }, { 21.6, 6.5, 2 } } do
			Hall.tyre(b, cf(q[1] - 0.2, F + 0.7 + (i - 1) * 1.3, Z + q[2]), 2, 1.25)
		end
	end)
	Yard.bush(s, v3(-32.4, F, Z + 3.4), 2.6, c(96, 132, 74), c(248, 222, 180), 3)
	Yard.bush(s, v3(39.6, F, Z + 3.2), 2.8, c(96, 132, 74), c(248, 222, 180), 5)
	for _, e in { -1, 1 } do
		Yard.post(s, v3(e * 20, F, Z + 25), 11)
	end
end

-- on the ridge: the rudder, because this roof was a ship
local function rudder(s: Set)
	local at = cf(Hall.MID, Hall.RIDGE, Hall.Z1) * ang(0, -pi / 2, 0)
	s:put("wood", function(b)
		b:extrude(
			{ v2(-9, 3), v2(4.4, 3), v2(5.2, 6), v2(5, 10.4), v2(3.4, 12), v2(-0.6, 11.4), v2(-4.4, 7.2) },
			0.9,
			0.16,
			at,
			K.coral
		)
		b:extrude({ v2(-4.9, 6.2), v2(5.24, 6.2), v2(5.3, 7.6), v2(-3.7, 7.6) }, 1.02, 0.06, at, WHITE)
	end)
	s:put("metal", function(b)
		b:tube({ at * v3(3.2, 11.6, 0), at * v3(3.2, 19, 0) }, 0.14, 6, K.brass)
		b:blob(Vector3.one * 0.7, 1, at * cf(3.2, 19.2, 0), K.brass)
	end)
end

-- the propeller turns slowly in the wind
function Front.prop(): MeshPart?
	return Craft.piece("Prop", "metal", function(b)
		b:lathe({ v2(0.75, -0.9), v2(0.8, 0.3), v2(0.5, 0.9), v2(0, 1.2) }, 14, ang(pi / 2, 0, 0), K.brass)
		for i = 0, 3 do
			local turn = ang(0, 0, i / 4 * 2 * pi)
			local ids = {}
			for j = 0, 5 do
				local t = j / 5
				local r = 0.6 + t * 2
				local w = 0.4 + 1.15 * sin(t ^ 0.8 * pi * 0.86)
				local lean = 0.75 - t * 0.35
				local col = vary(K.brass, 0.8 + t * 0.3)
				ids[j] = {
					b:vert(turn * v3(-w * cos(lean), r, -w * sin(lean)), col),
					b:vert(turn * v3(0, r + 0.12 * t, 0.08), vary(col, 1.1)),
					b:vert(turn * v3(w * cos(lean), r, w * sin(lean)), col),
				}
			end
			for j = 0, 4 do
				for k = 1, 2 do
					for _, e in { -1, 1 } do
						Carve.face(b, ids[j][k], ids[j][k + 1], ids[j + 1][k + 1], ids[j + 1][k], v3(0, 0, e))
					end
				end
			end
		end
	end)
end

function Front.carve(s: Set)
	boards(s)
	trim(s)
	windows(s)
	things(s)
	rudder(s)
	-- light falls out of the open gate
	s:lamp(v3(0, F + 6, Z + 5), 17, Hall.WARM, 0.55)
end

return Front
