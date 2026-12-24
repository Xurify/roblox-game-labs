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
local form, plate, turn, drum = Craft.form, Craft.plate, Craft.turn, Craft.drum
local bellows, hoop, vents, oct, mul = Craft.bellows, Craft.hoop, Craft.vents, Craft.oct, Craft.mul

local DOWN = rot(-pi / 2, 0, 0) -- a form travels down
local OUT = rot(0, -pi / 2, 0) -- a form travels to +X, its width is front to back
local ZFW = rot(-pi / 2, 0, 0) -- the top of a turned part faces forward
local ZBK = rot(pi / 2, 0, 0)
local XAX = rot(0, 0, -pi / 2) -- the top of a turned part faces +X
local BACK = rot(0, pi, 0)

local S: { [string]: (B) -> () } = {}

-- ---------------------------------------------------------------- the chest: a bowl with a glass wheelhouse on top.
-- It has no head and no eyes. Enemies have faces; where you look for yours, you find the person who drives.
-- {height, half width, front, back}
local RINGS = {
	{ -2.95, 1.6, -1.55, 1.3 },
	{ -2.78, 1.85, -1.95, 1.45 },
	{ -2.3, 2.2, -2.5, 1.66 },
	{ -1.6, 2.66, -2.96, 1.8 },
	{ -0.9, 3.02, -3.1, 1.84 },
	{ -0.3, 3.2, -3.0, 1.84 },
	{ 0.5, 3.3, -2.78, 1.82 },
	{ 0.85, 3.16, -2.64, 1.8 },
	{ 1.06, 2.9, -2.48, 1.78 },
	{ 1.18, 2.5, -2.3, 1.74 },
}
-- The same body in smaller steps, on one flowing curve.
local ROWS = Craft.flow(RINGS, 0.24)
local HOLE = 1.74 -- how far the front runs straight before it turns the corner
local REAR = 1.3
-- the glass: a lower ring that stands on the rim of the bowl, and an upper one under the roof
local SILL, HEAD = { 1.2, 2.5, -2.3, 1.74 }, { 4.02, 2.2, -1.8, 1.5 }
local function bow(x: number, w: number): number
	return 0.62 * (x / w) ^ 2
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
-- Corner i of the wheelhouse, t from the sill to the roof. 1 is the middle of the front, 5 ends the windscreen,
-- 11 is the middle of a side and 18 the middle of the back.
local function post(i: number, side: number, t: number): Vector3
	local p = half(SILL)[i]:Lerp(half(HEAD)[i], t)
	return V(p.X * side, p.Y, p.Z)
end
local function around(t: number): { Vector3 }
	local out = {}
	for i = 1, 18 do
		table.insert(out, post(i, -1, t))
	end
	for i = 17, 2, -1 do
		table.insert(out, post(i, 1, t))
	end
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
	for i = 1, #rows - 1 do
		for k = 1, count do
			local j = k % count + 1
			local p, q = rows[i], rows[i + 1]
			if inside then
				b:quad(q[k], q[j], p[j], p[k])
			else
				b:quad(p[k], p[j], q[j], q[k])
			end
		end
	end
	-- closed underneath, open at the top: that is where you sit
	local mid = b:vert(V(0, body[1][1], (body[1][3] + body[1][4]) / 2), if inside then HIDE else mul(W, 0.8))
	for k = 1, count do
		local j = k % count + 1
		if inside then
			b:tri(mid, rows[1][k], rows[1][j])
		else
			b:tri(mid, rows[1][j], rows[1][k])
		end
	end
end

S.hull = function(b: B)
	chest(b, false)
	-- the roof: one thick rounded cap, held up by four stout posts. None of them stands behind the pilot.
	form(b, at(0, 4.42, 1.86), {
		{ 0, 3.5, 0.5, 0, -0.06 },
		{ 0.5, 4.4, 0.86 },
		{ 1.6, 4.86, 1.06, 0, 0.04 },
		{ 3.0, 4.7, 1.0 },
		{ 3.9, 4.0, 0.7, 0, -0.06 },
	}, W, { r = 0.42, bevel = 0.26 })
	for _, s in { -1, 1 } do
		for i, r in { [6] = 0.2, [11] = 0.22 } do
			b:tube({ post(i, s, -0.05), post(i, s, 0.5), post(i, s, 1.03) }, r, 10, mul(W, 0.95))
		end
	end
	-- cheeks bent around the shell
	for _, s in { -1, 1 } do
		plate(
			b,
			CFrame.identity,
			if s > 0
				then { V2(2.02, -0.9), V2(3.7, -1.25), V2(4.5, -0.1), V2(4.3, 0.86), V2(2.02, 0.86) }
				else { V2(-2.02, -0.9), V2(-2.02, 0.86), V2(-4.3, 0.86), V2(-4.5, -0.1), V2(-3.7, -1.25) },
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
	form(b, at(2.3, 1.5, -0.15) * rot(0, 0, -0.3) * OUT, {
		{ 0, 1.9, 0.6, 0, -0.04 },
		{ 0.4, 2.7, 0.96 },
		{ 0.9, 2.9, 1.1 },
		{ 1.4, 2.6, 0.9, 0, -0.06 },
		{ 1.7, 2.1, 0.64, 0, -0.12 },
	}, W, { r = 0.44, bevel = 0.24 })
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
	}, 0.66, W, { bevel = 0.16, round = 0.34, wrap = girth, fill = 2 }) -- plain: a line or a ring here reads as a mouth
end

-- Second colour: brow and neck plate.
S.hulltrim = function(b: B)
	-- a visor over the windscreen, like the peak of a cap
	form(b, at(0, 4.22, -1.35) * rot(-0.12, 0, 0), {
		{ 0, 4.3, 0.44 },
		{ 0.6, 4.2, 0.46 },
		{ 1.05, 3.6, 0.3 },
	}, W, { r = 0.2, bevel = 0.14 })
end
-- Your name goes on this plate (Mech/Rig writes it on the side that faces -Z).
S.nameplate = function(b: B)
	plate(b, CFrame.identity, oct(3.0, 0.72, 0.16), 0.16, W, { bevel = 0.06, round = 0.16 })
end
-- Brass and steel.
S.hullworks = function(b: B)
	-- the rail the glass stands in, a slimmer one under the roof, and slim corners at the back
	hoop(b, around(0), 0.15, 9, BRASS, 0.2)
	hoop(b, around(0.985), 0.1, 7, BRASS)
	for _, s in { -1, 1 } do
		b:tube({ post(14, s, 0), post(14, s, 1) }, 0.08, 7, BRASS)
		-- a guard rail on brackets, outside the side glass
		local rail = {}
		for i = 8, 13 do
			local p = post(i, s, 0.24)
			table.insert(rail, V(p.X * 1.09, p.Y, p.Z))
		end
		b:tube(rail, 0.08, 7, STEEL)
	end
	-- on the roof: three work lamps in a row, a beacon, an aerial and a grab rail
	for i = -1, 1 do
		turn(
			b,
			at(i * 1.05, 5.04, -1.05) * ZFW,
			{ { 0.2, -0.3 }, { 0.36, -0.2 }, { 0.42, 0.1 }, { 0.36, 0.26 }, { 0.3, 0.14, INK }, { 0, 0.14, INK } },
			14,
			BRASS
		)
		b:box(V(0.16, 0.3, 0.2), 0.04, at(i * 1.05, 4.82, -1.0), STEEL)
	end
	turn(b, at(-1.75, 4.78, 0.3), { { 0.34, 0 }, { 0.36, 0.12 }, { 0.26, 0.2 }, { 0, 0.2 } }, 14, STEEL)
	b:tube(Mesh.curve({ V(1.85, 4.7, 0.7), V(1.95, 5.6, 0.85), V(1.85, 6.6, 1.2) }, 4), 0.045, 5, DARK)
	b:blob(V(0.22, 0.22, 0.22), 1, at(1.85, 6.65, 1.22), BRASS)
	for _, s in { -1, 1 } do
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
			Mesh.curve({ V(s * 1.98, 1.05, 2.2), V(s * 2.3, 1.2, 2.15), V(s * 2.6, 0.9, 1.7), V(s * 2.7, 0.6, 1.3) }, 3),
			0.13,
			7,
			STEEL
		)
	end
	-- waist ring and the pin the legs turn on
	turn(b, at(0, -3.02, -0.15), { { 1.5, -0.16 }, { 1.78, -0.1 }, { 1.78, 0.1 }, { 1.5, 0.16 } }, 18, BRASS)
	b:box(V(3.1, 0.5, 0.6), 0.12, at(0, 0.98, -1.75) * rot(0.3, 0, 0), DARK) -- dashboard
end
-- Leather and cloth.
S.hullsoft = function(b: B)
	chest(b, true)
	bellows(b, V(0, -3.7, -0.15), V(0, -2.86, -0.15), 1.5, 1.66, 3, HIDE, 18)
	b:box(V(1.8, 1.7, 0.36), 0.14, at(0, 0.0, 1.0), LEATHER) -- a low seat back: it ends under your shoulders
	form(b, at(0, 3.96, 1.3), { { 0, 3.4, 0.12 }, { 2.7, 3.4, 0.12 } }, HIDE, { r = 0.05, bevel = 0.04 }) -- ceiling
	-- a padded rim inside the rail
	local pad = {}
	for _, p in around(0) do
		table.insert(pad, V(p.X * 0.94, 1.14, p.Z * 0.94))
	end
	hoop(b, pad, 0.17, 8, LEATHER)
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
S.hullglass = function(b: B) -- sides and back, round the corner without a gap
	for _, s in { -1, 1 } do
		for i = 5, 17 do
			pane(b, post(i, s, 0), post(i + 1, s, 0), post(i + 1, s, 1), post(i, s, 1))
		end
	end
end
S.hullglow = function(b: B) -- the work lamps
	for i = -1, 1 do
		turn(b, at(i * 1.05, 5.04, -1.05) * ZFW, { { 0.29, 0.16 }, { 0.24, 0.22 }, { 0, 0.26 } }, 14, W)
	end
end
S.cabinglow = function(b: B) -- the light you sit in: a warm ring under the ceiling, open at the front
	local ring = {}
	for i = 6, 18 do
		local p = post(i, 1, 0.965)
		table.insert(ring, V(p.X * 0.93, p.Y, p.Z * 0.93))
	end
	for i = 17, 6, -1 do
		local p = post(i, -1, 0.965)
		table.insert(ring, V(p.X * 0.93, p.Y, p.Z * 0.93))
	end
	b:tube(ring, 0.055, 6, W)
end
S.beaconglow = function(b: B)
	turn(b, at(-1.75, 4.96, 0.3), { { 0.24, 0 }, { 0.24, 0.26 }, { 0.16, 0.38 }, { 0, 0.42 } }, 14, W)
end

-- The windscreen: one frame that swings up around Look.Hinge.
S.canopy = function(b: B)
	local path = {}
	for i = 5, 1, -1 do
		table.insert(path, post(i, -1, 0.05))
	end
	for i = 2, 5 do
		table.insert(path, post(i, 1, 0.05))
	end
	for i = 5, 1, -1 do
		table.insert(path, post(i, 1, 0.95))
	end
	for i = 2, 5 do
		table.insert(path, post(i, -1, 0.95))
	end
	hoop(b, path, 0.13, 8, CREAM, 0.18)
	local low = post(1, 1, 0.1)
	b:tube(
		{ low + V(-0.5, 0, 0), low + V(-0.42, 0.04, -0.26), low + V(0.42, 0.04, -0.26), low + V(0.5, 0, 0) },
		0.08,
		6,
		BRASS
	)
	for _, s in { -1, 1 } do
		drum(b, at(post(2, s, 0.97)) * XAX, 0.15, 0.5, BRASS)
	end
end
S.canopyglass = function(b: B)
	for _, s in { -1, 1 } do
		for i = 1, 4 do
			pane(b, post(i, s, 0.05), post(i + 1, s, 0.05), post(i + 1, s, 0.95), post(i, s, 0.95))
		end
	end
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
	local fat = { 0.2, 1.62, 1.0, 1.12, 1.3, 1.0, 1.22, 0.2 }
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
