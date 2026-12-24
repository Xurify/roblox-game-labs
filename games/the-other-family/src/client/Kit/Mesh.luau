--!strict
--!native
-- Mesh: sculpted geometry generated in code (EditableMesh). Use it on the client only: a live server does
-- not send generated meshes to players. Build a template once, then :Clone() it as often as you like.
-- build() yields (about 30 ms), so make many templates at once with task.spawn or Mesh.all.
--
--   local b = Mesh.new()
--   b:lathe({ Vector2.new(0, 0), Vector2.new(2, 0.5), Vector2.new(1.4, 4) }, 24, nil, bronze)
--   b:box(Vector3.new(4, 1, 2), 0.15, CFrame.new(0, 4, 0), wood)
--   b:shade({ low = 0.55, high = 1.1, grain = 0.06 })     -- baked light: dark at the base, lit on top
--   local template = b:build({ smooth = 40, material = Enum.Material.SmoothPlastic })
local AssetService = game:GetService("AssetService")

local Mesh = {}
Mesh.__index = Mesh

local WHITE = Color3.new(1, 1, 1)
local cos, sin, pi = math.cos, math.sin, math.pi
local live = 0

-- Seconds of CPU work per frame before yielding while baking a mesh. Higher behind a loading screen.
Mesh.pace = 0.008

export type Shade = {
	low: number?, -- brightness at the bottom of the mesh (default 0.6)
	high: number?, -- brightness at the top (default 1.08)
	under: number?, -- extra darkening of faces that point down (default 0.35)
	grain: number?, -- random brightness per vertex cluster (default 0.05)
	tint: Color3?, -- colour mixed into the shadows, e.g. a cool blue
	seed: number?,
}
export type BuildOptions = {
	smooth: number?, -- faces meeting at less than this angle share normals. 0 = faceted, 180 = fully smooth
	material: Enum.Material?,
	color: Color3?, -- multiplies the vertex colours
	reflectance: number?,
	name: string?,
	uv: number?, -- studs per texture tile for box-projected UVs (default 4)
	collision: Enum.CollisionFidelity?, -- default Box; decoration should stay CanCollide = false
	normals: ((pos: Vector3, normal: Vector3) -> Vector3)?, -- bends the light: grass lit from above, soft tree crowns
	skin: SurfaceAppearance?, -- painted colour, relief, gloss and metal; copied onto the part
	double: boolean?, -- show both faces: leaves, grass, cloth
	texture: Content?, -- multiplies the vertex colours; the part's own Color no longer shows
}

-- u: a place in a picture for single vertices; the others are mapped by `uv`
export type Builder = typeof(setmetatable(
	{} :: { p: { Vector3 }, c: { Color3 }, f: { number }, u: { [number]: Vector2 } },
	Mesh
))

function Mesh.new(): Builder
	return setmetatable({ p = {}, c = {}, f = {}, u = {} }, Mesh)
end

function Mesh.vert(self: Builder, pos: Vector3, color: Color3?): number
	table.insert(self.p, pos)
	table.insert(self.c, color or WHITE)
	return #self.p
end

-- Counter-clockwise seen from outside.
function Mesh.tri(self: Builder, a: number, b: number, c: number)
	local f = self.f
	local n = #f
	f[n + 1], f[n + 2], f[n + 3] = a, b, c
end

function Mesh.quad(self: Builder, a: number, b: number, c: number, d: number)
	self:tri(a, b, c)
	self:tri(a, c, d)
end

-- Joins rings of equal point count into a skin. Each ring runs counter-clockwise seen from the end it
-- is heading towards. This is the workhorse: hulls, limbs, horns, trunks, fuselages.
function Mesh.loft(
	self: Builder,
	rings: { { Vector3 } },
	color: (Color3 | { Color3 })?,
	capStart: boolean?,
	capEnd: boolean?
)
	local n = #rings[1]
	local ids: { { number } } = {}
	for r, ring in rings do
		local col: Color3? = if typeof(color) == "table" then (color :: { Color3 })[r] else color :: Color3?
		local row: { number } = table.create(n, 0)
		for i, p in ring do
			row[i] = self:vert(p, col)
		end
		ids[r] = row
	end
	for r = 1, #ids - 1 do
		local a, b = ids[r], ids[r + 1]
		for i = 1, n do
			local j = i % n + 1
			self:quad(a[i], a[j], b[j], b[i])
		end
	end
	local function cap(row: { number }, ring: { Vector3 }, flip: boolean)
		local mid = Vector3.zero
		for _, p in ring do
			mid += p
		end
		local c = self:vert(mid / n, self.c[row[1]])
		for i = 1, n do
			local j = i % n + 1
			if flip then
				self:tri(c, row[j], row[i])
			else
				self:tri(c, row[i], row[j])
			end
		end
	end
	if capStart ~= false then
		cap(ids[1], rings[1], true)
	end
	if capEnd ~= false then
		cap(ids[#ids], rings[#rings], false)
	end
end

-- A ring of points for loft. `shape` 2 = ellipse, 4+ = rounded box (superellipse), 1 = diamond.
-- The ring lies in the XY plane of `cf` and faces along -Z (loft towards -Z / LookVector).
function Mesh.ring(cf: CFrame, w: number, h: number, sides: number, shape: number?): { Vector3 }
	local e = 2 / (shape or 2)
	local out: { Vector3 } = table.create(sides, Vector3.zero)
	for i = 1, sides do
		local t = -(i - 0.5) / sides * 2 * pi
		local x, y = cos(t), sin(t)
		x = math.sign(x) * math.abs(x) ^ e
		y = math.sign(y) * math.abs(y) ^ e
		out[i] = cf:PointToWorldSpace(Vector3.new(x * w / 2, y * h / 2, 0))
	end
	return out
end

-- Spins a profile of (radius, height) points around Y: vases, domes, wheels, bolts, lamps, towers.
function Mesh.lathe(self: Builder, profile: { Vector2 }, sides: number, cf: CFrame?, color: (Color3 | { Color3 })?)
	local at = cf or CFrame.identity
	local rings: { { Vector3 } } = {}
	for r, pt in profile do
		local ring: { Vector3 } = table.create(sides, Vector3.zero)
		for i = 1, sides do
			local t = -i / sides * 2 * pi
			ring[i] = at:PointToWorldSpace(Vector3.new(cos(t) * pt.X, pt.Y, sin(t) * pt.X))
		end
		rings[r] = ring
	end
	self:loft(rings, color, profile[1].X > 0.001, profile[#profile].X > 0.001)
end

-- A box with real bevelled edges. They catch the light, which is what makes a prop look made, not blocked in.
function Mesh.box(self: Builder, size: Vector3, bevel: number, cf: CFrame?, color: Color3?)
	local at = cf or CFrame.identity
	local h = size / 2
	local b = math.min(bevel, h.X * 0.98, h.Y * 0.98, h.Z * 0.98)
	local function octagon(y: number, inset: number): { Vector3 }
		local x, z = h.X - inset, h.Z - inset
		local pts = {
			Vector3.new(x, y, z - b),
			Vector3.new(x, y, -z + b),
			Vector3.new(x - b, y, -z),
			Vector3.new(-x + b, y, -z),
			Vector3.new(-x, y, -z + b),
			Vector3.new(-x, y, z - b),
			Vector3.new(-x + b, y, z),
			Vector3.new(x - b, y, z),
		}
		for i, p in pts do
			pts[i] = at:PointToWorldSpace(p)
		end
		return pts
	end
	self:loft({ octagon(-h.Y, b * 0.9), octagon(-h.Y + b, 0), octagon(h.Y - b, 0), octagon(h.Y, b * 0.9) }, color)
end

-- Extrudes a 2D outline (counter-clockwise in XY) along Z with a bevel. Star-convex outlines only
-- (every point visible from the centroid): gears, shields, blades, signs, arrows, crests.
function Mesh.extrude(self: Builder, outline: { Vector2 }, depth: number, bevel: number, cf: CFrame?, color: Color3?)
	local at = cf or CFrame.identity
	local mid = Vector2.zero
	for _, p in outline do
		mid += p
	end
	mid /= #outline
	local function layer(z: number, inset: number): { Vector3 }
		local out: { Vector3 } = table.create(#outline, Vector3.zero)
		local n = #outline
		for i = 1, n do
			local d = outline[n + 1 - i] - mid
			local k = if d.Magnitude > 0.001 then math.max(0, 1 - inset / d.Magnitude) else 1
			local q = mid + d * k
			out[i] = at:PointToWorldSpace(Vector3.new(q.X, q.Y, z))
		end
		return out
	end
	local hz = depth / 2
	local b = math.min(bevel, hz * 0.95)
	self:loft({ layer(hz, b), layer(hz - b, 0), layer(-hz + b, 0), layer(-hz, b) }, color)
end

-- A tube along a path: pipes, cables, tentacles, branches, horns, railings, tails.
function Mesh.tube(
	self: Builder,
	path: { Vector3 },
	radius: number | ((t: number) -> number),
	sides: number,
	color: (Color3 | { Color3 })?
)
	local rings: { { Vector3 } } = {}
	local up = Vector3.yAxis
	for i, p in path do
		local dir = (path[math.min(i + 1, #path)] - path[math.max(i - 1, 1)]).Unit
		if math.abs(dir:Dot(up)) > 0.98 then
			up = if math.abs(dir.X) < 0.9 then Vector3.xAxis else Vector3.zAxis
		end
		local r = if typeof(radius) == "number" then radius else (radius :: (number) -> number)((i - 1) / (#path - 1))
		local cf = CFrame.lookAt(p, p + dir, up)
		up = cf.UpVector
		rings[i] = Mesh.ring(cf, r * 2, r * 2, sides)
	end
	self:loft(rings, color)
end

-- Catmull-Rom through control points, for smooth tube paths and hull lines.
function Mesh.curve(points: { Vector3 }, stepsPerSpan: number): { Vector3 }
	local out = {}
	for i = 1, #points - 1 do
		local p0, p1 = points[math.max(i - 1, 1)], points[i]
		local p2, p3 = points[i + 1], points[math.min(i + 2, #points)]
		for s = 0, stepsPerSpan - 1 do
			local t = s / stepsPerSpan
			local t2, t3 = t * t, t * t * t
			table.insert(
				out,
				0.5
					* (
						(2 * p1)
						+ (p2 - p0) * t
						+ (2 * p0 - 5 * p1 + 4 * p2 - p3) * t2
						+ (3 * p1 - p0 - 3 * p2 + p3) * t3
					)
			)
		end
	end
	table.insert(out, points[#points])
	return out
end

-- A subdivided sphere pushed around by `shape` (unit direction -> radius multiplier).
-- detail 1 = 80 faces, 2 = 320, 3 = 1280. Rocks, foliage clumps, clouds, creature bodies, slime.
function Mesh.blob(
	self: Builder,
	size: Vector3,
	detail: number,
	cf: CFrame?,
	color: Color3?,
	shape: ((dir: Vector3) -> number)?
)
	local at = cf or CFrame.identity
	local t = (1 + math.sqrt(5)) / 2
	local pts: { Vector3 } = {}
	for _, v in
		{
			{ -1, t, 0 },
			{ 1, t, 0 },
			{ -1, -t, 0 },
			{ 1, -t, 0 },
			{ 0, -1, t },
			{ 0, 1, t },
			{ 0, -1, -t },
			{ 0, 1, -t },
			{ t, 0, -1 },
			{ t, 0, 1 },
			{ -t, 0, -1 },
			{ -t, 0, 1 },
		}
	do
		table.insert(pts, Vector3.new(v[1], v[2], v[3]).Unit)
	end
	-- stylua: ignore
	local faces = { 1,12,6, 1,6,2, 1,2,8, 1,8,11, 1,11,12, 2,6,10, 6,12,5, 12,11,3, 11,8,7, 8,2,9, 4,10,5, 4,5,3, 4,3,7, 4,7,9, 4,9,10, 5,10,6, 3,5,12, 7,3,11, 9,7,8, 10,9,2 }
	for _ = 1, detail do
		local mids: { [number]: number } = {}
		local function mid(a: number, b: number): number
			local key = math.min(a, b) * 100000 + math.max(a, b)
			local m = mids[key]
			if not m then
				table.insert(pts, (pts[a] + pts[b]).Unit)
				m = #pts
				mids[key] = m
			end
			return m
		end
		local nf = table.create(#faces * 4)
		for i = 1, #faces, 3 do
			local a, b, c = faces[i], faces[i + 1], faces[i + 2]
			local ab, bc, ca = mid(a, b), mid(b, c), mid(c, a)
			for _, v in { a, ab, ca, b, bc, ab, c, ca, bc, ab, bc, ca } do
				table.insert(nf, v)
			end
		end
		faces = nf
	end
	local base = #self.p
	for _, d in pts do
		self:vert(at:PointToWorldSpace(d * size / 2 * (if shape then shape(d) else 1)), color)
	end
	for i = 1, #faces, 3 do
		self:tri(base + faces[i], base + faces[i + 1], base + faces[i + 2])
	end
end

-- Ready-made `shape` for blob: chunky noise. rough 0.1 = pebble, 0.35 = crag.
function Mesh.rough(rough: number, freq: number, seed: number): (Vector3) -> number
	return function(d: Vector3): number
		local n = math.noise(d.X * freq + seed, d.Y * freq, d.Z * freq)
		local m = math.noise(d.X * freq * 2.3, d.Y * freq * 2.3 + seed, d.Z * freq * 2.3)
		return 1 + (n + m * 0.45) * rough * 2
	end
end

-- A sheet of nx by nz cells: dunes, water, cloth, flags, roofs, curtains. height(x, z) -> y and a colour.
function Mesh.sheet(
	self: Builder,
	width: number,
	depth: number,
	nx: number,
	nz: number,
	height: (x: number, z: number) -> (number, Color3?),
	cf: CFrame?,
	doubleSided: boolean?
)
	local at = cf or CFrame.identity
	for side = 1, 2 do
		if side == 2 and not doubleSided then
			break
		end
		local base = #self.p
		for iz: number = 0, nz do
			for ix: number = 0, nx do
				local x: number, z: number = (ix / nx - 0.5) * width, (iz / nz - 0.5) * depth
				local y, col = height(x, z)
				self:vert(at:PointToWorldSpace(Vector3.new(x, y, z)), col)
			end
		end
		for iz = 0, nz - 1 do
			for ix = 0, nx - 1 do
				local a = base + iz * (nx + 1) + ix + 1
				local b, c, d = a + 1, a + nx + 2, a + nx + 1
				if side == 1 then
					self:quad(a, d, c, b)
				else
					self:quad(a, b, c, d)
				end
			end
		end
	end
end

-- Copies another builder in, moved by cf.
function Mesh.add(self: Builder, other: Builder, cf: CFrame?, tint: Color3?)
	local at = cf or CFrame.identity
	local base = #self.p
	for i, p in other.p do
		local c = other.c[i]
		self:vert(at:PointToWorldSpace(p), if tint then Color3.new(c.R * tint.R, c.G * tint.G, c.B * tint.B) else c)
	end
	for i, q in other.u do
		self.u[base + i] = q
	end
	for _, v in other.f do
		table.insert(self.f, base + v)
	end
end

-- Mirrors everything built so far across X = 0 and keeps both halves.
function Mesh.mirrorX(self: Builder)
	local n, m = #self.p, #self.f
	for i = 1, n do
		local p = self.p[i]
		self:vert(Vector3.new(-p.X, p.Y, p.Z), self.c[i])
	end
	for i = 1, m, 3 do
		self:tri(n + self.f[i], n + self.f[i + 2], n + self.f[i + 1])
	end
end

function Mesh.paint(self: Builder, fn: (pos: Vector3, color: Color3) -> Color3)
	for i, p in self.p do
		self.c[i] = fn(p, self.c[i])
	end
end

-- Bakes soft light into the vertex colours: darker low down and underneath, brighter on top.
function Mesh.shade(self: Builder, o: Shade?)
	local s: Shade = o or {}
	local low: number, high: number = s.low or 0.6, s.high or 1.08
	local under: number, grain: number = s.under or 0.35, s.grain or 0.05
	local seed = s.seed or 0
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, p in self.p do
		lo, hi = lo:Min(p), hi:Max(p)
	end
	local y0, y1 = lo.Y, hi.Y
	local down = table.create(#self.p, 0)
	local count = table.create(#self.p, 0)
	for i = 1, #self.f, 3 do
		local a, b, c = self.f[i], self.f[i + 1], self.f[i + 2]
		local n = (self.p[b] - self.p[a]):Cross(self.p[c] - self.p[a])
		local ny = if n.Magnitude > 1e-6 then n.Unit.Y else 0
		for _, v in { a, b, c } do
			down[v] += ny
			count[v] += 1
		end
	end
	for i, p in self.p do
		local t = if y1 > y0 then (p.Y - y0) / (y1 - y0) else 1
		local k = low + (high - low) * t
		local ny = if count[i] > 0 then down[i] / count[i] else 0
		k *= if ny < 0 then 1 + ny * under else 1 + ny * 0.08
		k *= 1 + math.noise(p.X * 0.9 + seed, p.Y * 0.9, p.Z * 0.9) * grain * 2
		local c = self.c[i]
		local out = Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
		if s.tint then
			out = out:Lerp(s.tint, math.clamp(1 - k, 0, 1) * 0.5)
		end
		self.c[i] = out
	end
end

-- Turns the builder into a MeshPart template centred on its bounds. The template's "Offset" attribute is
-- the centre in builder space: part.CFrame = placeCF * CFrame.new(template:GetAttribute("Offset")).
-- Returns nil if the engine refuses (published games need Mesh APIs switched on), so always handle nil.
function Mesh.build(self: Builder, options: BuildOptions?): MeshPart?
	local o: BuildOptions = options or {}
	local p, c, f = self.p, self.c, self.f
	local nf = #f // 3
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, v in p do
		lo, hi = lo:Min(v), hi:Max(v)
	end
	local mid = (lo + hi) / 2
	-- Weld corners by position so separately built pieces still shade smoothly where they meet.
	local keyOf: { Vector3 } = {}
	local groups: { [Vector3]: { number } } = {}
	for i, v in p do
		keyOf[i] = (v * 100 + Vector3.one * 0.5):Floor()
	end
	local fn: { Vector3 } = {}
	local slice = os.clock()
	for i = 1, nf do
		local a, b, d = p[f[i * 3 - 2]], p[f[i * 3 - 1]], p[f[i * 3]]
		fn[i] = (b - a):Cross(d - a)
		for k = -2, 0 do
			local key = keyOf[f[i * 3 + k]]
			local g = groups[key]
			if not g then
				g = {}
				groups[key] = g
			end
			table.insert(g, i)
		end
		if i % 256 == 0 and os.clock() - slice > Mesh.pace then
			task.wait()
			slice = os.clock()
		end
	end
	local limit = cos(math.rad(o.smooth or 35))
	local tile = o.uv or 4
	local bend: ((Vector3, Vector3) -> Vector3)? = o.normals
	local plain = o.skin == nil
		and o.texture == nil
		and (o.material == nil or o.material == Enum.Material.SmoothPlastic)
	-- The engine allows only 8 live editable meshes, so builds queue here and each one is baked and freed.
	while live >= 3 do
		task.wait()
	end
	live += 1
	local source: EditableMesh? = nil
	local ok, result = pcall(function(): MeshPart
		local made: EditableMesh? = AssetService:CreateEditableMesh()
		local tries = 0
		while not made and tries < 60 do -- the budget is full for the moment; freed memory comes back a little later
			task.wait(0.05)
			tries += 1
			made = AssetService:CreateEditableMesh()
		end
		assert(made, "engine returned no EditableMesh (memory budget, or Mesh APIs are off)")
		source = made
		local em = made
		local vid: { number } = {}
		local cid: { number } = {}
		slice = os.clock()
		for i, v in p do
			vid[i] = em:AddVertex(v - mid)
			cid[i] = em:AddColor(c[i], 1)
			if i % 512 == 0 and os.clock() - slice > Mesh.pace then
				task.wait()
				slice = os.clock()
			end
		end
		-- Neighbouring faces mostly share their normals and texture spots, so each one is made only once.
		local unit: { Vector3 } = table.create(nf, Vector3.zero)
		for i = 1, nf do
			local n = fn[i]
			unit[i] = if n.Magnitude > 1e-7 then n.Unit else Vector3.zero
		end
		local normalOf: { [number]: { { v: Vector3, id: number } } } = {}
		local spotOf: { [number]: number } = {}
		local nowhere = if plain then em:AddUV(Vector2.zero) else 0
		for i = 1, nf do
			local u = unit[i]
			if u ~= Vector3.zero then
				local ids = { f[i * 3 - 2], f[i * 3 - 1], f[i * 3] }
				local face = em:AddTriangle(vid[ids[1]], vid[ids[2]], vid[ids[3]])
				local ns, uvs, cs = {}, {}, {}
				local ax, ay, az = math.abs(u.X), math.abs(u.Y), math.abs(u.Z)
				local axis = if ay >= ax and ay >= az then 0 elseif ax >= az then 1 else 2
				for k, v in ids do
					local sum = Vector3.zero
					for _, g in groups[keyOf[v]] do
						if unit[g]:Dot(u) >= limit then
							sum += fn[g]
						end
					end
					local normal = if sum.Magnitude > 1e-7 then sum.Unit else u
					local known = normalOf[v]
					if not known then
						known = {}
						normalOf[v] = known
					end
					local id: number? = nil
					for _, e in known do
						if (e.v - normal).Magnitude < 1e-3 then
							id = e.id
							break
						end
					end
					if not id then
						local made2 = em:AddNormal(if bend then (bend :: any)(p[v], normal) else normal)
						table.insert(known, { v = normal, id = made2 })
						id = made2
					end
					ns[k] = id :: number
					if plain then
						uvs[k] = nowhere
					else
						local spot = spotOf[v * 3 + axis]
						local own = self.u[v]
						if own and not spot then
							spot = em:AddUV(own)
							spotOf[v * 3 + axis] = spot
						elseif not spot then
							local q = p[v] / tile
							spot = em:AddUV(
								if axis == 0
									then Vector2.new(q.X, q.Z)
									elseif axis == 1 then Vector2.new(q.Z, -q.Y)
									else Vector2.new(q.X, -q.Y)
							)
							spotOf[v * 3 + axis] = spot
						end
						uvs[k] = spot
					end
					cs[k] = cid[v]
				end
				em:SetFaceNormals(face, ns)
				em:SetFaceUVs(face, uvs)
				em:SetFaceColors(face, cs)
			end
			if i % 128 == 0 and os.clock() - slice > Mesh.pace then
				task.wait()
				slice = os.clock()
			end
		end
		local status, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(em))
		assert(typeof(baked) == "Content", "bake failed: " .. tostring(status))
		return AssetService:CreateMeshPartAsync(baked, {
			CollisionFidelity = o.collision or Enum.CollisionFidelity.Box,
			RenderFidelity = Enum.RenderFidelity.Precise,
		})
	end)
	if source then
		(source :: EditableMesh):Destroy()
	end
	live -= 1
	if not ok then
		warn("[Kit] mesh build failed (" .. (o.name or "Sculpt") .. "): " .. tostring(result))
		return nil
	end
	local part = result :: MeshPart
	part.Name = o.name or "Sculpt"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Material = o.material or Enum.Material.SmoothPlastic
	part.Color = o.color or WHITE
	part.Reflectance = o.reflectance or 0
	part:SetAttribute("Offset", mid)
	if o.skin then
		o.skin:Clone().Parent = part
	end
	if o.double then
		part.DoubleSided = true
	end
	if o.texture then
		part.TextureContent = o.texture :: Content
	end
	return part
end

-- Builds many templates at once and waits for all: Mesh.all({ tree = function() ... return b:build() end, ... })
function Mesh.all(jobs: { [string]: () -> MeshPart? }): { [string]: MeshPart }
	local out: { [string]: MeshPart } = {}
	local left = 0
	for name, job in jobs do
		left += 1
		task.spawn(function()
			local ok, part = pcall(job)
			if ok and part then
				out[name] = part
			elseif not ok then
				warn("[Kit] mesh job " .. name .. " failed: " .. tostring(part))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	return out
end

-- Clone welded to a moving part: weapons, armour, wheels, hull dressing. The copy has no mass or collision.
function Mesh.attach(template: MeshPart, to: BasePart, cf: CFrame?, scale: number?): MeshPart
	local k = scale or 1
	local part = Mesh.place(template, to.CFrame * (cf or CFrame.identity), nil, k)
	part.Anchored = false
	part.Massless = true
	local weld = Instance.new("Weld")
	weld.Part0 = to
	weld.Part1 = part
	weld.C0 = to.CFrame:ToObjectSpace(part.CFrame)
	weld.Parent = part
	part.Parent = to
	return part
end

-- Clone of a template placed as if the builder's origin sat at `cf`. scale resizes about that origin.
function Mesh.place(template: MeshPart, cf: CFrame, parent: Instance?, scale: number?): MeshPart
	local k = scale or 1
	local part = template:Clone()
	local offset = (template:GetAttribute("Offset") :: Vector3?) or Vector3.zero
	if k ~= 1 then
		part.Size = template.Size * k
	end
	part.CFrame = cf * CFrame.new(offset * k)
	part.Parent = parent
	return part
end

return Mesh
