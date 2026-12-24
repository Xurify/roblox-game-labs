--!strict
--!native
--[[ Shape: what every figure of the bus game is sewn from. Smooth heads pushed out of one ball, big eyes, soft cloth.
Everything faces -Z, sizes in studs, a head's origin is where the neck ends. ]]
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Carve = require(script.Parent.Carve)

local Shape = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, exp, clamp, sqrt = math.sin, math.cos, math.pi, math.abs, math.exp, math.clamp, math.sqrt
local noise, smooth = math.noise, Paint.smooth
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
Shape.WHITE, Shape.BLACK = WHITE, BLACK
Shape.INK = Color3.fromHex("1D1722")

export type Job = { key: string, make: () -> BasePart? }
export type Bump = { d: Vector3, a: number, w: number } -- towards, how far (part of the radius), how wide
export type Look = {
	fur: number,
	coat: number,
	bag: number,
	extra: string?, -- glasses, plaster, bow
	ears: number,
}

function Shape.hex(s: string): Color3
	return Color3.fromHex(s)
end
local hex = Shape.hex

function Shape.bump(x: number, y: number, z: number, a: number, w: number): Bump
	return { d = v3(x, y, z).Unit, a = a, w = w }
end

-- the same on both sides
function Shape.pair(list: { Bump }, x: number, y: number, z: number, a: number, w: number)
	table.insert(list, Shape.bump(x, y, z, a, w))
	table.insert(list, Shape.bump(-x, y, z, a, w))
end

-- how close direction d is to `to`: 1 in the middle, 0 outside. w as in Bump
function Shape.near(d: Vector3, to: Vector3, w: number): number
	return exp(-(1 - d:Dot(to)) / w)
end

-- One smooth skin: a ball with soft bumps, painted by direction. No seams between cheek, snout and skull.
function Shape.sculpt(
	b: Mesh.Builder,
	size: Vector3,
	detail: number,
	at: CFrame,
	bumps: { Bump },
	paint: ((d: Vector3, p: Vector3) -> Color3)?,
	square: number? -- 0 round, 0.3 a cushion
)
	local from = #b.p
	local s = square or 0
	b:blob(Vector3.one * 2, detail, nil, WHITE)
	for i = from + 1, #b.p do
		local d = b.p[i].Unit
		local r = 1
		for _, u in bumps do
			r += u.a * exp(-(1 - d:Dot(u.d)) / u.w)
		end
		if s > 0 then
			local m = math.max(abs(d.X), abs(d.Y), abs(d.Z))
			r *= 1 + (1 / m - 1) * s
		end
		local p = d * r * size / 2
		b.p[i] = at * p
		if paint then
			b.c[i] = paint(d, p)
		end
	end
end

-- Builds, and gives a plain ball of the same size and colour when the engine has no memory for a mesh.
function Shape.bake(b: Mesh.Builder, o: Mesh.BuildOptions, picture: Content?): BasePart?
	local part = b:build(o)
	if part then
		if picture then
			part.TextureContent = picture
			part:SetAttribute("Dressed", true)
		end
		Carve.dress(part)
		return part
	end
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	local r, g, bl = 0, 0, 0
	for i, p in b.p do
		lo, hi = lo:Min(p), hi:Max(p)
		local c = b.c[i]
		r, g, bl = r + c.R, g + c.G, bl + c.B
	end
	local n = #b.p
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Block
	local round = Instance.new("SpecialMesh")
	round.MeshType = Enum.MeshType.Sphere
	round.Parent = ball
	ball.Name = o.name or "Ball"
	ball.Size = (hi - lo):Max(Vector3.one * 0.05)
	ball.Color = Color3.new(r / n, g / n, bl / n)
	ball.Anchored, ball.CanCollide, ball.CanTouch, ball.CanQuery = true, false, false, false
	ball:SetAttribute("Offset", (lo + hi) / 2)
	return ball
end

local FELT = Enum.Material.Fabric
function Shape.felt(b: Mesh.Builder, name: string, uv: number?): BasePart?
	return Shape.bake(b, { smooth = 75, material = FELT, name = name, uv = uv or 1.4 })
end
function Shape.shine(b: Mesh.Builder, name: string, reflect: number?): BasePart?
	return Shape.bake(b, {
		smooth = 70,
		material = Enum.Material.SmoothPlastic,
		reflectance = reflect or 0.03,
		name = name,
	})
end

-- ---------------------------------------------------------------- cloth: nearly white pictures, coloured by the mesh
local pictures: { [string]: Content } = {}
local painting: { [string]: boolean } = {}
function Shape.cloth(what: string): Content?
	while painting[what] do
		task.wait()
	end
	if pictures[what] then
		return pictures[what]
	end
	painting[what] = true
	local n = 192
	local made = Paint.image(n, n, function(px: number, py: number)
		local u, v = px / n, py / n
		local k = 1
		-- all of them repeat without a seam: only whole numbers of waves
		if what == "knit" then
			local col = (u * 16) % 1
			local side = abs(col - 0.5) * 2 -- 0 in the middle of a rib
			local lean = if col < 0.5 then 1 else -1
			local stitch = sin((v * 18 + side * 0.55 * lean * lean) * 2 * pi)
			k = 0.97 - smooth(0.55, 1, side) * 0.42 + stitch * 0.1 * (1 - side)
		elseif what == "cord" then
			local col = abs(((u * 22 + 0.487) % 1) - 0.5) * 2
			k = 0.98 - smooth(0.4, 1, col) * 0.3 + noise(px * 0.7, py * 0.15, 2) * 0.12
		elseif what == "plaid" then
			local a, c = (u * 6) % 1, (v * 6 + 0.38) % 1
			k = 1 - (if a < 0.42 then 0.2 else 0) - (if c < 0.42 then 0.2 else 0)
			if abs(a - 0.71) < 0.035 or abs(c - 0.71) < 0.035 then
				k -= 0.16
			end
			k *= 0.97 + ((px + py) % 4 < 2 and 0.03 or 0)
		elseif what == "stripe" then
			k = if (v * 8) % 1 < 0.5 then 1 else 0.6
			k *= 0.95 + noise(px * 0.8, py * 0.8, 5) * 0.12
		elseif what == "leather" then
			k = 0.95 + noise(px * 0.16, py * 0.16, 3) * 0.13 - smooth(0.25, 0.5, noise(px * 0.05, py * 0.05, 8)) * 0.18
			k += smooth(0.44, 0.6, noise(px * 0.31, py * 0.07, 12)) * 0.12
		end
		k += noise(px * 0.05, py * 0.05, 31) * 0.05
		return k, k, k, 1
	end)
	if made then
		pictures[what] = made
	end
	painting[what] = false
	return made
end
-- Everything from vertex `from` on is not cloth: paws, straps, buttons. It takes one light spot of the picture.
Shape.SPOT = v2(0.0915, 0.029)
function Shape.plain(b: Mesh.Builder, from: number, to: number?)
	for i = from + 1, to or #b.p do
		b.u[i] = Shape.SPOT
	end
end
function Shape.wear(b: Mesh.Builder, name: string, cloth: string, uv: number?): BasePart?
	return Shape.bake(b, { smooth = 75, material = FELT, name = name, uv = uv or 1.4 }, Shape.cloth(cloth))
end

-- ---------------------------------------------------------------- small parts of a costume
-- a rounded slab bent around the body is what collars, bands and hems are: a ring of rope
function Shape.ring(
	b: Mesh.Builder,
	y: number,
	rx: number,
	rz: number,
	r: number,
	c: Color3,
	z: number?,
	wave: number?,
	sides: number?
)
	local ring = {}
	local n = 20
	for i = 0, n do
		local a = i / n * 2 * pi
		ring[i + 1] = v3(cos(a) * rx, y + sin(a * 3) * (wave or 0), (z or 0) + sin(a) * rz)
	end
	b:tube(ring, r, sides or 7, c)
end

-- short stitches along a line, a little proud of the cloth
function Shape.stitch(b: Mesh.Builder, path: { Vector3 }, c: Color3, every: number?, long: number?, thick: number?)
	local gap, l = every or 0.13, long or 0.07
	local t = thick or 0.012
	local walked = 0
	for i = 2, #path do
		local p, q = path[i - 1], path[i]
		local d = q - p
		local m = d.Magnitude
		while walked < m do
			local u = p + d * (walked / m)
			local e = p + d * math.min(1, (walked + l) / m)
			if (e - u).Magnitude > l * 0.4 then
				b:tube({ u, e }, t, 4, c)
			end
			walked += gap
		end
		walked -= m
	end
end

function Shape.button(b: Mesh.Builder, at: CFrame, r: number, c: Color3)
	-- axis towards -Z
	local face = at * ang(-pi / 2, 0, 0)
	b:lathe({ v2(0, 0.3 * r), v2(r * 0.6, 0.3 * r), v2(r * 0.72, 0.5 * r), v2(r, 0.36 * r), v2(r, 0) }, 10, face, c)
	for s = -1, 1, 2 do
		b:blob(Vector3.one * r * 0.3, 1, at * cf(s * r * 0.26, 0, -0.32 * r), c:Lerp(BLACK, 0.65))
	end
end

-- ---------------------------------------------------------------- the face
-- Where the eyes sit: x to the side, turn outwards
export type Eyes = {
	x: number,
	y: number,
	z: number,
	size: Vector3,
	turn: number,
	iris: number,
	tip: number?,
	one: boolean?,
}
local function eyeAt(e: Eyes, s: number): CFrame
	return cf(s * e.x, 0, 0) * ang(0, -s * e.turn, 0) * ang(e.tip or 0, 0, 0)
end
-- a cap on the skin of the eye, from the middle out to `to` (0 to 1 of the half width)
local function cap(
	b: Mesh.Builder,
	at: CFrame,
	size: Vector3,
	to: number,
	grow: number,
	paint: (k: number, t: number) -> Color3
)
	local n, m = 7, 20
	local ids: { { number } } = {}
	for i = 0, n do
		local k = i / n
		local a = math.asin(clamp(to * k, 0, 0.98))
		local row = {}
		for j = 0, m - 1 do
			local t = j / m * 2 * pi
			local p = v3(sin(a) * cos(t) * size.X, sin(a) * sin(t) * size.Y, -cos(a) * size.Z) * (0.5 * grow)
			row[j + 1] = b:vert(at * p, paint(k, t))
		end
		ids[i + 1] = row
	end
	for i = 1, n do
		for j = 1, m do
			local q = j % m + 1
			b:quad(ids[i][j], ids[i][q], ids[i + 1][q], ids[i + 1][j])
		end
	end
end

function Shape.whites(e: Eyes, c: Color3?): BasePart?
	local b = Mesh.new()
	for s = (if e.one then 1 else -1), 1, 2 do
		local at = eyeAt(e, s)
		b:blob(e.size, 3, at, c or hex("FFFBF2"))
		-- a soft dark line around it, so that the eye reads from the other end of the bus
		local line = {}
		for i = 0, 20 do
			local t = i / 20 * 2 * pi
			line[i + 1] = at * v3(cos(t) * e.size.X * 0.5, sin(t) * e.size.Y * 0.5, -e.size.Z * 0.06)
		end
		b:tube(line, e.size.X * 0.052, 5, Shape.INK)
	end
	return Shape.shine(b, "Eyes", 0.02)
end

function Shape.iris(e: Eyes, c: Color3): BasePart?
	local b = Mesh.new()
	local dark = c:Lerp(BLACK, 0.72)
	local light = c:Lerp(WHITE, 0.35)
	for s = (if e.one then 1 else -1), 1, 2 do
		local at = eyeAt(e, s)
		local round = v3(math.min(e.size.X, e.size.Y), math.min(e.size.X, e.size.Y) * 1.12, e.size.Z)
		cap(b, at, round, e.iris, 1.05, function(k, t)
			if k > 0.93 then
				return dark
			end
			if k < 0.56 then
				return Shape.INK
			end
			-- lighter at the bottom, where light collects
			return c:Lerp(light, clamp(-sin(t) * 0.8 + 0.1, 0, 1)):Lerp(dark, clamp(sin(t) * 0.6, 0, 0.6))
		end)
		local g = round / 2
		local up = at * cf(-g.X * 0.3, g.Y * 0.38, -g.Z * 0.95)
		b:blob(v3(g.X * 0.5, g.Y * 0.5, g.Z * 0.34), 2, up, WHITE)
		b:blob(v3(g.X * 0.22, g.Y * 0.22, g.Z * 0.26), 1, at * cf(g.X * 0.32, -g.Y * 0.32, -g.Z * 0.97), WHITE)
	end
	return Shape.shine(b, "Iris", 0.02)
end

-- Both upper lids in one piece; turned 0 = open, turned Shape.SHUT = closed.
Shape.SHUT = math.rad(-128)
function Shape.lids(e: Eyes, c: Color3, lash: Color3?): BasePart?
	local b = Mesh.new()
	local shut = Shape.SHUT
	for s = (if e.one then 1 else -1), 1, 2 do
		local m = math.max(e.size.Y, e.size.Z) * 0.535
		local r = v3(e.size.X * 0.56, m, m)
		local at = cf(s * e.x, 0, 0) * ang(0, -s * e.turn, 0)
		local ring = {}
		local rows = {}
		for k = 0, 7 do
			local a = k / 7 * pi / 2
			local row = {}
			for i = 0, 17 do
				local t = i / 18 * 2 * pi
				local d = v3(sin(a) * cos(t), sin(a) * sin(t), cos(a))
				local q = ang(math.rad(-26), 0, 0) * d
				row[i + 1] = at * v3(q.X * r.X, q.Y * r.Y, q.Z * r.Z)
			end
			rows[8 - k] = row
		end
		b:loft(rows, c, false, false)
		local back = {}
		for i, row in rows do
			local flip = table.create(18, Vector3.zero)
			for k = 1, 18 do
				flip[k] = row[19 - k]:Lerp(at.Position, 0.03)
			end
			back[i] = flip
		end
		b:loft(back, c:Lerp(BLACK, 0.35), false, false)
		for i, p in rows[1] do
			if i <= 10 then
				ring[i] = p
			end
		end
		b:tube(ring, e.size.X * 0.06, 5, lash or Shape.INK)
		-- the drawn line of a closed eye, hidden in the head while it is open
		local line, turn = {}, ang(-shut, 0, 0)
		for k = -6, 6 do
			local u = k / 6
			local d = v3(u * 0.86, -0.12 + 0.34 * u * u, 0)
			d = v3(d.X, d.Y, -sqrt(math.max(0, 1 - d.X * d.X - d.Y * d.Y)))
			line[k + 7] = at * (turn * v3(d.X * r.X * 1.01, d.Y * r.Y * 1.01, d.Z * r.Z * 1.01))
		end
		b:tube(line, e.size.X * 0.062, 5, Shape.INK)
	end
	return Shape.felt(b, "Lids")
end

-- Eyes pinched shut with laughter: two little hills
function Shape.joy(e: Eyes, c: Color3): BasePart?
	local b = Mesh.new()
	for s = (if e.one then 1 else -1), 1, 2 do
		local at = eyeAt(e, s)
		b:blob(e.size * v3(1.1, 1.05, 1.12), 2, at, c)
		local line = {}
		for k = -6, 6 do
			local u = k / 6
			local x, y = u * 0.8, 0.16 - 0.5 * u * u
			local z = -sqrt(math.max(0, 1 - x * x - y * y))
			line[k + 7] = at * (v3(x * 0.55, y * 0.52, z * 0.58) * e.size)
		end
		b:tube(line, e.size.X * 0.075, 6, Shape.INK)
	end
	return Shape.felt(b, "Joy")
end

function Shape.brow(w: number, thick: number, c: Color3): BasePart?
	local b = Mesh.new()
	local path = {}
	for i = -4, 4 do
		local t = i / 4
		path[i + 5] = v3(t * w / 2, -t * t * w * 0.12, 0.12 * w * t * t)
	end
	b:tube(path, function(t)
		return thick * (0.35 + 0.65 * sin(pi * clamp(t, 0.08, 0.92)))
	end, 6, c)
	return Shape.felt(b, "Brow")
end

-- Mouths of the ones without a beak. w = how wide; every one is centred on 0 and lies on a snout that bends back
function Shape.mouths(w: number, teeth: boolean?, inside: Color3?): { [string]: () -> BasePart? }
	local red, tongue = inside or hex("7C2F3B"), hex("F0897F")
	local ink = Shape.INK
	local function line(name: string, f: (t: number) -> number, wide: number, r: number?)
		return function()
			local b = Mesh.new()
			local p = {}
			for i = -7, 7 do
				local t = i / 7
				p[i + 8] = v3(t * wide / 2, f(t), 0.14 * wide * t * t)
			end
			b:tube(p, r or 0.022, 6, ink)
			if teeth and name ~= "wavy" then
				for s = -1, 1, 2 do
					b:box(v3(0.075, 0.1, 0.035), 0.012, cf(s * 0.041, f(0) - 0.05, 0), hex("FFFDF2"))
				end
			end
			return Shape.shine(b, "Mouth", 0)
		end
	end
	-- an open one: dark inside, tongue, two teeth
	local function open(wide: number, high: number, top: number, tooth: boolean?)
		return function()
			local b = Mesh.new()
			local rows = {}
			for k = 0, 4 do
				local s = 1 - k / 4 * 0.92
				local row = {}
				for i = 0, 21 do
					local t = -(i / 22) * 2 * pi
					local x, y = cos(t), sin(t)
					if y > 0 then
						y *= top
					end
					row[i + 1] = v3(x * wide / 2 * s, y * high * s, 0.14 * wide * x * x + (1 - s) * 0.02)
				end
				rows[k + 1] = row
			end
			b:loft(rows, { ink, red, red, red:Lerp(BLACK, 0.3), red:Lerp(BLACK, 0.4) }, false, true)
			local rim = {}
			for i = 0, 22 do
				local t = i / 22 * 2 * pi
				local x, y = cos(t), sin(t)
				if y > 0 then
					y *= top
				end
				rim[i + 1] = v3(x * wide / 2, y * high, 0.14 * wide * x * x)
			end
			b:tube(rim, 0.02, 5, ink)
			b:blob(v3(wide * 0.56, high * 0.62, 0.05), 2, cf(0, -high * 0.62, -0.005), tongue)
			if teeth and tooth ~= false then
				for s = -1, 1, 2 do
					b:box(v3(0.08, 0.11, 0.035), 0.012, cf(s * 0.043, high * top - 0.05, -0.012), hex("FFFDF2"))
				end
			end
			return Shape.shine(b, "Mouth", 0)
		end
	end
	return {
		smile = line("smile", function(t)
			return -0.075 * (1 - t * t) + 0.02
		end, w),
		small = line("small", function(t)
			return -0.02 * (1 - t * t)
		end, w * 0.55),
		sad = line("sad", function(t)
			return 0.07 * (1 - t * t) - 0.03
		end, w * 0.8),
		wavy = line("wavy", function(t)
			return sin(t * pi * 2.5) * 0.032
		end, w * 0.95),
		laugh = open(w * 0.95, 0.2, 0.12),
		shout = open(w * 0.85, 0.19, 0.6),
		yawn = open(w * 0.62, 0.21, 0.95),
		o = open(w * 0.36, 0.085, 1, false),
	}
end

-- ---------------------------------------------------------------- arms and legs
-- hangs from y 0 to y -long: sleeve, cuff, paw. One end is a round joint, so nothing shows a gap when it turns
function Shape.arm(
	b: Mesh.Builder,
	long: number,
	r0: number,
	r1: number,
	sleeve: Color3,
	cuff: Color3,
	paw: Color3,
	pad: Color3?
)
	local hand = r1 * 1.12
	local from = 0
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ r0 * 0.9, 0.03 },
				{ r0 * 0.55, r0 * 1.7 },
				{ 0, r0 * 2 },
				{ -long * 0.42, r1 * 2.1, r1 * 2.05, 0.02 },
				{ -long + hand * 1.7, r1 * 2.2 },
			}),
			2
		),
		12,
		sleeve
	)
	Shape.ring(b, -long + hand * 1.65, r1 * 0.98, r1 * 0.98, r1 * 0.3, cuff, 0, 0, 6)
	-- a mitten with a thumb, both the same on the left and on the right
	from = #b.p
	b:blob(v3(hand * 1.9, hand * 2.2, hand * 2), 2, cf(0, -long + hand * 0.95, 0), paw)
	b:blob(v3(hand * 0.8, hand * 1.25, hand * 0.8), 2, cf(0, -long + hand * 1.15, -hand * 0.95) * ang(0.5, 0, 0), paw)
	if pad then
		b:blob(v3(hand * 1.1, hand * 1.1, hand * 0.3), 2, cf(0, -long + hand * 0.55, 0) * ang(pi / 2, 0, 0), pad)
	end
	Shape.plain(b, from)
end

-- a rubber boot at the end of a short leg; the origin is the hip, the sole ends at -long
function Shape.boot(b: Mesh.Builder, long: number, r: number, leg: Color3, boot: Color3, sole: Color3)
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({ { r * 0.9, 0.03 }, { r * 0.5, r * 1.7 }, { 0, r * 2 }, { -long * 0.62, r * 1.7 } }),
			2
		),
		12,
		leg
	)
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ -long * 0.42, r * 1.9 },
				{ -long * 0.44, r * 2.15 },
				{ -long * 0.62, r * 1.95, r * 2.1, -0.01 },
				{ -long * 0.78, r * 2.1, r * 2.9, -r * 0.42 },
				{ -long * 0.93, r * 2.2, r * 3.2, -r * 0.55 },
			}),
			2
		),
		14,
		boot
	)
	Carve.skin(
		b,
		Carve.slices({
			{ -long * 0.9, r * 2.3, r * 3.35, -r * 0.55 },
			{ -long * 0.985, r * 2.32, r * 3.4, -r * 0.55 },
			{ -long, r * 2.1, r * 3.1, -r * 0.55 },
		}),
		14,
		sole
	)
	Shape.ring(b, -long * 0.44, r * 1.02, r * 1.02, r * 0.16, boot:Lerp(WHITE, 0.3), 0, 0, 5)
end

return Shape
