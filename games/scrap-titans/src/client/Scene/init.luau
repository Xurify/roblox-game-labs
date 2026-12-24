--!strict
-- Client half of the world: light, sky, the valley with its sleeping giant, and every prop. The landscape is one
-- set that moves to whichever yard the player is in, so all yards share the same view north. The shapes and where
-- they stand are in Valley.luau.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Dress = require(script.Parent.Kit.Dress)
local Mesh = require(script.Parent.Kit.Mesh)
local Paint = require(script.Parent.Kit.Paint)
local Sky = require(script.Parent.Kit.Sky)
local Valley = require(script.Valley)

local Scene = {}
Scene.Ready = false
Scene.Center = Vector3.zero

local at = CFrame.new
local rot = CFrame.Angles
local V = Vector3.new
local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local Bench = require(script.Bench)
local Hangar = require(script.Hangar)
local Lobby = require(script.Lobby)

local root = Instance.new("Folder")
root.Name = "Scenery"
root.Parent = workspace
local backdrop = Instance.new("Model")
backdrop.Name = "Backdrop"
backdrop.Parent = root
local pivot = Instance.new("Part")
pivot.Name = "Pivot"
pivot.Size = Vector3.one
pivot.Transparency = 1
pivot.Anchored = true
pivot.CanCollide = false
pivot.CanQuery = false
pivot.CFrame = CFrame.identity
pivot.Parent = backdrop
backdrop.PrimaryPart = pivot

local T: { [string]: MeshPart } = {}
local atmosphere: Atmosphere
local correction: ColorCorrectionEffect
type Mover = (t: number, dt: number, base: CFrame) -> ()
local movers: { Mover } = {}

function Scene.onStep(fn: Mover)
	table.insert(movers, fn)
end

-- The air on a quiet day. Storm and rampage bend it and come back to this.
local AIR = { density = 0.26, haze = 1.1, color = rgb(206, 230, 238), tint = rgb(255, 252, 246) }

local function setLight()
	for _, o in Lighting:GetChildren() do
		if o:IsA("Sky") or o:IsA("Atmosphere") or o:IsA("PostEffect") then
			o:Destroy()
		end
	end
	Lighting.ClockTime = 15.1
	Lighting.GeographicLatitude = 28
	Lighting.Ambient = rgb(122, 124, 126)
	Lighting.OutdoorAmbient = rgb(160, 162, 158)
	Lighting.Brightness = 2.7
	Lighting.ColorShift_Top = rgb(58, 40, 10)
	Lighting.ColorShift_Bottom = rgb(0, 0, 0)
	Lighting.EnvironmentDiffuseScale = 0.5
	Lighting.EnvironmentSpecularScale = 0.7
	Lighting.ShadowSoftness = 0.22
	Lighting.ExposureCompensation = 0
	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = AIR.density
	atmosphere.Offset = 0.12
	atmosphere.Color = AIR.color
	atmosphere.Decay = rgb(150, 186, 206)
	atmosphere.Glare = 0
	atmosphere.Haze = AIR.haze
	atmosphere.Parent = Lighting
	correction = Instance.new("ColorCorrectionEffect")
	correction.Saturation = 0.06
	correction.Contrast = 0.06
	correction.TintColor = AIR.tint
	correction.Parent = Lighting
	local bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.3
	bloom.Size = 22
	bloom.Threshold = 1.7
	bloom.Parent = Lighting
end

local function paintSky()
	Sky.paint({
		zenith = rgb(52, 128, 216),
		mid = rgb(120, 188, 236),
		horizon = rgb(222, 240, 242),
		ground = rgb(150, 190, 150),
		sun = Lighting:GetSunDirection(),
		sunColor = rgb(255, 244, 214),
		glow = 0.4,
		disc = 0.3,
		clouds = 0, -- the clouds are real ones
		cloudLight = rgb(255, 254, 248),
		cloudDark = rgb(178, 206, 230),
		cloudScale = 1.3,
		seed = 12,
		size = 384,
	})
end

-- ---------------------------------------------------------------- templates
-- A picture that repeats without a seam: every pixel is mixed with the one a whole tile away.
local function tiled(n: number, at2: (x: number, y: number) -> number): (number, number) -> number
	return function(x: number, y: number): number
		local u, v = x / n, y / n
		local top = at2(x, y) * u + at2(x + n, y) * (1 - u)
		local low = at2(x, y + n) * u + at2(x + n, y + n) * (1 - u)
		return top * v + low * (1 - v)
	end
end
local SEED = 7919
-- Soft dabs of a round brush, some light and some dark, with no direction.
local function dabs(n: number, size: number, x: number, y: number): number
	local sum = 0
	local nx = n // size
	for ix = -1, 1 do
		for iy = -1, 1 do
			local cx, cy = x // size + ix, y // size + iy
			local h = ((cx % nx) * 73 + (cy % nx) * 151 + SEED) * 0.6180339
			local a, c, e = h % 1, h * 7.31 % 1, h * 3.77 % 1
			local dx, dy = x - (cx + a) * size, y - (cy + c) * size
			local d = math.sqrt(dx * dx + dy * dy) / (size * (0.5 + e * 0.4))
			if d < 1 then
				sum += (1 - d) ^ 0.6 * (e - 0.45)
			end
		end
	end
	return sum
end
local function paintTextures(): { [string]: Content? }
	local n = 256
	local soft = tiled(n, function(x: number, y: number): number
		return math.noise(x * 0.022, y * 0.022, 3.3) + math.noise(x * 0.06, y * 0.06, 8.1) * 0.5
	end)
	local out: { [string]: Content? } = {}
	out.turf = Paint.image(n, n, function(x: number, y: number): (number, number, number, number)
		local s = dabs(n, 16, x, y) * 0.6 + dabs(n, 32, y, x)
		local k = 0.94 + soft(x, y) * 0.08 + s * 0.1
		return k * 0.99, k, k * 0.92, 1
	end)
	local blot = tiled(n, function(x: number, y: number): number
		return math.noise(x * 0.025, y * 0.025, 5.3) + math.noise(x * 0.07, y * 0.07, 2.1) * 0.5
	end)
	local fine = tiled(n, function(x: number, y: number): number
		return math.noise(x * 0.16, y * 0.16, 1.7)
	end)
	out.stone = Paint.image(n, n, function(x: number, y: number): (number, number, number, number)
		local b, f = blot(x, y), fine(x, y)
		local pit = if f > 0.34 then (f - 0.34) * 0.9 else 0
		local k = 0.96 + b * 0.09 - pit * 0.7
		return k, k * 0.995, k * 0.985, 1
	end)
	return out
end

local function buildTemplates()
	local paint = paintTextures()
	local jobs: { [string]: () -> MeshPart? } = {}
	for name, recipe in Valley.Recipes do
		jobs[name] = function(): MeshPart?
			local b = Mesh.new()
			recipe.draw(b)
			return b:build({
				smooth = recipe.smooth,
				name = name,
				uv = recipe.uv,
				texture = if recipe.texture then paint[recipe.texture] else nil,
				normals = recipe.normals,
				double = recipe.double,
				material = recipe.matt and Enum.Material.Plaster or nil,
				reflectance = recipe.shine,
			})
		end
	end
	T = Mesh.all(jobs)
end

function Scene.template(name: string): MeshPart?
	return T[name]
end

local function put(
	name: string,
	cf: CFrame,
	parent: Instance,
	scale: number?,
	tint: Color3?,
	shadow: boolean?
): MeshPart?
	local t = T[name]
	if not t then
		return nil
	end
	local p = Mesh.place(t, cf, parent, scale)
	if tint then
		p.Color = tint
	end
	p.CastShadow = shadow ~= false
	return p
end
Scene.put = put

local function emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end
Scene.emitter = emitter

local function anchor(cf: CFrame, parent: Instance, size: Vector3?): Part
	local p = Instance.new("Part")
	p.Size = size or Vector3.one
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.CFrame = cf
	p.Parent = parent
	return p
end
Scene.anchor = anchor

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"

local woods: { BasePart } = {}
local function buildBackdrop()
	local b = backdrop
	Valley.backdrop(function(name: string, cf: CFrame, scale: number?, tint: Color3?, shadow: boolean?)
		local p = put(name, cf, b, scale, tint, shadow)
		if p and name == "tree" then
			table.insert(woods, p)
		end
		return p
	end, function()
		task.wait()
	end)

	-- the sleeper: one eye not quite shut, water out of its hands, slow breath
	local giant, K = Valley.Sleeper, Valley.GiantScale
	local eye = put("sleeperEye", giant, b, K, nil, false)
	if eye then
		eye.Material = Enum.Material.Neon
		Scene.onStep(function(t: number)
			local on = 0.5 + 0.5 * math.sin(t * 0.7)
			eye.Color = rgb(70, 110, 112):Lerp(rgb(150, 255, 236), on * on)
		end)
	end
	put("falls", giant, b, K, nil, false)
	local pool = put("water", at(-4, 0, -205), b, 1, nil, false)
	if pool then
		pool.Transparency = 0.08
	end
	local foot = giant * at(0, 0, -8.6 * K)
	emitter(anchor(foot * at(0, 4, 0), b, V(34, 2, 6)), {
		Texture = SMOKE,
		Rate = 14,
		Lifetime = NumberRange.new(1.6, 2.6),
		Speed = NumberRange.new(4, 9),
		SpreadAngle = Vector2.new(50, 50),
		Size = NumberSequence.new(7, 18),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.2, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
		Color = ColorSequence.new(rgb(244, 252, 252)),
		LightEmission = 0.2,
	})
	emitter(anchor(giant * at(0, 4.1 * K, -8.1 * K), b, V(26, 1, 2)), {
		Texture = SMOKE,
		Rate = 34,
		Lifetime = NumberRange.new(1.1, 1.3),
		Speed = NumberRange.new(1, 3),
		EmissionDirection = Enum.NormalId.Bottom,
		Acceleration = V(0, -62, 0),
		Size = NumberSequence.new(2.4, 5),
		Transparency = NumberSequence.new(0.35, 0.8),
		Color = ColorSequence.new(rgb(255, 255, 255)),
		LightEmission = 0.3,
	})
	-- seeds and pollen in the sun, and a few leaves
	emitter(anchor(at(0, 14, 0), b, V(240, 24, 240)), {
		Texture = SPARK,
		Rate = 16,
		Lifetime = NumberRange.new(5, 8),
		Speed = NumberRange.new(1, 3),
		SpreadAngle = Vector2.new(180, 180),
		Acceleration = V(0.8, 0.3, 0),
		Size = NumberSequence.new(0.26, 0.1),
		LightEmission = 0.8,
		Color = ColorSequence.new(rgb(255, 250, 214)),
	})
	-- birds that circle the giant: two wings each, far away
	for i = 1, 5 do
		local wings = {}
		for s = -1, 1, 2 do
			local w = anchor(at(0, 0, 0), b, V(5, 0.3, 1.8))
			w.Transparency = 0
			w.Color = rgb(250, 250, 244)
			wings[s] = w
		end
		Scene.onStep(function(t: number, _: number, base: CFrame)
			local a = t * 0.12 + i * 0.5 + math.sin(i * 9) * 0.6
			local c = base
				* at(-4, 150 + i * 9 + math.sin(t * 0.3 + i) * 6, -330)
				* rot(0, a, 0)
				* at(96 + i * 10, 0, 0)
				* rot(0, 0, 0.2)
			local flap = math.sin(t * (4 + i * 0.3) + i * 2) * (0.35 + 0.3 * math.sin(t * 0.5 + i))
			for s, w in wings do
				w.CFrame = c * rot(0, 0, s * flap) * at(s * 2.4, 0, 0) * rot(0, s * 0.35, 0)
			end
		end)
	end
end

-- ---------------------------------------------------------------- props in the yards
local function floorMark(
	parent: Instance,
	cf: CFrame,
	w: number,
	d: number,
	image: Content?,
	tint: Color3?,
	clear: number?
)
	if not image then
		return
	end
	local p = anchor(cf, parent, V(w, 0.05, d))
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Top
	local ok = pcall(function()
		(decal :: any).ColorMapContent = image
	end)
	if not ok then
		pcall(function()
			(decal :: any).TextureContent = image
		end)
	end
	decal.Color3 = tint or Color3.new(1, 1, 1)
	decal.Transparency = clear or 0
	decal.Parent = p
end
Scene.floorMark = floorMark

local marks: { [string]: Content? } = {}
local function paintMarks()
	-- the shadow and damp earth under a thing that has lain there for a hundred years
	marks.under = Paint.image(128, 128, function(x: number, y: number): (number, number, number, number)
		local dx, dy = (x - 64) / 64, (y - 64) / 64
		local d = math.max(math.abs(dx), math.abs(dy)) * 0.5 + math.sqrt(dx * dx + dy * dy) * 0.5
		return 0.16, 0.26, 0.16, math.clamp((1 - d) * 1.9, 0, 1) ^ 1.4 * 0.75
	end)
	-- a cog of pale stone let into the middle of the grass, half worn away
	marks.cog = Paint.image(256, 256, function(x: number, y: number): (number, number, number, number)
		local dx, dy = (x - 128) / 128, (y - 128) / 128
		local d, a = math.sqrt(dx * dx + dy * dy), math.atan2(dy, dx)
		local tooth = if (a / math.pi * 8) % 1 < 0.5 then 0.94 else 0.84
		local on = (d < tooth and d > 0.6) or (d < 0.5 and d > 0.44) or d < 0.18
		if not on then
			return 0, 0, 0, 0
		end
		-- the joints between the stones
		local ring = if d > 0.6 then 0.6 + math.floor((d - 0.6) / 0.12) * 0.12 else 0.6
		local n = if d > 0.6 then 32 else 14
		local turn = (a / math.pi / 2 * n + math.floor(d * 8) * 0.5) % 1
		local seam = math.min(math.abs(d - ring), 0.12 - math.abs(d - ring), math.min(turn, 1 - turn) * d * 6.28 / n)
		local wear = Paint.fbm(x * 0.033, y * 0.033, 6, 3)
		local alpha = math.clamp((0.62 - wear) * 9, 0, 1)
		if seam < 0.011 then
			return 0.44, 0.52, 0.32, alpha * 0.8
		end
		local tone = 0.9 + math.noise(math.floor(turn * 1) + n * a, d * 9, 2) * 0.1
		return 0.92 * tone, 0.88 * tone, 0.76 * tone, alpha * 0.92
	end)
	-- a patch of clover: a darker, cooler green with a torn edge, little leaves and a few pinpricks of white
	marks.clover = Paint.image(256, 256, function(x: number, y: number): (number, number, number, number)
		local dx, dy = (x - 128) / 128, (y - 128) / 128
		local far = math.sqrt(dx * dx + dy * dy)
		local edge = far + (Paint.fbm(x * 0.03, y * 0.03, 4, 3) - 0.5) * 0.7 * (1 - far * far)
		if edge > 0.86 or far > 0.97 then
			return 0.3, 0.5, 0.26, 0
		end
		local alpha = math.clamp((0.86 - edge) * 5, 0, 1)
		-- little leaves of three, thrown down without rows
		local best = 9
		for ix = -1, 1 do
			for iy = -1, 1 do
				local cx, cy = x // 14 + ix, y // 14 + iy
				local h = math.sin(cx * 127.1 + cy * 311.7) * 43758.5
				local px, py = x - (cx + h % 1) * 14, y - (cy + h * 7.3 % 1) * 14
				local d, a = math.sqrt(px * px + py * py), math.atan2(py, px) + h % 6
				best = math.min(best, d / (0.5 + 0.5 * math.abs(math.cos(a * 1.5))))
			end
		end
		local leafy = math.clamp((6 - best) * 0.5, 0, 1)
		return 0.3 + leafy * 0.08, 0.5 + leafy * 0.1, 0.24 + leafy * 0.04, alpha * (0.34 + leafy * 0.2)
	end)
end
Scene.marks = marks

-- Trampled props are squashed where they stand, then pop back up.
local function trample(inst: BasePart, f: Folder)
	local rest: { { part: BasePart, cf: CFrame, size: Vector3 } } = {}
	local function apply()
		local floor = inst.Position.Y - inst.Size.Y / 2
		if inst:GetAttribute("Crushed") then
			table.clear(rest)
			for _, p in f:GetChildren() do
				if p:IsA("BasePart") then
					table.insert(rest, { part = p, cf = p.CFrame, size = p.Size })
					local h = (p.Position.Y - floor) * 0.3
					local out = p.Position - inst.Position
					local spot = V(p.Position.X + out.X * 0.35, floor + h, p.Position.Z + out.Z * 0.35)
					TweenService:Create(p, TweenInfo.new(0.16, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
						Size = V(p.Size.X * 1.14, p.Size.Y * 0.3, p.Size.Z * 1.06),
						CFrame = CFrame.new(spot) * p.CFrame.Rotation * rot(0, 0.12, 0),
					}):Play()
				end
			end
		else
			for _, r in rest do
				TweenService:Create(r.part, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Size = r.size, CFrame = r.cf })
					:Play()
			end
		end
	end
	inst:GetAttributeChangedSignal("Crushed"):Connect(apply)
	if inst:GetAttribute("Crushed") then
		apply()
	end
end

-- A prop between the camera and your machine turns to glass while it is there, and only then.
local dressOf: { [Instance]: Folder } = {}
local glass: { [Instance]: number } = {}
-- Trees at the edge of the clearing have no colliders, so they are looked up here: one that stands on the line from
-- you to the camera, or round the camera itself, goes almost clear.
local thinned: { [BasePart]: number } = {}
function Scene.seeTrees(from: Vector3, to: Vector3, dt: number)
	local way = to - from
	local long = math.max(1, way:Dot(way))
	for _, p in woods do
		local s = p.Size
		local mid = p.Position + p.CFrame.UpVector * s.Y * 0.12
		local on = math.clamp((mid - from):Dot(way) / long, 0, 1)
		local gap = (from + way * on - mid) * Vector3.new(1, 0.8, 1)
		local was = thinned[p] or 0
		local hides = gap.Magnitude < math.max(s.X, s.Z) * 0.5 + 3
		if hides or was > 0 then
			local now = math.clamp(was + (if hides then dt else -dt) * 7, 0, 0.92)
			if now ~= was then
				p.LocalTransparencyModifier = now
			end
			thinned[p] = if now > 0 then now else nil
		end
	end
end

function Scene.seeThrough(blocking: { [Instance]: boolean }, dt: number)
	for inst in blocking do
		if glass[inst] == nil and dressOf[inst] then
			glass[inst] = 0
		end
	end
	for inst, was in glass do
		local f = dressOf[inst]
		local now = math.clamp(was + (if blocking[inst] then dt else -dt) * 7, 0, 0.86)
		glass[inst] = if f and (now > 0 or blocking[inst]) then now else nil
		if f and now ~= was then
			for _, p in f:GetChildren() do
				if p:IsA("BasePart") then
					p.LocalTransparencyModifier = now
				end
			end
		end
	end
end

local function dressProp(inst: Instance, keep: Dress.Keep): Folder?
	if not inst:IsA("BasePart") then
		return nil
	end
	local kind = inst:GetAttribute("Kind") :: string
	local s = inst.Size
	local base = inst.CFrame * at(0, -s.Y / 2, 0)
	local f = Instance.new("Folder")
	f.Name = kind
	f.Parent = root
	keep(f)
	local seed = math.floor(math.abs(base.X * 7 + base.Z * 13)) % 1000
	Valley.prop(kind, base, s, seed, function(name: string, cf: CFrame, scale: number?, tint: Color3?, shadow: boolean?)
		return put(name, cf, f, scale, tint, shadow)
	end)
	if kind ~= "Gate" and kind ~= "Banner" then
		floorMark(f, base * at(0, 0.16, 0), s.X * 2 + 3, s.Z * 1.4 + 3, marks.under)
	end
	return f
end

local function dressFloor(inst: Instance, keep: Dress.Keep)
	if not inst:IsA("BasePart") then
		return
	end
	Dress.hide(inst)
	inst.CastShadow = false
	if inst.Position.Z > 4000 and inst.Position.X < 800 then
		return -- the garage and its square have a floor of their own
	end
	local f = Instance.new("Folder")
	f.Name = "FloorPaint"
	f.Parent = root
	keep(f)
	local c = at(inst.Position + V(0, inst.Size.Y / 2, 0))
	local seed = math.floor(math.abs(inst.Position.X)) + 5
	Valley.floor(function(name: string, cf: CFrame, scale: number?, tint: Color3?, shadow: boolean?)
		return put(name, c * cf, f, scale, tint, shadow)
	end, seed, 108)
	floorMark(f, c * at(0, 0.15, -6), 62, 62, marks.cog)
	local r = Random.new(seed)
	for i = 1, 14 do
		local w = r:NextNumber(20, 46)
		floorMark(
			f,
			c * at(r:NextNumber(-105, 105), 0.16 + i * 0.002, r:NextNumber(-105, 105)) * rot(0, r:NextNumber(-3, 3), 0),
			w,
			w,
			marks.clover
		)
	end
end

-- ---------------------------------------------------------------- public
Scene.moveBench = Bench.moveTo

local built = false
function Scene.setCenter(center: Vector3)
	if (center - Scene.Center).Magnitude > 1 then
		Scene.Center = center
		if built then -- while it is still going up it stands at the origin; Scene.start moves it then
			backdrop:PivotTo(at(center))
		end
	end
end

local stormGrit: ParticleEmitter?
local function weather()
	local map = workspace:FindFirstChild("Map")
	if not map then
		return
	end
	local function apply()
		local storm, rampage = map:GetAttribute("Storm") == true, map:GetAttribute("Rampage") == true
		TweenService:Create(atmosphere, TweenInfo.new(3), {
			Density = if storm then 0.3 elseif rampage then 0.3 else AIR.density,
			Color = if rampage then rgb(250, 232, 206) elseif storm then rgb(180, 204, 216) else AIR.color,
			Haze = if storm then 1.5 elseif rampage then 1.4 else AIR.haze,
		}):Play()
		TweenService:Create(correction, TweenInfo.new(3), {
			TintColor = if rampage then rgb(255, 247, 235) elseif storm then rgb(240, 244, 255) else AIR.tint,
		}):Play()
		if not stormGrit then
			stormGrit = emitter(anchor(at(Scene.Center + V(-110, 40, 0)), backdrop, V(4, 90, 280)), {
				Texture = SPARK,
				Rate = 0,
				EmissionDirection = Enum.NormalId.Right,
				Lifetime = NumberRange.new(2, 3.4),
				Speed = NumberRange.new(70, 110),
				Acceleration = V(0, -14, 0),
				Size = NumberSequence.new(0.7, 0.2),
				LightEmission = 0.8,
				Color = ColorSequence.new(rgb(236, 246, 255), rgb(190, 220, 240)),
			})
		end
		if stormGrit then
			stormGrit.Rate = if storm then 90 elseif rampage then 50 else 0
		end
	end
	map:GetAttributeChangedSignal("Storm"):Connect(apply)
	map:GetAttributeChangedSignal("Rampage"):Connect(apply)
	apply()
end

function Scene.start()
	setLight()
	Bench.start(root)
	task.spawn(paintSky)
	paintMarks()
	buildTemplates()
	buildBackdrop()
	built = true
	backdrop:PivotTo(at(Scene.Center))
	Dress.on("ScrapFloor", dressFloor)
	Dress.on("ScrapProp", function(inst, keep)
		Dress.hide(inst);
		(inst :: BasePart).CastShadow = false
		local f = dressProp(inst, keep)
		if f then
			dressOf[inst] = f
			f.Destroying:Once(function()
				dressOf[inst] = nil
			end)
			trample(inst :: BasePart, f)
		end
	end)
	local function place(name: string, cf: CFrame, into: Instance, scale: number?, tint: Color3?, shadow: boolean?)
		return put(name, cf, into, scale, tint, shadow)
	end
	Hangar.start(root, place)
	Lobby.start(root, place)
	weather()
	local clock = 0
	RunService.Heartbeat:Connect(function(dt)
		clock += dt
		local base = at(Scene.Center)
		for _, fn in movers do
			fn(clock, dt, base)
		end
	end)
	Scene.Ready = true
	Mesh.pace = 0.003
end

return Scene
