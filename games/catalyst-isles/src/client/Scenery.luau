--!strict
-- Turns the server's invisible colliders into a painted Mediterranean archipelago: light, sky, sea,
-- cliffs, tiled plazas, the orrery, the hill town, the harbour and everything that drifts between them.
local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Dress = require(Kit.Dress)
local Sky = require(Kit.Sky)
local Art = require(script.Parent.Art)
local Shapes = require(script.Parent.Shapes)

local Scenery = {}

local V2, V3 = Vector2.new, Vector3.new
local C = Art.rgb
local SEA = -30
local pi, cos, sin = math.pi, math.cos, math.sin

Scenery.ready = false
Scenery.groundReady = false
Scenery.live = false
Scenery.OrreryAt = V3(125, 84, 110)

type Mover = (t: number, dt: number) -> ()
local movers: { Mover } = {}
local function mover(fn: Mover)
	table.insert(movers, fn)
end
local root: Folder
local T: { [string]: MeshPart } = {}

local function place(name: string, cf: CFrame, scale: number?): MeshPart?
	local tpl = T[name]
	if not tpl then
		return nil
	end
	return Mesh.place(tpl, cf, root, scale)
end

-- CFrame that keeps a mesh's builder origin at `cf` even though the part is centred elsewhere.
local function seat(part: MeshPart, tpl: MeshPart, cf: CFrame, scale: number?)
	local off = (tpl:GetAttribute("Offset") :: Vector3?) or Vector3.zero
	part.CFrame = cf * CFrame.new(off * (scale or 1))
end

---------------------------------------------------------------------------
-- Light, air and sky
---------------------------------------------------------------------------

local atmosphere: Atmosphere
local grade: ColorCorrectionEffect
local bloom: BloomEffect

type Mood = {
	ambient: Color3,
	outdoor: Color3,
	bright: number,
	top: Color3,
	haze: number,
	density: number,
	air: Color3,
	decay: Color3,
	tint: Color3,
	sat: number,
	zenith: Color3,
	mid: Color3,
	horizon: Color3,
	ground: Color3,
	sun: Color3,
	clouds: number,
	cloudDark: Color3,
	cloudLight: Color3,
	orrery: Color3?,
}

local MOODS: { [string]: Mood } = {
	[""] = {
		ambient = C(104, 106, 130),
		outdoor = C(126, 138, 180),
		bright = 2.5,
		top = C(255, 236, 206),
		haze = 0,
		density = 0.2,
		air = C(196, 224, 246),
		decay = C(120, 176, 226),
		tint = C(255, 253, 250),
		sat = 0.1,
		zenith = C(24, 92, 200),
		mid = C(86, 172, 236),
		horizon = C(214, 240, 250),
		ground = C(66, 172, 184),
		sun = C(255, 238, 205),
		clouds = 0.42,
		cloudDark = C(172, 194, 232),
		cloudLight = C(255, 253, 248),
	},
	Rain = {
		ambient = C(70, 78, 118),
		outdoor = C(92, 104, 146),
		bright = 1.3,
		top = C(190, 200, 255),
		haze = 3,
		density = 0.36,
		air = C(150, 160, 186),
		decay = C(80, 90, 130),
		tint = C(232, 238, 255),
		sat = 0,
		zenith = C(40, 46, 88),
		mid = C(82, 94, 142),
		horizon = C(170, 172, 190),
		ground = C(48, 104, 130),
		sun = C(210, 214, 255),
		clouds = 0.9,
		cloudDark = C(56, 60, 100),
		cloudLight = C(168, 172, 206),
		orrery = Art.Element.Storm,
	},
	Heatwave = {
		ambient = C(120, 84, 96),
		outdoor = C(164, 122, 122),
		bright = 2.6,
		top = C(255, 196, 140),
		haze = 3.2,
		density = 0.34,
		air = C(250, 200, 160),
		decay = C(214, 110, 90),
		tint = C(255, 238, 220),
		sat = 0.14,
		zenith = C(150, 66, 96),
		mid = C(240, 136, 100),
		horizon = C(255, 214, 150),
		ground = C(160, 120, 120),
		sun = C(255, 206, 130),
		clouds = 0.35,
		cloudDark = C(170, 84, 110),
		cloudLight = C(255, 214, 170),
		orrery = Art.Element.Fire,
	},
	Snow = {
		ambient = C(120, 132, 164),
		outdoor = C(150, 164, 196),
		bright = 1.9,
		top = C(226, 238, 255),
		haze = 3.4,
		density = 0.4,
		air = C(226, 236, 246),
		decay = C(150, 176, 214),
		tint = C(242, 248, 255),
		sat = -0.05,
		zenith = C(94, 134, 190),
		mid = C(168, 200, 226),
		horizon = C(238, 242, 248),
		ground = C(120, 172, 190),
		sun = C(240, 246, 255),
		clouds = 0.75,
		cloudDark = C(150, 168, 206),
		cloudLight = C(248, 250, 255),
		orrery = Art.Element.Frost,
	},
	Smog = {
		ambient = C(84, 100, 82),
		outdoor = C(116, 136, 106),
		bright = 1.6,
		top = C(226, 240, 170),
		haze = 4,
		density = 0.44,
		air = C(178, 194, 130),
		decay = C(96, 124, 70),
		tint = C(244, 255, 226),
		sat = 0,
		zenith = C(58, 84, 72),
		mid = C(122, 150, 96),
		horizon = C(214, 214, 140),
		ground = C(76, 120, 100),
		sun = C(232, 244, 170),
		clouds = 0.8,
		cloudDark = C(74, 92, 66),
		cloudLight = C(190, 206, 140),
		orrery = Art.Element.Toxic,
	},
}

local rain: ParticleEmitter
local weatherToken = 0

local function applyMood(name: string, time: number)
	local m = MOODS[name] or MOODS[""]
	local info = TweenInfo.new(time, Enum.EasingStyle.Sine)
	TweenService:Create(Lighting, info, {
		Ambient = m.ambient,
		OutdoorAmbient = m.outdoor,
		Brightness = m.bright,
		ColorShift_Top = m.top:Lerp(C(0, 0, 0), 0.75),
	}):Play()
	TweenService:Create(atmosphere, info, { Haze = m.haze, Density = m.density, Color = m.air, Decay = m.decay }):Play()
	TweenService:Create(grade, info, { TintColor = m.tint, Saturation = m.sat }):Play()
	weatherToken += 1
	local token = weatherToken
	local e = rain
	if e then
		e.Enabled = name ~= ""
		if name == "Rain" then
			e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
			e.Color = ColorSequence.new(C(200, 220, 255))
			e.Size = NumberSequence.new(0.35)
			e.Squash = NumberSequence.new(3)
			e.Speed = NumberRange.new(90, 110)
			e.Lifetime = NumberRange.new(0.5, 0.6)
			e.Rate = 170
		elseif name ~= "" then
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Color = ColorSequence.new(
				if name == "Snow"
					then C(255, 255, 255)
					elseif name == "Heatwave" then C(255, 160, 80)
					else C(190, 220, 110)
			)
			e.Size = NumberSequence.new(if name == "Smog" then 1.2 else 0.35)
			e.Squash = NumberSequence.new(0)
			e.Speed = if name == "Heatwave" then NumberRange.new(-8, -4) else NumberRange.new(7, 14)
			e.Lifetime = NumberRange.new(3, 4)
			e.Rate = 60
		end
	end
	task.spawn(function()
		local sun = Lighting:GetSunDirection()
		if weatherToken ~= token then
			return
		end
		-- A quick sky for the loading wall, a crisp one once the first minute is under way.
		local first = not Scenery.ready
		local look: any = {
			zenith = m.zenith,
			mid = m.mid,
			horizon = m.horizon,
			ground = m.ground,
			sun = sun,
			sunColor = m.sun,
			glow = 0.55,
			disc = 0.02,
			clouds = m.clouds,
			cloudLight = m.cloudLight,
			cloudDark = m.cloudDark,
			cloudScale = 1.5,
			seed = 11,
			size = if first then 256 else 384,
			pace = if first then 0.02 else 0.0035,
		}
		Sky.paint(look)
		if first then
			while not Scenery.ready do
				task.wait(0.5)
			end
			task.wait(6)
			if weatherToken == token then
				look.size, look.pace = 512, 0.0025
				Sky.paint(look)
			end
		end
	end)
	Scenery.mood = m
end
Scenery.mood = MOODS[""]

local function light()
	for _, c in Lighting:GetChildren() do
		if c:IsA("PostEffect") or c:IsA("Atmosphere") then
			c:Destroy()
		end
	end
	Lighting.ClockTime = 9.6
	Lighting.GeographicLatitude = 28
	Lighting.ExposureCompensation = -0.12
	Lighting.EnvironmentDiffuseScale = 0.45
	Lighting.EnvironmentSpecularScale = 0.6
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.25
	Lighting.FogEnd = 100000
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Offset = 0.2
	atmosphere.Glare = 0.2
	atmosphere.Parent = Lighting
	bloom = Instance.new("BloomEffect")
	bloom.Intensity, bloom.Size, bloom.Threshold = 0.35, 26, 1.5
	bloom.Parent = Lighting
	grade = Instance.new("ColorCorrectionEffect")
	grade.Name = "Grade"
	grade.Contrast = 0.07
	grade.Parent = Lighting
	local rays = Instance.new("SunRaysEffect")
	rays.Intensity, rays.Spread = 0.05, 0.6
	rays.Parent = Lighting
end

---------------------------------------------------------------------------
-- Isles from tiles
---------------------------------------------------------------------------

-- Walks the edge of a set of grid cells and returns closed outlines in studs, corners eased.
local function trace(cells: { [string]: boolean }, n: number, origin: Vector3): { { Vector2 } }
	local half = n * 5
	local nextOf: { [string]: { V: Vector2, to: string } } = {}
	local function key(x: number, y: number): string
		return `{x},{y}`
	end
	local function edge(x0: number, y0: number, x1: number, y1: number)
		nextOf[key(x0, y0)] = { V = V2(x0, y0), to = key(x1, y1) }
	end
	for i = 1, n do
		for j = 1, n do
			if not cells[key(i, j)] then
				continue
			end
			if not cells[key(i, j - 1)] then
				edge(i - 1, j - 1, i, j - 1)
			end
			if not cells[key(i + 1, j)] then
				edge(i, j - 1, i, j)
			end
			if not cells[key(i, j + 1)] then
				edge(i, j, i - 1, j)
			end
			if not cells[key(i - 1, j)] then
				edge(i - 1, j, i - 1, j - 1)
			end
		end
	end
	local out = {}
	local seen: { [string]: boolean } = {}
	for start in nextOf do
		if seen[start] then
			continue
		end
		local loop: { Vector2 } = {}
		local k = start
		while nextOf[k] and not seen[k] do
			seen[k] = true
			local a = nextOf[k].V
			local nx = nextOf[nextOf[k].to]
			if nx then
				for s = 0, 2 do
					table.insert(loop, a:Lerp(nx.V, s / 3) * 10 - V2(half, half) + V2(origin.X, origin.Z))
				end
			end
			k = nextOf[k].to
		end
		if #loop > 8 then
			for _ = 1, 2 do
				local s = table.clone(loop)
				for i, p in loop do
					s[i] = p * 0.5 + (loop[(i - 2) % #loop + 1] + loop[i % #loop + 1]) * 0.25
				end
				loop = s
			end
			table.insert(out, loop)
		end
	end
	return out
end

local foamParts: { { part: MeshPart, base: CFrame, seed: number, size: Vector3 } } = {}

local function shore(outline: { Vector2 }, seed: number, flare: number, name: string)
	local made = Mesh.all({
		foam = function()
			local b = Mesh.new()
			Shapes.skirt(b, outline, 0, flare - 1.5, flare + 2.2, C(244, 252, 250), seed, 3)
			return b:build({ smooth = 180, material = Enum.Material.SmoothPlastic })
		end,
		wash = function()
			local b = Mesh.new()
			Shapes.skirt(b, outline, 0, flare + 3.5, flare + 5, C(210, 244, 240), seed + 7, 5)
			return b:build({ smooth = 180, material = Enum.Material.SmoothPlastic })
		end,
		shelf = function()
			local b = Mesh.new()
			Shapes.skirt(b, outline, 0, flare - 6, flare + 26, C(150, 238, 222), seed + 3, 8)
			return b:build({ smooth = 180, material = Enum.Material.SmoothPlastic })
		end,
	})
	for key, tpl in made do
		local y = if key == "foam" then SEA + 0.35 elseif key == "wash" then SEA + 0.22 else SEA + 0.08
		local p = Mesh.place(tpl, CFrame.new(0, y, 0), root)
		p.Name = `{name}_{key}`
		p.CastShadow = false
		p.Transparency = if key == "foam" then 0.15 elseif key == "wash" then 0.5 else 0.55
		if key ~= "shelf" then
			table.insert(
				foamParts,
				{ part = p, base = p.CFrame, seed = seed + (if key == "wash" then 2 else 0), size = p.Size }
			)
		end
	end
end

local function floorMesh(cells: { [string]: boolean }, n: number, want: (i: number, j: number) -> boolean): Mesh.Builder
	local b = Mesh.new()
	local half = n * 5
	for i = 1, n do
		for j = 1, n do
			if cells[`{i},{j}`] and want(i, j) then
				local x, z = (i - 1) * 10 - half, (j - 1) * 10 - half
				local a = b:vert(V3(x, 0, z))
				local c = b:vert(V3(x, 0, z + 10))
				local d = b:vert(V3(x + 10, 0, z + 10))
				local e = b:vert(V3(x + 10, 0, z))
				b:quad(a, c, d, e)
			end
		end
	end
	return b
end

-- Coloured stone let into the floor: a framed border and avenues, and a compass star around the medallion.
local function inlay(
	n: number,
	has: (number, number) -> boolean,
	fancy: (number, number) -> boolean,
	star: boolean
): Mesh.Builder
	local b = Mesh.new()
	local half = n * 5
	local function on(p: Vector3): boolean
		return has(math.floor((p.X + half) / 10) + 1, math.floor((p.Z + half) / 10) + 1)
	end
	local function face(pts: { Vector3 }, col: Color3)
		for _, p in pts do
			if not on(p) then
				return
			end
		end
		local ids = {}
		for i, p in pts do
			ids[i] = b:vert(p, col)
		end
		local up = (pts[2] - pts[1]):Cross(pts[3] - pts[1]).Y > 0
		for i = 2, #ids - 1 do
			if up then
				b:tri(ids[1], ids[i], ids[i + 1])
			else
				b:tri(ids[1], ids[i + 1], ids[i])
			end
		end
	end
	-- Every line is laid from small cut tiles, never one long sheet of colour: up close a sheet reads as a stray shape.
	local laid = 0
	local function glaze(col: Color3): Color3
		laid += 1
		local k = (laid * 0.618) % 1
		return if k < 0.5 then col:Lerp(Art.Porcelain, k * 0.3) else col:Lerp(Color3.new(), (k - 0.5) * 0.16)
	end
	-- a, c are the ends of a strip.
	local function strip(a: Vector3, c: Vector3, w: number, col: Color3)
		local side = (c - a).Unit:Cross(Vector3.yAxis) * w * 0.47
		local count = math.max(1, math.floor((c - a).Magnitude / 1.1 + 0.5))
		local step = (c - a) / count
		for k = 0, count - 1 do
			local p, q = a + step * (k + 0.05), a + step * (k + 0.95)
			face({ p - side, p + side, q + side, q - side }, glaze(col))
		end
	end
	-- Washed-out glaze: the floor is a pale stage, and only magic is allowed to be saturated on it.
	local blue, gold = C(122, 150, 192), C(222, 192, 134)
	for i = 1, n do
		for j = 1, n do
			if not has(i, j) or fancy(i, j) then
				continue
			end
			local x, z = (i - 0.5) * 10 - half, (j - 0.5) * 10 - half
			for _, d in { V3(1, 0, 0), V3(-1, 0, 0), V3(0, 0, 1), V3(0, 0, -1) } do
				if has(i + d.X, j + d.Z) and fancy(i + d.X, j + d.Z) then
					local mid, along = V3(x, 0, z) + d * 5, V3(d.Z, 0, d.X) * 5
					strip(mid - along * 1.1, mid + along * 1.1, 1, blue)
					local g = mid - d * 1.1 + V3(0, -0.012, 0)
					strip(g - along * 0.8, g + along * 0.8, 0.32, gold)
					for k = -1, 1, 2 do
						local q = mid + along * 0.5 * k + V3(0, 0.012, 0)
						face(
							{ q + V3(0, 0, 0.38), q + V3(0.38, 0, 0), q - V3(0, 0, 0.38), q - V3(0.38, 0, 0) },
							Art.Porcelain
						)
					end
				end
			end
		end
	end
	if star then
		local function polar(a: number, r: number, y: number?): Vector3
			return V3(cos(a) * r, y or 0.02, sin(a) * r)
		end
		local function ring(r: number, w: number, col: Color3)
			local count = math.floor(2 * pi * r / 1.1)
			for k = 0, count - 1 do
				local a, c = -(k + 0.05) / count * 2 * pi, -(k + 0.95) / count * 2 * pi
				face({ polar(a, r), polar(a, r + w), polar(c, r + w), polar(c, r) }, glaze(col))
			end
		end
		ring(22.4, 1.2, blue)
		ring(24, 0.35, gold)
		ring(45.4, 0.5, gold)
		ring(46.4, 1.4, blue)
		for k = 0, 7 do
			local a = -k / 8 * 2 * pi
			local w, tip, waist, col = 0.085, 45, 29, blue
			-- A petal of cut tiles: glazed at the edge, pale inside.
			local function girth(r: number): number
				return w * (if r < waist then (r - 24.4) / (waist - 24.4) else (tip + 0.4 - r) / (tip + 0.4 - waist))
			end
			local rows = math.floor((tip - 24.8) / 0.95)
			for row = 0, rows - 1 do
				local r0 = 24.8 + (row + 0.05) * 0.95
				local r1 = r0 + 0.95 * 0.9
				local h0, h1 = girth(r0), girth(r1)
				local cols = math.max(1, math.floor((h0 + h1) * r0 / 0.85 + 0.5))
				for m = 0, cols - 1 do
					local u, v = (m + 0.06) / cols * 2 - 1, (m + 0.94) / cols * 2 - 1
					local inner = cols > 2 and m > 0 and m < cols - 1
					face(
						{ polar(a + h0 * u, r0), polar(a + h1 * u, r1), polar(a + h1 * v, r1), polar(a + h0 * v, r0) },
						glaze(if inner then col:Lerp(Art.Porcelain, 0.62) else col)
					)
				end
			end
		end
	end
	return b
end

local flags: Content?, tiles: Content?

local function lay(tpl: MeshPart?, image: Content?, cf: CFrame, name: string)
	if not tpl then
		return
	end
	if image then
		Art.texture(tpl, image)
	end
	local p = Mesh.place(tpl, cf, root)
	p.Name = name
	p.CastShadow = false
end

local function dressArena(folder: Instance)
	local n = folder:GetAttribute("N") :: number?
	local origin = folder:GetAttribute("Origin") :: Vector3?
	local kind = folder:GetAttribute("Kind") :: string?
	if not n or not origin then
		return
	end
	local cells: { [string]: boolean } = {}
	local function has(i: number, j: number): boolean
		return cells[`{i},{j}`] == true
	end
	for _, p in folder:GetChildren() do
		if p.Name == "Tile" and p:IsA("BasePart") then
			local d = p.Position - origin
			cells[`{math.floor((d.X + n * 5) / 10) + 1},{math.floor((d.Z + n * 5) / 10) + 1}`] = true
		end
	end
	local mid = (n + 1) / 2
	local function fancy(i: number, j: number): boolean
		local rim = not (has(i + 1, j) and has(i - 1, j) and has(i, j + 1) and has(i, j - 1))
		return rim or math.abs(i - mid) < 1 or math.abs(j - mid) < 1
	end
	local outlines = trace(cells, n, origin)
	local seed = (origin.X + origin.Z) * 0.013 + 4
	local jobs: { [string]: () -> MeshPart? } = {
		plain = function()
			return floorMesh(cells, n, function(i, j)
				return not fancy(i, j)
			end):build({ uv = 20, smooth = 180 })
		end,
		fancy = function()
			return floorMesh(cells, n, fancy):build({ uv = 20, smooth = 180 })
		end,
	}
	jobs.inlay = function()
		return inlay(n, has, fancy, kind == "battle"):build({ smooth = 180 })
	end
	for i, o in outlines do
		jobs[`cliff{i}`] = function()
			local b = Mesh.new()
			Shapes.cliff(b, o, { top = 0.3, bottom = SEA - 5, seed = seed })
			return b:build({ smooth = 38 })
		end
	end
	local made = Mesh.all(jobs)
	local at = CFrame.new(origin + V3(0, 0.03, 0))
	lay(made.plain, flags, at, "Floor")
	lay(made.fancy, tiles, at, "FloorTiles")
	lay(made.inlay, nil, at + V3(0, 0.035, 0), "Inlay")
	for i in outlines do
		lay(made[`cliff{i}`], nil, CFrame.identity, "Cliff")
	end
	if T.medal then
		local s = if kind == "battle" then 1 else 0.8
		local m = place("medal", CFrame.new(origin + V3(0, 0.1, 0)), s)
		if m then
			m.CastShadow = false
		end
	end
	for _, o in outlines do
		shore(o, seed, 5, "Isle")
	end
end

---------------------------------------------------------------------------
-- Templates
---------------------------------------------------------------------------

local function rngs(seed: number): (number, number) -> number
	local r = Random.new(seed)
	return function(a: number, b: number): number
		return r:NextNumber(a, b)
	end
end

local TOWN = V3(-42, 0, 178)

local function townRing(b: Mesh.Builder, r: number, y: number, count: number, from: number, to: number, seed: number)
	local rnd = rngs(seed)
	for k = 1, count do
		local a = from + (to - from) * (k - 0.5) / count + rnd(-0.05, 0.05)
		local at = V3(math.cos(a) * r, y, math.sin(a) * r)
		local out = CFrame.lookAt(at, at + V3(math.cos(a), 0, math.sin(a)))
		Shapes.house(b, out, (k + seed) % 3 + 1, rnd(8, 12), rnd(8, 15), rnd(8, 10))
	end
end

local function buildCoreTemplates(progress: (number) -> ())
	local total, done = 0, 0
	local function job(fn: () -> MeshPart?): () -> MeshPart?
		total += 1
		return function()
			local p = fn()
			done += 1
			progress(done / total)
			return p
		end
	end
	local jobs: { [string]: () -> MeshPart? } = {}
	local function simple(name: string, opts: Mesh.BuildOptions?, shade: Mesh.Shade?, fn: (Mesh.Builder) -> ())
		jobs[name] = job(function()
			local b = Mesh.new()
			fn(b)
			if shade then
				b:shade(shade)
			end
			return b:build(opts or { smooth = 40 })
		end)
	end
	simple("medal", { smooth = 180, reflectance = 0.03, shadow = false }, nil, function(b)
		local el = Art.Element
		Shapes.mosaic(b, { el.Fire, el.Storm, el.Toxic, el.Wind, el.Frost, el.Stone }, 21.9)
	end)
	simple("rail", { smooth = 40, shadow = false }, { low = 0.78 }, Shapes.rail)
	for name, col in
		{ oil = Art.Element.Fire, toxic = Art.Element.Toxic, gale = C(120, 214, 220) } :: { [string]: Color3 }
	do
		simple(`urn_{name}`, { smooth = 50, reflectance = 0.06, shadow = false }, { low = 0.72 }, function(b)
			Shapes.urn(b, col)
		end)
	end
	simple("column", nil, { low = 0.74 }, function(b)
		Shapes.column(b, CFrame.identity, 16, 1.75)
	end)
	simple("stump", nil, { low = 0.7 }, function(b)
		Shapes.column(b, CFrame.identity, 16, 1.75, 0.2)
	end)
	simple("cypress", { smooth = 60, shadow = false }, { low = 0.7, grain = 0.12 }, function(b)
		Shapes.cypress(b, CFrame.identity, 20)
	end)
	simple("blossom", { smooth = 20, shadow = false }, { low = 0.72, grain = 0.12 }, function(b)
		Shapes.blossom(b, CFrame.identity, 5, 2)
	end)
	simple("lantern", { smooth = 40, shadow = false }, nil, Shapes.lantern)
	for i, col in { Art.Pink, C(240, 120, 70), Art.Cobalt, Art.Gold } do
		simple(`stall{i}`, { smooth = 40, shadow = false }, { low = 0.74 }, function(b)
			Shapes.stall(b, col, i)
		end)
	end
	simple("shrine", { smooth = 40, reflectance = 0.04, shadow = false }, { low = 0.8 }, function(b)
		b:lathe({ V2(5, 0), V2(5, 0.35), V2(4.5, 0.5), V2(3.6, 0.5), V2(3.4, 0.3), V2(0, 0.3) }, 36, nil, {
			Art.Porcelain,
			Art.Porcelain,
			Art.Gold,
			Art.Gold,
			Art.Cobalt,
			Art.DeepCobalt,
		})
		for k = 1, 4 do
			local a = k / 4 * pi * 2 + pi / 4
			b:lathe(
				{ V2(0.55, 0), V2(0.4, 0.5), V2(0.3, 2.2), V2(0.6, 2.6), V2(0, 3.1) },
				10,
				CFrame.new(math.cos(a) * 4.6, 0.3, math.sin(a) * 4.6),
				{
					Art.Porcelain,
					Art.Porcelain,
					Art.Cobalt,
					Art.Gold,
					Art.Gold,
				}
			)
		end
	end)
	simple("shard", { smooth = 0, reflectance = 0.2, material = Enum.Material.Glass, shadow = false }, nil, function(b)
		b:lathe({ V2(0, -1.6), V2(0.8, 0), V2(0, 1.6) }, 5, nil, { Art.Sea, C(170, 240, 236), C(255, 255, 255) })
	end)
	-- Orrery isle (needed for the title reveal)
	simple("oIsle", { smooth = 40, shadow = false }, nil, function(b)
		local o = Shapes.circle(0, 0, 40, 36, 9, 0.22)
		Shapes.cliff(b, o, { top = 10, bottom = SEA - 5, seed = 9, amp = 4, coarse = true })
		Shapes.cap(b, o, 9.8, C(206, 196, 168), C(132, 156, 96), 0)
	end)
	simple("oBase", { smooth = 40, reflectance = 0.02, shadow = false }, { low = 0.82 }, function(b)
		for k, r in { 27, 24.5, 22 } do
			b:lathe(
				{ V2(r, 0), V2(r, 1.5), V2(r - 0.4, 1.7), V2(0, 1.7) },
				24,
				CFrame.new(0, 8.2 + k * 1.7, 0),
				if k == 2 then Art.Cobalt else Art.Porcelain
			)
		end
		b:lathe(
			{ V2(18.5, 0), V2(19.4, 0.4), V2(19.4, 2.2), V2(20.2, 2.7), V2(20.2, 3.3), V2(18, 3.4) },
			24,
			CFrame.new(0, 29.5, 0),
			{
				Art.Porcelain,
				Art.Porcelain,
				Art.Cobalt,
				Art.Gold,
				Art.Porcelain,
				Art.Porcelain,
			}
		)
	end)
	simple("oCols", { smooth = 40, shadow = false }, { low = 0.72 }, function(b)
		for k = 1, 10 do
			local a = k / 10 * pi * 2
			Shapes.column(b, CFrame.new(math.cos(a) * 17.5, 14.6, math.sin(a) * 17.5), 15.4, 1.5)
		end
		b:lathe({ V2(11, 0), V2(11, 15) }, 16, CFrame.new(0, 14.6, 0), C(126, 150, 190))
	end)
	simple("oDome", { smooth = 40, reflectance = 0.1, shadow = false }, { low = 0.72, high = 1.1 }, function(b)
		Shapes.dome(b, 17.5, CFrame.new(0, 32.6, 0), Art.Cobalt, 24)
		for k = 1, 10 do
			local pts = {}
			for s = 0, 6 do
				local e = s / 6 * pi / 2
				table.insert(pts, V3(math.cos(e) * 17.4, 35 + math.sin(e) * 18, 0))
			end
			local rib = Mesh.new()
			rib:tube(pts, 0.42, 5, Art.Gold)
			b:add(rib, CFrame.Angles(0, k / 10 * pi * 2, 0))
		end
		b:tube({ V3(0, 54, 0), V3(0, 80, 0) }, function(t)
			return 1.5 - t
		end, 8, Art.Gold)
	end)
	for i, r in { 42, 33, 25, 17 } do
		simple(`ring{i}`, { smooth = 40, reflectance = 0.16, shadow = false }, nil, function(b)
			Shapes.orbit(b, r, 2.3 - i * 0.3, if i % 2 == 1 then Art.Gold else Art.Porcelain, 48 - i * 6)
		end)
	end
	simple("sun", { smooth = 40, reflectance = 0.1 }, nil, function(b)
		b:blob(V3(12, 12, 12), 2, nil, C(255, 208, 96))
		for k = 1, 12 do
			local a = k / 12 * pi * 2
			b:lathe(
				{ V2(1.1, 0), V2(0, if k % 2 == 0 then 5 else 3.2) },
				5,
				CFrame.Angles(0, 0, a) * CFrame.new(0, 5.6, 0),
				Art.Gold
			)
		end
	end)
	for name: string, col: Color3 in Art.Element :: { [string]: Color3 } do
		simple(`orb_{name}`, { smooth = 60, material = Enum.Material.Neon, shadow = false }, nil, function(b)
			b:blob(V3(6, 6, 6), 2, nil, col:Lerp(C(0, 0, 0), 0.16))
		end)
	end
	-- Haven floor and bridge (visible right behind the landing)
	local rect = {}
	for _, e in
		{
			{ V2(-45, -23), V2(45, -23), 18 },
			{ V2(45, -23), V2(45, 23), 9 },
			{ V2(45, 23), V2(-45, 23), 18 },
			{ V2(-45, 23), V2(-45, -23), 9 },
		}
	do
		local from, to, n = e[1] :: Vector2, e[2] :: Vector2, e[3] :: number
		for s = 0, n - 1 do
			table.insert(rect, from:Lerp(to, s / n))
		end
	end
	simple("hCliff", { smooth = 38, shadow = false }, nil, function(b)
		Shapes.cliff(b, rect, { top = 0.3, bottom = SEA - 5, seed = 21 })
	end)
	simple("hFloor", { uv = 20, smooth = 180, shadow = false }, nil, function(b)
		local a, c, d, e =
			b:vert(V3(-45, 0, -23)), b:vert(V3(-45, 0, 23)), b:vert(V3(45, 0, 23)), b:vert(V3(45, 0, -23))
		b:quad(a, c, d, e)
	end)
	-- The market's own inlay: a rosette round the fountain, a spoke to every stall and a fan at its counter.
	simple("hInlay", { smooth = 180, shadow = false }, nil, function(b)
		local blue, gold, sea = C(38, 88, 170), C(214, 162, 74), C(66, 178, 182)
		local function flat(col: Color3, y: number, ...: Vector2)
			local ids = {}
			for i, p in { ... } do
				ids[i] = b:vert(V3(p.X, y, p.Y), col)
			end
			for i = 2, #ids - 1 do
				local p, q, r = b.p[ids[1]], b.p[ids[i]], b.p[ids[i + 1]]
				if (q - p):Cross(r - p).Y > 0 then
					b:tri(ids[1], ids[i], ids[i + 1])
				else
					b:tri(ids[1], ids[i + 1], ids[i])
				end
			end
		end
		local function at(c: Vector2, a: number, r: number): Vector2
			return c + V2(math.cos(a), math.sin(a)) * r
		end
		local function arc(c: Vector2, r: number, w: number, col: Color3, y: number, from: number, to: number)
			local n = math.ceil((to - from) * 14)
			for k = 0, n - 1 do
				local a, d = from + (to - from) * k / n, from + (to - from) * (k + 1) / n
				flat(col, y, at(c, a, r), at(c, a, r + w), at(c, d, r + w), at(c, d, r))
			end
		end
		local function line(p: Vector2, q: Vector2, w: number, col: Color3, y: number)
			local d = (q - p).Unit
			local side = V2(-d.Y, d.X) * w / 2
			flat(col, y, p - side, p + side, q + side, q - side)
		end
		local mid = V2(0, 4)
		for _, r in { { 41.6, 19.4, 1.1, blue }, { 40, 17.8, 0.35, gold } } :: { any } do
			local x, z, w, col = r[1], r[2], r[3], r[4]
			line(V2(-x - w / 2, -z), V2(x + w / 2, -z), w, col, 0)
			line(V2(-x - w / 2, z), V2(x + w / 2, z), w, col, 0)
			line(V2(-x, -z), V2(-x, z), w, col, 0.004)
			line(V2(x, -z), V2(x, z), w, col, 0.004)
		end
		for i, x in { -32, -12, 12, 32 } do
			local col = ({ Art.Pink, C(240, 120, 70), Art.Cobalt, Art.Gold })[i]
			local foot = V2(x, -8.4)
			line(mid, foot, 1.5, C(247, 243, 232), 0.012)
			line(mid, foot, 0.7, sea, 0.018)
			arc(foot, 0, 5.4, C(247, 243, 232), 0.024, 0, pi)
			arc(foot, 4.6, 0.8, col, 0.03, 0, pi)
			for k = 0, 4 do
				local a = pi * (k + 0.5) / 5
				flat(col, 0.034, at(foot, a, 0.7), at(foot, a - 0.16, 2.6), at(foot, a, 4.1), at(foot, a + 0.16, 2.6))
			end
		end
		line(mid, V2(0, 21), 3.4, blue, 0.012)
		line(mid, V2(0, 21), 2.6, C(247, 243, 232), 0.018)
		for k = 0, 3 do
			local c = V2(0, 14 + k * 2)
			flat(
				if k % 2 == 0 then gold else sea,
				0.024,
				c + V2(0, 0.8),
				c + V2(0.8, 0),
				c - V2(0, 0.8),
				c - V2(0.8, 0)
			)
		end
		arc(mid, 0, 11.4, C(247, 243, 232), 0.036, 0, 2 * pi)
		arc(mid, 10.4, 1, blue, 0.042, 0, 2 * pi)
		arc(mid, 9.7, 0.3, gold, 0.042, 0, 2 * pi)
		for k = 0, 23 do
			local a = k / 24 * 2 * pi
			local col = if k % 3 == 0 then blue elseif k % 3 == 1 then sea else gold
			flat(col, 0.044, at(mid, a, 6.2), at(mid, a - 0.09, 7.8), at(mid, a, 9.4), at(mid, a + 0.09, 7.8))
		end
	end)
	simple("bridge", { smooth = 40, shadow = false }, { low = 0.7 }, function(b)
		b:box(V3(16.6, 1.6, 34), 0.3, CFrame.new(0, -0.75, 0), Art.Chalk)
		for _, x in { -7.6, 7.6 } do
			b:box(V3(1.2, 2.4, 34), 0.25, CFrame.new(x, 1, 0), Art.Porcelain)
			b:box(V3(1.6, 0.5, 34), 0.12, CFrame.new(x, 2.3, 0), Art.Cobalt)
		end
		local pts = {}
		for s = 0, 12 do
			local a = pi * s / 12
			table.insert(pts, V3(0, -16 + math.sin(a) * 13, math.cos(a) * 16))
		end
		for _, x in { -6, 0, 6 } do
			local arc = {}
			for s, q in pts do
				arc[s] = q + V3(x, 0, 0)
			end
			b:tube(arc, 1.8, 6, Art.Chalk)
		end
	end)
	simple("fountain", { smooth = 40, reflectance = 0.04, shadow = false }, { low = 0.8 }, function(b)
		b:lathe({ V2(5.6, 0), V2(5.6, 1.6), V2(6, 1.8), V2(6, 2.2), V2(5.1, 2.2), V2(5, 1.4), V2(0, 1.4) }, 32, nil, {
			Art.Porcelain,
			Art.Porcelain,
			Art.Cobalt,
			Art.Cobalt,
			Art.Porcelain,
			Art.Sea,
			Art.Sea,
		})
		b:lathe(
			{
				V2(0.9, 1.4),
				V2(0.6, 3.6),
				V2(2.6, 4.4),
				V2(2.7, 4.8),
				V2(2.3, 4.7),
				V2(0.5, 4.5),
				V2(0.4, 6.2),
				V2(0, 7),
			},
			24,
			nil,
			{
				Art.Porcelain,
				Art.Cobalt,
				Art.Porcelain,
				Art.Gold,
				Art.Sea,
				Art.Sea,
				Art.Gold,
				Art.Gold,
			}
		)
	end)
	for name, tpl in Mesh.all(jobs) do
		T[name] = tpl
	end
end

-- Secondary templates: One Spark court, hill town, far isles, boats and gulls.
local function buildExtraTemplates(progress: (number) -> ())
	local total, done = 0, 0
	local function job(fn: () -> MeshPart?): () -> MeshPart?
		total += 1
		return function()
			local p = fn()
			done += 1
			progress(done / total)
			return p
		end
	end
	local jobs: { [string]: () -> MeshPart? } = {}
	local function simple(name: string, opts: Mesh.BuildOptions?, shade: Mesh.Shade?, fn: (Mesh.Builder) -> ())
		jobs[name] = job(function()
			local b = Mesh.new()
			fn(b)
			if shade then
				b:shade(shade)
			end
			return b:build(opts or { smooth = 40 })
		end)
	end
	for _, e in { "Fire", "Frost", "Storm", "Toxic", "Wind", "Stone" } do
		simple(`spark_{e}`, { smooth = 50, reflectance = 0.06, shadow = false }, { low = 0.8 }, function(b)
			Shapes.urn(b, Art.element(e))
		end)
	end
	local yard = {}
	for _, e in
		{
			{ V2(-33, -21), V2(33, -21), 13 },
			{ V2(33, -21), V2(33, 21), 8 },
			{ V2(33, 21), V2(-33, 21), 13 },
			{ V2(-33, 21), V2(-33, -21), 8 },
		}
	do
		local from, to, n = e[1] :: Vector2, e[2] :: Vector2, e[3] :: number
		for s = 0, n - 1 do
			table.insert(yard, from:Lerp(to, s / n))
		end
	end
	simple("cCliff", { smooth = 38, shadow = false }, nil, function(b)
		Shapes.cliff(b, yard, { top = 0.3, bottom = SEA - 5, seed = 34 })
	end)
	simple("cFloor", { uv = 20, smooth = 180, shadow = false }, nil, function(b)
		local a, c, d, e =
			b:vert(V3(-33, 0, -21)), b:vert(V3(-33, 0, 21)), b:vert(V3(33, 0, 21)), b:vert(V3(33, 0, -21))
		b:quad(a, c, d, e)
	end)
	simple("cBoard", { smooth = 20, shadow = false }, nil, function(b)
		local W, H, t = 11, 7, 4
		b:plainBox(V3(W * t + 3.4, 0.24, H * t + 3.4), CFrame.new(0, 0.1, 0), C(30, 74, 152))
		b:plainBox(V3(W * t + 1.5, 0.24, H * t + 1.5), CFrame.new(0, 0.16, 0), Art.Gold)
		local function quadAt(x: number, y: number, z: number, hs: number, col: Color3, diag: boolean)
			local v1, v2, v3, v4
			if diag then
				v1 = b:vert(V3(x, y, z - hs), col)
				v2 = b:vert(V3(x - hs, y, z), col)
				v3 = b:vert(V3(x, y, z + hs), col)
				v4 = b:vert(V3(x + hs, y, z), col)
			else
				v1 = b:vert(V3(x - hs, y, z - hs), col)
				v2 = b:vert(V3(x - hs, y, z + hs), col)
				v3 = b:vert(V3(x + hs, y, z + hs), col)
				v4 = b:vert(V3(x + hs, y, z - hs), col)
			end
			b:quad(v1, v2, v3, v4)
		end
		for i = 1, W do
			for j = 1, H do
				local x, z = (i - (W + 1) / 2) * t, (j - (H + 1) / 2) * t
				local dark = (i + j) % 2 == 0
				local base = if dark then C(196, 222, 226) else C(248, 243, 230)
				quadAt(x, 0.37, z, (t - 0.16) / 2, base, false)
				local s = if dark then 0.44 else 0.3
				quadAt(x, 0.4, z, s, if dark then C(38, 88, 170) else C(66, 178, 182), true)
			end
		end
	end)
	simple("cWall", { smooth = 40, shadow = false }, { low = 0.8 }, function(b)
		b:box(V3(46, 1.4, 6), 0.2, CFrame.new(0, 0.7, 0), Art.Chalk)
		b:box(V3(43, 8.2, 1.6), 0.3, CFrame.new(0, 5, -1.6) * CFrame.Angles(-0.5, 0, 0), Art.Porcelain)
		b:box(V3(44, 0.7, 2.4), 0.2, CFrame.new(0, 8.9, -3.8) * CFrame.Angles(-0.5, 0, 0), Art.Cobalt)
		for _, x in { -22, 22 } do
			b:box(V3(3, 11, 4), 0.3, CFrame.new(x, 5.5, -1.6), Art.Porcelain)
			b:box(V3(3.6, 0.8, 4.6), 0.2, CFrame.new(x, 11.2, -1.6), Art.Cobalt)
			b:blob(V3(1.5, 1.5, 1.5), 2, CFrame.new(x, 12.9, -1.6), Art.Gold)
		end
	end)
	simple("cGate", { smooth = 40, shadow = false }, { low = 0.78 }, function(b)
		for _, x in { -7.4, 7.4 } do
			Shapes.column(b, CFrame.new(x, 0, 0), 12, 1.1)
		end
		b:box(V3(20, 1, 3.4), 0.2, CFrame.new(0, 12.3, 0), Art.Porcelain)
		b:box(V3(19, 3, 1.8), 0.25, CFrame.new(0, 14.2, 0), Art.Cobalt)
		b:box(V3(20.4, 0.7, 3), 0.2, CFrame.new(0, 16, 0), Art.Gold)
	end)
	simple("dashRing", { smooth = 180, material = Enum.Material.Neon }, nil, function(b)
		for k = 0, 39 do
			local a, c = k / 40 * 2 * pi, (k + 0.62) / 40 * 2 * pi
			local ids = {}
			for i, q in { { a, 9.7 }, { c, 9.7 }, { c, 10.1 }, { a, 10.1 } } do
				ids[i] = b:vert(V3(math.cos(q[1]) * q[2], 0, math.sin(q[1]) * q[2]), C(255, 255, 255))
			end
			b:quad(ids[1], ids[2], ids[3], ids[4])
			b:quad(ids[4], ids[3], ids[2], ids[1])
		end
	end)
	simple("boat", { smooth = 40, shadow = false }, { low = 0.75 }, function(b)
		Shapes.boat(b, Art.Porcelain)
	end)
	simple("boat2", { smooth = 40, shadow = false }, { low = 0.75 }, function(b)
		Shapes.boat(b, C(236, 128, 96))
	end)
	simple("gull", { smooth = 60, shadow = false }, nil, function(b)
		b:blob(V3(0.7, 0.6, 2.2), 1, CFrame.identity, C(250, 250, 248))
	end)
	simple("wing", { smooth = 60, shadow = false }, nil, function(b)
		b:extrude(
			{ V2(0, -0.45), V2(1.4, -0.35), V2(3, 0.2), V2(1.4, 0.35), V2(0, 0.45) },
			0.08,
			0.02,
			CFrame.Angles(pi / 2, 0, 0),
			C(236, 240, 244)
		)
	end)
	-- Hill town
	simple("tIsle", { smooth = 40, shadow = false }, nil, function(b)
		for k, d in { { 60, 6 }, { 43, 20 }, { 25, 34 } } :: { { number } } do
			local o = Shapes.circle(0, 0, d[1], 36, k * 3 + 1, 0.16)
			Shapes.cliff(b, o, {
				top = d[2],
				bottom = if k == 1 then SEA - 5 else d[2] - 16,
				seed = k * 3,
				flare = 2,
				amp = if k == 1 then 4 else 1.2,
				coarse = true,
			})
			Shapes.cap(b, o, d[2] - 0.2, C(214, 204, 178), C(150, 166, 110), 0)
		end
	end)
	simple("town1", { smooth = 35, shadow = false }, { low = 0.8 }, function(b)
		townRing(b, 50, 5, 11, pi * 0.9, pi * 2.1, 2)
	end)
	simple("town2", { smooth = 35, shadow = false }, { low = 0.8 }, function(b)
		townRing(b, 33, 19, 9, pi * 0.85, pi * 2.15, 4)
	end)
	simple("town3", { smooth = 35, shadow = false }, { low = 0.8 }, function(b)
		townRing(b, 17, 33, 6, pi * 0.8, pi * 2.2, 6)
		Shapes.tower(b, CFrame.new(0, 33, 0), 34)
	end)
	-- Far isles (with summit village baked into the same coarse mesh)
	for v = 1, 2 do
		simple(`far{v}`, { smooth = 45, shadow = false }, nil, function(b)
			local o = Shapes.circle(0, 0, 60, 28, v * 5 + 1, 0.8)
			Shapes.cliff(b, o, { top = 6 + v * 5, bottom = SEA - 4, seed = v * 9, amp = 8, flare = 16, coarse = true })
			Shapes.cap(b, o, 5.6 + v * 5, C(158, 190, 96), C(112, 164, 88), 16)
			for k, q in { { -6, 8, 34, 62 }, { 20, 14, 26, 44 }, { -30, 16, 24, 38 } } do
				local ring = Shapes.circle(q[1], q[2], q[3] * 0.72, 16, k * 3 + v, 0.6)
				Shapes.cliff(
					b,
					ring,
					{ top = q[4] + v * 6, bottom = 4, seed = k + v * 4, amp = 6, flare = 9, coarse = true }
				)
				Shapes.cap(b, ring, q[4] + v * 6 - 0.3, C(150, 188, 94), C(106, 160, 86), 7)
			end
			for k = 1, 5 do
				Shapes.cypress(b, CFrame.new(-34 + k * 13, 5 + v * 5, -18 - k % 2 * 8), 18)
			end
			-- Sunlit chalk: distance and haze eat colour, so lift and warm it first.
			b:paint(function(p, c)
				return c:Lerp(C(255, 222, 180), 0.36 + math.clamp(p.Y / 90, 0, 1) * 0.12)
			end)
			Shapes.farVillage(b, CFrame.new(-6, 60 + v * 6 - 30, 8), 6 + v)
		end)
	end
	for name, tpl in Mesh.all(jobs) do
		T[name] = tpl
	end
end

---------------------------------------------------------------------------
-- Placement and motion
---------------------------------------------------------------------------

local spin = 1
local spinColor = 0
local ORRERY_GOLD = C(255, 214, 120)
local pulseColor = ORRERY_GOLD
local orreryLight: PointLight

-- The orrery answers big moments: it spins up and glows with the reaction's colour.
-- One frame of bleached paper when the biggest hit in the game lands, then the colour floods back.
function Scenery.impact(k: number)
	if not grade or k <= 0 then
		return
	end
	grade.Saturation, grade.Contrast, grade.Brightness = -0.85 * k, 0.07 + 0.45 * k, 0.12 * k
	task.delay(0.07, function()
		TweenService:Create(grade, TweenInfo.new(0.28), { Saturation = 0, Contrast = 0.07, Brightness = 0 }):Play()
	end)
end

function Scenery.pulse(color: Color3, amount: number)
	if not Scenery.live then
		return
	end
	spin = math.min(spin + amount * 5, 12)
	spinColor = 1
	pulseColor = color
	if orreryLight then
		orreryLight.Color = color
	end
end

local function orrery()
	local base = CFrame.new(125, 0, 110)
	for _, n in { "oIsle", "oBase", "oCols", "oDome" } do
		place(n, base)
	end
	shore(Shapes.circle(125, 110, 41, 50, 9, 0.22), 9, 4, "Orrery")
	for k = 1, 9 do
		local a = k / 9 * pi * 2 + 0.4
		place("cypress", base * CFrame.new(math.cos(a) * 33, 9.5, math.sin(a) * 33), 0.7 + (k % 3) * 0.22)
	end
	local mid = CFrame.new(Scenery.OrreryAt)
	local rings = {}
	for i = 1, 4 do
		local r = place(`ring{i}`, mid)
		if r then
			r.CastShadow = false
			rings[i] = r
		end
	end
	local sun = place("sun", mid)
	if sun then
		orreryLight = Instance.new("PointLight")
		orreryLight.Range, orreryLight.Brightness, orreryLight.Color = 60, 1.2, C(255, 214, 120)
		orreryLight.Parent = sun
	end
	local orbs = {}
	for i, e in { "Fire", "Frost", "Storm", "Toxic", "Wind", "Stone" } do
		local o = place(`orb_{e}`, mid)
		if o then
			o.CastShadow = false
			orbs[i] = o
			local a0 = Instance.new("Attachment")
			a0.Position = V3(0, 2.2, 0)
			a0.Parent = o
			local a1 = Instance.new("Attachment")
			a1.Position = V3(0, -2.2, 0)
			a1.Parent = o
			local tr = Instance.new("Trail")
			tr.Attachment0, tr.Attachment1 = a0, a1
			tr.Lifetime = 1.6
			tr.Color = ColorSequence.new(Art.element(e))
			tr.Transparency = NumberSequence.new(0.35, 1)
			tr.WidthScale = NumberSequence.new(1, 0)
			tr.LightEmission = 0.4
			tr.FaceCamera = true
			tr.Parent = o
		end
	end
	local phase = 0
	local radii = { 42, 33, 42, 25, 33, 25 }
	local ringOf = { 1, 2, 1, 3, 2, 3 }
	mover(function(_t: number, dt: number)
		spin += (1 - spin) * math.min(dt * 0.55, 1)
		spinColor = math.max(0, spinColor - dt * 0.4)
		phase += dt * spin * 0.16
		local cfs = {
			mid * CFrame.Angles(0.42, phase * 0.9, 0.2),
			mid * CFrame.Angles(-0.5, -phase * 1.3 + 1, 0.5),
			mid * CFrame.Angles(1.2, phase * 1.7, -0.3) * CFrame.Angles(0, 0.6, 0),
			mid * CFrame.Angles(phase * 2, phase * 1.1, 0),
		}
		for i, r in rings do
			r.CFrame = cfs[i]
		end
		if sun then
			sun.CFrame = mid * CFrame.Angles(0, -0.8, phase * 1.4)
		end
		for i, o in orbs do
			local a = phase * (2.4 - i * 0.12) + i * 2.1
			o.CFrame = cfs[ringOf[i]] * CFrame.new(math.cos(a) * radii[i], math.sin(a) * radii[i], 0)
		end
		if orreryLight then
			orreryLight.Brightness = 1.2 + spinColor * 5
			orreryLight.Color = ORRERY_GOLD:Lerp(pulseColor, spinColor)
		end
	end)
end

local function town()
	local at = CFrame.new(TOWN)
	for _, n in { "tIsle", "town1", "town2", "town3" } do
		place(n, at)
	end
	shore(Shapes.circle(TOWN.X, TOWN.Z, 61, 50, 4, 0.16), 5, 4, "Town")
	local rnd = rngs(5)
	for k = 1, 16 do
		local a = pi + k / 16 * pi + rnd(-0.1, 0.1)
		local tier = k % 3
		local r = ({ 56, 39, 22 })[tier + 1]
		local y = ({ 5.5, 19.5, 33.5 })[tier + 1]
		if k % 4 == 0 then
			place("blossom", at * CFrame.new(math.cos(a) * r, y, math.sin(a) * r), rnd(1, 1.5))
		else
			place("cypress", at * CFrame.new(math.cos(a) * r, y, math.sin(a) * r), rnd(0.7, 1.1))
		end
	end
end

local function farIsles()
	for i, d in
		{
			{ 700, 330, 1.5, 0.6, 1 },
			{ 300, 860, 1.7, 2.2, 2 },
			{ 940, -560, 2.2, 4, 2 },
			{ -640, 600, 1.7, 1, 1 },
			{ -780, -60, 1.5, 3, 2 },
			{ 330, -760, 1.6, 5, 1 },
			{ -420, -700, 1.4, 0.2, 2 },
			{ 1240, 900, 3, 1.4, 1 },
			{ 760, 1300, 3.2, 3.4, 2 },
		}
	do
		local cf = CFrame.new(d[1], SEA * (1 - d[3]), d[2]) * CFrame.Angles(0, d[4], 0)
		local p = place(`far{d[5]}`, cf, d[3])
		if p then
			p.CastShadow = false
		end
		if i <= 4 then
			-- waterfall facing the plaza
			local at = V3(d[1], 0, d[2])
			local dir = (V3(0, 0, 0) - at).Unit
			local side = dir:Cross(Vector3.yAxis)
			local lip = at + dir * 60 * d[3] * 0.94 + side * 14
			local anchor = Instance.new("Part")
			anchor.Anchored, anchor.CanCollide, anchor.CanQuery, anchor.Transparency = true, false, false, 1
			anchor.Size = V3(1, 1, 1)
			anchor.CFrame = CFrame.new(lip)
			anchor.Parent = root
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			a0.Position, a1.Position = V3(0, 30 * d[3], 0), dir * 16 * d[3] + V3(0, SEA, 0)
			a0.Axis, a1.Axis = -Vector3.yAxis, -Vector3.yAxis
			a0.Parent, a1.Parent = anchor, anchor
			local fall = Instance.new("Beam")
			fall.Attachment0, fall.Attachment1 = a0, a1
			fall.Texture = "rbxasset://textures/particles/smoke_main.dds"
			fall.TextureMode = Enum.TextureMode.Wrap
			fall.TextureLength, fall.TextureSpeed = 40, 0.8
			fall.Width0, fall.Width1 = 16 * d[3], 26 * d[3]
			fall.Color = ColorSequence.new(C(236, 250, 252))
			fall.Transparency = NumberSequence.new(0.05, 0.3)
			fall.LightInfluence = 1
			fall.FaceCamera = true
			fall.Parent = anchor
		end
	end
end

local function boats()
	for i, d in
		{
			{ 74, -14, 0.9, 1 },
			{ 112, 30, 2.4, 2 },
			{ 196, 60, 1.3, 1 },
			{ 60, 128, 3, 2 },
			{ -110, -30, 0.4, 1 },
			{ 60, -150, 2, 2 },
			{ 250, -60, 1.1, 2 },
			{ -130, 120, 5, 1 },
		}
	do
		local name = if d[4] == 1 then "boat" else "boat2"
		local p = place(name, CFrame.new(d[1], SEA, d[2]))
		if p then
			local drift = 5 + i
			mover(function(t: number)
				local a = d[3] + t * 0.03
				local x, z = d[1] + math.cos(a) * drift, d[2] + math.sin(a) * drift
				seat(
					p,
					T[name],
					CFrame.new(x, SEA - 0.2 + math.sin(t * 1.1 + i) * 0.35, z)
						* CFrame.Angles(
							math.sin(t * 0.9 + i) * 0.05,
							d[3] + math.sin(a) * 0.4,
							math.sin(t * 0.8 + i * 2) * 0.09
						),
					1
				)
			end)
		end
	end
	for i = 1, 7 do
		local body, l, r =
			place("gull", CFrame.identity), place("wing", CFrame.identity), place("wing", CFrame.identity)
		if body and l and r then
			body.CastShadow, l.CastShadow, r.CastShadow = false, false, false
			local cx, cz, rad, h = 30 + i * 12, -30 + i * 18, 26 + i * 7, 20 + (i * 13) % 30
			mover(function(t: number)
				local a = t * (0.22 + i * 0.01) + i * 1.9
				local at = CFrame.new(cx + math.cos(a) * rad, h + math.sin(t * 0.5 + i) * 3, cz + math.sin(a) * rad)
					* CFrame.Angles(0, -a, 0)
					* CFrame.Angles(0, pi, 0.35)
				local flap = math.sin(t * 7 + i * 2) * 0.55 * math.max(0, math.sin(t * 0.7 + i)) + 0.12
				body.CFrame = at
				seat(l, T.wing, at * CFrame.new(0.2, 0.1, 0) * CFrame.Angles(0, 0, flap))
				seat(r, T.wing, at * CFrame.new(-0.2, 0.1, 0) * CFrame.Angles(0, pi, 0) * CFrame.Angles(0, 0, flap))
			end)
		end
	end
end

-- A rope of little pennants between two points.
local function bunting(from: Vector3, to: Vector3, sag: number, count: number)
	local cols = { Art.Pink, Art.Porcelain, Art.Cobalt, Art.Gold }
	local tpl = Mesh.new()
	local pts = {}
	for i = 0, 12 do
		local t = i / 12
		table.insert(pts, from:Lerp(to, t) - V3(0, math.sin(t * pi) * sag, 0))
	end
	tpl:tube(pts, 0.07, 5, Art.DeepCobalt)
	local dir = (to - from).Unit
	for i = 1, count do
		local t = (i - 0.5) / count
		local at = from:Lerp(to, t) - V3(0, math.sin(t * pi) * sag, 0)
		local cf = CFrame.lookAlong(at, dir:Cross(Vector3.yAxis))
		tpl:extrude({ V2(0, -1.7), V2(0.7, 0), V2(-0.7, 0) }, 0.08, 0.02, cf, cols[i % 4 + 1])
	end
	local p = tpl:build({ smooth = 30 })
	if p then
		local m = Mesh.place(p, CFrame.identity, root)
		m.CastShadow = false
	end
end

local function haven()
	local at = CFrame.new(0, 0, -128)
	if T.hFloor then
		lay(T.hFloor, tiles, at * CFrame.new(0, 0.05, 0), "HavenFloor")
	end
	if T.hInlay then
		lay(T.hInlay, nil, at * CFrame.new(0, 0.07, 0), "HavenInlay")
	end
	place("hCliff", at)
	place("bridge", CFrame.new(0, 0.05, -95))
	place("fountain", at * CFrame.new(0, 0, 4), 1)
	local rect = {}
	for i = 1, 40 do
		local a = i / 40 * pi * 2
		rect[i] = V2(math.cos(a) * 52, -128 + math.sin(a) * 30)
	end
	shore(rect, 13, 1, "Haven")
	for _, x in { -40, -24, 24, 40 } do
		place("lantern", at * CFrame.new(x, 0, 16) * CFrame.Angles(0, if x < 0 then 0 else pi, 0))
	end
	for _, x in { -42, -20, 20, 42 } do
		place("cypress", at * CFrame.new(x, 0, -19), 1)
		place("blossom", at * CFrame.new(x * 0.96, 0, -15), 0.8)
	end
	bunting(at * V3(-38, 9.4, 16), at * V3(-22, 9.4, 16), 2, 9)
	bunting(at * V3(22, 9.4, 16), at * V3(38, 9.4, 16), 2, 9)
	for k = 0, 3 do
		place("rail", at * CFrame.new(-39 + k * 10, 0, 22.4))
		place("rail", at * CFrame.new(39 - k * 10, 0, 22.4) * CFrame.Angles(0, pi, 0))
		if k == 0 or k == 3 then -- the middle is open to the One Spark courtyard
			place("rail", at * CFrame.new(-44.4, 0, -17 + k * 10) * CFrame.Angles(0, pi / 2, 0))
		end
		place("rail", at * CFrame.new(44.4, 0, -17 + k * 10) * CFrame.Angles(0, -pi / 2, 0))
	end
end

-- One Spark: a small tiled courtyard beside the market, with its own bridge from the plaza.
local function court()
	local at = CFrame.new(-78, 0, -128)
	if T.cFloor then
		lay(T.cFloor, tiles, at * CFrame.new(0, 0.045, 0), "CourtFloor")
	end
	place("cCliff", at)
	place("cBoard", at)
	place("cWall", at * CFrame.new(0, 0, -18.4))
	place("bridge", CFrame.new(-60, 0.05, -93))
	place("cGate", CFrame.new(-60, 0, -81))
	local rect = {}
	for i = 1, 36 do
		local a = i / 36 * pi * 2
		rect[i] = V2(-78 + math.cos(a) * 40, -128 + math.sin(a) * 27)
	end
	shore(rect, 41, 1, "Court")
	for k = 0, 3 do
		place("rail", at * CFrame.new(-32.4, 0, -15 + k * 10) * CFrame.Angles(0, pi / 2, 0))
	end
	for k = 0, 3 do
		place("rail", at * CFrame.new(-27 + k * 10, 0, 20.4))
	end
	for _, x in { -28, 28 } do
		place("cypress", at * CFrame.new(x, 0, -18), 0.8)
		place("blossom", at * CFrame.new(x * 1.06, 0, -13.6), 0.75)
	end
	place("lantern", at * CFrame.new(-30, 0, 18))
end

local shadowImage: Content?

-- Painted contact shadow, so props sit on the floor at every graphics level.
function Scenery.shadow(cf: CFrame, w: number, d: number, parent: Instance?): Part?
	if not shadowImage then
		return nil
	end
	local p = Instance.new("Part")
	p.Name = "Shadow"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.Transparency = 1
	p.Size = V3(w, 0.05, d)
	p.CFrame = cf
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	decal.ColorMapContent = shadowImage
	decal.Parent = p
	p.Parent = parent or root
	return p
end

local STALL = { Merchant = 1, ["Relic Forge"] = 2, ["Relic Exchange"] = 3, Archipelago = 4 }

local function dressing()
	Dress.on("Rail", function(inst, keep)
		if inst:IsA("BasePart") then
			local p = place("rail", inst.CFrame * CFrame.new(0, -1.5, 0))
			if p then
				keep(p)
			end
		end
	end)
	Dress.on("Stall", function(inst, keep)
		if inst:IsA("BasePart") then
			local p =
				place(`stall{STALL[inst.Name] or 1}`, inst.CFrame * CFrame.new(0, -4, 0) * CFrame.Angles(0, pi, 0))
			if p then
				keep(p)
			end
		end
	end)
	Dress.on("Shrine", function(inst, keep)
		if not inst:IsA("BasePart") then
			return
		end
		local cf = inst.CFrame * CFrame.new(0, -0.5, 0)
		local p = place("shrine", cf)
		local s = place("shard", cf * CFrame.new(0, 5, 0), 1.3)
		if p then
			keep(p)
		end
		if s then
			keep(s)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = C(120, 236, 230), 16, 1
			l.Parent = s
			mover(function(t: number)
				s.CFrame = cf * CFrame.new(0, 5 + math.sin(t * 1.6) * 0.5, 0) * CFrame.Angles(0, t * 1.2, 0)
			end)
		end
	end)
	Dress.on("Prop", function(inst, keep)
		if not inst:IsA("BasePart") then
			return
		end
		local pillar = inst:GetAttribute("PropKind") == "pillar"
		local base = inst.CFrame * CFrame.new(0, -inst.Size.Y / 2, 0)
		local flavor = inst:GetAttribute("Flavor") :: string? or "oil"
		local name = if pillar then "column" else `urn_{flavor}`
		local body = place(name, base * CFrame.Angles(0, inst.Position.X, 0))
		if not body then
			return
		end
		keep(body)
		local dark =
			Scenery.shadow(base * CFrame.new(0.6, 0.14, 0.9), if pillar then 11 else 8, if pillar then 11 else 8)
		if dark then
			keep(dark)
		end
		local stump: MeshPart? = nil
		if pillar then
			stump = place("stump", base)
			if stump then
				stump.Parent = nil
				keep(stump)
			end
		else
			-- a slow curl of its element rises from the lid
			local puff = Instance.new("ParticleEmitter")
			puff.Texture = "rbxasset://textures/particles/smoke_main.dds"
			puff.Color = ColorSequence.new(
				if flavor == "oil"
					then Art.Element.Fire
					elseif flavor == "toxic" then Art.Element.Toxic
					else Art.Element.Wind
			)
			puff.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1.5) })
			puff.Transparency =
				NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
			puff.Rate, puff.Lifetime, puff.Speed = 3, NumberRange.new(1.4, 2), NumberRange.new(1.2, 2)
			puff.EmissionDirection = Enum.NormalId.Top
			puff.LightEmission = 0.3
			local a = Instance.new("Attachment")
			a.Position = V3(0, body.Size.Y / 2, 0)
			a.Parent = body
			puff.Parent = a
			keep(puff)
		end
		local full = body.CFrame
		local function sync()
			local alive = inst:GetAttribute("Alive") ~= false
			if alive then
				body.Parent = root
				body.CFrame = full * CFrame.new(0, -3, 0)
				TweenService
					:Create(
						body,
						TweenInfo.new(0.5, Enum.EasingStyle.Back, Enum.EasingDirection.Out),
						{ CFrame = full }
					)
					:Play()
			else
				body.Parent = nil
			end
			if stump then
				stump.Parent = if alive then nil else root
			end
		end
		keep(inst:GetAttributeChangedSignal("Alive"):Connect(sync))
		if inst:GetAttribute("Alive") == false then
			sync()
		end
	end)
	-- Greenery around the rim of the battle isle.
	for _, d in
		{
			{ -76, -44, 1.05, 1 },
			{ -76, -52, 0.8, 1 },
			{ -76, -72, 1, 1 },
			{ -47, -76, 0.75, 0 },
			{ -76, 10, 1.1, 1 },
			{ -74, 20, 0.9, 0 },
			{ -44, 66, 1.1, 1 },
			{ 76, 14, 1, 1 },
			{ 75, 22, 0.8, 0 },
			{ 22, 76, 1.05, 1 },
			{ 30, 76, 0.7, 0 },
			{ 56, 76, 0.95, 1 },
			{ -14, -76, 0.8, 0 },
			{ 14, -76, 0.9, 0 },
			{ 18, -76, 0.9, 1 },
			{ 76, 66, 0.7, 0 },
		}
	do
		place(if d[4] == 1 then "cypress" else "blossom", CFrame.new(d[1], 0, d[2]) * CFrame.Angles(0, d[1], 0), d[3])
	end
end

local function sea()
	-- Stylized Aegean sea: a 3x3 horizon grid with a painted scrolling ripple texture in the center.
	local seaTex: Texture? = nil
	for ix = -1, 1 do
		for iz = -1, 1 do
			local p = Instance.new("Part")
			p.Name = if ix == 0 and iz == 0 then "SeaCenter" else "Sea"
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
			p.Material = Enum.Material.SmoothPlastic
			p.Color = C(36, 174, 184)
			p.Reflectance = 0.18
			p.Size = V3(2048, 1, 2048)
			p.CFrame = CFrame.new(ix * 2048, SEA - 0.5, iz * 2048)
			p.Parent = root
			if ix == 0 and iz == 0 then
				local tex = Instance.new("Texture")
				tex.Face = Enum.NormalId.Top
				tex.StudsPerTileU = 110
				tex.StudsPerTileV = 110
				tex.Transparency = 0.58
				tex.Parent = p
				seaTex = tex
			end
		end
	end
	if seaTex then
		local tex = seaTex
		task.spawn(function()
			local img = Art.sea()
			if img and tex.Parent then
				tex.ColorMapContent = img
			end
		end)
		local nextTick = 0
		mover(function(t: number)
			if t < nextTick then
				return
			end
			nextTick = t + 0.05
			tex.OffsetStudsU = (t * 2.8) % 110
			tex.OffsetStudsV = (t * 1.8) % 110
		end)
	end
end

local function air()
	local box = Instance.new("Part")
	box.Name = "Air"
	box.Anchored, box.CanCollide, box.CanQuery, box.CanTouch, box.Transparency = true, false, false, false, 1
	box.Size = V3(90, 1, 90)
	box.Parent = root
	local petals = Instance.new("ParticleEmitter")
	petals.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	petals.Color = ColorSequence.new(C(255, 150, 190))
	petals.Size = NumberSequence.new(0.28)
	petals.Rate, petals.Lifetime = 9, NumberRange.new(6, 8)
	petals.Speed = NumberRange.new(2, 4)
	petals.EmissionDirection = Enum.NormalId.Bottom
	petals.Acceleration = V3(1.2, 0, 0.8)
	petals.Rotation, petals.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-90, 90)
	petals.Parent = box
	rain = Instance.new("ParticleEmitter")
	rain.Enabled = false
	rain.EmissionDirection = Enum.NormalId.Bottom
	rain.Transparency = NumberSequence.new(0.35)
	rain.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
	rain.Parent = box
	mover(function()
		local cam = Workspace.CurrentCamera
		if cam then
			local p = cam.CFrame.Position + cam.CFrame.LookVector * 26
			box.CFrame = CFrame.new(p.X, cam.CFrame.Position.Y + 22, p.Z)
		end
	end)
end

function Scenery.start(progress: (number) -> ())
	root = Instance.new("Folder")
	root.Name = "Scenery"
	root.Parent = Workspace
	light()
	air()
	sea()
	applyMood("", 0.01)
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		for _, m in movers do
			m(t, dt)
		end
		for _, f in foamParts do
			local k = 1 + math.sin(t * 0.8 + f.seed) * 0.006
			f.part.Size = V3(f.size.X * k, f.size.Y, f.size.Z * k)
		end
	end)
	Workspace:GetAttributeChangedSignal("Weather"):Connect(function()
		applyMood((Workspace:GetAttribute("Weather") :: string?) or "", 3)
	end)

	local painted = 0
	task.spawn(function()
		flags = Art.flagstones()
		painted += 1
	end)
	task.spawn(function()
		tiles = Art.azulejo()
		painted += 1
	end)
	shadowImage = Art.shadow()
	buildCoreTemplates(function(k)
		progress(k * 0.55)
	end)
	local limit = os.clock() + 10
	while painted < 2 and os.clock() < limit do
		task.wait()
	end
	orrery()
	dressing()
	progress(0.68)
	local dressed: { [Instance]: boolean } = {}
	local function arena(folder: Instance)
		if dressed[folder] or not string.find(folder.Name, "^Arena_") then
			return
		end
		dressed[folder] = true
		local n, still = -1, 0
		while still < 2 do
			local c = #folder:GetChildren()
			still = if c == n and folder:GetAttribute("N") then still + 1 else 0
			n = c
			task.wait(0.1)
			if not folder.Parent then
				return
			end
		end
		dressArena(folder)
	end
	local battleFolder = Workspace:FindFirstChild("Arena_battle1") or Workspace:WaitForChild("Arena_battle1", 10)
	if battleFolder then
		arena(battleFolder)
	end
	haven()
	Scenery.groundReady = true
	progress(0.8)
	buildExtraTemplates(function(k)
		progress(0.8 + k * 0.15)
	end)
	court()
	town()
	farIsles()
	boats()
	for _, f in Workspace:GetChildren() do
		if f.Name ~= "Arena_battle1" then
			task.spawn(arena, f)
		end
	end
	Workspace.ChildAdded:Connect(arena)
	progress(1)
	Scenery.ready = true
	if (Workspace:GetAttribute("Weather") :: string? or "") ~= "" then
		applyMood(Workspace:GetAttribute("Weather") :: string, 0.5)
	end
end

-- A dressed copy of a template, for the scenes that build themselves later.
function Scenery.place(name: string, cf: CFrame, scale: number?): MeshPart?
	return place(name, cf, scale)
end

function Scenery.template(name: string): MeshPart?
	return T[name]
end

Scenery.tagged = function(tag: string): number
	return #CollectionService:GetTagged(tag)
end

return Scenery
