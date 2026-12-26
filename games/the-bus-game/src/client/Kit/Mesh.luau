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
--   local template = b:build({ smooth = 40, of = "wood" })      -- what it is made of: Kit/Surface
local AssetService = game:GetService("AssetService")
local Pace = require(script.Parent.Pace)
local Same = require(script.Parent.Same)
local Surface = require(script.Parent.Surface)

local Mesh = {}
Mesh.__index = Mesh
Mesh.priority = 2 -- default priority (1 = critical boot, 2 = normal, 3 = background)

-- what this thread builds never waits behind the background, whatever Mesh.priority says by then
local ahead: { [thread]: boolean } = setmetatable({}, { __mode = "k" }) :: any
function Mesh.ahead()
	ahead[coroutine.running()] = true
end

local WHITE = Color3.new(1, 1, 1)
local cos, sin, pi, floor = math.cos, math.sin, math.pi, math.floor
local live = 0
-- The engine has memory for 8 and needs some for its own copies while it bakes: with 7 of ours open it warned about its memory
-- budget 13 to 41 times a run, with 4 never. All builders share one slice of time, so more open ones are not faster.
local MAX_LIVE = 4
type Waiter = { priority: number, thread: thread }
local waiters: { Waiter } = {}
local function acquire(priority: number)
	if live < MAX_LIVE and #waiters == 0 then
		live += 1
		return
	end
	local co = coroutine.running()
	local entry: Waiter = { priority = priority, thread = co }
	local inserted = false
	for i = 1, #waiters do
		if priority < waiters[i].priority then
			table.insert(waiters, i, entry)
			inserted = true
			break
		end
	end
	if not inserted then
		table.insert(waiters, entry)
	end
	coroutine.yield()
end
local function release()
	if #waiters > 0 then
		local nextWaiter = table.remove(waiters, 1) :: Waiter
		task.defer(nextWaiter.thread)
	else
		live -= 1
	end
end
-- what the building costs: how many pieces, triangles, seconds of our own work, seconds of waiting for the engine
Mesh.spent = { pieces = 0, triangles = 0, work = 0, baking = 0, same = 0 }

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
	of: string?, -- what it is made of, a name of Kit/Surface: "wood", "cloth", "metal"... Without one it is "paint"
	material: Enum.Material?, -- only for light and glass: goes before `of`
	color: Color3?, -- multiplies the vertex colours
	reflectance: number?,
	name: string?,
	uv: number?, -- studs per texture tile for box-projected UVs (default 4)
	collision: Enum.CollisionFidelity?, -- default Box; decoration should stay CanCollide = false
	priority: number?, -- 1 = critical boot, 2 = normal, 3 = background
	bones: { { name: string, at: Vector3 } }?, -- makes a skin that bends: move the Bone children of the part
}

-- u: a place in a picture for single vertices; the others are mapped by `uv`
-- w: how much each of the `bones` pulls a vertex (0 to 1, in the order of `bones`). Without it the first one has it all
export type Builder = typeof(setmetatable(
	{} :: {
		p: { Vector3 },
		c: { Color3 },
		f: { number },
		u: { [number]: Vector2 },
		w: { [number]: { number } },
	},
	Mesh
))

function Mesh.new(): Builder
	return setmetatable({ p = {}, c = {}, f = {}, u = {}, w = {} }, Mesh)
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
	if bevel <= 0.05 then
		-- an edge this thin is never seen: 12 triangles instead of 64
		local id = {}
		for i = 0, 7 do
			local x, y, z = i % 2 * 2 - 1, i // 2 % 2 * 2 - 1, i // 4 * 2 - 1
			id[i] = self:vert(at:PointToWorldSpace(Vector3.new(h.X * x, h.Y * y, h.Z * z)), color)
		end
		self:quad(id[5], id[1], id[3], id[7])
		self:quad(id[0], id[4], id[6], id[2])
		self:quad(id[4], id[5], id[7], id[6])
		self:quad(id[1], id[0], id[2], id[3])
		self:quad(id[6], id[7], id[3], id[2])
		self:quad(id[0], id[1], id[5], id[4])
		return
	end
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
		if i % 900 == 1 then
			Pace.rest()
		end
		local a, b, c = self.f[i], self.f[i + 1], self.f[i + 2]
		local n = (self.p[b] - self.p[a]):Cross(self.p[c] - self.p[a])
		local ny = if n.Magnitude > 1e-6 then n.Unit.Y else 0
		for _, v in { a, b, c } do
			down[v] += ny
			count[v] += 1
		end
	end
	for i, p in self.p do
		if i % 300 == 0 then
			Pace.rest()
		end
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

-- what is meant to shine keeps its shine: eyes, slime, sweets
local function kind(o: BuildOptions): string
	return o.of or if (o.reflectance or 0) > 0 then "sweet" else "paint"
end

local function dress(part: MeshPart, o: BuildOptions)
	if o.material then
		Surface.raw(part, o.material)
	else
		Surface.put(part, kind(o))
	end
end

local function bake(self: Builder, options: BuildOptions?): MeshPart?
	local o: BuildOptions = options or {}
	local p, c, f = self.p, self.c, self.f
	local nf = #f // 3
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, v in p do
		lo, hi = lo:Min(v), hi:Max(v)
	end
	local mid = (lo + hi) / 2
	-- Weld corners by position so separately built pieces still shade smoothly where they meet.
	local keyOf: { any } = table.create(#p)
	local groups: { [any]: { number } } = {}
	for i, v in p do
		if i % 400 == 0 then
			Pace.rest()
		end
		local qx, qy, qz = floor(v.X * 100 + 0.5), floor(v.Y * 100 + 0.5), floor(v.Z * 100 + 0.5)
		if qx >= -65536 and qx < 65536 and qy >= -65536 and qy < 65536 and qz >= -65536 and qz < 65536 then
			keyOf[i] = ((qx + 65536) * 131072 + (qy + 65536)) * 131072 + (qz + 65536)
		else
			keyOf[i] = (v * 100 + Vector3.one * 0.5):Floor()
		end
	end
	local fn: { Vector3 } = table.create(nf) :: any
	local units: { Vector3 | false } = table.create(nf) :: any -- the direction of each face, worked out once: every corner asks its neighbours
	for i = 1, nf do
		if i % 200 == 0 then
			Pace.rest()
		end
		local i3 = i * 3
		local a, b, d = p[f[i3 - 2]], p[f[i3 - 1]], p[f[i3]]
		local n = (b - a):Cross(d - a)
		fn[i] = n
		units[i] = if n.Magnitude > 1e-7 then n.Unit else false
		for k = -2, 0 do
			local key = keyOf[f[i3 + k]]
			local g = groups[key]
			if not g then
				g = {}
				groups[key] = g
			end
			table.insert(g, i)
		end
	end
	local limit = cos(math.rad(o.smooth or 35))
	local tile = o.uv or 4
	local invTile = 1 / tile
	Surface.start()
	-- Only a few meshes may be open (MAX_LIVE), so builds queue here by priority and each one is baked and freed.
	acquire(o.priority or if ahead[coroutine.running()] then math.min(2, Mesh.priority) else Mesh.priority)
	local source: EditableMesh? = nil
	local held = true
	local function free()
		if source then
			(source :: EditableMesh):Destroy()
			source = nil
		end
		if held then
			held = false
			release()
		end
	end
	local ok, result = pcall(function(): MeshPart
		local made: EditableMesh? = AssetService:CreateEditableMesh()
		for _ = 1, 12 do
			if made then
				break
			end
			task.wait(0.06) -- the memory for open meshes and pictures is used up for the moment
			made = AssetService:CreateEditableMesh()
		end
		assert(made, "engine returned no EditableMesh (memory budget, or Mesh APIs are off)")
		source = made
		local em = made
		local from, worked = os.clock(), 0
		local vid: { number } = table.create(#p) :: any
		local cid: { number } = table.create(#p) :: any
		local colorCache: { [number]: number } = {}
		local normalCache: { [number]: number } = {}
		local uvCache: { [any]: number } = {}
		local customU = self.u
		local function getUv(ux: number, uy: number, raw: Vector2?): number
			local qx, qy = floor(ux * 512 + 0.5), floor(uy * 512 + 0.5)
			local uk: any
			if qx >= -131072 and qx < 131072 and qy >= -131072 and qy < 131072 then
				uk = (qx + 131072) * 262144 + (qy + 131072)
			else
				uk = tostring(qx) .. "," .. tostring(qy)
			end
			local cachedU = uvCache[uk]
			if not cachedU then
				cachedU = em:AddUV(raw or Vector2.new(ux, uy))
				uvCache[uk] = cachedU
			end
			return cachedU
		end
		for i, v in p do
			if i % 200 == 0 and not Pace.fast then
				worked += os.clock() - from
				Pace.rest()
				from = os.clock()
			end
			vid[i] = em:AddVertex(v - mid)
			local col = c[i]
			local ck = floor(col.R * 255 + 0.5) * 65536 + floor(col.G * 255 + 0.5) * 256 + floor(col.B * 255 + 0.5)
			local cachedC = colorCache[ck]
			if not cachedC then
				cachedC = em:AddColor(col, 1)
				colorCache[ck] = cachedC
			end
			cid[i] = cachedC
		end
		if o.bones then
			local ids = {}
			for i, bone in o.bones do
				ids[i] = em:AddBone({ Name = bone.name, CFrame = CFrame.new(bone.at - mid), Virtual = false })
			end
			for i in p do
				local mine, pull = {}, {}
				for k, w in self.w[i] or { 1 } do
					if w > 0.002 then
						table.insert(mine, ids[k])
						table.insert(pull, w)
					end
				end
				em:SetVertexBones(vid[i], mine)
				em:SetVertexBoneWeights(vid[i], pull)
			end
		end
		local ns = { 0, 0, 0 }
		local uvs = { 0, 0, 0 }
		local cs = { 0, 0, 0 }
		local v1, v2, v3
		local isFullySmooth = (o.smooth or 35) >= 179
		local smoothNorm: { [any]: number }? = if isFullySmooth then {} else nil
		for i = 1, nf do
			if i % 40 == 0 and not Pace.fast then
				worked += os.clock() - from
				Pace.rest()
				from = os.clock()
			end
			local u = units[i]
			if u then
				local i3 = i * 3
				v1, v2, v3 = f[i3 - 2], f[i3 - 1], f[i3]
				local face = em:AddTriangle(vid[v1], vid[v2], vid[v3])
				local ax, ay, az = math.abs(u.X), math.abs(u.Y), math.abs(u.Z)
				local axis = if ay >= ax and ay >= az then 1 elseif ax >= az then 2 else 3
				for k = 1, 3 do
					local v = if k == 1 then v1 elseif k == 2 then v2 else v3
					local vk = keyOf[v]
					local nId: number? = nil
					if smoothNorm then
						nId = smoothNorm[vk]
					end
					if not nId then
						local sum = Vector3.zero
						for _, g in groups[vk] do
							local m = units[g]
							if m and (isFullySmooth or m:Dot(u) >= limit) then
								sum += fn[g]
							end
						end
						local nVec = if sum.Magnitude > 1e-7 then sum.Unit else u
						local nk = (floor(nVec.X * 255 + 0.5) + 256) * 262144
							+ (floor(nVec.Y * 255 + 0.5) + 256) * 512
							+ (floor(nVec.Z * 255 + 0.5) + 256)
						local cachedN = normalCache[nk]
						if not cachedN then
							cachedN = em:AddNormal(nVec)
							normalCache[nk] = cachedN
						end
						nId = cachedN
						if smoothNorm then
							smoothNorm[vk] = cachedN
						end
					end
					ns[k] = nId
					local customUv = customU[v]
					if customUv then
						uvs[k] = getUv(customUv.X, customUv.Y, customUv)
					else
						local q = p[v]
						local ux = if axis == 2 then q.Z * invTile else q.X * invTile
						local uy = if axis == 1 then q.Z * invTile else -q.Y * invTile
						uvs[k] = getUv(ux, uy, nil)
					end
					cs[k] = cid[v]
				end
				em:SetFaceNormals(face, ns)
				em:SetFaceUVs(face, uvs)
				em:SetFaceColors(face, cs)
			end
		end
		local spent = Mesh.spent
		spent.pieces += 1
		spent.triangles += nf
		spent.work += worked + os.clock() - from
		from = os.clock()
		local status, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(em))
		assert(typeof(baked) == "Content", "bake failed: " .. tostring(status))
		free() -- the next one may start while the engine turns this one into a part: that takes two or three frames
		local part = AssetService:CreateMeshPartAsync(baked, {
			CollisionFidelity = o.collision or Enum.CollisionFidelity.Box,
			-- the engine makes simpler copies and shows them far away; near by it is the full shape
			RenderFidelity = Enum.RenderFidelity.Automatic,
		})
		spent.baking += os.clock() - from
		return part
	end)
	free()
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
	dress(part, o)
	part.Color = o.color or WHITE
	part.Reflectance = o.reflectance or 0
	part:SetAttribute("Offset", mid)
	for _, bone in o.bones or {} do
		local b = part:FindFirstChild(bone.name)
		if not b then
			b = Instance.new("Bone")
			b.Name = bone.name
			b.Parent = part
		end
		(b :: Bone).CFrame = CFrame.new(bone.at - mid)
	end
	return part
end

-- While the start is running the same shape is baked once and copied. Afterwards nothing is kept: it would hold every mesh for ever
type Twin = { part: MeshPart?, done: boolean }
local twins: { [string]: Twin }? = {}
function Mesh.forget()
	twins = nil
end

-- Turns the builder into a MeshPart template centred on its bounds. The template's "Offset" attribute is
-- the centre in builder space: part.CFrame = placeCF * CFrame.new(template:GetAttribute("Offset")).
-- Returns nil if the engine refuses (published games need Mesh APIs switched on), so always handle nil.
function Mesh.build(self: Builder, options: BuildOptions?): MeshPart?
	local o: BuildOptions = options or {}
	local known = twins
	if not known or o.bones or #self.p == 0 then
		return bake(self, options)
	end
	local key = Same.key(self.p, self.c, self.f, self.u, o.smooth, o.uv, o.collision)
	local twin = known[key]
	if not twin then
		local mine: Twin = { done = false }
		known[key] = mine
		local part = bake(self, options)
		-- a copy that nobody dresses, moves or paints
		mine.part, mine.done = if part then part:Clone() else nil, true
		return part
	end
	while not twin.done do
		task.wait()
	end
	local first = twin.part
	if not first then
		return bake(self, options)
	end
	Mesh.spent.same += 1
	local part = first:Clone()
	part.Name = o.name or "Sculpt"
	dress(part, o)
	part.Color = o.color or WHITE
	part.Reflectance = o.reflectance or 0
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
