--!strict
--!native
--[[ The body of the Lantern Fish: sculpted, painted and rigged in code. It looks along -Z.
The body is ONE skin: from deep inside the mouth over the lips and the face to the end of the tail. Its shape is a clump of
soft balls that melt into each other (`body`); rays from the inside find the surface. Bones bend it, so nothing is cut.
Everything is painted for the place it has on the fish, matte like felt. LanternFish.luau moves it.
  Body.load() -> { [name]: MeshPart }?   yields; made once. Clone the parts
  Body.eyeAt(side), Body.fins, Body.ROOT, Body.HANG: where the pieces belong ]]
local AssetService = game:GetService("AssetService")
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Keep = require(script.Parent.Parent.Kit.Keep)
local Pace = require(script.Parent.Parent.Kit.Pace)
local Paint = require(script.Parent.Parent.Road.Kit.Paint)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Body = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local sin, cos, clamp, pi, max, min, abs, floor =
	math.sin, math.cos, math.clamp, math.pi, math.max, math.min, math.abs, math.floor
local noise, sqrt, exp = math.noise, math.sqrt, math.exp

local BACK, SIDE, BELLY = c(58, 70, 126), c(118, 116, 172), c(240, 214, 186)
local SPOT, FRECKLE, ROSE = c(190, 180, 214), c(84, 76, 128), c(226, 132, 130)
local FIN, TIP, GLOW = c(140, 118, 178), c(232, 188, 196), c(255, 204, 146)
local INK = c(44, 30, 44)

local function smooth(x: number): number
	x = clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end
local function hump(x: number, wide: number): number
	return exp(-(x / wide) ^ 2)
end
local rest = Pace.rest

-- ---------------------------------------------------------------- the shape
local function ball(p: Vector3, at: Vector3, r: Vector3): number
	local q = p - at
	local a, b = (q / r).Magnitude, (q / (r * r)).Magnitude
	return if b < 1e-5 then -1 else a * (a - 1) / b
end
local function melt(a: number, b: number, k: number): number
	local h = max(k - abs(a - b), 0) / k
	return min(a, b) - h * h * k * 0.25
end
local SOCKET = Vector3.zero
local placed = false
local function body(p: Vector3): number
	local q = v3(abs(p.X), p.Y, p.Z)
	local d = ball(q, v3(0, 0.6, -6), v3(13.3, 11.6, 14.2)) -- the head
	d = melt(d, ball(q, v3(0, -4.8, 2.5), v3(10.4, 9.4, 13)), 5) -- the belly hangs
	d = melt(d, ball(q, v3(0, 1.6, 9), v3(8.4, 8.2, 14)), 5)
	local k = clamp((q.Z - 12) / 15, 0, 1)
	d = melt(d, (q - v3(0, 2 + k * 1.4, 12 + k * 15)).Magnitude - (5.8 - 3.9 * k), 4) -- the tail stem
	d = melt(d, ball(q, v3(0, 3.4, 26), v3(1.3, 3.4, 3)), 2)
	d = melt(d, ball(q, v3(7.6, -4.6, -11.8), v3(5, 4.2, 5)), 4) -- cheeks
	d = melt(d, ball(q, v3(0, -8.4, -12), v3(7.6, 4.4, 6.6)), 3) -- chin
	d = melt(d, ball(q, v3(0, -4.4, -16.2), v3(5.6, 3.5, 3.9)), 4.5) -- muzzle
	d = melt(d, ball(q, v3(0, 4.6, -8.6), v3(10.4, 9, 9.6)), 4) -- a high round forehead
	d = melt(d, ball(q, v3(7.6, 5, -13), v3(3.8, 1.8, 3)), 3) -- brows
	d = melt(d, ball(q, v3(0, 12.4, -8), v3(1.5, 2.2, 1.6)), 3) -- here the stalk grows out
	d = melt(d, ball(q, v3(0, 10, 3), v3(1.3, 2.4, 8)), 2.6) -- the ridge under the back fin
	d = melt(d, ball(q, v3(9.8, -5, -0.6), v3(2.7, 2, 2.8)), 2.4) -- shoulders of the side fins
	if placed then
		d = -melt(-d, (q - SOCKET).Magnitude - 3.9, 3)
	end
	-- pressed by hand, not turned on a lathe
	d += noise(q.X * 0.17, q.Y * 0.17 + 7, q.Z * 0.14) * 0.7
	-- the edge of the gills: a fold with a soft border in front of it
	if q.X > 4 then
		local z = 1.6 - ((q.Y + 1) / 6.4) ^ 2 * 3.4 + q.Z * 0
		local far = q.Z - z
		local here = smooth((7.4 - abs(q.Y + 1)) / 2.6)
		d += here * (0.62 * hump(far, 0.5) - 0.42 * hump(far + 1.4, 1))
	end
	return d
end
-- from outside towards `from`, against dir
local function hit(from: Vector3, dir: Vector3, far: number): number
	local t = far
	for _ = 1, 48 do
		local d = body(from + dir * t)
		if d < 0.012 then
			break
		end
		t -= d * 0.8
	end
	return max(t, 0.2)
end
local function slope(p: Vector3): Vector3
	local e = 0.12
	local n = v3(
		body(p + v3(e, 0, 0)) - body(p - v3(e, 0, 0)),
		body(p + v3(0, e, 0)) - body(p - v3(0, e, 0)),
		body(p + v3(0, 0, e)) - body(p - v3(0, 0, e))
	)
	return if n.Magnitude > 1e-6 then n.Unit else Vector3.yAxis
end

local EYE = 3.25
Body.EYE = EYE
local eyePoint, eyeDir = Vector3.zero, v3(0.42, 0.05, -0.92).Unit
local function placeEyes()
	if placed then
		return
	end
	local p = v3(7.3, 0.7, 0) + v3(0, 0, -1) * hit(v3(7.3, 0.7, 0), v3(0, 0, -1), 34)
	eyePoint = p - eyeDir * 1.95
	SOCKET, placed = p + eyeDir * 0.9, true
end
function Body.eyeAt(side: number): CFrame
	local p, d = eyePoint * v3(side, 1, 1), eyeDir * v3(side, 1, 1)
	-- a little turned, so that the lids hang down at the outside: that looks kind, the other way round looks cross
	return CFrame.lookAt(p, p + d) * ang(0, 0, side * -0.2)
end

Body.ROOT = v3(0, 12.6, -8)
Body.HANG = v3(0, 7.2, -30)
Body.HINGE = v3(0, -2.6, -7)
Body.JOINTS = { v3(0, 1, 7), v3(0, 2.6, 17) }
Body.BONES = {
	{ name = "Trunk", at = v3(0, 0, 0) },
	{ name = "Jaw", at = Body.HINGE },
	{ name = "Snout", at = v3(0, 2, -8) },
	{ name = "Tail1", at = Body.JOINTS[1] },
	{ name = "Tail2", at = Body.JOINTS[2] },
}

-- ---------------------------------------------------------------- painting: colour, relief, gloss, light, all in one go
type Dot = (x: number, y: number) -> (Color3, number, number, number) -- colour, relief, glow, alpha
-- the engine takes only live pictures for a skin. Let go and they turn white
local kept: { EditableImage } = {}
Body.kept = kept
local function bake(w: number, h: number, buf: buffer): Content
	local img = AssetService:CreateEditableImage({ Size = Vector2.new(w, h) })
	img:WritePixelsBuffer(Vector2.zero, Vector2.new(w, h), buf)
	table.insert(kept, img)
	return Content.fromObject(img)
end
local function coat(w: number, h: number, relief: number, rough: number, glows: boolean, fn: Dot): SurfaceAppearance?
	local colour, normal = buffer.create(w * h * 4), buffer.create(w * h * 4)
	local gloss, light = buffer.create(8 * 8 * 4), buffer.create(w * h)
	local high = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		rest()
		for x = 0, w - 1 do
			local col, z, glow, alpha = fn((x + 0.5) / w, (y + 0.5) / h)
			local i = (y * w + x) * 4
			buffer.writeu8(colour, i, clamp(col.R, 0, 1) * 255)
			buffer.writeu8(colour, i + 1, clamp(col.G, 0, 1) * 255)
			buffer.writeu8(colour, i + 2, clamp(col.B, 0, 1) * 255)
			buffer.writeu8(colour, i + 3, clamp(alpha, 0, 1) * 255)
			buffer.writef32(high, i, z)
			buffer.writeu8(light, y * w + x, clamp(glow, 0, 1) * 255)
		end
	end
	for y = 0, h - 1 do
		rest()
		local up, down = max(y - 1, 0) * w, min(y + 1, h - 1) * w
		for x = 0, w - 1 do
			local left, right = (x - 1) % w, (x + 1) % w
			local dx = (buffer.readf32(high, (y * w + right) * 4) - buffer.readf32(high, (y * w + left) * 4)) * relief
			local dy = (buffer.readf32(high, (down + x) * 4) - buffer.readf32(high, (up + x) * 4)) * relief
			local l = 1 / sqrt(dx * dx + dy * dy + 1)
			buffer.writeu32(
				normal,
				(y * w + x) * 4,
				0xFF000000
					+ floor((l * 0.5 + 0.5) * 255) * 65536
					+ floor((dy * l * 0.5 + 0.5) * 255) * 256
					+ floor((-dx * l * 0.5 + 0.5) * 255)
			)
		end
	end
	for i = 0, 63 do
		buffer.writeu32(gloss, i * 4, 0xFF000000 + floor(rough * 255) * 0x010101)
	end
	local ok, skin = pcall(function(): SurfaceAppearance
		local maps: { [string]: Content } =
			{ ColorMap = bake(w, h, colour), NormalMap = bake(w, h, normal), RoughnessMap = bake(8, 8, gloss) }
		if glows then
			local hw, hh = w // 2, h // 2
			local small = buffer.create(hw * hh * 4)
			for y = 0, hh - 1 do
				for x = 0, hw - 1 do
					local i = y * 2 * w + x * 2
					local sum = buffer.readu8(light, i)
						+ buffer.readu8(light, i + 1)
						+ buffer.readu8(light, i + w)
						+ buffer.readu8(light, i + w + 1)
					buffer.writeu32(small, (y * hw + x) * 4, 0xFF000000 + sum // 4 * 0x010101)
				end
			end
			maps.EmissiveMask = bake(hw, hh, small)
		end
		return (AssetService :: any):CreateSurfaceAppearanceAsync(maps)
	end)
	if not ok then
		warn("[LanternFish] skin: " .. tostring(skin))
		return nil
	end
	Keep.skin(skin)
	return skin
end
local fbm = Paint.fbm
-- short soft hairs lying towards the tail, and the small lumps of felt
local function felt(p: Vector3): number
	return noise(p.X * 3.3 + 3, p.Y * 3.3, p.Z * 1.5) * 0.65 + noise(p.X * 1.1, p.Y * 1.1 + 9, p.Z * 0.8) * 0.3
end
-- the colour of the skin at a place on the fish: dark on the back, pale below, laid on with a wide brush
local function skinAt(p: Vector3): Color3
	local wash = fbm(p.X * 0.13 + p.Z * 0.09, p.Y * 0.13 + 3, 5, 3)
	local brush = fbm(p.Z * 0.22, (p.Y + abs(p.X) * 0.7) * 0.9, 9, 2)
	local col = SIDE:Lerp(BACK, smooth((p.Y + 0.5 + wash * 6 + brush * 2) / 10.5))
	col = col:Lerp(BELLY, 1 - smooth((p.Y + 5.4 + wash * 3.4 + brush * 1.6 - smooth((p.Z - 6) / 20) * 4.4) / 5.2))
	local k = 1 + brush * 0.13 + wash * 0.1 + felt(p) * 0.07
	return Color3.new(min(1, col.R * k), min(1, col.G * k), min(1, col.B * (k * 0.6 + 0.4)))
end

-- a skin of rows and columns; `mid` is somewhere inside, so that it is never inside out
local function weave(
	b: any,
	rows: { { Vector3 } },
	us: (i: number, j: number) -> Vector2,
	mid: Vector3?
): { { number } }
	local ids: { { number } } = {}
	for i, row in rows do
		local line = table.create(#row, 0)
		for j, p in row do
			line[j] = b:vert(p, Color3.new(1, 1, 1))
			b.u[line[j]] = us(i, j)
		end
		ids[i] = line
	end
	local sum = 0
	if mid then
		for i = 1, #rows - 1 do
			for j = 1, #rows[1] - 1 do
				local p = rows[i][j]
				local n = (rows[i][j + 1] - p):Cross(rows[i + 1][j + 1] - p)
				sum += n:Dot(p - mid)
			end
		end
	end
	for i = 1, #rows - 1 do
		for j = 1, #rows[1] - 1 do
			if sum >= 0 then
				b:quad(ids[i][j], ids[i][j + 1], ids[i + 1][j + 1], ids[i + 1][j])
			else
				b:quad(ids[i][j], ids[i + 1][j], ids[i + 1][j + 1], ids[i][j + 1])
			end
		end
	end
	return ids
end

-- ---------------------------------------------------------------- the skin in one piece
local ROUND = 88
local CORE = v3(0, -0.6, -4)
local LIGHTS =
	{ { -1.2, 0.5 }, { 2.9, 0.34 }, { 5.6, 0.46 }, { 9.7, 0.27 }, { 12.1, 0.36 }, { 16, 0.22 }, { 18.4, 0.27 } }
local function trunk(list: { [string]: MeshPart })
	-- s: 0 at the slit of the mouth, 1 where the head ends. deep: how far inside the mouth (0 = outside)
	local rows: { { Vector3 } }, S: { number }, deep: { number } = {}, {}, {}
	local function add(s: number, inside: number, fn: (a: number) -> Vector3)
		rest()
		local row = table.create(ROUND + 1, Vector3.zero)
		for j = 0, ROUND / 2 do
			local p = fn(j / ROUND * 2 * pi - pi / 2)
			row[j + 1] = p
			row[ROUND + 1 - j] = v3(-p.X, p.Y, p.Z)
		end
		row[1] = v3(0, row[1].Y, row[1].Z)
		row[ROUND + 1] = row[1]
		row[ROUND / 2 + 1] = v3(0, row[ROUND / 2 + 1].Y, row[ROUND / 2 + 1].Z)
		table.insert(rows, row)
		table.insert(S, s)
		table.insert(deep, inside)
	end
	local function face(a: number, s: number): Vector3
		local x, y = cos(a), sin(a)
		local qx = 0.175 * x * (1 - s) + pi / 2 * x * s
		local qy = (-0.285 + 0.05 * x * x + 0.006 * y) * (1 - s) + pi / 2 * y * s
		local q = sqrt(qx * qx + qy * qy)
		local dir = v3(sin(q) * qx / q, sin(q) * qy / q, -cos(q))
		local t = hit(CORE, dir, 34)
		-- lips: full in the middle, thin at the corners, a small fold around them
		local full = (0.22 + 0.78 * abs(y) ^ 0.7) * (if y < 0 then 0.72 else 0.9)
		t += full * (0.42 * sin(clamp(s / 0.075, 0, 1) * pi) ^ 0.75 - 0.35 * hump(s, 0.012))
		t -= 0.12 * hump(s - 0.1, 0.02) * (0.5 + 0.5 * abs(x))
		return CORE + dir * t
	end
	local inner = {
		{ 9.6, 0, 0 },
		{ 9.2, 1.4, 0.35 },
		{ 7.8, 2.6, 0.75 },
		{ 5.6, 3, 0.95 },
		{ 3.6, 2.6, 1.02 },
		{ 2, 1.5, 1.02 },
		{ 0.9, 0.5, 1 },
	}
	for _, k in inner do
		add(0, k[1], function(a: number): Vector3
			local p = face(a, 0)
			local y = sin(a)
			local lift = if y > 0 then y ^ 0.6 * k[2] else -((-y) ^ 0.6) * k[2] * 0.8
			local x = p.X * k[3]
			if y < 0 then
				lift += 1.9 * hump(x, 1.9) * smooth((k[1] - 1) / 2) * smooth((9.4 - k[1]) / 2) * min(1, -y * 2) -- the tongue
			end
			local flat = -4.9 + (p.Y + 4.9) * k[3]
			return v3(x, flat + lift, p.Z + k[1])
		end)
	end
	for _, s in { 0, 0.007, 0.018, 0.032, 0.046, 0.06, 0.074, 0.088, 0.1, 0.112, 0.125, 0.14, 0.16, 0.183, 0.208 } do
		add(s, 0, function(a: number): Vector3
			return face(a, s)
		end)
	end
	for i = 1, 27 do
		add(0.208 + i / 27 * 0.792, 0, function(a: number): Vector3
			return face(a, 0.208 + i / 27 * 0.792)
		end)
	end
	local z = -4
	while z < 27.6 do
		z += if z < 5 then 0.62 else 1.02
		local from = v3(0, -0.6 + 4 * smooth((z + 4) / 28), z)
		add(1, 0, function(a: number): Vector3
			return from + v3(cos(a), sin(a), 0) * hit(from, v3(cos(a), sin(a), 0), 20)
		end)
	end
	local last = rows[#rows]
	for _, k in { 0.7, 0.35, 0 } do
		add(1, 0, function(a: number): Vector3
			local p = last[floor((a + pi / 2) / (2 * pi) * ROUND + 0.5) + 1]
			return v3(p.X * k, 3.4 + (p.Y - 3.4) * k, p.Z + 0.6 * (1 - k))
		end)
	end
	-- every pixel gets the same amount of skin: rows lie as far apart in the picture as on the fish
	local V: { number } = { 0 }
	for i = 2, #rows do
		local far = 0
		for j = 1, ROUND, 4 do
			far += (rows[i][j] - rows[i - 1][j]).Magnitude
		end
		V[i] = V[i - 1] + max(far / (ROUND / 4), 0.12)
	end
	for i in V do
		V[i] = 0.003 + V[i] / V[#V] * 0.994
	end
	-- how open to the light a place is: folds stay darker
	local open: { { number } } = {}
	for i, row in rows do
		rest()
		local line = table.create(ROUND + 1, 1)
		for j = 1, ROUND / 2 + 1 do
			local k = 1
			if deep[i] > 0 then
				k = clamp(1 - deep[i] / 8, 0.12, 1)
			else
				local n = slope(row[j])
				k = 0
				for _, h in { 0.7, 1.7, 3.4 } do
					k += clamp(body(row[j] + n * h) / h, 0, 1) / 3
				end
				k *= 0.55 + 0.45 * smooth(S[i] / 0.03)
			end
			line[j], line[ROUND + 2 - j] = k, k
		end
		open[i] = line
	end

	local b = Mesh.new()
	local ids = weave(b, rows, function(i: number, j: number): Vector2
		return Vector2.new((j - 1) / ROUND, V[i])
	end)
	for i, line in ids do
		for j, id in line do
			local p = rows[i][j]
			local y = sin((j - 1) / ROUND * 2 * pi - pi / 2)
			local low = smooth((0.4 - y) / 0.8)
			local near = 1 - smooth((S[i] - 0.1) / 0.62)
			local jaw = if deep[i] > 0 then low else low * near
			local snout = (1 - low) * (1 - smooth((S[i] - 0.05) / 0.3))
			local t2 = smooth((p.Z - 11) / 12)
			local t1 = smooth((p.Z - 2) / 11) * (1 - t2)
			b.w[id] = { max(0, 1 - jaw - snout - t1 - t2), jaw, snout, t1, t2 }
		end
	end

	-- spots of all sizes on the back, freckles over the nose, small lamps along the side
	local rng = Random.new(23)
	local dots: { { at: Vector3, r: number, kind: number } } = {}
	local function onSkin(y: number, zz: number, side: number, r: number, kind: number)
		-- straight in from the side or from above, whichever is steeper
		local from = v3(0, clamp(y, -3, 4) * 0.6, zz)
		local a = y / 12 * pi / 2
		local dir = v3(cos(a) * side, sin(a), 0)
		local at = from + dir * hit(from, dir, 24)
		for _, dot in dots do
			if (dot.at - at).Magnitude < (dot.r + r) * 1.35 + 0.25 then
				return -- they never run into each other
			end
		end
		table.insert(dots, { at = at, r = r, kind = kind })
	end
	for _ = 1, 110 do
		local big = rng:NextNumber() ^ 2.4
		local zz = rng:NextNumber(-11, 23)
		onSkin(
			rng:NextNumber(3, 12),
			zz,
			if rng:NextNumber() < 0.5 then -1 else 1,
			(0.35 + big * 1.75) * (1 - max(zz, 0) / 50),
			1
		)
	end
	for side = -1, 1, 2 do
		for _ = 1, 9 do
			local q = v3(side * rng:NextNumber(1, 9.6), rng:NextNumber(-3.2, -0.6), 0)
			local p = q + v3(0, 0, -1) * hit(q, v3(0, 0, -1), 34)
			table.insert(dots, { at = p, r = rng:NextNumber(0.13, 0.27), kind = 2 })
		end
		for i, l in LIGHTS do
			onSkin(0.6 + sin(i * 2.1) * 0.7 + l[1] * 0.1, l[1], side, l[2], 3)
		end
	end
	local row: number = 1
	local W, H = 640, 768
	local seen = -1
	local nearby: { { at: Vector3, r: number, kind: number } } = {}
	local skin = coat(W, H, 0.27, 0.97, true, function(u: number, v: number)
		if v ~= seen then
			seen = v
			row = 1
			while row < #V - 1 and V[row + 1] < v do
				row += 1
			end
			local lo: number, hi: number = math.huge, -math.huge
			for _, p in rows[row] do
				lo, hi = min(lo, p.Z), max(hi, p.Z)
			end
			table.clear(nearby)
			if deep[row] == 0 then
				for _, dot in dots do
					if dot.at.Z + dot.r * 3 + 1.2 > lo and dot.at.Z - dot.r * 3 - 1.2 < (hi :: number) then
						table.insert(nearby, dot)
					end
				end
			end
		end
		local fy = clamp((v - V[row]) / (V[row + 1] - V[row]), 0, 1)
		local gx = u * ROUND
		local j = min(floor(gx), ROUND - 1)
		local fx = gx - j
		local A, B = rows[row], rows[row + 1]
		local p = A[j + 1]:Lerp(A[j + 2], fx):Lerp(B[j + 1]:Lerp(B[j + 2], fx), fy)
		local oa, ob = open[row], open[row + 1]
		local shade = (oa[j + 1] * (1 - fx) + oa[j + 2] * fx) * (1 - fy) + (ob[j + 1] * (1 - fx) + ob[j + 2] * fx) * fy
		local s = S[row] + (S[row + 1] - S[row]) * fy
		local inside = deep[row] + (deep[row + 1] - deep[row]) * fy
		local up = sin(u * 2 * pi - pi / 2)
		if inside > 0 then
			local wet = c(190, 104, 106):Lerp(c(150, 70, 84), smooth(inside / 5))
			if up < 0 then
				wet = wet:Lerp(c(228, 128, 128), hump(p.X, 1.8) * smooth((inside - 0.8) / 2) * smooth((9 - inside) / 3))
			end
			local k = 0.55 + 0.45 * shade
			-- the lamp does not reach the roof of the mouth: a little light of its own, so that its corners are not black
			local roof = 0.07 + 0.2 * smooth(up * 2 + 0.7) * (1 - 0.6 * smooth((inside - 2) / 6))
			return Color3.new(wet.R * k, wet.G * k, wet.B * k), felt(p) * 0.3, roof, 1
		end
		local col = skinAt(p)
		local fur = felt(p)
		-- the rim of the slit opens with the yawn and turns away from the lamp: it glows like the roof behind it
		local rim = 1 - smooth((s - 0.004) / 0.022)
		shade = max(shade, rim * 0.8)
		local high, glow = fur * 0.55, rim * 0.16
		-- the face: pale muzzle, warm cheeks, rosy lips
		if p.Z < -4 then
			local muzzle = 1
				- smooth(
					((p.X / 8.6) ^ 2 + ((p.Y + 5.2) / 4.2) ^ 2 + fbm(p.X * 0.4, p.Y * 0.4, 4, 2) * 0.5 - 0.55) / 0.75
				)
			col = col:Lerp(BELLY, muzzle * 0.85)
			local cheek = Vector2.new((abs(p.X) - 9.1) / 3, (p.Y + 3.7) / 2.1).Magnitude
			col = col:Lerp(ROSE, 0.62 * (1 - smooth(cheek - 0.15 + fur * 0.12)))
			col = col:Lerp(c(150, 88, 92), 0.8 * (1 - smooth((s - 0.002) / 0.014)))
		end
		for _, dot in nearby do
			local d = (p - dot.at).Magnitude
			if dot.kind == 1 then
				local e = d / dot.r + noise(p.X * 0.9, p.Y * 0.9, p.Z * 0.9) * 0.14
				if e < 1.3 then
					local k = 1 - smooth((e - 0.45) / 0.75)
					col = col:Lerp(SPOT, k * 0.62)
					high += k * 0.2
				end
			elseif dot.kind == 2 then
				col = col:Lerp(FRECKLE, 0.6 * (1 - smooth((d / dot.r - 0.6) / 0.7)))
			elseif d < dot.r * 3 then
				-- a lamp under the skin: dark rim, bright middle, a little light on the skin around it
				local e = d / dot.r
				col = col:Lerp(BACK, 0.35 * hump(e - 1.4, 0.4))
				local k = 1 - smooth((e - 0.5) / 0.6)
				col = col:Lerp(GLOW, k)
				high = high * (1 - k) - 0.5 * hump(e - 1.1, 0.4)
				glow = max(glow, k * 0.85 + 0.1 * (1 - smooth((e - 1) / 2)))
			end
		end
		local k = 0.4 + 0.6 * shade
		local cold = 0.52 + 0.48 * shade
		return Color3.new(col.R * k, col.G * k * 0.985, col.B * cold), high, glow, 1
	end)
	local part = b:build({ smooth = 180, name = "Body", bones = Body.BONES })
	if part then
		if skin then
			skin.EmissiveStrength, skin.EmissiveTint = 3.4, c(255, 172, 100)
			Surface.own(part, skin)
		end
		list.Body = part
	end
end

-- ---------------------------------------------------------------- eyes and lids
local function eyes(list: { [string]: MeshPart })
	local b = Mesh.new()
	local rows: { { Vector3 } } = {}
	local wide = math.rad(115)
	for i = 0, 16 do
		local row = {}
		local t = i / 16 * wide
		for j = 0, 32 do
			local a = j / 32 * 2 * pi
			row[j + 1] = v3(sin(t) * cos(a), sin(t) * sin(a), -cos(t)) * EYE
		end
		rows[i + 1] = row
	end
	weave(b, rows, function(i: number, j: number): Vector2
		local a, r = (j - 1) / 32 * 2 * pi, (i - 1) / 16 * 0.49
		return Vector2.new(0.5 + cos(a) * r, 0.5 - sin(a) * r)
	end, Vector3.zero)
	local skin = coat(256, 256, 0, 0.85, true, function(u: number, v: number)
		local x, y = (u - 0.5) / 0.49 * 115, (0.5 - v) / 0.49 * 115 -- degrees from the middle of the eye
		local r, a = sqrt(x * x + y * y), math.atan2(y, x)
		local col = c(238, 226, 208):Lerp(c(196, 172, 176), smooth((r - 74) / 24))
		-- the iris: honey, darker above, thin strokes towards the middle
		local iris = c(150, 84, 46):Lerp(c(236, 170, 84), smooth((26 - y) / 60))
		local stroke = noise(a * 9, r * 0.03, 2) * 0.5 + noise(a * 21, r * 0.05, 7) * 0.35
		iris = iris:Lerp(c(255, 214, 134), clamp(stroke, 0, 1) * 0.5):Lerp(c(96, 50, 38), clamp(-stroke, 0, 1) * 0.5)
		iris = iris:Lerp(c(74, 42, 44), smooth((r - 58) / 12) * 0.85)
		col = col:Lerp(iris, 1 - smooth((r - 72) / 4))
		col = col:Lerp(INK, 1 - smooth((r - 43 - stroke) / 7))
		-- the lid throws a shadow
		local dark = 1 - 0.5 * smooth((y - 2) / 34)
		col = Color3.new(col.R * dark, col.G * dark, col.B * dark)
		-- one soft window of light
		local spot = 1 - smooth((sqrt(((x + 19) / 13) ^ 2 + ((y - 7) / 11.5) ^ 2) - 0.62) / 0.6)
		col = col:Lerp(c(255, 246, 232), spot * 0.92)
		return col, 0, max(spot * 0.32, 0.14 * (1 - smooth((r - 72) / 4))), 1
	end)
	local eye = b:build({ smooth = 180, name = "Eye" })
	if eye then
		if skin then
			skin.EmissiveStrength, skin.EmissiveTint = 0.9, c(255, 236, 214)
			Surface.own(eye, skin)
		end
		list.Eye = eye
	end
	-- a thick soft lid. Its edge is round and lies at the front of the ball; it closes by turning about X
	local function lid(name: string, thick: number, stand: CFrame)
		local q = Mesh.new()
		local function out(f: number): number
			return EYE + 0.14 + thick * (1 + 0.32 * hump(f - 0.24, 0.2) - 0.3 * hump(f - 0.78, 0.13))
		end
		local line: { { number } } = {
			{ 0.5, 0.04 },
			{ 0.2, 0.06 },
			{ 0.05, 0.1 },
			{ -0.015, thick * 0.3 },
			{ -0.03, thick * 0.6 },
			{ 0, thick * 0.92 },
			{ 0.05, thick * 1.12 },
		}
		for i = 1, 20 do
			local f = 0.05 + i / 20 * 2.4
			table.insert(line, { f, out(f) - EYE })
		end
		local shape: { { Vector3 } } = {}
		for i, k in line do
			local row = {}
			for j = 0, 26 do
				local a = (j / 26 - 0.5) * pi * 0.99
				local r = EYE + 0.05 + (k[2] - 0.05) * cos(a) ^ 0.55
				-- the edge bows a little, like a real lid
				local f = k[1] + 0.09 * sin(a) ^ 2
				row[j + 1] = v3(sin(a), cos(a) * sin(f), -cos(a) * cos(f)) * r
			end
			shape[i] = row
		end
		weave(q, shape, function(i: number, j: number): Vector2
			return Vector2.new((j - 1) / 26, (i - 0.5) / #shape)
		end, Vector3.zero)
		local paint = coat(128, 128, 0.34, 0.97, false, function(u: number, v: number)
			local i = clamp(v * #shape + 0.5, 1, #shape)
			local lo = min(floor(i), #shape - 1)
			local j = u * 26 + 1
			local jl = min(floor(j), 26)
			local p = shape[lo][jl]
				:Lerp(shape[lo][jl + 1], j - jl)
				:Lerp(shape[lo + 1][jl]:Lerp(shape[lo + 1][jl + 1], j - jl), i - lo)
			local at = stand * p
			local col = skinAt(at)
			-- warm and dark along the edge, a soft fold above it
			col = col:Lerp(c(92, 62, 92), 0.75 * hump(i - 3.6, 1.7))
			col = col:Lerp(BACK, 0.4 * hump(i - 14, 1.3))
			return col, felt(at) * 0.55, 0, 1
		end)
		local part = q:build({ smooth = 180, name = name })
		if part then
			if paint then
				Surface.own(part, paint)
			end
			list[name] = part
		end
	end
	lid("Lid", 0.62, Body.eyeAt(1) * ang(0.35, 0, 0))
	lid("Under", 0.4, Body.eyeAt(1) * ang(-0.85, 0, 0) * ang(0, 0, pi))
end

-- ---------------------------------------------------------------- fins: thick at the root, ridged, thin as paper at the edge
type Fin = { name: string, at: CFrame, half: number, ribs: number, fat: number, long: (number) -> number }
local function upright(at: Vector3, turn: number): CFrame
	return cf(at) * ang(0, -pi / 2, 0) * ang(0, 0, turn)
end
local function aside(at: Vector3, out: Vector3, back: Vector3): CFrame
	local x = out.Unit
	local y = (back - x * back:Dot(x)).Unit
	return CFrame.fromMatrix(at, x, y)
end
local all: { Fin } = {
	{
		name = "TailFin",
		at = upright(v3(0, 3.4, 24.6), 0),
		half = 1.08,
		ribs = 8,
		fat = 0.95,
		long = function(t: number): number
			return 16.5 * (0.7 + 0.3 * abs(t * 2 - 1) ^ 1.5) * (1 - 0.1 * t)
		end,
	},
	{
		name = "BackFin",
		at = upright(v3(0, 9.6, 0.5), 0.98),
		half = 0.72,
		ribs = 6,
		fat = 0.95,
		long = function(t: number): number
			return 9.4 + 3.4 * sin(t * pi * 0.8 + 0.3)
		end,
	},
	{
		name = "SideFin1",
		at = aside(v3(10.6, -5.2, -0.8), v3(0.78, -0.42, 0.46), v3(0, -0.45, 0.9)),
		half = 0.78,
		ribs = 6,
		fat = 0.9,
		long = function(t: number): number
			return 9.6 + 2.6 * sin(t * pi * 0.9 + 0.25)
		end,
	},
	{
		name = "LowFin1",
		at = aside(v3(4.2, -12, 3), v3(0.42, -0.72, 0.62), v3(0, 0.2, 1)),
		half = 0.6,
		ribs = 4,
		fat = 0.6,
		long = function(t: number): number
			return 5.6 + sin(t * pi)
		end,
	},
}
Body.fins = all
local function fins(list: { [string]: MeshPart })
	local skin = coat(256, 256, 1.6, 0.95, false, function(u: number, r: number)
		local rib = abs(cos(u * 8 * pi)) -- 1 on a ray
		local wash = fbm(u * 9, r * 5, 3, 3)
		local col =
			SIDE:Lerp(BACK, 0.35):Lerp(FIN, smooth(r * 2.6)):Lerp(TIP, smooth((r - 0.42 + wash * 0.12) / 0.5) * 0.85)
		col = col:Lerp(BACK, (1 - rib ^ 0.7) * 0.34 * (1 - r))
		local k = 1 + wash * 0.18
		-- the skin between the rays ends earlier than the rays
		local ends = 0.99 - (1 - rib ^ 0.8) * 0.05 + wash * 0.03
		local alpha = (1 - smooth((r - 0.3) / 0.62) * (0.4 - 0.25 * rib ^ 2)) * (1 - smooth((r - ends + 0.2) / 0.2))
		local fine = noise(u * 150, r * 6, 4)
		return Color3.new(col.R * k, col.G * k, col.B * k), rib ^ 2 * 1.4 + fine * 0.35, 0, alpha
	end)
	if skin then
		skin.AlphaMode = Enum.AlphaMode.Transparency
	end
	for _, fin in all do
		rest()
		local b = Mesh.new()
		local across, along = fin.ribs * 6, 14
		local mid = fin.long(0.5)
		for face = 1, -1, -2 do
			local rows: { { Vector3 } } = {}
			for i = 0, along do
				local row = {}
				for j = 0, across do
					local t, r = j / across, i / along
					local rib = abs(cos(t * fin.ribs * pi))
					local a = (t * 2 - 1) * fin.half * (0.55 + 0.45 * smooth(r * 3)) -- a narrow root that opens
					local l = fin.long(t) * r * (1 - 0.07 * (1 - rib ^ 0.6) * r ^ 4)
					local flat = if j == 0 or j == across or i == along then 0 else 1
					local high = flat * fin.fat * (1 - r) ^ 0.8 * (0.5 + 0.5 * rib) + flat * 0.05
					-- a wave along the edge, so that it is never a flat plate
					local bend = sin(t * 7 + 1) * r ^ 2 * 0.7 - sin(r * 2.2) * 0.5
					row[j + 1] = v3(cos(a) * l, sin(a) * l, face * high + bend)
				end
				rows[i + 1] = row
			end
			local ids = weave(b, rows, function(i: number, j: number): Vector2
				return Vector2.new((j - 1) / across * fin.ribs / 8, 0.004 + (i - 1) / along * 0.992)
			end, v3(mid / 2, 0, -face * 1000))
			for i, line in ids do
				local pull = smooth(((i - 1) / along - 0.12) / 0.88)
				for j, id in line do
					local t = (j - 1) / across
					b.w[id] = { 1 - pull, pull * (1 - t), pull * t }
				end
			end
		end
		local part = b:build({
			smooth = 60,
			name = fin.name,
			bones = {
				{ name = "Root", at = Vector3.zero },
				{ name = "TipA", at = v3(mid * 0.3, 0, 0) },
				{ name = "TipB", at = v3(mid * 0.3, 0, 0) },
			},
		})
		if part then
			if skin then
				Surface.own(part, skin:Clone())
			end
			list[fin.name] = part
		end
	end
end

-- ---------------------------------------------------------------- the stalk, in soft segments, with a hood over the lamp
local function stalk(list: { [string]: MeshPart })
	local b = Mesh.new()
	local ROOT, HANG = Body.ROOT, Body.HANG
	local path = Mesh.curve(
		{ ROOT - v3(0, 0.6, 0), v3(0, 18, -11.4), v3(0, 19.8, -20.5), v3(0, 15.4, -28), HANG + v3(0, 2.5, 0) },
		14
	)
	local rows: { { Vector3 } } = {}
	local up = Vector3.zAxis
	local sides = 20
	local scale: { number } = {}
	for i, p in path do
		local t = (i - 1) / (#path - 1)
		local dir = (path[min(i + 1, #path)] - path[max(i - 1, 1)]).Unit
		local r = 1.3 * (1 - t) ^ 3 + 0.75 * (1 - t) + 0.36
		r *= 1 + 0.13 * (abs(sin(t ^ 0.85 * pi * 13)) ^ 0.6 - 0.6) * smooth(t * 8)
		local at = CFrame.lookAt(p, p + dir, up)
		up = at.UpVector
		local row = {}
		for j = 0, sides do
			local a = j / sides * 2 * pi
			row[j + 1] = at:PointToWorldSpace(v3(cos(a), -sin(a), 0) * r)
		end
		table.insert(rows, row)
		table.insert(scale, t * 0.8)
	end
	local ring = CFrame.lookAt(Vector3.zero, -Vector3.yAxis, up)
	for i, k in
		{
			{ 0.62, 2.35 },
			{ 1.15, 2.1 },
			{ 1.65, 1.65 },
			{ 1.98, 1.0 },
			{ 2.06, 0.62 },
			{ 1.86, 0.66 },
			{ 1.2, 1.5 },
			{ 0.2, 1.7 },
		}
	do
		local row = {}
		for j = 0, sides do
			local a = j / sides * 2 * pi
			local leaf = cos(a * 5) * smooth((k[1] - 0.8) / 1.1)
			row[j + 1] = HANG + ring * (v3(cos(a), -sin(a), 0) * k[1] * (1 + leaf * 0.05)) + v3(0, k[2] - leaf * 0.4, 0)
		end
		table.insert(rows, row)
		table.insert(scale, 0.8 + i * 0.025)
	end
	weave(b, rows, function(i: number, j: number): Vector2
		return Vector2.new((j - 1) / sides, scale[i])
	end)
	local skin = coat(64, 512, 0.3, 0.97, false, function(u: number, v: number)
		local t = min(v / 0.8, 1)
		local band = abs(sin(t ^ 0.85 * pi * 13)) ^ 0.5
		local wash = fbm(cos(u * 2 * pi) * 0.8 + 3, t * 30, 6, 3)
		local col = BACK:Lerp(SIDE, 0.16)
			:Lerp(FIN, smooth((t - 0.25) / 0.6))
			:Lerp(c(214, 142, 150), smooth((t - 0.8) / 0.25) * 0.7)
		local k = (0.68 + 0.32 * band) * (1 + wash * 0.22)
		if v > 0.945 then
			k *= 0.75
		end
		local hair = noise(u * 26, t * 140, 1)
		return Color3.new(col.R * k, col.G * k, col.B * k), hair * 0.7, 0, 1
	end)
	local part = b:build({ smooth = 180, name = "Stalk" })
	if part then
		if skin then
			Surface.own(part, skin)
		end
		list.Stalk = part
	end
	local glass = Mesh.new()
	glass:blob(v3(3.2, 3.7, 3.2), 3, nil, nil, function(d: Vector3): number
		return 1 - 0.13 * max(d.Y, 0) ^ 2
	end)
	list.Bulb = glass:build({ smooth = 180, name = "Bulb", material = Enum.Material.Neon }) :: MeshPart
	local core = Mesh.new()
	core:blob(v3(1.5, 1.9, 1.5), 2)
	list.Core = core:build({ smooth = 180, name = "Core", material = Enum.Material.Neon }) :: MeshPart
end

local made: { [string]: MeshPart }? = nil
local busy = false
function Body.load(): { [string]: MeshPart }
	while busy do
		task.wait()
	end
	if made then
		return made
	end
	busy = true
	placeEyes()
	local list: { [string]: MeshPart } = {}
	for _, job in { trunk, eyes, fins, stalk } :: { any } do
		local ok, why = pcall(job, list)
		if not ok then
			warn("[LanternFish] " .. tostring(why))
		end
	end
	made, busy = list, false
	return list
end

return Body
