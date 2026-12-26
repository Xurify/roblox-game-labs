--!strict
--!native
-- Carve: the shapes that Mesh.luau does not have. Frames swept along a path, skins with holes, stitches, and small
-- helpers for parts. Everything ends up in as few MeshParts as possible, because each one is drawn on its own.
local Mesh = require(script.Parent.Mesh)
local Surface = require(script.Parent.Parent.Parent.Kit.Surface)

local Carve = {}

export type Builder = Mesh.Builder
type Point = { p: Vector3, u: Vector3, v: Vector3 }

local cos, sin, pi = math.cos, math.sin, math.pi

-- Four vertices as a face that looks towards `out`, whatever order they came in.
function Carve.face(b: Builder, i: number, j: number, k: number, l: number, out: Vector3)
	local p = b.p
	local n = (p[j] - p[i]):Cross(p[k] - p[i]) + (p[k] - p[i]):Cross(p[l] - p[i])
	if n:Dot(out) >= 0 then
		b:quad(i, j, k, l)
	else
		b:quad(i, l, k, j)
	end
end

function Carve.tri(b: Builder, i: number, j: number, k: number, out: Vector3)
	local p = b.p
	if (p[j] - p[i]):Cross(p[k] - p[i]):Dot(out) >= 0 then
		b:tri(i, j, k)
	else
		b:tri(i, k, j)
	end
end

-- A profile (closed outline, in the u and v of each point) carried along a path: window frames, ribs, rails.
function Carve.sweep(b: Builder, path: { Point }, profile: { Vector2 }, color: Color3, closed: boolean?)
	local n, m = #path, #profile
	local ids: { { number } } = {}
	for i, at in path do
		local row = table.create(m, 0)
		for k, q in profile do
			row[k] = b:vert(at.p + at.u * q.X + at.v * q.Y, color)
		end
		ids[i] = row
	end
	local mid = Vector2.zero
	for _, q in profile do
		mid += q / m
	end
	for i = 1, if closed then n else n - 1 do
		local j = i % n + 1
		local one, two = path[i], path[j]
		local core = (one.p + one.u * mid.X + one.v * mid.Y + two.p + two.u * mid.X + two.v * mid.Y) / 2
		for k = 1, m do
			local l = k % m + 1
			local a, c, d, e = ids[i][k], ids[i][l], ids[j][l], ids[j][k]
			Carve.face(b, a, c, d, e, (b.p[a] + b.p[c] + b.p[d] + b.p[e]) / 4 - core)
		end
	end
	if not closed then
		for _, i in { 1, n } do
			local at = path[i]
			local next = path[if i == 1 then 2 else n - 1]
			local c = b:vert(at.p + at.u * mid.X + at.v * mid.Y, color)
			for k = 1, m do
				Carve.tri(b, c, ids[i][k], ids[i][k % m + 1], at.p - next.p)
			end
		end
	end
end

-- A tile or a stone in a wall: soft edges on the side one sees (+Y of `at`), hard ones at its back. 20 triangles; a box
-- with soft edges has 64. open: no back at all, for a stone that sits in a wall
function Carve.slab(b: Builder, size: Vector3, soft: number, at: CFrame, col: Color3, open: boolean?)
	local h = size / 2
	local rows: { { number } } = {}
	for r, q in { { 0, -h.Y }, { 0, h.Y - soft }, { soft, h.Y } } do
		rows[r] = {}
		for k, s in { { 1, 1 }, { 1, -1 }, { -1, -1 }, { -1, 1 } } do
			rows[r][k] = b:vert(at * Vector3.new(s[1] * (h.X - q[1]), q[2], s[2] * (h.Z - q[1])), col)
		end
	end
	for r = 1, 2 do
		for k = 1, 4 do
			local j = k % 4 + 1
			b:quad(rows[r][k], rows[r][j], rows[r + 1][j], rows[r + 1][k])
		end
	end
	b:quad(rows[3][1], rows[3][2], rows[3][3], rows[3][4])
	if not open then
		b:quad(rows[1][4], rows[1][3], rows[1][2], rows[1][1])
	end
end

-- A small rectangle with cut corners, as a profile for sweep.
function Carve.bar(u0: number, u1: number, v0: number, v1: number, cut: number): { Vector2 }
	return {
		Vector2.new(u0 + cut, v0),
		Vector2.new(u1 - cut, v0),
		Vector2.new(u1, v0 + cut),
		Vector2.new(u1, v1 - cut),
		Vector2.new(u1 - cut, v1),
		Vector2.new(u0 + cut, v1),
		Vector2.new(u0, v1 - cut),
		Vector2.new(u0, v0 + cut),
	}
end

-- Points of a rounded rectangle, counter-clockwise from the lower right corner.
function Carve.rounded(x0: number, x1: number, y0: number, y1: number, r: number, steps: number): { Vector2 }
	local out = {}
	for c, q in
		{
			{ x1 - r, y0 + r, -pi / 2 },
			{ x1 - r, y1 - r, 0 },
			{ x0 + r, y1 - r, pi / 2 },
			{ x0 + r, y0 + r, pi },
		} :: { { number } }
	do
		for s: number = 0, steps do
			local t = q[3] + s / steps * pi / 2
			out[(c - 1) * (steps + 1) + s + 1] = Vector2.new(q[1] + cos(t) * r, q[2] + sin(t) * r)
		end
	end
	return out
end

-- Short raised stitches along a line. up = the way they stick out of the cloth.
function Carve.stitches(
	b: Builder,
	from: Vector3,
	to: Vector3,
	up: Vector3,
	color: Color3,
	size: number?,
	step: number?
)
	local len = (to - from).Magnitude
	local s, every = size or 0.05, step or 0.34
	local n = math.max(1, math.floor(len / every))
	local dir = (to - from).Unit
	for i = 1, n do
		local mid = from + dir * ((i - 0.5) / n * len)
		b:box(
			Vector3.new(s, s * 0.8, every * 0.56),
			s * 0.4,
			CFrame.lookAt(mid + up * s * 0.25, mid + up * s * 0.25 + dir, up),
			color
		)
	end
end

-- A soft box: a cushion, a parcel, a loaf. round 3 = pillow, 6 = nearly a box.
function Carve.cushion(b: Builder, size: Vector3, cf: CFrame, color: Color3, round: number?, sides: number?)
	local rings = {}
	local e = 2 / (round or 4)
	local steps = 7
	for i: number = 0, steps do
		local t = -pi / 2 + i / steps * pi
		local k = math.max(cos(t), 0) ^ e
		local y = math.sign(sin(t)) * math.abs(sin(t)) ^ e
		rings[i + 1] = Mesh.ring(
			cf * CFrame.new(0, y * size.Y / 2, 0) * CFrame.Angles(pi / 2, 0, 0),
			math.max(k, 0.02) * size.X,
			math.max(k, 0.02) * size.Z,
			sides or 20,
			round or 4
		)
	end
	b:loft(rings, color)
end

-- Copies everything built so far upside down under the height `y`: a reflection in still water.
function Carve.reflect(b: Builder, y: number, tint: Color3)
	local n, m = #b.p, #b.f
	for i = 1, n do
		local p, c = b.p[i], b.c[i]
		local id = b:vert(Vector3.new(p.X, 2 * y - p.Y, p.Z), Color3.new(c.R * tint.R, c.G * tint.G, c.B * tint.B))
		if b.u[i] then
			b.u[id] = b.u[i]
		end
	end
	for i = 1, m, 3 do
		b:tri(n + b.f[i], n + b.f[i + 2], n + b.f[i + 1])
	end
end

-- Too many triangles for one mesh: the first and the second half of them, each with only its own points.
function Carve.halves(b: Builder): (Builder, Builder)
	local out = { Mesh.new(), Mesh.new() }
	local cut = #b.f // 6 * 3
	for h, new in out do
		local ids: { [number]: number } = {}
		for i = if h == 1 then 1 else cut + 1, if h == 1 then cut else #b.f do
			local old = b.f[i]
			local id = ids[old]
			if not id then
				id = new:vert(b.p[old], b.c[old])
				new.u[id] = b.u[old]
				ids[old] = id
			end
			new.f[#new.f + 1] = id
		end
	end
	return out[1], out[2]
end

-- Moves every point: this is how straight houses become crooked.
function Carve.warp(b: Builder, fn: (p: Vector3) -> Vector3, from: number?)
	for i = from or 1, #b.p do
		b.p[i] = fn(b.p[i])
	end
end

-- A strip along poses: profile is a list of { x, y, colour }, left to right, seen from above. For roads and banks.
function Carve.ribbon(b: Builder, poses: { CFrame }, profile: { { any } }, vary: number?)
	local rows: { { number } } = {}
	for i, at in poses do
		rows[i] = {}
		for k, q in profile do
			local p = at * Vector3.new(q[1], q[2], 0)
			local c = q[3] :: Color3
			local n = 1 + math.noise(p.X * 0.21 + k, p.Z * 0.17, 3.3) * (vary or 0.12) * 2
			rows[i][k] = b:vert(p, Color3.new(math.min(c.R * n, 1), math.min(c.G * n, 1), math.min(c.B * n, 1)))
		end
	end
	for i = 1, #poses - 1 do
		for k = 1, #profile - 1 do
			local up = poses[i].UpVector * math.abs((profile[k + 1][1] :: number) - (profile[k][1] :: number))
			local slope = (profile[k + 1][2] :: number) - (profile[k][2] :: number)
			local out = up - poses[i].RightVector * slope
			Carve.face(b, rows[i][k], rows[i][k + 1], rows[i + 1][k + 1], rows[i + 1][k], out)
		end
	end
end

-- ---------------------------------------------------------------- parts
function Carve.part(
	parent: Instance?,
	size: Vector3,
	cf: CFrame,
	color: Color3,
	material: (Enum.Material | string)?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if typeof(material) == "EnumItem" then
		Surface.raw(p, material)
	else
		Surface.put(p, (material :: string?) or "plain")
	end
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Parent = parent
	return p
end

-- A wall that nobody sees.
function Carve.solid(parent: Instance, size: Vector3, cf: CFrame): Part
	local p = Carve.part(parent, size, cf, Color3.new(1, 1, 1))
	p.Name = "Solid"
	p.Transparency = 1
	p.CanCollide = true
	p.CastShadow = false
	return p
end

-- A picture on one side of a part.
function Carve.decal(part: BasePart, face: Enum.NormalId, image: Content?, tint: Color3?): Decal?
	if not image then
		return nil
	end
	local d = Instance.new("Decal")
	d.Face = face
	d.Color3 = tint or Color3.new(1, 1, 1);
	(d :: any).ColorMapContent = image
	d.Parent = part
	return d
end

function Carve.tiles(part: BasePart, face: Enum.NormalId, image: Content?, studs: number, tint: Color3?): Texture?
	if not image then
		return nil
	end
	local t = Instance.new("Texture")
	t.Face = face
	t.StudsPerTileU = studs
	t.StudsPerTileV = studs
	t.Color3 = tint or Color3.new(1, 1, 1);
	(t :: any).ColorMapContent = image
	t.Parent = part
	return t
end

-- Paints a mesh that has its own places in a picture (b.u).
function Carve.dress(part: MeshPart?, image: Content?): MeshPart?
	if part then
		Surface.picture(part, image)
	end
	return part
end

-- Builds and puts it where it was modelled.
function Carve.set(b: Builder, parent: Instance?, at: CFrame, options: Mesh.BuildOptions?): MeshPart?
	local part = b:build(options)
	if part then
		part.CFrame = at * CFrame.new(part:GetAttribute("Offset") :: Vector3)
		part.Parent = parent
	end
	return part
end

return Carve
