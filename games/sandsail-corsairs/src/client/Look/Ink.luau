--!strict
--!native
-- Ink: the house style. Flat colour, plum shadows and a hand-inked contour around every sculpted shape.
-- The contour is an inverted shell inside the same mesh, so it costs no extra parts.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)

local Ink = {}
local C = Color3.fromRGB

Ink.C = {
	dune = C(240, 138, 93),
	duneLit = C(250, 164, 112),
	plum = C(140, 74, 107),
	plumDeep = C(92, 46, 84),
	cream = C(255, 240, 214),
	sky = C(79, 196, 196),
	sun = C(255, 199, 114),
	ink = C(43, 27, 46),
	saffron = C(247, 178, 62),
	indigo = C(62, 66, 138),
	indigoDeep = C(43, 42, 96),
	coral = C(232, 92, 74),
	teal = C(44, 142, 146),
	wood = C(186, 112, 72),
	woodDark = C(128, 70, 60),
	woodPale = C(222, 160, 108),
	rope = C(232, 200, 150),
	brass = C(240, 182, 82),
	iron = C(84, 72, 104),
	bone = C(250, 230, 204),
	stone = C(238, 190, 150),
	stoneShade = C(206, 136, 122),
	rust = C(196, 84, 58),
	leaf = C(66, 150, 116),
	leafDark = C(38, 104, 98),
}

export type Builder = Mesh.Builder

-- Adds the ink contour. thick is in studs; it wavers a little so lines look drawn.
function Ink.line(b: Builder, thick: number, color: Color3?)
	local col = color or Ink.C.ink
	local n, m = #b.p, #b.f
	local sum: { [Vector3]: Vector3 } = {}
	local key: { Vector3 } = table.create(n, Vector3.zero)
	for i = 1, n do
		key[i] = (b.p[i] * 50 + Vector3.one * 0.5):Floor()
	end
	for i = 1, m, 3 do
		if i % 192 == 1 then
			Mesh.breathe()
		end
		local a, d, e = b.f[i], b.f[i + 1], b.f[i + 2]
		local nrm = (b.p[d] - b.p[a]):Cross(b.p[e] - b.p[a])
		if nrm.Magnitude > 1e-7 then
			nrm = nrm.Unit
			for _, v in { a, d, e } do
				local k = key[v]
				sum[k] = (sum[k] or Vector3.zero) + nrm
			end
		end
	end
	for i = 1, n do
		if i % 128 == 0 then
			Mesh.breathe()
		end
		local s = sum[key[i]]
		local p = b.p[i]
		local dir = if s and s.Magnitude > 1e-4 then s.Unit else Vector3.yAxis
		local w = thick * (1 + 0.7 * math.noise(p.X * 0.21 + 3, p.Y * 0.21, p.Z * 0.21))
		b:vert(p + dir * w, col)
	end
	for i = 1, m, 3 do
		b:tri(n + b.f[i], n + b.f[i + 2], n + b.f[i + 1])
	end
end

export type Finish = {
	line: number?, -- contour in studs; 0 for none
	smooth: number?,
	low: number?,
	high: number?,
	tint: Color3?,
	name: string?,
	material: Enum.Material?,
	ink: Color3?,
	flat: boolean?, -- skip the baked shade
}

function Ink.done(b: Builder, o: Finish?): MeshPart?
	local f: Finish = o or {}
	if not f.flat then
		b:shade({
			low = f.low or 0.82,
			high = f.high or 1.04,
			under = 0.28,
			grain = 0,
			tint = f.tint or Ink.C.plum,
		})
	end
	local line = f.line or 0.12
	if line > 0 then
		Ink.line(b, line, f.ink)
	end
	return b:build({ smooth = f.smooth or 38, name = f.name, material = f.material })
end

-- Small vocabulary shared by every prop --------------------------------------------------------------

-- A beam from a to b.
function Ink.beam(b: Builder, a: Vector3, e: Vector3, w: number, h: number, color: Color3, bevel: number?)
	local mid = (a + e) / 2
	local dir = e - a
	local up = if math.abs(dir.Unit.Y) > 0.95 then Vector3.xAxis else Vector3.yAxis
	b:box(Vector3.new(w, h, dir.Magnitude), bevel or math.min(w, h) * 0.18, CFrame.lookAt(mid, e, up), color)
end

function Ink.pole(b: Builder, a: Vector3, e: Vector3, r0: number, r1: number, color: Color3, sides: number?)
	b:tube({ a, a:Lerp(e, 0.5), e }, function(t: number)
		return r0 + (r1 - r0) * t
	end, sides or 8, color)
end

-- A hanging rope with n sag segments.
function Ink.rope(b: Builder, a: Vector3, e: Vector3, sag: number, r: number, color: Color3?): { Vector3 }
	local pts = {}
	for i = 0, 10 do
		local t = i / 10
		table.insert(pts, a:Lerp(e, t) - Vector3.new(0, sag * 4 * t * (1 - t), 0))
	end
	b:tube(pts, r, 5, color or Ink.C.rope)
	return pts
end

-- Striped cloth stretched between four corners (a b / d c), sagging in the middle, with a scalloped hem on d-c.
function Ink.awning(
	b: Builder,
	a: Vector3,
	bb: Vector3,
	c: Vector3,
	d: Vector3,
	sag: number,
	stripes: number,
	c1: Color3,
	c2: Color3,
	hem: number?
)
	local rows = 6
	if (bb - a):Cross(d - a).Y > 0 then
		a, bb, c, d = bb, a, d, c -- keep the painted side up whichever way the corners were given
	end
	for s = 0, stripes - 1 do
		local col = if s % 2 == 0 then c1 else c2
		local rings: { { number } } = {}
		for flip = 1, 2 do
			for r = 0, rows + (if hem then 2 else 0) do
				local row = {}
				for e = 0, 4 do
					local u = (s + e / 4) / stripes
					local v = math.min(r / rows, 1)
					local p = a:Lerp(bb, u):Lerp(d:Lerp(c, u), v)
					p -= Vector3.new(0, sag * math.sin(math.pi * v) * (0.6 + 0.4 * math.sin(math.pi * u)), 0)
					if r > rows then
						local k = (r - rows) / 2
						local scallop = 0.55 + 0.45 * math.sin(math.pi * e / 4)
						p -= Vector3.new(0, (hem :: number) * k * scallop, 0)
					end
					if flip == 2 then
						p -= Vector3.new(0, 0.3, 0)
					end
					table.insert(row, b:vert(p, if flip == 2 then col:Lerp(Ink.C.plum, 0.45) else col))
				end
				table.insert(rings, row)
			end
		end
		local half = #rings / 2
		for r = 1, half - 1 do
			for e = 1, 4 do
				local p, q, x, y = rings[r][e], rings[r][e + 1], rings[r + 1][e + 1], rings[r + 1][e]
				b:quad(p, y, x, q)
				local p2, q2, x2, y2 =
					rings[half + r][e], rings[half + r][e + 1], rings[half + r + 1][e + 1], rings[half + r + 1][e]
				b:quad(p2, q2, x2, y2)
			end
		end
	end
end

-- Bunting: little pennants along a rope.
function Ink.bunting(b: Builder, a: Vector3, e: Vector3, sag: number, count: number, size: number, colors: { Color3 })
	local pts = Ink.rope(b, a, e, sag, size * 0.06)
	local along = (e - a).Unit
	for i = 1, count do
		local t = i / (count + 1)
		local f = t * (#pts - 1)
		local i0 = math.floor(f)
		local p = pts[i0 + 1]:Lerp(pts[math.min(i0 + 2, #pts)], f - i0)
		local col = colors[(i - 1) % #colors + 1]
		local v1 = b:vert(p - along * size * 0.42, col)
		local v2 = b:vert(p + along * size * 0.42, col)
		local v3 = b:vert(p - Vector3.new(0, size, 0), col:Lerp(Ink.C.plum, 0.25))
		b:tri(v1, v3, v2)
		b:tri(v1, v2, v3)
	end
end

function Ink.lantern(b: Builder, at: Vector3, s: number)
	local K = Ink.C
	b:lathe({ Vector2.new(0, 0), Vector2.new(0.5 * s, 0), Vector2.new(0.6 * s, 0.18 * s) }, 8, CFrame.new(at), K.iron)
	b:lathe({
		Vector2.new(0.42 * s, 0.16 * s),
		Vector2.new(0.56 * s, 0.6 * s),
		Vector2.new(0.42 * s, 1.06 * s),
	}, 8, CFrame.new(at), C(255, 226, 150))
	b:lathe(
		{ Vector2.new(0.62 * s, 1.04 * s), Vector2.new(0.3 * s, 1.36 * s), Vector2.new(0, 1.5 * s) },
		8,
		CFrame.new(at),
		K.iron
	)
end

function Ink.barrel(b: Builder, cf: CFrame, r: number, h: number, col: Color3?)
	local K = Ink.C
	local wood = col or K.wood
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(r * 0.82, 0),
		Vector2.new(r * 0.96, h * 0.25),
		Vector2.new(r, h * 0.5),
		Vector2.new(r * 0.96, h * 0.75),
		Vector2.new(r * 0.82, h),
		Vector2.new(r * 0.7, h),
		Vector2.new(r * 0.68, h * 0.94),
		Vector2.new(0, h * 0.94),
	}, 12, cf, wood)
	for _, k in { 0.22, 0.78 } do
		b:lathe({
			Vector2.new(r * 0.94, h * (k - 0.05)),
			Vector2.new(r * 1.04, h * (k - 0.04)),
			Vector2.new(r * 1.04, h * (k + 0.04)),
			Vector2.new(r * 0.94, h * (k + 0.05)),
		}, 12, cf, K.iron)
	end
end

function Ink.crate(b: Builder, cf: CFrame, s: Vector3, col: Color3?)
	local K = Ink.C
	local wood = col or K.woodPale
	b:box(s * 0.92, 0.08, cf, wood)
	local h = s / 2
	local t = math.min(s.X, s.Y, s.Z) * 0.14
	for _, sx in { -1, 1 } do
		for _, sz in { -1, 1 } do
			b:box(Vector3.new(t, s.Y, t), t * 0.2, cf * CFrame.new(sx * (h.X - t / 2), 0, sz * (h.Z - t / 2)), K.wood)
		end
		for _, sy in { -1, 1 } do
			b:box(Vector3.new(s.X, t, t), t * 0.2, cf * CFrame.new(0, sy * (h.Y - t / 2), sx * (h.Z - t / 2)), K.wood)
			b:box(Vector3.new(t, t, s.Z), t * 0.2, cf * CFrame.new(sx * (h.X - t / 2), sy * (h.Y - t / 2), 0), K.wood)
		end
	end
end

return Ink
