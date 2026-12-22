--!strict
-- The forge loft: a real workbench high above the festival. The Forge screen flies the camera here,
-- so weapons are built in the same light, sparks and dusk as the rest of the game.
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Crater = require(script.Parent.Crater)
local Palette = require(script.Parent.Palette)
local Shapes = require(script.Parent.Shapes)
local WeaponArt = require(script.Parent.WeaponArt)
local P = Palette.C

local CF, ANG, V2, V3 = CFrame.new, CFrame.Angles, Vector2.new, Vector3.new
local pi, sin, cos = math.pi, math.sin, math.cos
local CELL = 1.15

local Bench = {}
Bench.Cell = CELL
Bench.ready = false

local ORIGIN = V3(0, 33, 82)
local HANG = 3.75 -- height of the weapon's centre line above the bench top
local EYE = V3(0, 4.35, 15.4)
local LOOK = V3(0, 3.05, 0)
local FOV = 33

local T: { [string]: MeshPart? } = {}
local set: Folder
local dof: DepthOfFieldEffect
local ram: MeshPart? = nil
local coalLight: PointLight? = nil

local jobs: { [string]: () -> MeshPart? } = {}

jobs.table = function()
	local b = Mesh.new()
	local rng = Random.new(4)
	for i = 0, 4 do
		local z = -3.6 + i * 1.75
		local x = rng:NextNumber(-0.5, 0.5)
		local tone = P.Wood:Lerp(P.WoodDark, rng:NextNumber(0, 0.7))
		b:box(V3(27 + x, 0.62, 1.68), 0.09, CF(x, -0.31, z), tone)
	end
	-- iron lip and corner straps
	b:box(V3(28, 0.5, 0.3), 0.08, CF(0, -0.36, 4.35), P.Iron)
	for i = -4, 4 do
		Shapes.rivet(b, CF(i * 3, -0.36, 4.52) * ANG(pi / 2, 0, 0), 0.14, P.Brass)
	end
	for _, x in { -9.4, 9.4 } do
		b:box(V3(1.1, 0.1, 8.7), 0.04, CF(x, 0.03, 0), P.Iron)
		for _, z in { -3.4, -1, 1.4, 3.7 } do
			Shapes.rivet(b, CF(x, 0.08, z), 0.15, P.Brass)
		end
	end
	b:shade({ low = 0.7, high = 1.08, grain = 0.12 })
	return b:build({ smooth = 24, material = Enum.Material.Wood })
end

jobs.cradle = function() -- two iron forks that hold the haft
	local b = Mesh.new()
	b:box(V3(8.2, 0.34, 1.5), 0.12, CF(-0.2, 0.17, 0), P.IronDark)
	b:box(V3(7.4, 0.24, 1), 0.08, CF(-0.2, 0.44, 0), P.Iron)
	for _, x in { -3.3, 2.7 } do
		b:lathe({ V2(0.5, 0.5), V2(0.34, 0.7), V2(0.2, 1), V2(0.17, HANG - 1.1) }, 10, CF(x, 0, -0.75), P.Iron)
		b:lathe({ V2(0.28, 1.4), V2(0.3, 1.5), V2(0.28, 1.6) }, 10, CF(x, 0, -0.75), P.Brass)
	end
	for i = -3, 3 do
		Shapes.rivet(b, CF(i * 1.05 - 0.2, 0.56, 0.36), 0.1, P.Brass)
	end
	b:shade({ low = 0.75, high = 1.1 })
	return b:build({ smooth = 30, material = Enum.Material.Metal })
end

-- a slate behind the weapon with the smith's grid chalked on it: calm, cool and dark, so parts stand out
jobs.slate = function()
	local b = Mesh.new()
	local w, h = 8.5, 5.9
	b:box(V3(w, h, 0.2), 0.05, nil, Color3.fromRGB(34, 74, 78))
	for _, s in { -1, 1 } do
		b:box(V3(w + 0.8, 0.46, 0.46), 0.1, CF(0, s * (h / 2 + 0.1), 0.02), P.WoodDark)
		b:box(V3(0.46, h + 0.2, 0.44), 0.1, CF(s * (w / 2 + 0.1), 0, 0.02), P.WoodDark)
		for _, t in { -1, 1 } do
			b:box(V3(0.8, 0.8, 0.52), 0.12, CF(s * (w / 2 + 0.1), t * (h / 2 + 0.1), 0.04), P.Brass)
			Shapes.rivet(b, CF(s * (w / 2 + 0.1), t * (h / 2 + 0.1), 0.32) * ANG(pi / 2, 0, 0), 0.12, P.IronDark)
		end
	end
	b:shade({ low = 0.82, high = 1.05, grain = 0.06 })
	return b:build({ smooth = 24, material = Enum.Material.Slate })
end
jobs.chalk = function()
	local b = Mesh.new()
	local chalk = Color3.fromRGB(150, 214, 204)
	for x = -2, 3 do -- rows across the haft
		local y = (x - 0.5) * CELL
		for i = -9, 9 do
			b:box(V3(0.26, 0.022, 0.01), 0, CF(i * 0.383, y, 0.12), chalk)
		end
	end
	for c = -3, 3 do
		for i = -7, 7 do
			b:box(V3(0.022, 0.24, 0.01), 0, CF(c * CELL, i * 0.383, 0.12), chalk)
		end
	end
	return b:build({ smooth = 0, material = Enum.Material.SmoothPlastic })
end

jobs.brazier = function()
	local b = Mesh.new()
	b:lathe({
		V2(1.5, 0),
		V2(1.3, 0.25),
		V2(0.6, 0.5),
		V2(0.6, 0.9),
		V2(1.7, 1.5),
		V2(2.1, 2.3),
		V2(2.2, 2.35),
		V2(2.2, 2.6),
		V2(1.9, 2.6),
		V2(1.6, 2),
	}, 12, nil, { P.IronDark, P.Iron, P.Iron, P.Iron, P.IronDark, P.Iron, P.Brass, P.Brass, P.IronDark })
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		b:box(V3(0.24, 1.1, 0.2), 0.05, CF(cos(a) * 1.92, 1.9, sin(a) * 1.92) * ANG(0, -a, 0) * ANG(0, 0, -0.5), P.Iron)
	end
	b:shade({ low = 0.75, high = 1.1 })
	return b:build({ smooth = 30, material = Enum.Material.Metal })
end
jobs.embers = function()
	local b = Mesh.new()
	local rng = Random.new(3)
	for i = 1, 22 do
		local a, r = rng:NextNumber(0, 2 * pi), math.sqrt(rng:NextNumber()) * 1.5
		b:blob(
			Vector3.one * rng:NextNumber(0.35, 0.62),
			1,
			CF(cos(a) * r, 2.35 + rng:NextNumber(0, 0.45) - r * 0.12, sin(a) * r),
			if i % 3 == 0 then P.Molten elseif i % 3 == 1 then P.Ember else Color3.fromRGB(196, 52, 16),
			Mesh.rough(0.3, 2, i)
		)
	end
	return b:build({ smooth = 10, material = Enum.Material.Neon })
end

jobs.tools = function() -- tongs, mallet, chisel roll and a mug, strewn on the bench
	local b = Mesh.new()
	-- tongs
	for s = -1, 1, 2 do
		b:tube(
			Mesh.curve({
				V3(-8.6, 0.18, 2.2 + s * 0.45),
				V3(-6.8, 0.2, 2.5 + s * 0.12),
				V3(-6.2, 0.2, 2.6 - s * 0.3),
				V3(-5.3, 0.2, 2.8 - s * 0.1),
			}, 4),
			0.1,
			6,
			P.IronPale
		)
	end
	-- mallet
	b:lathe(
		{ V2(0.17, 0), V2(0.2, 1.4), V2(0.15, 2.8) },
		8,
		CF(6.1, 0.35, 2.9) * ANG(0, 0.35, 0) * ANG(0, 0, pi / 2) * CF(0, -1.4, 0),
		P.Leather
	)
	b:box(V3(0.95, 0.8, 1.7), 0.16, CF(7.4, 0.42, 2.42) * ANG(0, 0.35, 0), P.Brass)
	-- quench bucket
	b:lathe({ V2(1.15, 0), V2(1.35, 1.9), V2(1.2, 1.9), V2(1.1, 1.5), V2(0, 1.5) }, 16, CF(9.6, 0, -0.6), {
		P.WoodDark,
		P.Brass,
		P.TealDark,
		P.Teal,
	})
	b:lathe({ V2(1.22, 0.45), V2(1.3, 0.5), V2(1.33, 0.75), V2(1.25, 0.8) }, 16, CF(9.6, 0, -0.6), P.IronPale)
	b:lathe({ V2(1.3, 1.35), V2(1.38, 1.4), V2(1.4, 1.65), V2(1.33, 1.7) }, 16, CF(9.6, 0, -0.6), P.IronPale)
	-- chalk mug
	b:lathe({ V2(0.5, 0), V2(0.52, 1), V2(0.42, 1), V2(0.4, 0.7), V2(0, 0.7) }, 12, CF(6.9, 0, -1.6), P.Teal)
	for i = 0, 3 do
		b:lathe(
			{ V2(0.09, 0), V2(0.09, 1.9), V2(0, 2.05) },
			6,
			CF(6.9 + cos(i * 1.7) * 0.18, 0.3, -1.6 + sin(i * 1.7) * 0.18)
				* ANG(sin(i * 2) * 0.25, 0, cos(i * 2) * 0.25),
			if i % 2 == 0 then P.Bone else P.Coral
		)
	end
	b:shade({ low = 0.8, high = 1.1 })
	return b:build({ smooth = 30, material = Enum.Material.SmoothPlastic })
end

jobs.rail = function() -- overhead rail with hanging tools framing the top corners
	local b = Mesh.new()
	b:tube({ V3(-15, 0, 0), V3(15, 0, 0) }, 0.2, 8, P.Iron)
	for _, x in { -12.2, 12.2 } do
		b:box(V3(0.9, 14, 0.9), 0.14, CF(x, -5.2, -0.6), P.WoodDark)
		b:box(V3(1.2, 0.5, 1.2), 0.1, CF(x, 0, -0.6), P.Iron)
		b:box(V3(1.2, 0.5, 1.2), 0.1, CF(x, -4.6, -0.6), P.Iron)
	end
	local function hung(x: number, len: number, head: Vector3, color: Color3)
		b:tube({ V3(x, 0.1, 0.1), V3(x, -0.6, 0.1) }, 0.06, 5, P.IronPale)
		b:lathe({ V2(0.13, 0), V2(0.17, len * 0.6), V2(0.12, len) }, 8, CF(x, -0.6 - len, 0.1), P.Leather)
		b:box(head, 0.12, CF(x, -0.6 - len, 0.1), color)
	end
	hung(-10.4, 2.6, V3(1.2, 0.7, 0.7), P.IronPale)
	hung(-8.9, 2, V3(0.8, 1, 0.4), P.Brass)
	hung(9, 2.2, V3(1, 0.6, 0.6), P.Brass)
	hung(10.6, 2.7, V3(0.9, 1.1, 0.35), P.IronPale)
	b:shade({ low = 0.75, high = 1.1 })
	return b:build({ smooth = 30, material = Enum.Material.Metal })
end

jobs.ring = function() -- an open socket
	local b = Mesh.new()
	local pts = {}
	for i = 0, 24 do
		local a = i / 24 * 2 * pi
		pts[i + 1] = V3(cos(a) * 0.4, sin(a) * 0.4, 0)
	end
	b:tube(pts, 0.045, 6, Color3.new(1, 1, 1))
	return b:build({ smooth = 60, material = Enum.Material.Neon })
end

function Bench.load()
	for name, m in Mesh.all(jobs) do
		T[name] = m
	end
	Bench.ready = true
end

local function put(name: string, cf: CFrame, scale: number?): MeshPart?
	local t: MeshPart? = T[name] or Crater.template(name)
	if not t then
		return nil
	end
	local p = Mesh.place(t, CF(ORIGIN) * cf, set, scale)
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	return p
end

local function light(at: Vector3, color: Color3, range: number, power: number, shadows: boolean?): PointLight
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = Vector3.one * 0.2
	p.Position = ORIGIN + at
	p.Parent = set
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = power
	l.Shadows = shadows == true
	l.Parent = p
	return l
end

local function emitter(at: Vector3, size: Vector3, o: { [string]: any }): ParticleEmitter
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = size
	p.Position = ORIGIN + at
	p.Parent = set
	local e = Instance.new("ParticleEmitter")
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	for k, v in o do
		(e :: any)[k] = v
	end
	e.Parent = p
	return e
end

local sparks: ParticleEmitter
local steam: ParticleEmitter

local function raise()
	set = Instance.new("Folder")
	set.Name = "ForgeLoft"
	put("table", CF())
	put("cradle", CF(0, 0, 0))
	put("slate", CF(0, HANG, -1.7))
	local grid = put("chalk", CF(0, HANG, -1.7))
	if grid then
		grid.Transparency = 0.62
		grid.CastShadow = false
	end
	put("brazier", CF(-9.3, 0, -1.2))
	local coals = put("embers", CF(-9.3, 0, -1.2))
	put("tools", CF())
	put("rail", CF(0, 9.2, -2.4))
	local ln = put("lantern", CF(-6.9, 9, -2.2), 0.8)
	local gl = put("lanternGlow", CF(-6.9, 9, -2.2), 0.8)
	if gl then
		gl.Color = Color3.fromRGB(120, 255, 214)
	end
	local _ = ln
	light(V3(-5, 7.5, 7), Color3.fromRGB(255, 214, 170), 22, 1.5)
	light(V3(7, 6, -4), Color3.fromRGB(90, 226, 214), 18, 2.2)
	coalLight = light(V3(-8, 3.6, 0), Color3.fromRGB(255, 122, 40), 13, 2)
	sparks = emitter(V3(0, HANG, 0.6), V3(6, 0.4, 0.6), {
		Color = ColorSequence.new(P.White, P.Ember),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.34), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(0.4, 1.1),
		Speed = NumberRange.new(6, 22),
		Acceleration = V3(0, -34, 0),
		SpreadAngle = Vector2.new(80, 80),
		Rate = 0,
		EmissionDirection = Enum.NormalId.Top,
	})
	steam = emitter(V3(0, HANG - 0.4, 0.4), V3(6, 0.4, 0.6), {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		LightEmission = 0,
		LightInfluence = 0.3,
		Color = ColorSequence.new(Color3.fromRGB(190, 176, 170), Color3.fromRGB(120, 104, 112)),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(1, 1) }),
		Size = NumberSequence.new(0.8, 3),
		Lifetime = NumberRange.new(0.8, 1.5),
		Speed = NumberRange.new(3, 7),
		Rate = 0,
		EmissionDirection = Enum.NormalId.Top,
	})
	emitter(V3(-9.3, 3, -1.2), V3(2, 0.2, 2), {
		Color = ColorSequence.new(P.Molten, P.Ember),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.16), NumberSequenceKeypoint.new(1, 0) }),
		Lifetime = NumberRange.new(1, 2.4),
		Speed = NumberRange.new(1.5, 4),
		Rate = 14,
		EmissionDirection = Enum.NormalId.Top,
		SpreadAngle = Vector2.new(24, 24),
	})
	dof = Instance.new("DepthOfFieldEffect")
	dof.FocusDistance = 15
	dof.InFocusRadius = 11
	dof.FarIntensity = 0.55
	dof.NearIntensity = 0
	dof.Enabled = false
	dof.Parent = Lighting
	RunService.RenderStepped:Connect(function()
		if set.Parent then
			local t = os.clock()
			if coalLight then
				coalLight.Brightness = 1.9 + sin(t * 7) * 0.25 + sin(t * 17) * 0.15
			end
			if coals then
				coals.Color = Color3.new(1, 1, 1):Lerp(Color3.fromRGB(200, 170, 160), 0.5 + 0.5 * sin(t * 2.6))
			end
		end
	end)
end

---------------------------------------------------------------------------------------------------- weapon

export type Piece = { p: string, x: number, y: number, model: Model, base: { [BasePart]: CFrame } }
local pieces: { [string]: Piece } = {}
local rings: { [string]: MeshPart } = {}
local ghost: Model? = nil
local ghostBase: { [BasePart]: CFrame } = {}
local ghostId = ""
local look: any = {}
local sway = 0
local mouse = V2(0, 0)
local lift: { [string]: { t: number, dur: number } } = {}
local offset = V3(0, 0, 0)

-- Weapon space: the haft lies along +X on the bench, rocket side up.
local function frame(): CFrame
	return CF(ORIGIN + V3(0, HANG, 0) + offset) * ANG(0, sway, 0) * ANG(0, 0, -pi / 2) * CF(0, -2.5 * CELL, 0)
end
local function cellCF(x: number, y: number): CFrame
	return frame() * CF(x * CELL, y * CELL, 0)
end
function Bench.cellPosition(x: number, y: number): Vector3
	return cellCF(x, y).Position
end

local function capture(m: Model): { [BasePart]: CFrame }
	local base = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanQuery = false
			d.CanCollide = false
			base[d] = d.CFrame
		end
	end
	return base
end

local function k(x: number, y: number): string
	return x .. "," .. y
end

function Bench.setLook(l: any)
	look = l or {}
end

-- Makes the bench show exactly these parts. New ones slam in; missing ones pop off.
function Bench.show(parts: { any }, quiet: boolean?)
	local want: { [string]: any } = {}
	for _, pl in parts do
		want[k(pl.x, pl.y)] = pl
	end
	for id, pc in pieces do
		local w = want[id]
		if not w or w.p ~= pc.p or quiet then
			pc.model:Destroy()
			pieces[id] = nil
		end
	end
	for id, w in want do
		if not pieces[id] then
			local m = WeaponArt.part(w.p, look)
			local base = capture(m)
			m.Parent = set
			pieces[id] = { p = w.p, x = w.x, y = w.y, model = m, base = base }
			if not quiet then
				lift[id] = { t = os.clock(), dur = 0.13 }
			end
		end
	end
end

function Bench.sockets(list: { { x: number, y: number } }, guide: { x: number, y: number }?)
	local want: { [string]: boolean } = {}
	local function add(x: number, y: number, hot: boolean)
		local id = k(x, y)
		want[id] = true
		local r: MeshPart? = rings[id]
		if not r then
			local t = T.ring :: MeshPart?
			if not t then
				return
			end
			local n = Mesh.place(t, cellCF(x, y), set)
			n:SetAttribute("X", x)
			n:SetAttribute("Y", y)
			n.CastShadow = false
			rings[id] = n
			r = n
		end
		(r :: MeshPart):SetAttribute("Hot", hot)
	end
	for _, s in list do
		add(s.x, s.y, false)
	end
	if guide then
		add(guide.x, guide.y, true)
	end
	for id, r in rings do
		if not want[id] then
			r:Destroy()
			rings[id] = nil
		end
	end
end

-- The part under the cursor before it is set.
function Bench.hover(id: string?, x: number?, y: number?, bad: boolean?)
	if ghost and (not id or id ~= ghostId) then
		ghost:Destroy()
		ghost = nil
	end
	if not id or not x or not y then
		return
	end
	if not ghost then
		local m = WeaponArt.part(id, look)
		ghostBase = capture(m)
		ghostId = id
		m.Parent = set
		ghost = m
	end
	local cf = cellCF(x, y) * CF(0, 0, 0.5)
	for part, base in ghostBase do
		part.CFrame = cf * base
		part.Transparency = 0.35
		part.Material = Enum.Material.SmoothPlastic
		part.Color = if bad then P.Red else Color3.fromRGB(255, 214, 140)
	end
end

function Bench.spark(x: number, y: number, count: number)
	local p = sparks.Parent :: BasePart
	p.Size = V3(0.6, 0.6, 0.4)
	p.Position = Bench.cellPosition(x, y) + V3(0, 0, 0.6)
	sparks:Emit(count)
end

function Bench.point(at: Vector2) -- cursor, -1..1 from the middle of the screen
	mouse = at
end

local link: RBXScriptConnection? = nil
local camCF = CFrame.identity
local camFrom = CFrame.identity
local camT0 = 0

local function step(dt: number)
	local cam = Workspace.CurrentCamera
	local t = os.clock()
	sway += ((mouse.X * 0.22 + sin(t * 0.7) * 0.05) - sway) * math.min(1, dt * 5)
	offset = offset:Lerp(V3(0, sin(t * 1.3) * 0.05, 0), math.min(1, dt * 6))
	local f = frame()
	for id, pc in pieces do
		local up = 0
		local l = lift[id]
		if l then
			local a = (t - l.t) / l.dur
			if a >= 1 then
				lift[id] = nil
			else
				up = (1 - a * a) * 2.6
			end
		end
		local cf = f * CF(pc.x * CELL, pc.y * CELL, 0) * CF(0, 0, up)
		for part, base in pc.base do
			part.CFrame = cf * base
		end
	end
	for _, r in rings do
		local x, y = r:GetAttribute("X") :: number, r:GetAttribute("Y") :: number
		local hot = r:GetAttribute("Hot") == true
		r.CFrame = f
			* CF(x * CELL, y * CELL, 0)
			* ANG(0, 0, t * (if hot then 1.4 else 0.3))
			* CF(r:GetAttribute("Offset") :: any)
		if hot then
			local a = 0.5 + 0.5 * sin(t * 6)
			r.Color = P.Ember:Lerp(P.White, a)
			r.Transparency = 0
		else
			r.Color = Color3.fromRGB(120, 226, 206)
			r.Transparency = 0.55
		end
	end
	local home = CFrame.lookAt(
		ORIGIN + EYE + V3(mouse.X * 0.7, -mouse.Y * 0.35 + sin(t * 0.5) * 0.06, 0),
		ORIGIN + LOOK + V3(mouse.X * 0.15, 0, 0)
	)
	local a = math.clamp((t - camT0) / 0.55, 0, 1)
	a = 1 - (1 - a) ^ 3
	camCF = camFrom:Lerp(home, a)
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = camCF
		cam.Focus = CF(ORIGIN)
	end
end

function Bench.enter()
	if not set then
		raise()
	end
	set.Parent = Workspace
	dof.Enabled = true
	local cam = Workspace.CurrentCamera
	if cam then
		camFrom = CFrame.lookAt(ORIGIN + V3(3, 9, 24), ORIGIN + V3(0, 2, 0))
		camT0 = os.clock()
	end
	mouse = V2(0, 0)
	Motion.setFov(FOV, 0.5)
	if not link then
		RunService:BindToRenderStep("ForgeBench", Enum.RenderPriority.Camera.Value + 1, step)
		link = RunService.Heartbeat:Connect(function() end)
	end
end

function Bench.leave()
	if link then
		link:Disconnect()
		link = nil
		RunService:UnbindFromRenderStep("ForgeBench")
	end
	Bench.hover(nil)
	if set then
		set.Parent = nil
		dof.Enabled = false
	end
	local cam = Workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Custom
		Motion.setFov(70, 0.35)
	end
end

-- Three falls of the ram, the last one white-hot, then the quench.
function Bench.strike(onBlow: (number) -> ())
	Bench.sockets({}, nil)
	Bench.hover(nil)
	local t = Crater.template("hammer")
	if not ram and t then
		ram = Mesh.place(t, CF(ORIGIN + V3(0, 30, 0)), set, 0.16)
	end
	local r = ram
	if r then
		r.Parent = set
		r.CanCollide = false
	end
	local off = if r then CF(((r:GetAttribute("Offset") :: any) or Vector3.zero) * 0.16) else CF()
	local originals: { [BasePart]: Color3 } = {}
	for _, pc in pieces do
		for part in pc.base do
			originals[part] = part.Color
		end
	end
	local function setHeat(h: number)
		for part, c in originals do
			part.Color = c:Lerp(if h > 0.7 then P.White else P.Molten, h * 0.85)
			if part.Material ~= Enum.Material.Neon or part:GetAttribute("Heated") then
				part:SetAttribute("Heated", true)
				part.Material = if h > 0.45 then Enum.Material.Neon else Enum.Material.Metal
			end
		end
	end
	local high, low = HANG + 9, HANG + 1
	for i = 1, 3 do
		local t0 = os.clock()
		local rise = if i == 1 then 0.22 else 0.2
		while os.clock() - t0 < rise do
			local a = (os.clock() - t0) / rise
			if r then
				r.CFrame = CF(
					ORIGIN
						+ V3(0, (if i == 1 then high + 6 else low) + (high - (if i == 1 then high + 6 else low)) * a, 0)
				) * off
			end
			task.wait()
		end
		t0 = os.clock()
		while os.clock() - t0 < 0.1 do
			local a = (os.clock() - t0) / 0.1
			if r then
				r.CFrame = CF(ORIGIN + V3(0, high + (low - high) * a * a, 0)) * off
			end
			task.wait()
		end
		if r then
			r.CFrame = CF(ORIGIN + V3(0, low, 0)) * off
		end
		offset = V3(0, -0.45, 0)
		setHeat(i / 3)
		local p = sparks.Parent :: BasePart
		p.Size = V3(6, 0.4, 0.6)
		p.Position = ORIGIN + V3(0, HANG + 0.3, 0.8)
		sparks:Emit(40 + i * 30)
		Motion.shake(0.25 + i * 0.12)
		onBlow(i)
		task.wait(0.07)
	end
	local t0 = os.clock()
	while os.clock() - t0 < 0.25 do
		local a = (os.clock() - t0) / 0.25
		if r then
			r.CFrame = CF(ORIGIN + V3(0, low + (high + 8 - low) * a * a, 0)) * off
		end
		task.wait()
	end
	if r then
		r.Parent = nil
	end
	Sfx.play("snuff")
	steam:Emit(16)
	t0 = os.clock()
	while os.clock() - t0 < 0.5 do
		setHeat(1 - (os.clock() - t0) / 0.5)
		task.wait()
	end
	for part, c in originals do
		if part.Parent then
			part.Color = c
			if part:GetAttribute("Heated") then
				part.Material = Enum.Material.Metal
			end
		end
	end
end

return Bench
