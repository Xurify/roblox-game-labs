--!strict
-- The player's Mecha: a big-hearted machine somebody built by hand. Marigold enamel, cream, brass and leather.
-- Drawn around the block each part hangs on; one build cell is 2 units, forward is -Z, sided parts are drawn for
-- the right. White takes the robot's paint. Parts whose name ends in "works" (metal) or "soft" (leather, cloth)
-- keep their own colours. docs/style-storybook.md says why it looks like this.
local Craft = require(script.Parent.Parent.Kit.Craft)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

type B = Mesh.Builder
local at = CFrame.new
local rot = CFrame.Angles
local pi = math.pi
local V = Vector3.new
local V2 = Vector2.new
local W = Craft.W
local STEEL, DARK, INK = Craft.STEEL, Craft.DARK, Craft.INK
local BRASS, LEATHER, HIDE, CREAM = Craft.BRASS, Craft.LEATHER, Craft.HIDE, Craft.CREAM
local form, plate, turn, drum, rivet = Craft.form, Craft.plate, Craft.turn, Craft.drum, Craft.rivet
local bellows, hoop, vents, oct, mul = Craft.bellows, Craft.hoop, Craft.vents, Craft.oct, Craft.mul

local DOWN = rot(-pi / 2, 0, 0) -- a form travels down
local OUT = rot(0, -pi / 2, 0) -- a form travels to +X, its width is front to back
local ZFW = rot(-pi / 2, 0, 0) -- the top of a turned part faces forward
local ZBK = rot(pi / 2, 0, 0)
local XAX = rot(0, 0, -pi / 2) -- the top of a turned part faces +X
local BACK = rot(0, pi, 0)

local S: { [string]: (B) -> () } = {}

-- ---------------------------------------------------------------- the chest: one shell with two real windows
-- {height, half width, front, back}
local RINGS = {
	{ -2.95, 1.6, -1.55, 1.3 },
	{ -2.78, 1.85, -1.95, 1.45 },
	{ -2.3, 2.2, -2.5, 1.66 },
	{ -1.6, 2.66, -2.96, 1.8 },
	{ -0.9, 3.02, -3.1, 1.84 },
	{ -0.3, 3.2, -3.0, 1.84 },
	{ 0.5, 3.3, -2.78, 1.82 },
	{ 1.3, 3.22, -2.44, 1.76 },
	{ 1.42, 3.18, -2.38, 1.74 },
	{ 1.95, 2.86, -1.98, 1.55 },
	{ 2.3, 2.3, -1.5, 1.2 },
	{ 2.42, 1.7, -1.0, 0.85 },
}
-- The same body in smaller steps, on one flowing curve.
local ROWS = Craft.flow(RINGS, 0.24)
local HOLE = 1.74 -- half width of the front window
local REAR = 1.3
-- the windows lie between these heights
local LOWROW, HIGHROW = -0.9, 1.42
local BACKLOW, BACKHIGH = -0.3, 1.3
local function bow(x: number, w: number): number
	return 0.62 * (x / w) ^ 2
end
local function front(y: number, x: number): Vector3
	for i = 1, #ROWS - 1 do
		local p, q = ROWS[i], ROWS[i + 1]
		if y <= q[1] or i == #ROWS - 1 then
			local t = math.clamp((y - p[1]) / (q[1] - p[1]), 0, 1)
			local w, z = p[2] + (q[2] - p[2]) * t, p[3] + (q[3] - p[3]) * t
			return V(x, y, z + bow(x, w))
		end
	end
	return V(x, y, 0)
end
-- One half of a ring, from the middle of the front to the middle of the back.
local function half(row: { number }): { Vector3 }
	local y, w, f, k = row[1], row[2], row[3], row[4]
	local out = { V(0, y, f) }
	local r = math.min(1.3, w * 0.42)
	local hx = math.min(HOLE, w - r - 0.02)
	table.insert(out, V(hx * 0.5, y, f + bow(hx * 0.5, w)))
	table.insert(out, V(hx, y, f + bow(hx, w)))
	local z0 = f + bow(w - r, w)
	for i = 1, 7 do
		local a = (i - 0.5) / 7 * pi / 2
		table.insert(out, V(w - r + math.sin(a) * r, y, z0 + r - math.cos(a) * r))
	end
	table.insert(out, V(w + 0.03, y, (z0 + r + k) / 2 - 0.4))
	local q = math.min(0.8, w * 0.3)
	for i = 1, 5 do
		local a = (i - 0.5) / 5 * pi / 2
		table.insert(out, V(w - q + math.cos(a) * q, y, k - q + math.sin(a) * q))
	end
	table.insert(out, V(math.min(REAR, w - q), y, k))
	table.insert(out, V(0, y, k))
	return out
end
-- A spot on the shell: x is the distance around it from the middle of the front, y the height, z the depth.
local function girth(p: Vector3): Vector3
	local row = ROWS[#ROWS]
	local y = math.clamp(p.Y, ROWS[1][1], ROWS[#ROWS][1])
	for i = 1, #ROWS - 1 do
		local a, c = ROWS[i], ROWS[i + 1]
		if y <= c[1] then
			local t = (y - a[1]) / (c[1] - a[1])
			row = { y, a[2] + (c[2] - a[2]) * t, a[3] + (c[3] - a[3]) * t, a[4] + (c[4] - a[4]) * t }
			break
		end
	end
	local pts = half(row)
	local function out(i: number): Vector3 -- which way is away from the body at this corner
		local a, c = pts[math.max(1, i - 1)], pts[math.min(#pts, i + 1)]
		return V(a.Z - c.Z, 0, c.X - a.X).Unit
	end
	local left, side = math.abs(p.X), if p.X < 0 then -1 else 1
	for i = 1, #pts - 1 do
		local d = pts[i + 1] - pts[i]
		if left <= d.Magnitude or i == #pts - 1 then
			local t = left / d.Magnitude
			local q = pts[i] + d * t + out(i):Lerp(out(i + 1), math.min(t, 1)).Unit * p.Z -- its good side is at -Z
			return V(q.X * side, q.Y, q.Z)
		end
		left -= d.Magnitude
	end
	return V(0, y, 0)
end
local function chest(b: B, inside: boolean)
	local rows: { { number } } = {}
	local count = 0
	local body = if inside then RINGS else ROWS
	for i, row in body do
		local right = half(row)
		local ids = {}
		local tone = if inside then HIDE else (if row[1] < -2.7 or row[1] > 1.8 then W else mul(W, 0.9))
		local function add(p: Vector3)
			if inside then
				p = V(p.X * 0.92, p.Y * 0.95, (p.Z + 0.6) * 0.92 - 0.6)
			end
			table.insert(ids, b:vert(p, tone))
		end
		for k = 1, #right do -- over the left side to the back
			add(V(-right[k].X, right[k].Y, right[k].Z))
		end
		for k = #right - 1, 2, -1 do
			add(right[k])
		end
		rows[i] = ids
		count = #ids
	end
	local n = #half(body[1])
	for i = 1, #rows - 1 do
		for k = 1, count do
			local j = k % count + 1
			-- columns count from the middle of the front, both ways
			local c = if k < n then k else count - k + 1
			local y0, y1 = body[i][1] + 0.01, body[i + 1][1] - 0.01
			local window = c <= 2 and y0 > LOWROW and y1 < HIGHROW
			local rear = c == n - 1 and y0 > BACKLOW and y1 < BACKHIGH
			if not window and not rear then
				local p, q = rows[i], rows[i + 1]
				if inside then
					b:quad(q[k], q[j], p[j], p[k])
				else
					b:quad(p[k], p[j], q[j], q[k])
				end
			end
		end
	end
	if not inside then
		for _, i in { 1, #rows } do
			local mid = b:vert(V(0, body[i][1], (body[i][3] + body[i][4]) / 2), mul(W, 0.8))
			for k = 1, count do
				local j = k % count + 1
				if i == 1 then
					b:tri(mid, rows[i][j], rows[i][k])
				else
					b:tri(mid, rows[i][k], rows[i][j])
				end
			end
		end
	end
end

S.hull = function(b: B)
	chest(b, false)
	-- cheeks beside the window, bent around the shell, and a back plate
	for _, s in { -1, 1 } do
		plate(
			b,
			CFrame.identity,
			if s > 0
				then { V2(2.02, -0.7), V2(3.7, -1.25), V2(4.5, 0.1), V2(4.35, 1.55), V2(2.02, 1.55) }
				else { V2(-2.02, -0.7), V2(-2.02, 1.55), V2(-4.35, 1.55), V2(-4.5, 0.1), V2(-3.7, -1.25) },
			0.44,
			W,
			{
				bevel = 0.18,
				round = 0.4,
				wrap = girth,
				fill = 3,
			}
		)
	end
end

-- What you tore off paints these: shoulder yoke, side plate and bib take the colour of its old owner.
S.yoke = function(b: B)
	form(b, at(1.15, 2.02, -0.15) * rot(0, 0, -0.36) * OUT, {
		{ 0, 2.0, 0.7, 0, -0.04 },
		{ 0.6, 2.9, 1.2 },
		{ 1.3, 3.1, 1.36 },
		{ 2.0, 2.8, 1.1, 0, -0.06 },
		{ 2.34, 2.2, 0.76, 0, -0.14 },
	}, W, { r = 0.56, bevel = 0.28 })
end
S.sideplate = function(b: B)
	plate(b, CFrame.identity, {
		V2(4.75, -1.95),
		V2(5.75, -1.95),
		V2(6.4, -0.55),
		V2(6.3, 0.35),
		V2(4.6, 0.35),
		V2(4.2, -0.9),
	}, 0.5, W, { bevel = 0.16, line = 0.16, round = 0.4, wrap = girth, fill = 2 })
end
S.keel = function(b: B) -- the bib
	plate(b, CFrame.identity, {
		V2(0.55, -2.6),
		V2(1.3, -1.75),
		V2(1.3, -1.12),
		V2(-1.3, -1.12),
		V2(-1.3, -1.75),
		V2(-0.55, -2.6),
	}, 0.66, W, { bevel = 0.16, line = 0.18, round = 0.34, wrap = girth, fill = 2 })
end

-- Second colour: brow and neck plate.
S.hulltrim = function(b: B)
	-- brow: a heavy visor over the window
	form(b, at(0, 1.86, -1.0) * rot(-0.16, 0, 0), {
		{ 0, 4.3, 0.56 },
		{ 0.8, 4.1, 0.72 },
		{ 1.4, 3.8, 0.56 },
		{ 1.66, 3.4, 0.4, 0, -0.03 },
	}, W, { r = 0.3, bevel = 0.18 })
	-- an even ring that the leather collar lies in
	turn(b, at(0, 2.16, -0.15), {
		{ 1.2, 0 },
		{ 1.74, 0 },
		{ 1.8, 0.14 },
		{ 1.72, 0.32 },
		{ 1.5, 0.42 },
		{ 1.2, 0.42 },
	}, 32, W)
end
-- Brass and steel.
S.hullworks = function(b: B)
	-- rim of the front window, laid on the shell
	local rim = {}
	for _, p in Craft.round({ V2(-HOLE, -0.88), V2(HOLE, -0.88), V2(HOLE, 1.42), V2(-HOLE, 1.42) }, 0.5, 7) do
		local q = front(p.Y, p.X)
		table.insert(rim, q + V(0, 0, 0.02))
	end
	hoop(b, rim, 0.13, 9, BRASS, 0.2)
	for _, s in { -1, 1 } do
		for _, y in { -0.35, 0.3, 0.95 } do
			rivet(b, at(front(y, s * 1.98)) * rot(0, s * 0.3, 0) * ZFW, 0.09, BRASS)
		end
		-- lamp housings either side of the bib
		local lamp = at(s * 1.98, -1.5, -2.64) * rot(0.12, -s * 0.42, 0) * ZFW
		turn(
			b,
			lamp,
			{ { 0.5, -0.1 }, { 0.52, 0.1 }, { 0.47, 0.2 }, { 0.38, 0.2 }, { 0.34, 0.08, INK }, { 0, 0.08, INK } },
			14,
			BRASS
		)
		-- a gas bottle on either side of the pack
		local bottle = at(s * 1.98, -0.75, 2.2)
		turn(b, bottle, {
			{ 0.3, -1.62, mul(STEEL, 0.6) },
			{ 0.5, -1.5 },
			{ 0.62, -1.2 },
			{ 0.62, 1.0 },
			{ 0.5, 1.34 },
			{ 0.24, 1.5 },
			{ 0.2, 1.54, BRASS },
			{ 0.2, 1.72, BRASS },
			{ 0.3, 1.74, BRASS },
			{ 0.3, 1.86, BRASS },
			{ 0, 1.88, BRASS },
		}, 14, STEEL)
		for _, y in { -0.86, 0.66 } do
			turn(b, bottle * at(0, y, 0), { { 0.6, -0.13 }, { 0.69, -0.09 }, { 0.69, 0.09 }, { 0.6, 0.13 } }, 14, BRASS)
		end
		b:tube(
			Mesh.curve({ V(s * 1.98, 1.05, 2.2), V(s * 1.9, 1.75, 2.1), V(s * 1.5, 2.1, 1.6), V(s * 1.2, 2.2, 1.0) }, 3),
			0.13,
			7,
			STEEL
		)
	end
	-- rear window
	local back = {}
	for _, p in Craft.round({ V2(-1.32, -0.34), V2(1.32, -0.34), V2(1.32, 1.34), V2(-1.32, 1.34) }, 0.4, 6) do
		table.insert(back, V(-p.X, p.Y, 1.86))
	end
	hoop(b, back, 0.13, 7, BRASS, 0.18)
	for _, x in { -0.44, 0.44 } do
		b:box(V(0.13, 1.5, 0.16), 0.04, at(x, 0.5, 1.82), STEEL)
	end
	-- waist ring and the pin the legs turn on
	turn(b, at(0, -3.02, -0.15), { { 1.5, -0.16 }, { 1.78, -0.1 }, { 1.78, 0.1 }, { 1.5, 0.16 } }, 18, BRASS)
	b:box(V(3.1, 0.5, 0.6), 0.12, at(0, -0.98, -1.75) * rot(0.3, 0, 0), DARK) -- dashboard
	-- the crank hole in the bib: this machine can be wound up by hand
	turn(b, at(0, -1.72, -3.2) * rot(0.3, 0, 0) * ZFW, {
		{ 0.3, 0 },
		{ 0.34, 0.1 },
		{ 0.26, 0.14 },
		{ 0.2, 0.06, INK },
		{ 0, 0.06, INK },
	}, 12, BRASS)
end
-- Leather and cloth.
S.hullsoft = function(b: B)
	chest(b, true)
	bellows(b, V(0, -3.7, -0.15), V(0, -2.86, -0.15), 1.5, 1.66, 3, HIDE, 18)
	b:box(V(1.7, 1.9, 0.36), 0.14, at(0, -1.0, 0.78), LEATHER) -- seat back
	-- padded collar around the neck
	local ring = {}
	for i = 1, 30 do
		local a = i / 30 * 2 * pi
		table.insert(ring, V(math.cos(a) * 1.2, 2.66, -0.15 + math.sin(a) * 1.2))
	end
	hoop(b, ring, 0.24, 10, LEATHER)
	-- bedroll under the rear window
	turn(b, at(0, -1.28, 2.42) * XAX, {
		{ 0, -1.62, CREAM },
		{ 0.24, -1.62, CREAM },
		{ 0.26, -1.58, HIDE },
		{ 0.5, -1.6, CREAM },
		{ 0.62, -1.5 },
		{ 0.66, -1.2 },
		{ 0.66, 1.2 },
		{ 0.62, 1.5 },
		{ 0.5, 1.6, CREAM },
		{ 0.26, 1.58, HIDE },
		{ 0.24, 1.62, CREAM },
		{ 0, 1.62, CREAM },
	}, 14, Color3.fromRGB(122, 150, 132))
	for _, x in { -0.8, 0.8 } do
		turn(
			b,
			at(x, -1.28, 2.42) * XAX,
			{ { 0.6, -0.15 }, { 0.72, -0.12 }, { 0.72, 0.12 }, { 0.6, 0.15 } },
			14,
			LEATHER
		)
		b:box(V(0.34, 0.34, 0.12), 0.05, at(x, -1.2, 3.12), BRASS)
	end
end
local function pane(b: B, p1: Vector3, p2: Vector3, p3: Vector3, p4: Vector3)
	for side = 1, 2 do
		local i1, i2, i3, i4 = b:vert(p1, W), b:vert(p2, W), b:vert(p3, W), b:vert(p4, W)
		if side == 1 then
			b:quad(i1, i2, i3, i4)
		else
			b:quad(i4, i3, i2, i1)
		end
	end
end
S.hullglass = function(b: B)
	pane(b, V(1.25, -0.3, 1.74), V(-1.25, -0.3, 1.74), V(-1.25, 1.3, 1.74), V(1.25, 1.3, 1.74))
end
S.hullglow = function(b: B)
	b:box(V(2.2, 0.08, 0.16), 0.03, at(0, 1.4, -1.35), W) -- cabin lamp under the brow
	for _, s in { -1, 1 } do
		turn(
			b,
			at(s * 1.98, -1.5, -2.64) * rot(0.12, -s * 0.42, 0) * ZFW,
			{ { 0.37, 0.1 }, { 0.3, 0.2 }, { 0, 0.25 } },
			14,
			W
		)
	end
end

-- The window: one frame that swings up around Look.Hinge.
local LOW, HIGH = V(0, -0.74, -2.72), V(0, 1.3, -2.0)
local WIDE = 1.6
local TALL = (HIGH - LOW).Magnitude
local TILT = CFrame.fromMatrix((LOW + HIGH) / 2, Vector3.xAxis, (HIGH - LOW).Unit)
S.canopy = function(b: B)
	local path = {}
	for _, p in Craft.round(oct(WIDE * 2, TALL, 0.2), 0.4, 4) do
		table.insert(path, TILT * V(p.X, p.Y, -0.02))
	end
	hoop(b, path, 0.17, 8, CREAM, 0.24)
	for _, x in { -1.2, 1.2 } do
		b:box(V(0.09, TALL, 0.18), 0.04, TILT * at(x, 0, 0), DARK)
	end
	b:tube({
		TILT * V(-0.42, -TALL / 2 + 0.05, -0.2),
		TILT * V(-0.36, -TALL / 2 + 0.12, -0.42),
		TILT * V(0.36, -TALL / 2 + 0.12, -0.42),
		TILT * V(0.42, -TALL / 2 + 0.05, -0.2),
	}, 0.08, 6, BRASS)
	for _, s in { -1, 1 } do
		drum(b, TILT * at(s * 1.05, TALL / 2 + 0.05, -0.05) * XAX, 0.16, 0.6, BRASS)
	end
end
S.canopyglass = function(b: B)
	local x, y = WIDE, TALL / 2
	pane(b, TILT * V(-x, -y, 0), TILT * V(x, -y, 0), TILT * V(x, y, 0), TILT * V(-x, y, 0))
end

-- ---------------------------------------------------------------- head: a small diving helmet with a kind face
S.headA = function(b: B)
	form(b, at(0, -0.8, 0) * rot(pi / 2, 0, 0), {
		{ 0, 1.3, 1.3 },
		{ 0.4, 1.8, 1.8 },
		{ 1.1, 1.86, 1.9 },
		{ 1.55, 1.5, 1.56 },
		{ 1.74, 1.0, 1.1 },
	}, W, { r = 0.66, bevel = 0.22, seg = 3 })
	-- brow and chin guard
	form(b, at(0, 0.5, -0.36) * rot(-0.16, 0, 0), { { 0, 1.9, 0.34 }, { 0.44, 1.84, 0.4 }, { 0.84, 1.4, 0.24 } }, W, {
		r = 0.16,
		bevel = 0.1,
	})
	form(
		b,
		at(0, -0.6, -0.46),
		{ { 0, 1.6, 0.44 }, { 0.44, 1.4, 0.42 }, { 0.68, 1.0, 0.28 } },
		W,
		{ r = 0.16, bevel = 0.1 }
	)
end
S.headworks = function(b: B)
	form(b, at(0, -0.04, -0.5), { { 0, 1.74, 0.74 }, { 0.5, 1.54, 0.68 } }, INK, { r = 0.28, bevel = 0.08 }) -- the visor
	for _, s in { -1, 1 } do
		drum(b, at(s * 1.0, -0.02, 0.12) * rot(0, 0, -s * pi / 2), 0.5, 0.34, BRASS, STEEL)
	end
	-- crest over the crown and a whip aerial
	form(
		b,
		at(0, 0.92, 0.8),
		{ { 0, 0.28, 0.34, 0, -0.2 }, { 0.7, 0.32, 0.5 }, { 1.4, 0.26, 0.26, 0, -0.14 } },
		BRASS,
		{
			r = 0.1,
			bevel = 0.06,
		}
	)
	b:tube(Mesh.curve({ V(1.12, 0.1, 0.2), V(1.24, 0.8, 0.34), V(1.18, 1.6, 0.62) }, 3), 0.04, 5, DARK)
	b:blob(V(0.2, 0.2, 0.2), 1, at(1.18, 1.62, 0.64), BRASS)
	turn(b, at(0, -1.3, 0), { { 0.62, 0 }, { 0.62, 0.6 } }, 14, STEEL)
end
S.eyeA = function(b: B) -- two round lamps with a friendly tilt
	for _, s in { -1, 1 } do
		plate(b, at(s * 0.37, -0.06, -1.0) * rot(0, 0, -s * 0.12), oct(0.5, 0.42, 0.12), 0.08, W, {
			bevel = 0.03,
			round = 0.14,
			puff = 0.03,
		})
	end
end

-- ---------------------------------------------------------------- arms
S.joint = function(b: B) -- the ball the arm hangs on; the orange band says: shoot here
	local ball: { { any } } = {}
	for i = 0, 10 do
		local a = i / 10 * pi
		table.insert(ball, { math.max(0, math.sin(a) * 1.12), -math.cos(a) * 1.12 })
	end
	turn(b, at(0.1, 0, 0) * XAX, ball, 24, STEEL)
	turn(b, at(0.1, 0, 0) * XAX, {
		{ 1.02, -0.26, Craft.INK },
		{ 1.2, -0.2 },
		{ 1.24, -0.1 },
		{ 1.24, 0.1 },
		{ 1.2, 0.2 },
		{ 1.02, 0.26, Craft.INK },
	}, 24, Craft.HOT)
	-- the cup on the body
	turn(b, at(-0.98, 0, 0) * XAX, {
		{ 0.9, -0.5 },
		{ 1.42, -0.46 },
		{ 1.5, -0.3 },
		{ 1.5, 0 },
		{ 1.36, 0.16 },
		{ 0.96, 0.2, INK },
	}, 24, BRASS)
end
-- Your own arm: a steel socket ring that closes around the ball of the shoulder.
S.armworks = function(b: B)
	turn(b, at(-1.12, 0.02, 0) * XAX, {
		{ 0.7, -0.2, INK },
		{ 1.1, -0.24 },
		{ 1.26, -0.1 },
		{ 1.26, 0.3 },
		{ 0.9, 0.5 },
	}, 22, STEEL)
	drum(b, at(1.5, 0.62, 0) * XAX, 0.56, 0.3, BRASS, STEEL)
end
-- The arm that is not there yet: one single skin from the shoulder to the fist, so nothing shows through it.
S.hollowarm = function(b: B)
	local way = Mesh.curve({
		V(0, 2.1, 0),
		V(0, 0.8, 0.05),
		V(0, -0.5, 0.25),
		V(0, -1.7, 0.2),
		V(0, -2.3, -0.7),
		V(0, -2.4, -2.1),
		V(0, -2.4, -3.3),
		V(0, -2.4, -3.8),
	}, 5)
	local fat = { 0.2, 1.62, 1.16, 1.22, 1.3, 1.12, 1.0, 0.2 }
	b:tube(way, function(t: number): number
		local q = t * 7
		local i = math.min(6, math.floor(q))
		local e = q - i
		if i == 0 or i == 6 then -- round ends
			e = if i == 0 then math.sqrt(1 - (1 - e) ^ 2) else 1 - math.sqrt(1 - e * e)
		else
			e = e * e * (3 - 2 * e)
		end
		return fat[i + 1] + (fat[i + 2] - fat[i + 1]) * e
	end, 22, W)
end
S.pauldron = function(b: B)
	-- the cap: it sits on the arm, moves with it, and reaches in over the joint
	form(b, at(-1.72, 0.72, 0) * OUT, {
		{ 0, 2.2, 1.4, 0, 0.1 },
		{ 0.6, 3.1, 2.2, 0, 0.14 },
		{ 1.6, 3.5, 2.56, 0, 0.1 },
		{ 2.6, 3.2, 2.2, 0, -0.06 },
		{ 3.24, 2.3, 1.5, 0, -0.26 },
	}, W, { r = 0.92, bevel = 0.4, seg = 3, cuts = { 0.52 } })
	-- the upper arm: a sleeve that ends in the hinge of the elbow
	form(b, at(0, 0, 0.16) * DOWN, {
		{ 0, 1.9, 2.0 },
		{ 0.6, 2.06, 2.2 },
		{ 1.3, 2.0, 2.1 },
		{ 1.95, 1.8, 1.6, 0, -0.1 },
	}, W, { r = 0.7, bevel = 0.3, seg = 3, cuts = { 0.86 } })
end
S.forearmworks = function(b: B)
	Craft.hinge(b, at(0, 0.62, 0.34) * XAX, 0.82, 2.74)
	turn(
		b,
		at(0, -0.3, -1.12) * ZFW,
		{ { 1.0, -0.1 }, { 1.3, -0.04 }, { 1.34, 0.08 }, { 1.26, 0.22 }, { 1.0, 0.26 } },
		24,
		BRASS
	)
	drum(b, at(0, -0.36, 1.5) * ZBK, 0.66, 0.3, STEEL, BRASS)
end
S.forearm = function(b: B) -- a gauntlet that holds the weapon out in front
	form(b, at(0, -0.3, 1.48), {
		{ 0, 1.7, 1.7, 0, 0 },
		{ 0.5, 2.2, 2.3, 0, 0.04 },
		{ 1.4, 2.46, 2.5, 0, 0.02 },
		{ 2.3, 2.6, 2.54 },
		{ 2.72, 2.4, 2.36 },
	}, W, { r = 0.74, bevel = 0.3, seg = 3, cuts = { 2.1 } })
end

-- The first weapon: a big fist with a twin popgun strapped on top.
S.blaster = function(b: B)
	form(b, at(0, 1.08, 1.25), {
		{ 0, 1.1, 0.7 },
		{ 0.4, 1.5, 0.96 },
		{ 1.9, 1.46, 0.96 },
		{ 2.3, 1.2, 0.74 },
	}, W, { r = 0.3, bevel = 0.16, cuts = { 0.75 } })
end
S.blasterworks = function(b: B)
	turn(b, at(0, -0.1, 1.0) * ZFW, { { 0.6, -0.2 }, { 0.78, 0 }, { 0.78, 0.4 }, { 0.6, 0.6 } }, 14, STEEL)
	-- palm, four fingers and a thumb
	form(b, at(0, -0.15, 0.62), { { 0, 1.5, 1.4 }, { 0.5, 2.1, 1.86 }, { 1.3, 2.16, 1.8 }, { 1.6, 1.9, 1.5 } }, DARK, {
		r = 0.36,
		bevel = 0.18,
	})
	for i = 0, 3 do
		local x = -0.81 + i * 0.54
		form(
			b,
			at(x, 0.18, -0.72),
			{ { 0, 0.48, 0.72 }, { 0.62, 0.46, 0.66 } },
			STEEL,
			{ r = 0.14, bevel = 0.12, seg = 1 }
		)
		form(
			b,
			at(x, 0.05, -1.14) * DOWN,
			{ { 0, 0.44, 0.48 }, { 0.84, 0.4, 0.42 } },
			STEEL,
			{ r = 0.13, bevel = 0.1, seg = 1 }
		)
	end
	form(
		b,
		at(-1.12, -0.3, 0.1) * rot(0, -0.35, 0),
		{ { 0, 0.5, 0.56 }, { 1.0, 0.44, 0.48 } },
		STEEL,
		{ r = 0.15, bevel = 0.12, seg = 1 }
	)
	for _, s in { -1, 1 } do
		turn(b, at(s * 0.36, 1.1, -0.9) * ZFW, {
			{ 0.3, 0 },
			{ 0.3, 1.7 },
			{ 0.4, 1.74, BRASS },
			{ 0.42, 2.3, BRASS },
			{ 0.34, 2.4, BRASS },
			{ 0.24, 2.36, INK },
			{ 0.22, 1.9, INK },
			{ 0, 1.9, INK },
		}, 12, STEEL)
	end
	b:box(V(1.2, 0.2, 0.34), 0.06, at(0, 1.1, -1.75), BRASS)
end

-- ---------------------------------------------------------------- hips and legs, drawn down from their own pivots
S.pelvis = function(b: B)
	-- a wide belt that rides over both hip joints, and the seat between them
	form(b, at(0, 0.98, 0) * DOWN, {
		{ 0, 2.9, 2.0 },
		{ 0.3, 4.1, 2.6 },
		{ 0.62, 4.3, 2.7 },
		{ 0.96, 4.0, 2.4 },
	}, W, { r = 0.7, bevel = 0.24, seg = 3 })
	form(b, at(0, 0.3, 0) * DOWN, {
		{ 0, 2.1, 2.3 },
		{ 0.6, 2.0, 2.2 },
		{ 1.3, 1.4, 1.6 },
		{ 1.7, 0.8, 1.0 },
	}, W, { r = 0.5, bevel = 0.24 })
	plate(b, at(0, 0.0, -1.34) * rot(-0.16, 0, 0), {
		V2(0.4, -1.1),
		V2(0.82, 0.1),
		V2(0.82, 0.8),
		V2(-0.82, 0.8),
		V2(-0.82, 0.1),
		V2(-0.4, -1.1),
	}, 0.36, W, { bevel = 0.14, line = 0.12, round = 0.24 })
end
S.pelvisworks = function(b: B) -- the balls the legs turn on, each in a brass cup
	for _, s in { -1, 1 } do
		local ball: { { any } } = {}
		for i = 0, 9 do
			local a = i / 9 * pi
			table.insert(ball, { math.max(0, math.sin(a) * 1.02), -math.cos(a) * 1.02 })
		end
		turn(b, at(s * 1.98, 0, 0) * rot(0, 0, -s * pi / 2), ball, 22, STEEL)
		turn(b, at(s * 1.1, 0, 0) * rot(0, 0, -s * pi / 2), {
			{ 0.7, -0.2 },
			{ 1.06, -0.14 },
			{ 1.1, 0 },
			{ 1.02, 0.2 },
			{ 0.8, 0.22, INK },
		}, 22, BRASS)
		drum(b, at(s * 3.0, 0, 0) * rot(0, 0, -s * pi / 2), 0.5, 0.6, STEEL)
	end
end
S.hipball = function(b: B) -- the hip plate: a skirt over the top of the thigh
	form(b, at(1.12, 1.06, 0) * rot(0, 0, 0.13) * DOWN, {
		{ 0, 0.6, 1.7 },
		{ 0.5, 0.86, 2.5 },
		{ 1.3, 0.86, 2.8 },
		{ 2.1, 0.7, 2.4 },
		{ 2.5, 0.5, 1.7 },
	}, W, { r = 0.4, bevel = 0.24, cuts = { 2.0 } })
end
S.thigh = function(b: B)
	form(b, at(0, -0.1, 0) * DOWN, {
		{ 0, 1.7, 1.8 },
		{ 0.4, 2.1, 2.3 },
		{ 1.2, 2.06, 2.24 },
		{ 1.9, 1.7, 1.8 },
		{ 2.36, 1.46, 1.5 },
	}, W, { r = 0.76, bevel = 0.3, seg = 3, cuts = { 1.7 } })
end
S.thighworks = function(b: B)
	form(b, at(0, -0.1, 0.05) * DOWN, { { 0, 1.0, 1.0 }, { 3.0, 0.9, 0.96 } }, DARK, { r = 0.26, bevel = 0.1 })
	bellows(b, V(0, -2.3, 0), V(0, -2.95, 0), 0.84, 0.84, 2, HIDE, 16)
	-- one thick piston behind the leg
	turn(b, at(0, 0, 1.0), {
		{ 0.2, -3.2 },
		{ 0.22, -3.16 },
		{ 0.22, -2.1 },
		{ 0.32, -2.06, BRASS },
		{ 0.42, -1.98, BRASS },
		{ 0.42, -1.74, BRASS },
		{ 0.34, -1.7, DARK },
		{ 0.34, -0.8, DARK },
		{ 0.42, -0.76, BRASS },
		{ 0.42, -0.6, BRASS },
		{ 0.2, -0.5, BRASS },
	}, 14, STEEL)
end
S.shin = function(b: B)
	form(b, at(0, -0.4, 0) * DOWN, {
		{ 0, 1.6, 1.6 },
		{ 0.5, 2.1, 2.2, 0, 0 },
		{ 1.5, 2.5, 2.8, 0, 0.08 },
		{ 2.4, 2.66, 3.0, 0, 0.06 },
		{ 2.84, 2.4, 2.7, 0, 0.02 },
	}, W, { r = 0.8, bevel = 0.3, seg = 3, cuts = { 0.8 } })
	-- knee cap
	form(b, at(0, 0.02, -0.5), {
		{ 0, 1.6, 1.8 },
		{ 0.4, 1.6, 1.76 },
		{ 0.72, 1.3, 1.44 },
		{ 0.9, 0.9, 1.0 },
	}, W, { r = 0.6, bevel = 0.24, seg = 3 })
end
S.shinworks = function(b: B)
	Craft.hinge(b, XAX, 0.8, 2.3)
	turn(b, at(0, -3.26, 0), { { 1.0, -0.26 }, { 1.2, -0.2 }, { 1.24, 0 }, { 1.2, 0.2 }, { 1.0, 0.26 } }, 20, HIDE)
	vents(b, at(0, -1.95, 1.46) * BACK * rot(-0.06, 0, 0), 0.9, 0.8, 3, STEEL)
end
S.foot = function(b: B) -- pivot at the ankle, sole 0.92 below; the biggest boots in the valley
	form(b, at(0, -0.2, 1.95), {
		{ 0, 2.2, 0.9, 0, -0.1 },
		{ 0.6, 2.9, 1.3, 0, 0.02 },
		{ 1.7, 3.2, 1.6, 0, 0.14 },
		{ 2.7, 3.4, 1.4, 0, 0.04 },
		{ 3.6, 3.5, 1.1, 0, -0.1 },
	}, W, { r = 0.56, bevel = 0.3, seg = 3 })
end
S.footworks = function(b: B)
	-- thick sole with a heel
	form(b, at(0, -0.74, 2.1), {
		{ 0, 2.3, 0.36 },
		{ 0.6, 3.1, 0.38 },
		{ 2.6, 3.5, 0.38 },
		{ 4.4, 3.9, 0.38 },
		{ 5.1, 3.5, 0.38 },
		{ 5.5, 2.7, 0.34 },
	}, DARK, { r = 0.12, bevel = 0.1, seg = 1 })
	-- toe cap, and the brass band that holds it
	form(b, at(0, -0.24, -1.34), {
		{ 0, 3.5, 1.1, 0, 0 },
		{ 0.6, 3.66, 1.16, 0, 0 },
		{ 1.3, 3.4, 1.02, 0, -0.06 },
		{ 1.96, 2.6, 0.72, 0, -0.18 },
	}, STEEL, { r = 0.56, bevel = 0.34, seg = 3 })
	form(b, at(0, -0.2, -1.2), { { 0, 3.72, 1.24 }, { 0.32, 3.76, 1.22 } }, BRASS, { r = 0.56, bevel = 0.08, seg = 3 })
	Craft.hinge(b, XAX, 0.6, 2.1)
end

return { Draw = S, Mirror = { "yoke", "sideplate", "pauldron", "armworks", "hipball" } }
