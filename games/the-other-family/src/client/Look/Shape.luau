--!strict
--!native
--[[ Draws things out of rounded wood, cloth, metal: one mesh for each kind of surface, painted by Look/Skins.

  local pens = Shape.pens()
  Shape.plank(pens("wood"), size, bevel, cframe, colour)      the grain runs along its longest side
  pens("metal"):lathe(profile, sides, cframe, colour)          everything of Kit/Mesh works
  local parts = Shape.parts(pens, warp?)                       yields; every part knows its Offset from the origin

  The vertex colours tint the skin and carry the soft shadows where things meet. ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Skins = require(script.Parent.Skins)

local Shape = {}

local V, V2, C, A = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local pi, sin, cos = math.pi, math.sin, math.cos

export type Builder = Mesh.Builder
export type Shade = Mesh.Shade
export type Pens = (kind: string) -> Builder
type Kind = {
	skin: string?,
	uv: number?, -- studs per picture
	material: Enum.Material?,
	smooth: number?,
	shine: number?,
	clear: number?,
	noShadow: boolean?,
	double: boolean?,
}
local KINDS: { [string]: Kind } = {
	wood = { skin = "wood", uv = 5 },
	boards = { skin = "boards", uv = 8 },
	chequer = { skin = "chequer", uv = 8.8 },
	plaster = { skin = "plaster", uv = 9 },
	oak = { skin = "oak", uv = 6.2 },
	birds = { skin = "birds", uv = 7.4 },
	night = { skin = "night", uv = 7.4 },
	vine = { skin = "vine", uv = 6 },
	rose = { skin = "rose", uv = 6.4 },
	tiles = { skin = "tiles", uv = 5 },
	rug = { skin = "rug", smooth = 80 },
	cloth = { skin = "cloth", uv = 2.4, smooth = 75 },
	wool = { skin = "cloth", uv = 0.95, smooth = 75 },
	hair = { skin = "wood", uv = 1.5, smooth = 70 },
	face = { skin = "plaster", uv = 2.6, smooth = 75 }, -- painted wood
	drape = { skin = "velvet", uv = 3, smooth = 80, double = true },
	velvet = { skin = "velvet", uv = 3, smooth = 70 },
	quilt = { skin = "quilt", uv = 7, smooth = 80 },
	metal = { skin = "metal", uv = 3, smooth = 45 },
	shingle = { skin = "shingle", uv = 9 },
	leaves = { skin = "leaves", uv = 12, smooth = 80 },
	snow = { skin = "snow", uv = 16, smooth = 80 },
	china = { material = M.SmoothPlastic, smooth = 60, shine = 0.05 },
	plain = { material = M.SmoothPlastic, smooth = 60 },
	flat = { material = M.SmoothPlastic, smooth = 20 },
	fluff = { material = M.SmoothPlastic, smooth = 75, double = true },
	frost = { material = M.SmoothPlastic, smooth = 20, clear = 0.3, noShadow = true, double = true },
	glow = { material = M.Neon, smooth = 60, noShadow = true },
	-- a window: dark and almost clear, a pale pane lays a grey veil over the garden
	pane = { material = M.SmoothPlastic, smooth = 60, clear = 0.88, noShadow = true },
	glass = { material = M.Glass, smooth = 60, clear = 0.72, noShadow = true },
}
Shape.Kinds = KINDS

local madeBy: { [Pens]: { [string]: Builder } } = {}
setmetatable(madeBy :: any, { __mode = "k" })
function Shape.pens(): Pens
	local made: { [string]: Builder } = {}
	local function pens(kind: string): Builder
		local b = made[kind]
		if not b then
			b = Mesh.new()
			made[kind] = b
		end
		return b
	end
	madeBy[pens] = made
	return pens
end
-- what has been drawn so far, one builder for each kind of surface
function Shape.drawn(pens: Pens): { [string]: Builder }
	return madeBy[pens]
end

local LIMIT = 19000 -- the engine takes 20000 triangles in one mesh
local count = { parts = 0, faces = 0 }
Shape.count = count

local function build(kind: string, b: Builder): { MeshPart }
	local k = KINDS[kind]
	assert(k, "no such surface: " .. kind)
	local list = { b }
	if #b.f // 3 > LIMIT then -- cut into pieces with their own points
		list = {}
		for from = 1, #b.f, LIMIT * 3 do
			local piece = Mesh.new()
			local id: { [number]: number } = {}
			for i = from, math.min(from + LIMIT * 3 - 1, #b.f) do
				local v = b.f[i]
				local at = id[v]
				if not at then
					at = piece:vert(b.p[v], b.c[v])
					id[v] = at
					piece.u[at] = b.u[v]
				end
				table.insert(piece.f, at)
			end
			table.insert(list, piece)
		end
	end
	local out = {}
	for _, piece in list do
		count.parts += 1
		count.faces += #piece.f // 3
		local part = piece:build({
			name = kind,
			smooth = k.smooth or 38,
			uv = k.uv or 4,
			material = k.material,
			reflectance = k.shine,
			double = k.double,
			skin = if k.skin then Skins.get(k.skin) else nil,
		})
		if part then
			part.Transparency = k.clear or 0
			part.CastShadow = not k.noShadow
			table.insert(out, part)
		end
	end
	return out
end

-- Turns drawings into parts that stand where they were drawn. Yields.
function Shape.parts(pens: Pens, warp: ((Vector3) -> Vector3)?): { MeshPart }
	local out: { MeshPart } = {}
	local left = 0
	for kind, b in madeBy[pens] do
		if #b.f > 0 then
			if warp then
				for i, p in b.p do
					b.p[i] = warp(p)
				end
			end
			left += 1
			task.spawn(function()
				local ok, list = pcall(build, kind, b)
				if ok then
					for _, part in list do
						table.insert(out, part)
					end
				else
					warn("[Shape] " .. kind .. ": " .. tostring(list))
				end
				left -= 1
			end)
		end
	end
	while left > 0 do
		task.wait()
	end
	return out
end

function Shape.put(parts: { MeshPart }, parent: Instance, at: CFrame, copy: boolean?)
	for _, template in parts do
		local p = if copy then template:Clone() else template
		p.CFrame = at * C(p:GetAttribute("Offset") :: Vector3)
		p.Parent = parent
	end
end

-- Draws something once and keeps it: Shape.get(name) gives the parts to copy (Make.rig's mesh). Yields the first time.
local kept: { [string]: { MeshPart } } = {}
local busy: { [string]: boolean } = {}
function Shape.keep(name: string, draw: (Pens) -> (), light: Mesh.Shade?): { MeshPart }
	while busy[name] do
		task.wait()
	end
	local parts = kept[name]
	if not parts then
		busy[name] = true
		local pens = Shape.pens()
		draw(pens)
		Shape.shade(pens, light)
		parts = Shape.parts(pens)
		kept[name] = parts
		busy[name] = nil
	end
	return parts
end

-- ---------------------------------------------------------------- shapes
local rng = Random.new(7)

-- a rounded board; the grain runs along the longest side and no two are alike
function Shape.plank(b: Builder, size: Vector3, bevel: number, cf: CFrame, color: Color3?, uv: number?)
	local at, s = cf, size
	if size.X >= size.Y and size.X >= size.Z then
		at, s = cf * A(0, 0, pi / 2), V(size.Y, size.X, size.Z)
	elseif size.Z > size.Y then
		at, s = cf * A(pi / 2, 0, 0), V(size.X, size.Z, size.Y)
	end
	local first = #b.p + 1
	b:box(s, bevel, at, color)
	local tile = uv or 5
	local u0, v0 = rng:NextNumber(), rng:NextNumber()
	local inv = at:Inverse()
	local bev = math.min(bevel, s.X * 0.49, s.Y * 0.49, s.Z * 0.49)
	local around = {
		0,
		s.Z - 2 * bev,
		s.Z,
		s.Z + s.X - 2 * bev,
		s.Z + s.X,
		2 * s.Z + s.X - 2 * bev,
		2 * s.Z + s.X,
		2 * s.Z + 2 * s.X - 2 * bev,
	}
	for i = first, #b.p do
		local n = i - first
		local ring = if n < 32 then around[n % 8 + 1] else s.X
		b.u[i] = V2(u0 + ring / tile, v0 + (inv * b.p[i]).Y / tile)
	end
end

-- turned wood or metal: profile in pairs { radius, height, ... }
function Shape.turn(b: Builder, profile: { number }, sides: number, cf: CFrame?, color: Color3?)
	local pts = {}
	for i = 1, #profile, 2 do
		table.insert(pts, V2(math.max(profile[i], 0.0005), profile[i + 1]))
	end
	b:lathe(pts, sides, cf, color)
end

-- a ring round the y axis; r = how thick it is
function Shape.ring(b: Builder, wide: number, r: number, sides: number, cf: CFrame?, color: Color3?)
	local at = cf or CFrame.identity
	local base = #b.p
	for i = 0, sides - 1 do
		local a = i / sides * 2 * pi
		for k = 0, 7 do
			local e = k / 8 * 2 * pi
			local w = wide + cos(e) * r
			b:vert(at * V(cos(a) * w, sin(e) * r, sin(a) * w), color)
		end
	end
	for i = 0, sides - 1 do
		for k = 0, 7 do
			local j, m = (i + 1) % sides, (k + 1) % 8
			b:quad(base + i * 8 + k + 1, base + i * 8 + m + 1, base + j * 8 + m + 1, base + j * 8 + k + 1)
		end
	end
end

function Shape.ball(b: Builder, r: number, at: Vector3, color: Color3?, detail: number?)
	b:blob(Vector3.one * r * 2, detail or 1, C(at), color)
end

-- a bent pipe through a few points
function Shape.pipe(
	b: Builder,
	points: { Vector3 },
	r: number | ((t: number) -> number),
	sides: number,
	color: Color3?,
	steps: number?
)
	b:tube(if #points > 2 then Mesh.curve(points, steps or 5) else points, r, sides, color)
end

-- cloth that hangs in folds from y = 0 down to -h, gathered at the side where it is tied
function Shape.curtain(
	b: Builder,
	w: number,
	h: number,
	cf: CFrame,
	color: Color3,
	folds: number,
	tie: number?, -- how far down it is tied, 0 to 1
	side: number? -- towards which side
)
	local nx, ny = folds * 6, 14
	local base = #b.p
	local dark = color:Lerp(Color3.new(0.05, 0.02, 0.06), 0.55)
	for iy = 0, ny do
		local t = iy / ny
		local pinch = 0
		if tie then
			pinch = math.exp(-((t - tie) / 0.13) ^ 2) * 0.62
				+ (if t > tie then 0.28 * (1 - math.exp(-((t - tie) / 0.13) ^ 2)) else 0)
				+ (if t < tie then 0.45 * (t / tie) ^ 2 * (1 - math.exp(-((t - tie) / 0.13) ^ 2)) else 0)
		end
		for ix = 0, nx do
			local f = ix / nx
			local x = (f - 0.5) * w * (1 - pinch) + (side or 0) * w * 0.5 * pinch
			local wave = sin(f * folds * 2 * pi + sin(t * 3 + f * 9) * 0.35)
			local z = wave * 0.17 * (0.7 + 0.5 * t) * (1 - pinch * 0.4)
			local hem = sin(f * folds * 2 * pi) * 0.05 * t
			b:vert(cf * V(x, -t * h + hem, z), color:Lerp(dark, math.clamp(0.42 + wave * 0.42 + t * 0.1, 0, 1)))
		end
	end
	for iy = 0, ny - 1 do
		for ix = 0, nx - 1 do
			local a = base + iy * (nx + 1) + ix + 1
			b:quad(a, a + 1, a + nx + 2, a + nx + 1)
		end
	end
end

-- a cushion: a box that is thicker in the middle
function Shape.cushion(b: Builder, size: Vector3, cf: CFrame, color: Color3?)
	b:blob(size, 3, cf, color, function(d: Vector3): number
		local m = math.max(math.abs(d.X), math.abs(d.Z), math.abs(d.Y) * 0.72)
		local e = 1 / (math.abs(d.X) ^ 3.4 + math.abs(d.Z) ^ 3.4 + math.abs(d.Y) ^ 2.2) ^ (1 / 3)
		return math.min(e, 1.32) * (0.96 + 0.04 * m)
	end)
end

-- soft shadow and light painted into everything drawn so far
function Shape.shade(pens: Pens, o: Mesh.Shade?)
	for kind, b in madeBy[pens] do
		if kind ~= "glow" and kind ~= "glass" and kind ~= "pane" then
			b:shade(o or { low = 0.68, high = 1.05, under = 0.3, grain = 0.03 })
		end
	end
end

-- a row of points on a circle, for legs, petals, bars
function Shape.around(n: number, r: number, fn: (at: Vector3, angle: number, i: number) -> ())
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		fn(V(cos(a) * r, 0, sin(a) * r), a, i)
	end
end

return Shape
