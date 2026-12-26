--!strict
--!native
--[[ Shape: what every figure of the bus game is sewn from. Smooth heads pushed out of one ball, big eyes, soft cloth.
Everything faces -Z, sizes in studs, a head's origin is where the neck ends. ]]
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Carve = require(script.Parent.Carve)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Shape = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, exp, clamp, min, max =
	math.sin, math.cos, math.pi, math.abs, math.exp, math.clamp, math.min, math.max
local noise, smooth = math.noise, Paint.smooth
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
Shape.WHITE, Shape.BLACK = WHITE, BLACK
Shape.LIGHT = Color3.fromHex("FFF3EA")
Shape.INK = Color3.fromHex("1D1722")
Shape.RIM = Color3.fromHex("33202A") -- around an eye: warm, never plain black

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

-- The same surface as numbers, so that mouths, closed eyes, glasses and moustaches lie on a head instead of near it
export type Skull = { size: Vector3, at: CFrame, bumps: { Bump } }
function Shape.skull(size: Vector3, at: CFrame, bumps: { Bump }): Skull
	return { size = size, at = at, bumps = bumps }
end
function Shape.grow(k: Skull, m: number): Skull
	return { size = k.size * m, at = cf(k.at.Position * m) * k.at.Rotation, bumps = k.bumps }
end
-- below 1: inside the head
local function depth(k: Skull, p: Vector3): number
	local q = k.at:PointToObjectSpace(p) / (k.size / 2)
	local m = q.Magnitude
	if m < 1e-4 then
		return 0
	end
	local d = q / m
	local r = 1
	for _, u in k.bumps do
		r += u.a * exp(-(1 - d:Dot(u.d)) / u.w)
	end
	return m / r
end
-- the z of the skin in front at x, y. Beside the outline: the z of the middle, and false
function Shape.front(k: Skull, x: number, y: number): (number, boolean)
	local mid = k.at.Position.Z
	if depth(k, v3(x, y, mid)) >= 1 then
		return mid, false
	end
	local z = mid - k.size.Z
	while z < mid and depth(k, v3(x, y, z)) > 1 do
		z += 0.03
	end
	local a, b = z - 0.03, z
	for _ = 1, 7 do
		local m = (a + b) / 2
		if depth(k, v3(x, y, m)) > 1 then
			a = m
		else
			b = m
		end
	end
	return (a + b) / 2, true
end
-- how far out the head reaches to the side at y, z
function Shape.beside(k: Skull, y: number, z: number): number
	local a, b = 0, k.size.X
	if depth(k, v3(0, y, z)) >= 1 then
		return 0
	end
	for _ = 1, 12 do
		local m = (a + b) / 2
		if depth(k, v3(m, y, z)) > 1 then
			b = m
		else
			a = m
		end
	end
	return a
end
-- a place on the front of the head that looks outwards
function Shape.spot(k: Skull, x: number, y: number, out: number?): CFrame
	local h = 0.02
	local z = Shape.front(k, x, y)
	local px, py = Shape.front(k, x + h, y), Shape.front(k, x, y + h)
	local n = v3((px - z) / h, (py - z) / h, -1).Unit
	local p = v3(x, y, z) + n * (out or 0)
	return CFrame.lookAt(p, p + n)
end
-- Everything built since vertex `from` was drawn flat around `at` (x, y; z = how proud it is) and is laid onto the skin now
-- high: how far it opens. proud: a little further out, for a head that is more uneven than its numbers. line: from this height a fine line runs down from the nose to the middle of the lip
export type On = { skull: Skull, at: Vector3, tip: number?, high: number?, line: number?, ink: Color3?, proud: number? }
function Shape.lay(b: Mesh.Builder, on: On, from: number?)
	local frame = cf(on.at) * ang(on.tip or 0, 0, 0)
	for i = (from or 0) + 1, #b.p do
		local p = b.p[i]
		local q = frame * v3(p.X, p.Y, 0)
		local z, inside = Shape.front(on.skull, q.X, q.Y)
		if not inside then
			z = on.at.Z + 0.3
		end
		b.p[i] = frame:PointToObjectSpace(v3(q.X, q.Y, z + p.Z - (on.proud or 0)))
	end
end

-- the line from the nose to the lip whose middle is at y (in the mouth's own measure)
function Shape.lip(b: Mesh.Builder, on: On, y: number)
	if on.line then
		local top = on.line - on.at.Y
		local way = {}
		for i = 0, 8 do
			way[i + 1] = v3(0, top + (y - top) * i / 8, 0)
		end
		b:tube(way, 0.014, 5, on.ink or Shape.RIM)
	end
end

-- Builds, and gives a plain ball of the same size and colour when the engine has no memory for a mesh.
function Shape.bake(b: Mesh.Builder, o: Mesh.BuildOptions, picture: Content?): BasePart?
	local part = b:build(o)
	if part then
		if picture then
			Surface.picture(part, picture)
			part:SetAttribute("Dressed", true)
		end
		Carve.dress(part)
		part:SetAttribute("Tris", #b.f // 3)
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

-- The light lining of an ear or a feeler, along the middle of `path` from t = from to t = to. Both ends are half circles
-- that sink into the fur, never a straight cut. broad(t) = its width, high = its thickness, up = how far it lies before the middle
function Shape.lining(
	b: Mesh.Builder,
	path: { Vector3 },
	from: number,
	to: number,
	broad: (t: number) -> number,
	high: number,
	up: number,
	col: Color3
)
	local long = 0
	for i = 2, #path do
		long += (path[i] - path[i - 1]).Magnitude
	end
	local rings = {}
	local n = 30
	for k = 0, n do
		-- close together at the ends, where it is round
		local t = from + (to - from) * (1 - math.cos(k / n * math.pi)) / 2
		local at = 1 + t * (#path - 1)
		local i = math.clamp(math.floor(at), 1, #path - 1)
		local p = path[i]:Lerp(path[i + 1], at - i)
		local a = (path[i + 1] - path[math.max(i - 1, 1)]).Unit
		local c = (path[math.min(i + 2, #path)] - path[i]).Unit
		local w = broad(t)
		local left = math.min(t - from, to - t) * long / (w / 2)
		local round = if left < 1 then math.sqrt(math.max(0.0004, 1 - (1 - left) ^ 2)) else 1
		local frame = CFrame.lookAt(p, p + a:Lerp(c, at - i), Vector3.zAxis)
		rings[k + 1] = Mesh.ring(frame * CFrame.new(0, -up, 0), w * round, high * (0.35 + 0.65 * round), 14)
	end
	b:loft(rings, col)
end
function Shape.felt(b: Mesh.Builder, name: string, uv: number?): BasePart?
	return Shape.bake(b, { smooth = 75, of = "wool", name = name, uv = uv or 1.1 }, Shape.cloth("fur"))
end
-- soft light painted into fur: never grey, always towards a warmer, deeper version of its own colour
function Shape.fur(b: Mesh.Builder, deep: Color3, k: number?)
	local lo: number, hi: number = math.huge, -math.huge
	for _, p in b.p do
		lo, hi = math.min(lo, p.Y), math.max(hi, p.Y)
	end
	for i, p in b.p do
		local t = (p.Y - lo) / math.max(1e-3, (hi :: number) - lo)
		local low = clamp(1 - t * 2.2, 0, 1) ^ 1.5
		b.c[i] = b.c[i]:Lerp(deep, low * (k or 0.3))
	end
end
-- A light on something wet: the colour itself gets brighter towards the lamp, soft at the edge, never a white chip.
-- For everything built since vertex `from`, seen from its middle
function Shape.gloss(b: Mesh.Builder, from: number, mid: Vector3, size: Vector3, k: number?)
	local lamp = v3(-0.35, 0.72, -0.6).Unit
	for i = from + 1, #b.p do
		local d = ((b.p[i] - mid) / (size / 2)).Unit
		local t = clamp((d:Dot(lamp) - 0.62) / 0.34, 0, 1)
		b.c[i] = b.c[i]:Lerp(Shape.LIGHT, t * t * (3 - 2 * t) * (k or 0.42))
	end
end
-- Fingers that close around a bar along the Y of `at`; the palm is on its +Z side
function Shape.grip(b: Mesh.Builder, at: CFrame, r: number, c: Color3, n: number, thick: number?)
	local w = thick or 0.055
	for i = 1, n do
		local y = (i - (n + 1) / 2) * w * 1.75
		local arc = {}
		for j = 0, 8 do
			local a = math.rad(-215 + 250 * j / 8)
			arc[j + 1] = at * v3(cos(a) * (r + w * 0.6), y, sin(a) * (r + w * 0.6))
		end
		b:tube(arc, function(t)
			return w * (0.8 + 0.2 * sin(pi * t))
		end, 7, c)
		b:blob(Vector3.one * w * 1.9, 2, cf(arc[1]), c)
	end
end
function Shape.shine(b: Mesh.Builder, name: string, reflect: number?): BasePart?
	return Shape.bake(b, {
		smooth = 70,
		of = "sweet",
		reflectance = reflect or 0.03,
		name = name,
	})
end

-- ---------------------------------------------------------------- cloth: nearly white pictures, coloured by the mesh
local pictures: { [string]: Content } = {}
local painting: { [string]: boolean } = {}
function Shape.cloth(what: string): Content?
	if not Surface.woven() then
		return nil -- streaks and threads belong to the old look (docs/look.md)
	end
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
		local k: number = 1
		-- all of them repeat without a seam: only whole numbers of waves
		local warm = 0
		if what == "fur" then
			-- soft plush: fine even nap. Long bent hairs looked like the grain of wood on a pale face
			k = 0.99 + noise(px * 0.83, py * 0.83, 9) * 0.03
			warm = (1 - k) * 0.8
		elseif what == "knit" then
			local col = (u * 16) % 1
			local side = abs(col - 0.5) * 2 -- 0 in the middle of a rib
			local lean = if col < 0.5 then 1 else -1
			local stitch = sin((v * 18 + side * 0.55 * lean * lean) * 2 * pi)
			k = 0.97 - smooth(0.5, 1, side) * 0.3 + stitch * 0.09 * (1 - side)
			warm = (1 - k) * 0.35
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
		if what ~= "fur" then
			k += noise(px * 0.05, py * 0.05, 31) * 0.05
		end
		return min(1, k + warm * 0.5), k, k - warm * 0.4, 1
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
-- a design that belongs to a character, not the grain of its cloth: Kit/Surface draws it in every version
local DESIGNED = { plaid = "tartan", stripe = "striped" }
function Shape.wear(b: Mesh.Builder, name: string, cloth: string, uv: number?): BasePart?
	local of = DESIGNED[cloth] or "wool"
	return Shape.bake(b, { smooth = 75, of = of, name = name, uv = uv or 1.4 }, Shape.cloth(cloth))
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

-- a flat band along a path; every point is a place on the skin that looks outwards (Dress.on)
function Shape.strap(b: Mesh.Builder, path: { CFrame }, wide: number, thick: number, c: Color3)
	local rows = {}
	for i, at in path do
		local d = path[min(i + 1, #path)].Position - path[math.max(i - 1, 1)].Position
		local n = at.LookVector
		local side = d:Cross(n)
		side = if side.Magnitude > 1e-5 then side.Unit * wide / 2 else at.RightVector * wide / 2
		local p = at.Position
		local up = n * thick
		rows[i] = { p - side, p - side * 0.9 + up, p + side * 0.9 + up, p + side }
	end
	b:loft(rows, c, false, false)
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
	skull: Skull?, -- closed eyes lie on it
	plain: boolean?, -- an old man: no lashes
	full: boolean?, -- as large as `size` says: strangers with whites, and whoever looks through holes
}
-- Everybody kind has small beads for eyes. `size` is the hollow they lie in, which glasses and faces are measured by; the bead, its
-- lid and its lashes are this much of it (the owner chose the bead out of five, 25 December). One big eye stays big
local BEAD, SHUT_BEAD = 0.74, 0.88
local beads: { [Eyes]: { [number]: Eyes } } = setmetatable({}, { __mode = "k" }) :: any
local function bead(e: Eyes, k: number?): Eyes
	if e.one or e.full then
		return e
	end
	local m = k or BEAD
	local mine = beads[e]
	if not mine then
		mine = {}
		beads[e] = mine
	end
	local have = mine[m]
	if not have then
		have = table.clone(e)
		have.size = v3(e.size.X * m, e.size.Y * m, e.size.Z)
		mine[m] = have
	end
	return have
end
local function eyeAt(e: Eyes, s: number): CFrame
	return cf(s * e.x, 0, 0) * ang(0, -s * e.turn, 0) * ang(e.tip or 0, 0, 0)
end
-- The front of an eye is a shallow bowl, the same one for the white and for the iris: the iris can slide on it without
-- ever dipping in. x, y from the middle of the eye
local function bowl(e: Eyes, x: number, y: number): number
	return -e.size.Z / 2 + (x * x + y * y) / (1.5 * e.size.X)
end
-- a patch of that bowl, `rx` and `ry` half its size, `out` in front of it, with an edge that goes back to `skirt`
local function patch(
	b: Mesh.Builder,
	e: Eyes,
	at: CFrame,
	rx: number,
	ry: number,
	out: number,
	skirt: number,
	paint: (k: number, t: number) -> Color3
)
	local n, m = 8, 28
	local ids: { { number } } = {}
	for i = 0, n + 1 do
		local k = min(i / n, 1)
		local row = {}
		for j = 0, m - 1 do
			local t = j / m * 2 * pi
			local x, y = k * rx * cos(t), k * ry * sin(t)
			local p = at * v3(x, y, bowl(e, x, y) - out)
			if e.skull then
				p = v3(p.X, p.Y, min(p.Z, Shape.front(e.skull, p.X, p.Y + e.y) - e.z - 0.008 - out))
			end
			if i > n then
				p -= at.LookVector * skirt
			end
			row[j + 1] = b:vert(p, paint(k, t))
		end
		ids[i + 1] = row
	end
	for i = 1, n + 1 do
		for j = 1, m do
			local q = j % m + 1
			b:quad(ids[i][j], ids[i][q], ids[i + 1][q], ids[i + 1][j])
		end
	end
end

-- The eye of everybody who is kind: one small black bead without any white, with one soft light. The fake's one big eye is warm
-- where the light collects below and has two lights. Human eyes in an animal's face are what made them eerie (the owner, 24 December). Whoever is meant to be eerie, the
-- strangers on the road, still has whites: they give a colour
local BUTTON, GLOW = hex("2B1A1E"), hex("7A4A3A")
local function button(own: Eyes): BasePart?
	local b, e = Mesh.new(), bead(own)
	for s = (if e.one then 1 else -1), 1, 2 do
		patch(b, e, eyeAt(e, s), e.size.X / 2, e.size.Y / 2, 0, 0.16, function(k, t)
			if not e.one then
				return Shape.INK
			end
			local low = clamp(-sin(t) * k * 1.3 - 0.35, 0, 1)
			return BUTTON:Lerp(GLOW, low * (1 - 0.6 * clamp((k - 0.8) * 5, 0, 1)))
		end)
	end
	return Shape.shine(b, "Eyes", 0.02)
end

function Shape.whites(e: Eyes, c: Color3?, rim: Color3?): BasePart?
	if not c then
		return button(e)
	end
	local b = Mesh.new()
	local white: Color3 = c
	local shadow = white:Lerp(hex("8E86A8"), 0.5)
	for s = (if e.one then 1 else -1), 1, 2 do
		local at = eyeAt(e, s)
		local rx, ry = e.size.X / 2, e.size.Y / 2
		patch(b, e, at, rx, ry, 0, 0.16, function(k, t)
			-- the shade of the lid on the upper edge
			return white:Lerp(shadow, clamp((k * sin(t) - 0.45) * 1.6, 0, 0.75))
		end)
		-- a soft dark line around it, fuller above and hardly there below, so that the eye reads from the other end of the bus
		local line = {}
		for i = 0, 30 do
			local t = i / 30 * 2 * pi - pi / 2
			local x, y = cos(t) * rx, sin(t) * ry
			local p = at * v3(x, y, bowl(e, x, y) - 0.004)
			if e.skull then
				p = v3(p.X, p.Y, min(p.Z, Shape.front(e.skull, p.X, p.Y + e.y) - e.z - 0.01))
			end
			line[i + 1] = p
		end
		b:tube(line, function(t)
			return e.size.X * (0.009 + 0.036 * sin(t * pi) ^ 3)
		end, 6, rim or Shape.RIM)
	end
	return Shape.shine(b, "Eyes", 0.02)
end

-- e.iris = its size: 1 is as wide as the eye
function Shape.iris(own: Eyes, c: Color3, human: boolean?): BasePart?
	local b, e = Mesh.new(), if human then own else bead(own)
	local dark = c:Lerp(BLACK, 0.68)
	local light = c:Lerp(hex("FFF1C9"), 0.6)
	local r = min(e.size.X, e.size.Y) / 2 * e.iris
	local hy = if e.one then 1 else 1.16
	for s = (if e.one then 1 else -1), 1, 2 do
		local at = eyeAt(e, s)
		if human then
			patch(b, e, at, r, r * hy, 0.02, 0.03, function(k, t)
				if k > 0.95 then
					return dark
				end
				-- a big round pupil; below it the colour glows, where light collects
				if k < 0.6 then
					return Shape.INK
				end
				local up = sin(t) * k
				return c:Lerp(light, clamp(-up * 1.5 - 0.15, 0, 1)):Lerp(dark, clamp(up * 0.95 + 0.12, 0, 0.9))
			end)
		end
		local function spark(x: number, y: number, w: number)
			local p = at * v3(x * r, y * r * hy, bowl(e, x * r, y * r * hy) - 0.02)
			b:blob(v3(w * r, w * r * 1.12, 0.02), 2, cf(p) * at.Rotation, WHITE)
		end
		-- both eyes see the same lamp: the same two lights at the same place, well inside the colour
		spark(0.3, 0.42, 0.5)
		if human or e.one then
			spark(-0.3, -0.36, 0.22)
		end
	end
	return Shape.shine(b, "Iris", 0.02)
end

-- One upper lid, the same for both sides. Its origin is the hinge (Shape.hinge); turned 0 = open, turned Shape.SHUT = closed.
Shape.SHUT = math.rad(-114)
local function lidSize(e: Eyes): (number, number)
	local back = e.size.Y * 0.57 - e.size.Z * 0.5 - 0.075
	-- as big as it takes to pass over the whole ball of the eye with its lights, whatever the size of the eye
	local r = 0
	for i = 0, 8 do
		local y = e.size.Y / 2 * i / 8
		r = max(r, math.sqrt(y * y + (bowl(e, 0, y) - back) ^ 2))
	end
	return r + 0.036, back
end
-- the shell of a lid: round around its hinge. The part that comes down over the middle of the eye is nearly as high at the
-- corners as in the middle, so that no white looks out; what follows it is round like the eye, so that half shut is no box
local function shell(e: Eyes, m: number, q: Vector3): Vector3
	local yz = math.sqrt(q.Y * q.Y + q.Z * q.Z)
	local a = math.atan2(q.Y, -q.Z)
	local late = if a < -0.5 then 1 else clamp((a - 1.75) / 0.8, 0, 1)
	local p = 2.7 - 0.72 * late
	local f = if yz > 1e-4 then (1 - min(1, abs(q.X)) ^ p) ^ (1 / p) / yz else 0
	return v3(q.X * e.size.X * 0.54, q.Y * f * m, q.Z * f * m)
end
-- where the lid of side s hangs. roll: the inner corner up (worried, dear) or down (cross)
function Shape.hinge(own: Eyes, s: number, roll: number): CFrame
	local e = bead(own)
	local _, back = lidSize(e)
	return cf(s * e.x, 0, 0) * ang(0, -s * e.turn, 0) * ang(e.tip or 0, 0, 0) * ang(0, 0, s * roll) * cf(0, 0, back)
end
-- shade: colour towards the edge, for a lady who takes her time in the morning
function Shape.lid(own: Eyes, c: Color3, lash: Color3?, shade: Color3?): BasePart?
	local b, e = Mesh.new(), bead(own)
	local m = lidSize(e)
	local tilt = ang(math.rad(-38), 0, 0)
	local rows = {}
	local n = 26
	for k = 0, 8 do
		local a = k / 8 * pi / 2
		local row = {}
		for i = 0, n - 1 do
			local t = i / n * 2 * pi
			local q = tilt * v3(sin(a) * cos(t), sin(a) * sin(t), cos(a))
			row[i + 1] = shell(e, m, q)
		end
		rows[9 - k] = row
	end
	local tones = {}
	for i = 1, 9 do
		tones[i] = if shade then shade:Lerp(c, clamp((i - 1) / 5, 0, 1)) else c
	end
	b:loft(rows, tones, false, false)
	local back = {}
	for i, row in rows do
		local flip = table.create(n, Vector3.zero)
		for k = 1, n do
			flip[k] = row[n + 1 - k] * 0.97
		end
		back[i] = flip
	end
	b:loft(back, c:Lerp(BLACK, 0.35), false, false)
	local ring = {}
	for i = 3, n // 2 - 1 do -- its ends stay inside the dark rim of the eye
		table.insert(ring, rows[1][i])
	end
	b:tube(ring, function(t)
		return e.size.X * (0.006 + 0.036 * sin(t * pi) ^ 0.7)
	end, 6, lash or Shape.RIM)
	return Shape.felt(b, "Lid")
end

-- Long lashes at the outer corner. They hang on the lid of side s and go up and down with it.
function Shape.lashes(own: Eyes, s: number, n: number, long: number): BasePart?
	local b, e = Mesh.new(), bead(own)
	local m = lidSize(e)
	local tilt = ang(math.rad(-38), 0, 0)
	for i = 1, n do
		local k = (i - 1) / math.max(1, n - 1)
		local t = math.rad(28 + 50 * k)
		local p = shell(e, m, tilt * v3(s * cos(t), sin(t), 0))
		local out = v3(s * (0.95 - 0.55 * k), 0.35 + 0.25 * k, -0.75).Unit
		local l = long * (1 - 0.35 * k)
		b:tube({ p, p + out * l * 0.55, p + (out + v3(s * 0.2, 0.55, 0)).Unit * l }, function(u)
			return 0.017 * (1 - u * 0.75)
		end, 5, Shape.RIM)
	end
	return Shape.shine(b, "Lashes", 0)
end

-- Closed eyes, instead of the open ones: "joy" two little hills, "nap" two little bowls. A bead closes to a line on the fur and
-- nothing else; only the fake's one eye and whoever has no skull keep a ball with a lid over it
-- c: the lid. Without it the lid has the fur around it, for somebody whose eyes lie in two colours
function Shape.joy(own: Eyes, c: Color3?, nap: boolean?, fur: ((d: Vector3, p: Vector3) -> Color3)?): BasePart?
	local b, e = Mesh.new(), bead(own, SHUT_BEAD) -- a little wider than the bead, or nobody in the mirror looks asleep
	for s = (if e.one then 1 else -1), 1, 2 do
		local at = eyeAt(e, s)
		local rx, ry = e.size.X * 0.53, e.size.Y * 0.53
		-- a soft closed lid: it bulges a little over the ball of the eye and runs out into the fur at its edge
		local function skin(x: number, y: number): Vector3
			local p = at * v3(x, y, bowl(e, x, y))
			local k = min(1, (x / rx) ^ 2 + (y / ry) ^ 2)
			if e.skull then
				local z = Shape.front(e.skull, p.X, p.Y + e.y) - e.z
				-- never below the fur: that is how somebody lost his eyes when he blinked
				z = min(z - 0.05 * (1 - k) * e.size.X / 0.4, p.Z + 0.03) - 0.012 * (1 - k)
				z = if k > 0.97 then Shape.front(e.skull, p.X, p.Y + e.y) - e.z + 0.02 else z
				return v3(p.X, p.Y, z)
			end
			return p + at.LookVector * 0.012
		end
		local flat = e.skull ~= nil and not e.one and not e.full
		local n, m = if flat then -1 else 8, 28
		local ids: { { number } } = {}
		for i = 0, n do
			local k = i / n
			local row = {}
			for j = 0, m - 1 do
				local t = j / m * 2 * pi
				local p = skin(k * rx * cos(t), k * ry * sin(t))
				local tone: Color3 = c or WHITE
				if fur and e.skull then
					local d = (e.skull.at:PointToObjectSpace(p + v3(0, e.y, e.z)) / e.skull.size).Unit
					tone = fur(d, p):Lerp(tone, (if c then 0.55 else 0.12) * clamp((1 - k) * 2.2, 0, 1))
				end
				row[j + 1] = b:vert(p, tone:Lerp(Shape.RIM, 0.1 * max(0, sin(t)) * k * (1 - k) * 4))
			end
			ids[i + 1] = row
		end
		for i = 1, n do
			for j = 1, m do
				local q = j % m + 1
				b:quad(ids[i][j], ids[i][q], ids[i + 1][q], ids[i + 1][j])
			end
		end
		local line = {}
		for k = -7, 7 do
			local u = k / 7
			local x = u * rx * 0.86
			local y = (if nap then -0.42 + 0.5 * u * u else 0.34 - 0.78 * u * u) * ry
			local p = skin(x, y) + v3(0, 0, -0.012)
			if flat and e.skull then
				p = v3(p.X, p.Y, Shape.front(e.skull, p.X, p.Y + e.y) - e.z - 0.008)
			end
			line[k + 8] = p
		end
		b:tube(line, function(t)
			return e.size.X * (0.03 + 0.04 * sin(t * pi)) * (if e.plain then 0.7 else 1)
		end, 7, if e.plain then Shape.RIM else Shape.INK)
		if nap and e.one then
			-- three short lashes at the outer corner, bent up
			for i = 0, 2 do
				local p = line[14 - i * 2]
				local side = 1
				local out = v3(side * (0.085 - i * 0.022), -0.045 - i * 0.022, -0.035) * (e.size.X / 0.42)
				b:tube({ p, p + out * 0.6, p + out + v3(side * 0.012, 0.014, 0) }, function(t)
					return e.size.X * 0.038 * (1 - t * 0.8)
				end, 5, Shape.INK)
			end
		end
	end
	return Shape.felt(b, if nap then "Nap" else "Joy")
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
-- on: the head it belongs to; every point of the mouth then lies on the skin, however the snout bends
function Shape.mouths(w: number, teeth: boolean?, inside: Color3?, lip: Color3?, on: On?): { [string]: () -> BasePart? }
	local bend = if on then 0 else 0.14
	local tall = (on and on.high) or 1
	local red, tongue, TOOTH = inside or hex("7C2F3B"), hex("F0897F"), hex("FFF9EC")
	local ink = lip or Shape.INK
	local function line(name: string, f: (t: number) -> number, wide: number, r: number?)
		return function()
			local b = Mesh.new()
			local p = {}
			for i = -7, 7 do
				local t = i / 7
				p[i + 8] = v3(t * wide / 2, f(t), bend * wide * t * t)
			end
			b:tube(p, r or 0.022, 6, ink)
			if teeth and name ~= "wavy" then
				for s = -1, 1, 2 do
					b:box(v3(0.062, 0.085, 0.03), 0.014, cf(s * 0.032, f(0) - 0.045, 0) * ang(0, 0, s * 0.05), TOOTH)
				end
			end
			if on then
				Shape.lip(b, on, f(0))
				Shape.lay(b, on)
			end
			return Shape.shine(b, "Mouth", 0)
		end
	end
	-- an open one: dark inside, tongue, two teeth
	local function open(wide: number, deep: number, top: number, tooth: boolean?)
		local high = deep * tall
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
					row[i + 1] = v3(
						x * wide / 2 * s,
						y * high * s,
						bend * wide * x * x - (if on then 0.012 else 0) + (1 - s) * 0.008
					)
				end
				rows[k + 1] = row
			end
			b:loft(rows, { ink, red, red, red:Lerp(BLACK, 0.3), red:Lerp(BLACK, 0.4) }, false, true)
			local rim = {}
			for i = 0, 23 do -- one step more than round, or the lip has a nick
				local t = i / 22 * 2 * pi
				local x, y = cos(t), sin(t)
				if y > 0 then
					y *= top
				end
				rim[i + 1] = v3(x * wide / 2, y * high, bend * wide * x * x)
			end
			b:tube(rim, 0.02, 5, ink)
			b:blob(v3(wide * 0.56, high * 0.62, 0.03), 2, cf(0, -high * 0.6, -0.008), tongue)
			if teeth and tooth ~= false then
				for s = -1, 1, 2 do
					b:box(
						v3(0.066, 0.085, 0.03),
						0.014,
						cf(s * 0.034, high * top - 0.045, -0.014) * ang(0, 0, s * 0.05),
						TOOTH
					)
				end
			end
			if on then
				Shape.lip(b, on, high * top)
				Shape.lay(b, on)
			end
			return Shape.shine(b, "Mouth", 0)
		end
	end
	return {
		smile = line("smile", function(t)
			return -0.07 * (1 - t * t) + 0.02
		end, w * 0.8),
		small = line("small", function(t)
			return -0.02 * (1 - t * t)
		end, w * 0.55),
		sad = line("sad", function(t)
			return 0.07 * (1 - t * t) - 0.03
		end, w * 0.8),
		wavy = line("wavy", function(t)
			return sin(t * pi * 2.5) * 0.032
		end, w * 0.95),
		laugh = open(w * 0.7, 0.17, 0.12),
		shout = open(w * 0.62, 0.16, 0.6),
		yawn = open(w * 0.52, 0.18, 0.95),
		o = open(w * 0.36, 0.085, 1, false),
	}
end

-- the upper half of a sleeve, from the shoulder to the elbow
function Shape.upper(b: Mesh.Builder, long: number, r0: number, r1: number, sleeve: Color3)
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ r0 * 0.9, 0.03 },
				{ r0 * 0.55, r0 * 1.7 },
				{ 0, r0 * 2 },
				{ -long * 0.55, r0 + r1 },
				{ -long, r1 * 2 },
				{ -long - r1 * 0.55, r1 * 1.66 },
				{ -long - r1 * 0.92, 0.03 },
			}),
			2
		),
		12,
		sleeve
	)
end
-- the lower half with its paw: from the elbow to the tip
function Shape.fore(b: Mesh.Builder, long: number, r: number, sleeve: Color3, cuff: Color3, paw: Color3, pad: Color3?)
	local hand = r * 1.12
	Carve.skin(
		b,
		Carve.flow(
			Carve.slices({
				{ r * 0.92, 0.03 },
				{ r * 0.55, r * 1.66 },
				{ 0, r * 2 },
				{ (-long + hand * 1.7) * 0.6, r * 2.06 },
				{ -long + hand * 1.7, r * 2.05 },
				{ -long + hand * 1.45, r * 1.5 },
			}),
			2
		),
		12,
		sleeve
	)
	Shape.ring(b, -long + hand * 1.6, r * 0.88, r * 0.88, r * 0.26, cuff, 0, 0, 7)
	-- a mitten with a thumb, both the same on the left and on the right
	local from = #b.p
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
		22,
		boot
	)
	Carve.skin(
		b,
		Carve.slices({
			{ -long * 0.9, r * 2.3, r * 3.35, -r * 0.55 },
			{ -long * 0.985, r * 2.32, r * 3.4, -r * 0.55 },
			{ -long, r * 2.16, r * 3.2, -r * 0.55 },
			{ -long * 1.012, r * 1.7, r * 2.6, -r * 0.55 },
		}),
		22,
		sole
	)
	Shape.ring(b, -long * 0.44, r * 1.02, r * 1.02, r * 0.16, boot:Lerp(WHITE, 0.3), 0, 0, 5)
end

return Shape
