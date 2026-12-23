--!strict
--!native
-- Craft: armour and fittings for painted, stylised machines, on top of Kit/Mesh.
-- Every form has a wide rounded bevel that is painted lighter than the face next to it, and engraved lines
-- that are painted darker, so the light is in the paint. Finish a sculpt with Craft.glaze: soft light from
-- above, cool shadows, and darkness where parts meet. Build with smooth = 50, so big faces stay flat.
local Mesh = require(script.Parent.Mesh)

local Craft = {}
export type B = Mesh.Builder

local V = Vector3.new
local V2 = Vector2.new
local at = CFrame.new
local rot = CFrame.Angles
local pi = math.pi
local FACE, CREASE = 0.87, 0.4
Craft.unit = 1 -- how many units a robot unit is in what is being drawn; bigger things need no finer mesh

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
Craft.W = Color3.new(1, 1, 1)
Craft.STEEL = rgb(96, 112, 136)
Craft.DARK = rgb(62, 72, 90)
Craft.INK = rgb(30, 33, 44)
Craft.BRASS = rgb(222, 150, 52)
Craft.LEATHER = rgb(156, 92, 58)
Craft.HIDE = rgb(112, 64, 44)
Craft.CREAM = rgb(250, 238, 212)
Craft.HOT = rgb(255, 150, 60)

local function mul(c: Color3, k: number): Color3
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
Craft.mul = mul

-- Loops of points with a colour for every point; same rules as Mesh.loft.
type Loop = { p: { Vector3 }, c: { Color3 } }
local function skin(b: B, loops: { Loop }, open: boolean?)
	local ids: { { number } } = {}
	for i, l in loops do
		local row = table.create(#l.p, 0)
		for k, p in l.p do
			row[k] = b:vert(p, l.c[k])
		end
		ids[i] = row
	end
	local n = #loops[1].p
	for i = 1, #ids - 1 do
		local a, c = ids[i], ids[i + 1]
		for k = 1, n do
			local j = k % n + 1
			b:quad(a[k], a[j], c[j], c[k])
		end
	end
	if open then
		return
	end
	for side, row in { ids[1], ids[#ids] } do
		local loop = if side == 1 then loops[1] else loops[#loops]
		local mid = Vector3.zero
		for _, p in loop.p do
			mid += p
		end
		local m = b:vert(mid / n, loop.c[1])
		for k = 1, n do
			local j = k % n + 1
			if side == 1 then
				b:tri(m, row[j], row[k])
			else
				b:tri(m, row[k], row[j])
			end
		end
	end
end
Craft.skin = skin

export type Form = {
	r: number?, -- corner radius (default a third of the smaller side)
	bevel: number?, -- how far the ends are rounded over
	cuts: { number }?, -- engraved lines around the form, by distance along it
	face: number?, -- brightness of the flat faces, edges are 1
	seg: number?, -- points in a corner arc (default 2 steps)
	hard: boolean?, -- keep the stations as kinks instead of one flowing curve
}

-- Puts more stations between the given ones, on a curve that never swings past them: a swelling form then
-- bends in one sweep instead of showing a facet for every station.
local function flow(st: { { number } }, step: number): { { number } }
	local n = #st
	local function slope(i: number, k: number): number
		if i == 1 or i == n then
			local a, c = if i == 1 then st[1] else st[n - 1], if i == 1 then st[2] else st[n]
			return ((c[k] or 0) - (a[k] or 0)) / math.max(1e-4, c[1] - a[1])
		end
		local p, q, s = st[i - 1], st[i], st[i + 1]
		local d0 = ((q[k] or 0) - (p[k] or 0)) / math.max(1e-4, q[1] - p[1])
		local d1 = ((s[k] or 0) - (q[k] or 0)) / math.max(1e-4, s[1] - q[1])
		return if d0 * d1 <= 0 then 0 else 2 * d0 * d1 / (d0 + d1)
	end
	local out = {}
	for i = 1, n - 1 do
		local a, c = st[i], st[i + 1]
		local h = c[1] - a[1]
		local steps = math.max(1, math.round(h / step))
		for j = 0, steps - 1 do
			local t = j / steps
			local t2, t3 = t * t, t * t * t
			local row = { a[1] + h * t }
			for k = 2, 5 do
				row[k] = (2 * t3 - 3 * t2 + 1) * (a[k] or 0)
					+ (t3 - 2 * t2 + t) * h * slope(i, k)
					+ (3 * t2 - 2 * t3) * (c[k] or 0)
					+ (t3 - t2) * h * slope(i + 1, k)
			end
			table.insert(out, row)
		end
	end
	table.insert(out, st[n])
	return out
end

Craft.flow = flow

-- A rounded box that may swell and taper: stations {along, width, height, x?, y?} travel along the look vector.
function Craft.form(b: B, cf: CFrame, st: { { number } }, color: Color3, form: Form?)
	local o: Form = form or {}
	local first, last = st[1], st[#st]
	local size = math.huge
	for _, s in st do
		size = math.min(size, s[2], s[3])
	end
	local r0 = o.r or size * 0.33
	local seg = o.seg or 2
	if r0 >= 0.3 and Craft.unit == 1 then
		seg += 1
	end
	if Craft.unit > 1 and r0 < 4 then
		seg = math.min(seg, 2)
	end
	if #st >= 4 and not o.hard and Craft.unit < 6 then
		st = flow(st, math.max(0.24, (last[1] - first[1]) / (if Craft.unit > 1 then 4 else 14)))
	end
	local bevel = math.min(o.bevel or 0.2, (last[1] - first[1]) * 0.45, size * 0.45)
	local lit, face, dark = color, mul(color, o.face or FACE), mul(color, CREASE)
	local function where(z: number): (number, number, number, number)
		local i = 1
		while i < #st - 1 and z > st[i + 1][1] do
			i += 1
		end
		local s, e = st[i], st[i + 1]
		local t = math.clamp((z - s[1]) / math.max(1e-4, e[1] - s[1]), 0, 1)
		local function mix(k: number): number
			local p: number, q: number = s[k] or 0, e[k] or 0
			return p + (q - p) * t
		end
		return mix(2), mix(3), mix(4), mix(5)
	end
	local function ring(z: number, inset: number, flat: Color3, edge: Color3): Loop
		local w0: number, h0: number, x: number, y: number = where(z)
		local w: number, h: number = math.max(w0 - inset * 2, 0.02), math.max(h0 - inset * 2, 0.02)
		local r = math.max(math.min(r0, w * 0.49 + inset, h * 0.49 + inset) - inset, 0.01)
		local fx, fy = w / 2 - r, h / 2 - r
		local ex, ey = math.min(0.2, fx * 0.45), math.min(0.2, fy * 0.45)
		local loop: Loop = { p = {}, c = {} }
		local function point(px: number, py: number, c: Color3)
			table.insert(loop.p, cf * V(px + x, py + y, -z))
			table.insert(loop.c, c)
		end
		for i, q in { V2(1, -1), V2(-1, -1), V2(-1, 1), V2(1, 1) } do
			local a = -(i - 1) * pi / 2
			local cx, cy = q.X * fx, q.Y * fy
			if i % 2 == 1 then
				point(q.X * w / 2, q.Y * (fy - ey), flat)
			else
				point(q.X * (fx - ex), q.Y * h / 2, flat)
			end
			for k = 0, seg do
				local t = a - k / seg * pi / 2
				point(cx + math.cos(t) * r, cy + math.sin(t) * r, edge)
			end
			if i % 2 == 1 then
				point(q.X * (fx - ex), q.Y * h / 2, flat)
			else
				point(q.X * w / 2, q.Y * (fy - ey), flat)
			end
		end
		return loop
	end
	local loops: { Loop } = {}
	local z0, z1 = first[1], last[1]
	local lip = math.min(0.16, (z1 - z0) * 0.1)
	table.insert(loops, ring(z0, bevel + math.min(0.14, size * 0.12), face, face))
	table.insert(loops, ring(z0, bevel, lit, lit))
	table.insert(loops, ring(z0 + bevel * 0.3, bevel * 0.3, lit, lit))
	table.insert(loops, ring(z0 + bevel, 0, lit, lit))
	local mids: { { number } } = { { z0 + bevel + lip, 0 }, { z1 - bevel - lip, 0 } }
	for i = 2, #st - 1 do
		local z = st[i][1]
		if z > z0 + bevel + lip * 1.5 and z < z1 - bevel - lip * 1.5 then
			table.insert(mids, { z, 0 })
		end
	end
	for _, z in o.cuts or {} do
		table.insert(mids, { z - 0.075, 0 })
		table.insert(mids, { z - 0.03, 1 })
		table.insert(mids, { z + 0.03, 1 })
		table.insert(mids, { z + 0.075, 0 })
	end
	table.sort(mids, function(a: { number }, c: { number }): boolean
		return a[1] < c[1]
	end)
	for _, m in mids do
		table.insert(loops, if m[2] == 1 then ring(m[1], 0.05, dark, dark) else ring(m[1], 0, face, lit))
	end
	table.insert(loops, ring(z1 - bevel, 0, lit, lit))
	table.insert(loops, ring(z1 - bevel * 0.3, bevel * 0.3, lit, lit))
	table.insert(loops, ring(z1, bevel, lit, lit))
	table.insert(loops, ring(z1, bevel + math.min(0.14, size * 0.12), face, face))
	skin(b, loops)
end

-- Moves every edge of a convex, counter-clockwise outline inwards.
local function shrink(out: { Vector2 }, d: number): { Vector2 }
	local n = #out
	local res = table.create(n, Vector2.zero)
	for i = 1, n do
		local p, q, s = out[(i - 2) % n + 1], out[i], out[i % n + 1]
		local a, c = (q - p).Unit, (s - q).Unit
		local na, nc = V2(-a.Y, a.X), V2(-c.Y, c.X)
		local m = na + nc
		local k = m:Dot(na)
		res[i] = q + (if k > 0.15 then m / k else na) * d
	end
	return res
end

-- Rounds the corners of an outline.
function Craft.round(points: { Vector2 }, r: number, seg: number?): { Vector2 }
	local n, out = #points, {}
	local steps = seg or 2
	for i = 1, n do
		local p, q, s = points[(i - 2) % n + 1], points[i], points[i % n + 1]
		local d = math.min(r, (p - q).Magnitude * 0.45, (s - q).Magnitude * 0.45)
		local a, c = q + (p - q).Unit * d, q + (s - q).Unit * d
		for k = 0, steps do
			local t = k / steps
			table.insert(out, a:Lerp(q, t):Lerp(q:Lerp(c, t), t))
		end
	end
	return out
end

export type Plate = {
	bevel: number?,
	line: number?, -- an engraved line this far inside the edge
	puff: number?, -- how far the middle swells out
	round: number?,
	seg: number?,
	rim: Color3?, -- colour of the band outside the line
	wrap: ((p: Vector3) -> Vector3)?, -- bends the plate around a body; cf is not used then
	fill: number?, -- extra loops in the middle, so that a bent plate follows its body
}
-- An armour plate: a convex outline in XY (counter-clockwise), its good side to -Z of cf.
function Craft.plate(b: B, cf: CFrame, outline: { Vector2 }, depth: number, color: Color3, plate: Plate?)
	local o: Plate = plate or {}
	local base = Craft.round(outline, o.round or 0.3, o.seg or (if o.wrap then 4 else 3))
	if o.wrap then -- short edges, so that a bent plate follows its body instead of cutting the corner
		local fine = {}
		for i, p in base do
			local q = base[i % #base + 1]
			local steps = math.max(1, math.ceil((q - p).Magnitude / 0.34))
			for k = 0, steps - 1 do
				table.insert(fine, p:Lerp(q, k / steps))
			end
		end
		base = fine
	end
	local reach = 0
	for _, p in base do
		reach = math.max(reach, p.Magnitude)
	end
	local bevel = o.bevel or 0.2
	local puff = o.puff or 0
	local rim = o.rim or color
	local bend: (Vector3) -> Vector3 = o.wrap or function(spot: Vector3): Vector3
		return cf * spot
	end
	local loops: { Loop } = {}
	local function loop(inset: number, z: number, c: Color3)
		local l: Loop = { p = {}, c = {} }
		local pts = shrink(base, inset)
		for i = #pts, 1, -1 do
			local q = pts[i]
			local k = 1 - (q.Magnitude / reach) ^ 2
			local spot = V(q.X, q.Y, z - puff * math.max(0, k))
			table.insert(l.p, bend(spot))
			table.insert(l.c, c)
		end
		table.insert(loops, l)
	end
	local back, front = depth / 2, -depth / 2
	loop(bevel * 0.5, back, mul(rim, 0.6))
	loop(0, back - bevel * 0.4, mul(rim, 0.8))
	loop(0, front + bevel, rim)
	loop(bevel * 0.3, front + bevel * 0.3, rim)
	loop(bevel, front, rim)
	local e = bevel
	if o.line then
		local l = bevel + (o.line :: number)
		loop(bevel + math.min(0.1, (o.line :: number) * 0.4), front, mul(rim, FACE))
		loop(l, front, mul(rim, 0.95))
		loop(l + 0.03, front + 0.07, mul(rim, CREASE))
		loop(l + 0.08, front + 0.07, mul(color, CREASE))
		loop(l + 0.13, front - 0.02, color)
		e = l + 0.13
	end
	loop(e + 0.12, front - 0.02, mul(color, FACE))
	if o.fill then
		local last = shrink(base, e + 0.12)
		local mid = Vector2.zero
		for _, q in last do
			mid += q
		end
		mid /= #last
		for i = 1, o.fill :: number do
			local l: Loop = { p = {}, c = {} }
			for k = #last, 1, -1 do
				local q = last[k]:Lerp(mid, i / ((o.fill :: number) + 1))
				local spot = V(q.X, q.Y, front - 0.02 - puff * math.max(0, 1 - (q.Magnitude / reach) ^ 2))
				table.insert(l.p, bend(spot))
				table.insert(l.c, mul(color, FACE))
			end
			table.insert(loops, l)
		end
	end
	skin(b, loops)
end

function Craft.oct(w: number, h: number, cut: number): { Vector2 }
	local x, y = w / 2, h / 2
	return {
		V2(x, -y + cut),
		V2(x, y - cut),
		V2(x - cut, y),
		V2(-x + cut, y),
		V2(-x, y - cut),
		V2(-x, -y + cut),
		V2(-x + cut, -y),
		V2(x - cut, -y),
	}
end

-- A turned part with soft edges: profile {radius, height, colour?}. Its axis is Y of cf.
function Craft.turn(b: B, cf: CFrame, profile: { { any } }, sides: number, color: Color3)
	local pts, cols = {}, {}
	local wide = 0
	for _, p in profile do
		wide = math.max(wide, p[1])
	end
	if sides > 8 then -- big rims are seen from close by and need more corners
		local most = if #profile > 16 then 12 elseif #profile > 12 then 20 else 40
		sides = math.max(math.min(sides, most), math.min(most, 2 * math.floor(5 + wide / Craft.unit * 8)))
	end
	for i, p in profile do
		pts[i] = V2(p[1], p[2])
		local c = (p[3] or color) :: Color3
		-- an edge that sticks out catches the light, a groove holds the dark
		if i > 1 and i < #profile then
			local a, z = profile[i - 1], profile[i + 1]
			local d0, d1 = V2(p[1] - a[1], p[2] - a[2]), V2(z[1] - p[1], z[2] - p[2])
			if d0.Magnitude > 1e-3 and d1.Magnitude > 1e-3 then
				d0, d1 = d0.Unit, d1.Unit
				local bend = d0.X * d1.Y - d0.Y * d1.X
				c = mul(c, if bend > 0 then 1 + bend * 0.1 else 1 + bend * 0.32)
			end
		end
		cols[i] = c
	end
	b:lathe(pts, sides, cf, cols)
end

-- A wheel, cap or barrel end with rounded rims and a dished face. Axis Y, centred.
function Craft.drum(b: B, cf: CFrame, r: number, len: number, color: Color3, inner: Color3?, sides: number?)
	local h, e = len / 2, math.min(r * 0.18, len * 0.3)
	local f = mul(color, FACE)
	Craft.turn(b, cf, {
		{ r * 0.7, -h, f },
		{ r - e, -h, color },
		{ r, -h + e, color },
		{ r, h - e, color },
		{ r - e, h, color },
		{ r * 0.68, h, f },
		{ r * 0.62, h - e * 0.7, mul(inner or color, 0.55) },
		{ r * 0.3, h - e * 0.7, mul(inner or color, 0.8) },
		{ r * 0.24, h + e * 0.1, inner or color },
		{ 0, h + e * 0.2, inner or color },
	}, sides or 16, color)
end

-- Round rivet head on a surface; its axis is Y of cf.
function Craft.rivet(b: B, cf: CFrame, r: number, color: Color3)
	Craft.turn(
		b,
		cf,
		{ { r, -0.04, mul(color, 0.6) }, { r, r * 0.3 }, { r * 0.6, r * 0.75 }, { 0, r * 0.85 } },
		8,
		color
	)
end

-- A hinge that carries a limb: a steel barrel between two brass discs with a dark gap. Axis Y of cf.
function Craft.hinge(b: B, cf: CFrame, r: number, len: number)
	local h = len / 2
	Craft.turn(b, cf, {
		{ 0, -h - 0.06, Craft.STEEL },
		{ r * 0.4, -h - 0.06, Craft.STEEL },
		{ r * 0.46, -h, mul(Craft.BRASS, 0.5) },
		{ r * 0.9, -h },
		{ r, -h + 0.08 },
		{ r, -h + 0.3 },
		{ r * 0.84, -h + 0.34, Craft.INK },
		{ r * 0.84, -h + 0.42, Craft.STEEL },
		{ r * 0.84, h - 0.42, Craft.STEEL },
		{ r * 0.84, h - 0.34, Craft.INK },
		{ r, h - 0.3 },
		{ r, h - 0.08 },
		{ r * 0.9, h },
		{ r * 0.46, h, mul(Craft.BRASS, 0.5) },
		{ r * 0.4, h + 0.06, Craft.STEEL },
		{ 0, h + 0.06, Craft.STEEL },
	}, 18, Craft.BRASS)
end

-- A ribbed sleeve between two points: gaiters, hoses, bellows.
function Craft.bellows(
	b: B,
	from: Vector3,
	to: Vector3,
	r0: number,
	r1: number,
	ribs: number,
	color: Color3,
	sides: number?
)
	local up = (to - from).Unit
	local side = if math.abs(up.X) < 0.9 then Vector3.xAxis else Vector3.zAxis
	local cf = CFrame.fromMatrix(from, side:Cross(up).Unit:Cross(up) * -1, up)
	local len = (to - from).Magnitude
	local pts: { { any } } = { { r0 * 0.7, 0, mul(color, 0.5) } }
	for i = 0, ribs - 1 do
		local t0, t1, t2 = i / ribs, (i + 0.5) / ribs, (i + 1) / ribs
		local r = r0 + (r1 - r0) * t1
		table.insert(pts, { r * 0.84, (t0 + 0.02) * len, mul(color, 0.5) })
		table.insert(pts, { r, (t1 - 0.16 / ribs) * len, color })
		table.insert(pts, { r, (t1 + 0.16 / ribs) * len, color })
		table.insert(pts, { r * 0.84, (t2 - 0.02) * len, mul(color, 0.5) })
	end
	table.insert(pts, { r1 * 0.7, len, mul(color, 0.5) })
	Craft.turn(b, cf, pts, sides or 14, color)
end

-- A closed loop of rod: window frames, rims, handles.
function Craft.hoop(b: B, path: { Vector3 }, r: number, sides: number, color: Color3, deep: number?)
	local n = #path
	local mid = Vector3.zero
	for _, p in path do
		mid += p
	end
	mid /= n
	local ids: { { number } } = {}
	for i, p in path do
		local dir = (path[i % n + 1] - path[(i - 2) % n + 1]).Unit
		local out = (p - mid) - dir * (p - mid):Dot(dir)
		local cf = CFrame.lookAt(p, p + dir, out)
		local row = table.create(sides, 0)
		for k, q in Mesh.ring(cf, (deep or r) * 2, r * 2, sides, 3) do
			row[k] = b:vert(q, if (q - p):Dot(out) > 0 then color else mul(color, 0.8))
		end
		ids[i] = row
	end
	for i = 1, n do
		local a, c = ids[i], ids[i % n + 1]
		for k = 1, sides do
			local j = k % sides + 1
			b:quad(a[k], a[j], c[j], c[k])
		end
	end
end

-- Vent slots: a dark pocket with a painted lip and leaning blades, good side to -Z.
function Craft.vents(b: B, cf: CFrame, w: number, h: number, n: number, color: Color3)
	Craft.plate(b, cf, Craft.oct(w + 0.24, h + 0.24, 0.16), 0.12, color, { bevel = 0.05, round = 0.1, seg = 1 })
	b:box(V(w, h, 0.05), 0.02, cf * at(0, 0, -0.05), Craft.INK)
	for i = 1, n do
		local y = (i - 0.5) / n * h - h / 2
		b:box(V(w * 0.96, h / n * 0.52, 0.12), 0.03, cf * at(0, y, -0.1) * rot(0.45, 0, 0), color)
	end
end

-- Leather belt around a rounded box, with a buckle on its good side.
function Craft.strap(b: B, cf: CFrame, w: number, h: number, r: number, wide: number, buckle: CFrame?)
	Craft.form(b, cf, { { -wide / 2, w, h }, { wide / 2, w, h } }, Craft.LEATHER, { r = r, bevel = 0.05, seg = 2 })
	if buckle then
		b:box(V(wide * 1.5, wide * 1.3, 0.12), 0.05, buckle, Craft.BRASS)
		b:box(V(wide * 0.9, wide * 0.7, 0.14), 0.04, buckle * at(0, 0, -0.02), Craft.HIDE)
	end
end

export type Glaze = { low: number?, reach: number?, ao: number?, mud: number? }
-- Which metal a colour belongs to: 1 brass, 2 steel, 0 neither.
local function metalOf(c: Color3): number
	local m = math.max(c.R, c.G, c.B)
	if m < 0.16 then
		return 0
	end
	local function near(q: Color3): boolean
		local k = math.max(q.R, q.G, q.B)
		return math.abs(c.R / m - q.R / k) + math.abs(c.G / m - q.G / k) + math.abs(c.B / m - q.B / k) < 0.07
	end
	return if near(Craft.BRASS) then 1 elseif near(Craft.STEEL) or near(Craft.DARK) then 2 else 0
end
-- The last coat: light from above, darkness in the joints, a cool shift in the shadows.
function Craft.glaze(b: B, glaze: Glaze?)
	local o: Glaze = glaze or {}
	local low: number, reach: number, strength: number = o.low or 0.76, o.reach or 0.9, o.ao or 1
	local mud: number = o.mud or 0
	local p, c, f = b.p, b.c, b.f
	local n = #p
	local lo: number, hi: number = math.huge, -math.huge
	for _, q in p do
		lo = math.min(lo, q.Y)
		hi = math.max(hi, q.Y)
	end
	-- vertex normals, and flat discs for the faces; small faces that lie together and look the same way share one
	local nor = table.create(n, Vector3.zero)
	type Disc = { x: number, y: number, z: number, nx: number, ny: number, nz: number, a: number }
	local grid: { [number]: { Disc } } = {}
	local function cell(x: number, y: number, z: number): number
		return (math.floor(x / reach) + 500) * 1000000
			+ (math.floor(y / reach) + 500) * 1000
			+ math.floor(z / reach)
			+ 500
	end
	-- which of the six sides a face looks to
	local function wayOf(m: Vector3): number
		local ax, ay, az = math.abs(m.X), math.abs(m.Y), math.abs(m.Z)
		return if ay >= ax and ay >= az
			then (if m.Y > 0 then 0 else 1)
			elseif ax >= az then (if m.X > 0 then 2 else 3)
			else (if m.Z > 0 then 4 else 5)
	end
	-- one number for a small box in space and the way a face in it looks
	local function spot(q: Vector3, m: Vector3, size: number): number
		local way = wayOf(m)
		local x, y, z = math.floor(q.X / size) + 2000, math.floor(q.Y / size) + 2000, math.floor(q.Z / size) + 2000
		return ((x * 4000 + y) * 4000 + z) * 6 + way
	end
	local shared: { [number]: Disc } = {}
	for i = 1, #f, 3 do
		local a, q, s = p[f[i]], p[f[i + 1]], p[f[i + 2]]
		local m = (q - a):Cross(s - a)
		local area = m.Magnitude
		if area > 1e-6 then
			for k = 0, 2 do
				nor[f[i + k]] += m
			end
			local mid = (a + q + s) / 3
			local key = spot(mid, m, reach / 2.5)
			local d = shared[key]
			if not d then
				d = { x = 0, y = 0, z = 0, nx = 0, ny = 0, nz = 0, a = 0 }
				shared[key] = d
			end
			d.x += mid.X * area
			d.y += mid.Y * area
			d.z += mid.Z * area
			d.nx += m.X
			d.ny += m.Y
			d.nz += m.Z
			d.a += area
		end
	end
	for _, d in shared do
		local w, u = 1 / d.a, 1 / math.max(1e-6, math.sqrt(d.nx * d.nx + d.ny * d.ny + d.nz * d.nz))
		d.x, d.y, d.z = d.x * w, d.y * w, d.z * w
		d.nx, d.ny, d.nz = d.nx * u, d.ny * u, d.nz * u
		d.a /= 2
		local key = cell(d.x, d.y, d.z)
		local list = grid[key]
		if not list then
			list = {}
			grid[key] = list
		end
		table.insert(list, d)
	end
	local known: { [number]: number } = {}
	local rounds: { [number]: { Disc } } = {}
	local far = reach * reach
	local span: number = math.max(0.01, hi - lo)
	for i = 1, n do
		local q = p[i]
		local m = nor[i]
		m = if m.Magnitude > 1e-6 then m.Unit else Vector3.yAxis
		local nx, ny, nz = m.X, m.Y, m.Z
		local px, py, pz = q.X + nx * 0.03, q.Y + ny * 0.03, q.Z + nz * 0.03
		-- corners this close together that look the same way are equally dark
		local here = spot(q, m, reach / 7)
		local occ = known[here]
		if not occ then
			-- everything in the cells beside and ahead of this one, gathered once for the corners that share them
			local way = wayOf(m)
			local home = cell(px, py, pz)
			local key = home * 6 + way
			local round = rounds[key]
			if not round then
				round = {}
				for ix = -1, 1 do
					for iy = -1, 1 do
						for iz = -1, 1 do
							if
								(way == 0 and iy < 0)
								or (way == 1 and iy > 0)
								or (way == 2 and ix < 0)
								or (way == 3 and ix > 0)
								or (way == 4 and iz < 0)
								or (way == 5 and iz > 0)
							then
								continue
							end
							local list = grid[home + ix * 1000000 + iy * 1000 + iz]
							if list then
								for _, d in list do
									table.insert(round, d)
								end
							end
						end
					end
				end
				rounds[key] = round
			end
			local sum = 0
			for _, d in round do
				local dx, dy, dz = d.x - px, d.y - py, d.z - pz
				local r2, ahead = dx * dx + dy * dy + dz * dz, dx * nx + dy * ny + dz * nz
				if ahead > 0 and r2 < far and r2 > 1e-4 and ahead * ahead > 0.0025 * r2 then
					local r = math.sqrt(r2)
					local back = -(dx * d.nx + dy * d.ny + dz * d.nz) / r
					-- a face that looks away still blocks: the solid behind it does
					local w = if back > 0 then back else -back * 0.7
					sum += d.a * ahead / r * w / (r2 * 3.14 + d.a) * (1 - r / reach)
				end
			end
			occ = sum
			known[here] = sum
		end
		local ao = math.clamp(occ * 1.5 * strength, 0, 0.72)
		local t = (q.Y - lo) / span
		local k = low + (1.04 - low) * t ^ 0.8
		k *= if ny < 0 then 1 + ny * 0.26 else 1
		k *= 1 + math.noise(q.X * 0.7, q.Y * 0.7, q.Z * 0.7) * 0.02
		local col = c[i]
		local metal = metalOf(col)
		if metal > 0 then
			-- what polished metal mirrors in this valley: pale sky above, a dark tree line, warm grass below
			local up = ny + nx * 0.12
			local shine = if up > 0.15
				then 0.98 + 0.34 * math.exp(-((up - 0.62) / 0.24) ^ 2)
				elseif up > -0.3 then 0.98 - 0.42 * math.sin((0.15 - up) / 0.45 * pi / 2)
				else 0.56 + 0.3 * math.clamp((-0.3 - up) / 0.5, 0, 1)
			col = if metal == 1
				then Color3.new(col.R * shine, col.G * shine ^ 1.25, col.B * shine ^ 1.7)
				else Color3.new(col.R * shine, col.G * shine, col.B * shine ^ 0.9)
		end
		local dim = 1 - ao
		-- shadows lose red and green first, so they turn a little blue instead of grey;
		-- and paint low on a body glows warm instead of going dull
		local r = col.R * (if k < 1 then k ^ 0.7 else k) * dim
		local g = col.G * k * (dim + ao * 0.02)
		local bl = col.B * k * (dim + ao * 0.08)
		if mud > 0 then
			local d = math.clamp((lo + mud - q.Y) / mud + math.noise(q.X * 1.3, q.Y, q.Z * 1.3) * 0.5, 0, 1) * 0.45
			r, g, bl = r + (0.42 - r) * d, g + (0.36 - g) * d, bl + (0.24 - bl) * d
		end
		c[i] = Color3.new(math.clamp(r, 0, 1), math.clamp(g, 0, 1), math.clamp(bl, 0, 1))
	end
end

return Craft
