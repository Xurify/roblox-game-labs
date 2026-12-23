--!strict
-- Game feel: weapon poses with wind-up and follow-through, trails, impacts, the rocket launch,
-- telegraphs, shock rings, damage numbers and the slow beat on a big blow.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local Creatures = require(script.Parent.Art.Creatures)
local Crater = require(script.Parent.Art.Crater)
local Palette = require(script.Parent.Art.Palette)
local Hud = require(script.Parent.Hud)
local Motion = require(script.Parent.Kit.Motion)
local Paint = require(script.Parent.Kit.Paint)
local Sfx = require(script.Parent.Kit.Sfx)
local Net = require(script.Parent.Net)

local P = Palette.C
local V2, V3, CF, ANG = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi

local Fx = {}
local lp = Players.LocalPlayer
local rng = Random.new()
local folder = Instance.new("Folder")
folder.Name = "ClientFx"
folder.Parent = Workspace

---------------------------------------------------------------------------------------------------- weapon poses
-- pose(x, y, z, tilt, roll, yaw, face): tilt 0 = upright, 90 = tip forward, -90 = tip straight back.
-- The weapon's +X edge (the striking face) looks forward when face = 90.
local function pose(x: number, y: number, z: number, tilt: number, roll: number?, yaw: number?, face: number?): CFrame
	return CF(x, y, z)
		* ANG(0, rad(yaw or 0), 0)
		* ANG(0, 0, rad(roll or 0))
		* ANG(rad(-tilt), 0, 0)
		* ANG(0, rad(face or 90), 0)
end
-- Carried over the right shoulder, so the head of the weapon always shows above the smith from behind.
local REST = pose(1.0, 0.15, -0.75, -34, -20)
local FLY = pose(0.5, 1.1, 0.2, -62, -8)
local SLAM = pose(0.2, -0.7, -1.7, 116)

type Key = { t: number, cf: CFrame, ease: string?, twist: number?, trail: boolean? }
type Act = {
	motor: Motor6D,
	waist: Motor6D?,
	waistRest: CFrame,
	keys: { Key },
	from: CFrame,
	fromTwist: number,
	twist: number,
	at: number,
	i: number,
	freeze: number,
	mine: boolean,
	trail: Trail?,
	hold: boolean,
	shake: number,
}
local acts: { [Motor6D]: Act } = {}
local slow = 1

local EASE: { [string]: (number) -> number } = {
	linear = function(t)
		return t
	end,
	out = function(t)
		return 1 - (1 - t) ^ 3
	end,
	["in"] = function(t)
		return t * t
	end,
	back = function(t)
		local u = t - 1
		return 1 + 2.4 * u ^ 3 + 1.4 * u ^ 2
	end,
}

local function gripOf(m: Instance?): Motor6D?
	local root = m and m:FindFirstChild("HumanoidRootPart")
	local g = root and root:FindFirstChild("WeaponGrip")
	return if g and g:IsA("Motor6D") then g else nil
end

local TRAIL: { [string]: Color3 } = {
	voidforged = P.Violet,
	starforged = P.White,
	volcanic = P.Ember,
	overclocked = P.Teal,
}
local trails: { [Instance]: Trail } = setmetatable({}, { __mode = "k" }) :: any
local function trailOf(m: Instance): Trail?
	local weapon = m:FindFirstChild("Weapon")
	if not (weapon and weapon:IsA("Model")) then
		return nil
	end
	local old = trails[weapon]
	if old and old.Parent then
		return old
	end
	local grip = weapon.PrimaryPart
	if not grip then
		return nil
	end
	local top, side = 1, 0
	for _, p in weapon:GetChildren() do
		if p:IsA("BasePart") and not p:IsA("MeshPart") then
			local at = grip.CFrame:PointToObjectSpace(p.Position)
			if at.Y > top and at.Y < 9 then
				top, side = at.Y, at.X
			end
		end
	end
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position = V3(side + 0.5, top + 0.7, 0)
	b.Position = V3(side * 0.6, top - 1.3, 0)
	a.Parent, b.Parent = grip, grip
	local t = Instance.new("Trail")
	t.Attachment0, t.Attachment1 = a, b
	t.Lifetime = 0.2
	t.LightEmission = 0.9
	t.LightInfluence = 0
	t.FaceCamera = false
	t.MinLength = 0.05
	local c = TRAIL[tostring(weapon:GetAttribute("Mutation"))] or P.Ember
	t.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, P.White),
		ColorSequenceKeypoint.new(0.25, c:Lerp(P.Molten, 0.4)),
		ColorSequenceKeypoint.new(1, c),
	})
	t.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.35),
		NumberSequenceKeypoint.new(0.35, 0.72),
		NumberSequenceKeypoint.new(1, 1),
	})
	t.WidthScale = NumberSequence.new(1, 0.15)
	t.Enabled = false
	t.Parent = grip
	-- a hot cutting edge riding the outside of the soft sweep
	local mid = Instance.new("Attachment")
	mid.Position = a.Position:Lerp(b.Position, 0.2)
	mid.Parent = grip
	local edge = t:Clone()
	edge.Name = "Edge"
	edge.Attachment0, edge.Attachment1 = a, mid
	edge.Lifetime = 0.26
	edge.LightEmission = 1
	edge.Color = ColorSequence.new(P.White, c:Lerp(P.Molten, 0.5))
	edge.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	edge.Parent = grip
	t:GetPropertyChangedSignal("Enabled"):Connect(function()
		edge.Enabled = t.Enabled
	end)
	trails[weapon] = t
	return t
end

local function act(m: Instance?, keys: { Key }, hold: boolean?): Act?
	local motor = gripOf(m)
	if not motor or not m then
		return nil
	end
	local prev = acts[motor]
	local waist: Motor6D? = nil
	local torso = m:FindFirstChild("UpperTorso")
	local w = torso and torso:FindFirstChild("Waist")
	if w and w:IsA("Motor6D") then
		waist = w
	end
	local a: Act = {
		motor = motor,
		waist = waist,
		waistRest = if prev then prev.waistRest elseif waist then waist.C0 else CFrame.identity,
		keys = keys,
		from = motor.C0,
		fromTwist = if prev then prev.twist else 0,
		twist = if prev then prev.twist else 0,
		at = 0,
		i = 1,
		freeze = 0,
		mine = m == lp.Character,
		trail = trailOf(m),
		hold = hold == true,
		shake = 0,
	}
	acts[motor] = a
	return a
end

local HIDE_CF = CF(0, -5000, 0)
local stepPools: (dt: number) -> ()

local function stepActs(dt: number)
	stepPools(dt)
	for motor, a in acts do
		if not motor.Parent then
			acts[motor] = nil
			continue
		end
		if a.freeze > 0 then
			a.freeze -= dt
			continue
		end
		a.at += dt * slow
		local key = a.keys[a.i]
		while key and a.at >= key.t do
			a.at -= key.t
			a.from = key.cf
			a.fromTwist = key.twist or 0
			a.i += 1
			key = a.keys[a.i]
		end
		if not key then
			local last = a.keys[#a.keys]
			if a.hold then
				a.i = #a.keys
				a.at = 0
				local j = a.shake * 0.09
				motor.C0 = last.cf * CF(rng:NextNumber(-j, j), rng:NextNumber(-j, j), rng:NextNumber(-j, j))
				a.keys = { { t = 1e9, cf = last.cf, twist = last.twist, ease = "hold" } }
				a.i = 1
				a.from = last.cf
				a.fromTwist = last.twist or 0
			else
				motor.C0 = last.cf
				a.twist = 0
				if a.trail then
					a.trail.Enabled = false
				end
				if a.waist then
					a.waist.C0 = a.waistRest
				end
				acts[motor] = nil
			end
			continue
		end
		if key.ease == "hold" then
			local j = a.shake * 0.08
			motor.C0 = key.cf * CF(rng:NextNumber(-j, j), rng:NextNumber(-j, j), rng:NextNumber(-j, j))
		else
			local k = EASE[key.ease or "out"](math.clamp(a.at / key.t, 0, 1))
			motor.C0 = a.from:Lerp(key.cf, k)
			a.twist = a.fromTwist + ((key.twist or 0) - a.fromTwist) * k
		end
		if a.trail then
			a.trail.Enabled = key.trail == true
		end
		if a.waist then
			a.waist.C0 = a.waistRest * ANG(-math.abs(a.twist) * 0.004, rad(a.twist), 0)
		end
	end
end

local swings: { [Instance]: number } = setmetatable({}, { __mode = "k" }) :: any
function Fx.swing(m: Instance?, windUp: number)
	if not m then
		return
	end
	local n = (swings[m] or 0) + 1
	swings[m] = n
	local wind = math.max(windUp, 0.07)
	if n % 3 == 2 then -- a flat sweep, right to left
		act(m, {
			{ t = wind, cf = pose(1.2, 0.2, -0.3, 90, 0, -112, 180), twist = -38 },
			{ t = 0.05, cf = pose(0.7, 0.1, -1.4, 90, 0, -20, 180), ease = "linear", twist = 4, trail = true },
			{ t = 0.06, cf = pose(-0.5, 0, -1.3, 90, 0, 72, 180), ease = "linear", twist = 40, trail = true },
			{ t = 0.09, cf = pose(-0.7, 0, -1.1, 90, 0, 88, 180), twist = 44 },
			{ t = 0.22, cf = REST, ease = "back" },
		})
	else -- overhead smash
		local lean = if n % 3 == 0 then 24 else -8
		act(m, {
			{ t = wind, cf = pose(0.6, 1.3, 0.1, -58, lean), twist = -18 },
			{ t = 0.045, cf = pose(0.4, 0.8, -1.3, 34, lean * 0.4), ease = "linear", twist = 0, trail = true },
			{ t = 0.05, cf = SLAM, ease = "linear", twist = 16, trail = true },
			{ t = 0.1, cf = pose(0.2, -0.75, -1.65, 121), twist = 16 },
			{ t = 0.24, cf = REST, ease = "back" },
		})
	end
end

local function rootOf(m: any): BasePart?
	if typeof(m) ~= "Instance" then
		return nil
	end
	local r = (m :: Instance):FindFirstChild("HumanoidRootPart")
	return if r and r:IsA("BasePart") then r else nil
end

-- a weapon lifted against you breathes in; Creatures paints the body that lifts it
local warnedAt = 0
local function raised(m: Instance?)
	local r, me = rootOf(m), rootOf(lp.Character)
	if r and me and (r.Position - me.Position).Magnitude < 16 and os.clock() - warnedAt > 1.1 then
		warnedAt = os.clock()
		Sfx.play("warn", { at = r.Position, vol = 0.5, pitch = rng:NextNumber(1.35, 1.7) })
	end
end

function Fx.whirl(m: Instance?, windUp: number)
	local keys: { Key } = { { t = windUp, cf = pose(1.2, 0.3, -0.3, 80, 0, -100, 180), twist = -30 } }
	for i = 0, 8 do
		table.insert(keys, {
			t = 0.055,
			cf = ANG(0, rad(i * 80), 0) * pose(0.4, 0.1, -1.3, 86, 0, -20, 180),
			ease = "linear",
			trail = true,
		})
	end
	table.insert(keys, { t = 0.2, cf = REST, ease = "back" })
	act(m, keys)
end

-- Hit-stop: freeze the local swing for a few frames so contact reads as weight.
function Fx.hitStop(secs: number)
	for _, a in acts do
		if a.mine then
			a.freeze = math.max(a.freeze, secs)
		end
	end
end

---------------------------------------------------------------------------------------------------- slow beat

local grade = Instance.new("ColorCorrectionEffect")
grade.Name = "BlowGrade"
grade.Enabled = false
local beatToken = 0
function Fx.beat(secs: number, depth: number)
	beatToken += 1
	local my = beatToken
	slow = depth
	Creatures.slow = depth
	grade.Enabled = true
	grade.TintColor = P.White
	grade.Brightness = 0.16
	grade.Contrast = 0.22
	grade.Saturation = -0.3
	Motion.tween(grade, secs * 1.6, { Brightness = 0, Contrast = 0, Saturation = 0, TintColor = Color3.new(1, 1, 1) })
	Motion.setFov(56, 0.09)
	task.delay(secs, function()
		if beatToken == my then
			slow = 1
			Creatures.slow = 1
			Motion.setFov(70, 0.35)
		end
	end)
	task.delay(secs * 1.7, function()
		if beatToken == my then
			grade.Enabled = false
		end
	end)
end

---------------------------------------------------------------------------------------------------- world text (pooled)

local FACE: Font = Palette.Display
local MAX_FLOATS = 24
type FloatItem = {
	anchor: Attachment,
	bb: BillboardGui,
	label: TextLabel,
	stroke: UIStroke,
	scale: UIScale,
	t: number,
	life: number,
	from: Vector3,
	drift: Vector3,
	active: boolean,
}
local floatPool: { FloatItem } = {}
local activeFloats: { FloatItem } = {}

local function newFloat(): FloatItem
	local anchor = Instance.new("Attachment")
	anchor.WorldPosition = V3(0, -5000, 0)
	anchor.Parent = Workspace.Terrain
	local bb = Instance.new("BillboardGui")
	bb.Size = UDim2.fromOffset(320, 90)
	bb.AlwaysOnTop = true
	bb.LightInfluence = 0
	bb.Adornee = anchor
	bb.ResetOnSpawn = false
	bb.Enabled = false
	bb.Parent = lp:FindFirstChildOfClass("PlayerGui")
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = FACE
	t.Parent = bb
	local s = Instance.new("UIStroke")
	s.Color = Color3.fromRGB(44, 20, 30)
	s.LineJoinMode = Enum.LineJoinMode.Round
	s.Parent = t
	local k = Instance.new("UIScale")
	k.Scale = 1
	k.Parent = t
	return {
		anchor = anchor,
		bb = bb,
		label = t,
		stroke = s,
		scale = k,
		t = 0,
		life = 0.8,
		from = Vector3.zero,
		drift = Vector3.zero,
		active = false,
	}
end

local function acquireFloat(): FloatItem
	local n = #floatPool
	if n > 0 then
		local item = floatPool[n]
		floatPool[n] = nil
		return item
	end
	if #activeFloats >= MAX_FLOATS then
		local oldest = table.remove(activeFloats, 1) :: FloatItem
		oldest.active = false
		return oldest
	end
	return newFloat()
end

function Fx.float(pos: Vector3, text: string, color: Color3, size: number, life: number?)
	local l = life or 0.8
	local item = acquireFloat()
	if not item.bb.Parent then
		item.bb.Parent = lp:FindFirstChildOfClass("PlayerGui")
	end
	item.anchor.WorldPosition = pos
	item.label.Text = text
	item.label.TextColor3 = color
	item.label.TextSize = size
	item.label.Rotation = rng:NextNumber(-9, 9)
	item.label.TextTransparency = 0
	item.stroke.Thickness = math.max(2, size / 11)
	item.stroke.Transparency = 0
	item.scale.Scale = 1.7
	item.bb.Enabled = true
	item.t = 0
	item.life = l
	item.from = pos
	item.drift = V3(rng:NextNumber(-1.6, 1.6), 3.4, rng:NextNumber(-1.6, 1.6))
	item.active = true
	table.insert(activeFloats, item)
end

---------------------------------------------------------------------------------------------------- ground marks (pooled)

local art: { [string]: Content? } = {}
local function paintMarks()
	local N = 256
	local function polar(x: number, y: number): (number, number)
		local dx, dy = (x - N / 2) / (N / 2), (y - N / 2) / (N / 2)
		return math.sqrt(dx * dx + dy * dy), math.atan2(dy, dx)
	end
	local function band(r: number, at: number, w: number): number
		return math.clamp(1 - math.abs(r - at) / w, 0, 1)
	end
	art.ring = Paint.image(N, N, function(x, y)
		local r, a = polar(x, y)
		local n = Paint.fbm(cos(a) * 3 + 9, sin(a) * 3 + 9, 3)
		local v = band(r, 0.86, 0.1) ^ 1.5 + band(r, 0.7, 0.26) ^ 2 * 0.5 * n
		return 1, 1, 1, v
	end)
	art.rim = Paint.image(N, N, function(x, y)
		local r, a = polar(x, y)
		local notch = if math.cos(a * 16) > 0.1 then 1 else 0
		local v = math.clamp((0.03 - math.abs(r - 0.95)) * 60, 0, 1)
			+ math.clamp((0.03 - math.abs(r - 0.86)) * 60, 0, 1) * notch
		return 1, 1, 1, v + (if r < 0.95 then 0.12 + 0.2 * r * r else 0)
	end)
	art.disc = Paint.image(N, N, function(x, y)
		local r = polar(x, y)
		return 1, 1, 1, math.clamp((0.97 - r) * 40, 0, 1) * (0.3 + 0.7 * r ^ 3)
	end)
	art.crack = Paint.image(N, N, function(x, y)
		local r, a = polar(x, y)
		local v = 0
		for i = 0, 8 do
			local dir = i / 9 * pi * 2 + sin(i * 7.3) * 0.25
			local len = 0.55 + 0.42 * math.abs(sin(i * 3.7))
			local wob = Paint.fbm(r * 5 + i * 11, i * 3.1, 2) * 0.7 - 0.35
			local d = math.abs((a - dir - wob + pi) % (2 * pi) - pi) * r
			local w = 0.035 * (1 - r / len)
			if r < len then
				v = math.max(v, math.clamp((w - d) * 70, 0, 1))
			end
		end
		return 1, 1, 1, math.max(v, math.clamp((0.13 - r) * 20, 0, 1))
	end)
end

local MAX_MARKS = 16
type MarkItem = {
	part: Part,
	gui: SurfaceGui,
	img: ImageLabel,
	fill: ImageLabel,
	closing: ImageLabel,
	kind: string, -- "ring" | "telegraph" | "crack"
	t: number,
	life: number,
	fromScale: number,
	color: Color3,
}
local markPool: { MarkItem } = {}
local activeMarks: { MarkItem } = {}

local function newMark(): MarkItem
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = V3(2, 0.1, 2)
	p.CFrame = HIDE_CF
	p.Parent = folder
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Top
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = V2(256, 256)
	gui.LightInfluence = 0
	gui.Brightness = 2.4
	gui.Enabled = false
	gui.Parent = p
	local function makeImg(z: number): ImageLabel
		local img = Instance.new("ImageLabel")
		img.BackgroundTransparency = 1
		img.AnchorPoint = V2(0.5, 0.5)
		img.Position = UDim2.fromScale(0.5, 0.5)
		img.Size = UDim2.fromScale(1, 1)
		img.ZIndex = z
		img.Visible = false
		img.Parent = gui
		return img
	end
	return {
		part = p,
		gui = gui,
		img = makeImg(1),
		fill = makeImg(2),
		closing = makeImg(3),
		kind = "ring",
		t = 0,
		life = 0.5,
		fromScale = 0.15,
		color = P.Molten,
	}
end

local function acquireMark(pos: Vector3, radius: number, image: string, color: Color3): MarkItem
	local item: MarkItem
	local n = #markPool
	if n > 0 then
		item = markPool[n]
		markPool[n] = nil
	elseif #activeMarks >= MAX_MARKS then
		item = table.remove(activeMarks, 1) :: MarkItem
	else
		item = newMark()
	end
	item.part.Size = V3(radius * 2, 0.1, radius * 2)
	item.part.CFrame = CF(pos + V3(0, 0.16, 0)) * ANG(0, rng:NextNumber(0, 6), 0)
	item.img.Visible = true
	item.img.Size = UDim2.fromScale(1, 1)
	item.img.ImageColor3 = color
	item.img.ImageTransparency = 0
	local c = art[image]
	if c then
		item.img.ImageContent = c
	end
	item.fill.Visible = false
	item.closing.Visible = false
	item.gui.Enabled = true
	item.t = 0
	item.color = color
	return item
end

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Exclude
groundParams.RespectCanCollide = true
local groundIgnore: { Instance } = {}

local function groundAt(pos: Vector3): Vector3
	table.clear(groundIgnore)
	groundIgnore[1] = folder
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(groundIgnore, p.Character)
		end
	end
	groundParams.FilterDescendantsInstances = groundIgnore
	local hit = Workspace:Raycast(pos + V3(0, 3, 0), V3(0, -14, 0), groundParams)
	return if hit and hit.Normal.Y > 0.5 then hit.Position else pos
end

local function ring(pos: Vector3, radius: number, color: Color3, life: number, from: number?)
	local item = acquireMark(pos, radius, "ring", color)
	local f = from or 0.15
	item.kind = "ring"
	item.life = life
	item.fromScale = f
	item.img.Size = UDim2.fromScale(f, f)
	table.insert(activeMarks, item)
end

local function crackMark(pos: Vector3, radius: number)
	local item = acquireMark(pos, radius, "crack", P.Molten)
	item.kind = "crack"
	item.life = 2.3
	table.insert(activeMarks, item)
end

local function telegraph(d: any)
	local pos = groundAt(d.p)
	local item = acquireMark(pos, d.r, "rim", P.Danger)
	item.kind = "telegraph"
	item.life = d.t
	item.fill.Visible = true
	item.fill.ImageColor3 = P.Danger
	item.fill.ImageTransparency = 0.5
	item.fill.Size = UDim2.fromScale(0.97, 0.97)
	if art.disc then
		item.fill.ImageContent = art.disc
	end
	item.closing.Visible = true
	item.closing.ImageColor3 = P.White
	item.closing.ImageTransparency = 0
	item.closing.Size = UDim2.fromScale(1, 1)
	if art.rim then
		item.closing.ImageContent = art.rim
	end
	table.insert(activeMarks, item)
	Sfx.play("warn", { at = pos })
end

local puffs: { [string]: ParticleEmitter } = {}
local puffPart: Part
local function puff(kind: string, at: Vector3, count: number)
	puffPart.CFrame = CF(at)
	puffs[kind]:Emit(count)
end
local function makePuffs()
	puffPart = Instance.new("Part")
	puffPart.Anchored = true
	puffPart.CanCollide = false
	puffPart.CanQuery = false
	puffPart.CanTouch = false
	puffPart.Transparency = 1
	puffPart.Size = V3(1, 0.4, 1)
	puffPart.Parent = folder
	local function e(name: string, props: { [string]: any })
		local p = Instance.new("ParticleEmitter")
		p.Rate = 0
		p.Enabled = false
		for k, v in props do
			(p :: any)[k] = v
		end
		p.Parent = puffPart
		puffs[name] = p
	end
	e("spark", {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(P.White, P.Ember),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 4,
		Speed = NumberRange.new(18, 46),
		Drag = 4,
		Acceleration = V3(0, -70, 0),
		SpreadAngle = V2(70, 70),
		Lifetime = NumberRange.new(0.18, 0.5),
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Size = NumberSequence.new(0.55, 0),
		Squash = NumberSequence.new(-1.4),
	})
	e("star", { -- one-frame impact flash
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Color = ColorSequence.new(P.White, P.Molten),
		LightEmission = 1,
		LightInfluence = 0,
		Brightness = 5,
		Speed = NumberRange.new(0),
		Lifetime = NumberRange.new(0.11),
		Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(3, 7),
		Transparency = NumberSequence.new(0, 1),
		ZOffset = 2,
	})
	e("dust", {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new(Color3.fromRGB(190, 130, 120), Color3.fromRGB(96, 70, 90)),
		Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		}),
		LightInfluence = 0.4,
		Speed = NumberRange.new(16, 34),
		Drag = 5,
		SpreadAngle = V2(86, 86),
		Lifetime = NumberRange.new(0.5, 1),
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-80, 80),
		Size = NumberSequence.new(2, 6),
	})
end
function Fx.burst(pos: Vector3, _color: Color3?, count: number, _speed: number?)
	puff("spark", pos, count)
end

local MAX_FLASHES = 6
type FlashItem = { anchor: Attachment, light: PointLight, t: number, life: number }
local flashPool: { FlashItem } = {}
local activeFlashes: { FlashItem } = {}

local function newFlash(): FlashItem
	local a = Instance.new("Attachment")
	a.WorldPosition = V3(0, -5000, 0)
	a.Parent = Workspace.Terrain
	local l = Instance.new("PointLight")
	l.Color = P.Ember
	l.Range = 24
	l.Brightness = 0
	l.Shadows = false
	l.Enabled = false
	l.Parent = a
	return { anchor = a, light = l, t = 0, life = 0.4 }
end

local function flashLight(at: Vector3, range: number)
	local item: FlashItem
	local n = #flashPool
	if n > 0 then
		item = flashPool[n]
		flashPool[n] = nil
	elseif #activeFlashes >= MAX_FLASHES then
		item = table.remove(activeFlashes, 1) :: FlashItem
	else
		item = newFlash()
	end
	item.anchor.WorldPosition = at
	item.light.Range = range
	item.light.Brightness = 7
	item.light.Enabled = true
	item.t = 0
	item.life = 0.4
	table.insert(activeFlashes, item)
end

-- stone chips thrown out of a crater (pooled, anchored, moved in BulkMoveTo)
local MAX_CHIPS = 28
type ChipItem = {
	part: Part,
	pos: Vector3,
	vel: Vector3,
	rot: CFrame,
	spin: Vector3,
	baseSize: Vector3,
	t: number,
	life: number,
}
local chipPool: { ChipItem } = {}
local activeChips: { ChipItem } = {}
local chipParts: { BasePart } = {}
local chipCfs: { CFrame } = {}

local function newChip(): ChipItem
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = Vector3.one
	p.CFrame = HIDE_CF
	p.Parent = folder
	return {
		part = p,
		pos = V3(0, -5000, 0),
		vel = Vector3.zero,
		rot = CFrame.identity,
		spin = Vector3.zero,
		baseSize = Vector3.one,
		t = 0,
		life = 0.9,
	}
end

local function chips(at: Vector3, radius: number, count: number)
	for _ = 1, count do
		local item: ChipItem
		local n = #chipPool
		if n > 0 then
			item = chipPool[n]
			chipPool[n] = nil
		elseif #activeChips >= MAX_CHIPS then
			item = table.remove(activeChips, 1) :: ChipItem
		else
			item = newChip()
		end
		local a = rng:NextNumber(0, pi * 2)
		local sz = V3(1, 1, 1) * rng:NextNumber(0.5, 1.3)
		local p = item.part
		p.Size = sz
		local hot = rng:NextNumber() < 0.3
		p.Color = if hot then P.Ember else P.BasaltDark
		p.Material = if hot then Enum.Material.Neon else Enum.Material.Basalt
		item.baseSize = sz
		item.pos = at + V3(cos(a), 0.2, sin(a)) * (radius * 0.35)
		item.rot = ANG(a, a * 2, a * 3)
		item.vel = V3(cos(a) * radius * 2.4, rng:NextNumber(34, 62), sin(a) * radius * 2.4)
		item.spin = rng:NextUnitVector() * 14
		item.t = 0
		item.life = 0.9
		p.CFrame = item.rot + item.pos
		table.insert(activeChips, item)
	end
end

local CRACK_COOL = Color3.fromRGB(40, 20, 30)
stepPools = function(dt: number)
	-- floats
	for i = #activeFloats, 1, -1 do
		local f = activeFloats[i]
		f.t += dt
		if f.t >= f.life then
			f.bb.Enabled = false
			f.active = false
			table.remove(activeFloats, i)
			table.insert(floatPool, f)
		else
			local u = f.t / f.life
			local driftK = 1 - (1 - u) ^ 5
			f.anchor.WorldPosition = f.from + f.drift * driftK
			if f.t < 0.16 then
				local s = f.t / 0.16 - 1
				local back = 1 + 2.7 * s ^ 3 + 1.7 * s ^ 2
				f.scale.Scale = 1.7 + (1 - 1.7) * back
			elseif f.scale.Scale ~= 1 then
				f.scale.Scale = 1
			end
			if u > 0.65 then
				local fadeK = ((u - 0.65) / 0.35) ^ 2
				f.label.TextTransparency = fadeK
				f.stroke.Transparency = fadeK
			end
		end
	end
	-- ground marks
	for i = #activeMarks, 1, -1 do
		local m = activeMarks[i]
		m.t += dt
		if m.t >= m.life then
			m.gui.Enabled = false
			m.part.CFrame = HIDE_CF
			table.remove(activeMarks, i)
			table.insert(markPool, m)
		elseif m.kind == "ring" then
			local u = m.t / m.life
			local sz = m.fromScale + (1 - m.fromScale) * (1 - (1 - u) ^ 5)
			m.img.Size = UDim2.fromScale(sz, sz)
			m.img.ImageTransparency = u * u
		elseif m.kind == "telegraph" then
			local u = m.t / m.life
			local sz = 1 - 0.95 * u
			m.closing.Size = UDim2.fromScale(sz, sz)
			m.fill.ImageTransparency = 0.5 - 0.4 * (u * u)
		else -- crack
			if m.t <= 1.4 then
				local u = m.t / 1.4
				m.img.ImageColor3 = P.Molten:Lerp(CRACK_COOL, 1 - (1 - u) * (1 - u))
			else
				local u = math.clamp((m.t - 1.4) / 0.9, 0, 1)
				m.img.ImageTransparency = 1 - (1 - u) ^ 5
			end
		end
	end
	-- flash lights
	for i = #activeFlashes, 1, -1 do
		local fl = activeFlashes[i]
		fl.t += dt
		if fl.t >= fl.life then
			fl.light.Enabled = false
			table.remove(activeFlashes, i)
			table.insert(flashPool, fl)
		else
			local u = fl.t / fl.life
			fl.light.Brightness = 7 * (1 - u) ^ 5
		end
	end
	-- stone chips
	if #activeChips > 0 then
		table.clear(chipParts)
		table.clear(chipCfs)
		local g = Workspace.Gravity
		for i = #activeChips, 1, -1 do
			local c = activeChips[i]
			c.t += dt
			if c.t >= c.life then
				local n = #chipParts + 1
				chipParts[n] = c.part
				chipCfs[n] = HIDE_CF
				table.remove(activeChips, i)
				table.insert(chipPool, c)
			else
				c.vel += V3(0, -g * dt, 0)
				c.pos += c.vel * dt
				c.rot *= ANG(c.spin.X * dt, c.spin.Y * dt, c.spin.Z * dt)
				local u = c.t / c.life
				local k = 1 - u ^ 4
				c.part.Size = c.baseSize * math.max(0.1, k)
				local n = #chipParts + 1
				chipParts[n] = c.part
				chipCfs[n] = c.rot + c.pos
			end
		end
		if #chipParts > 0 then
			Workspace:BulkMoveTo(chipParts, chipCfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

---------------------------------------------------------------------------------------------------- rocket flames

type Flame = { fire: ParticleEmitter, smoke: ParticleEmitter, light: PointLight }
local flames: { [Instance]: { Flame } } = setmetatable({}, { __mode = "k" }) :: any
local function flamesOf(m: Instance): { Flame }
	local weapon = m:FindFirstChild("Weapon")
	if not weapon then
		return {}
	end
	local had = flames[weapon]
	if had and #had > 0 and had[1].fire.Parent then
		return had
	end
	local list: { Flame } = {}
	for _, p in weapon:GetChildren() do
		if p:IsA("BasePart") and p.Name == "rocket" and not p:IsA("MeshPart") and #list < 3 then
			local at = Instance.new("Attachment")
			at.CFrame = CF(-0.9, 0, 0) * ANG(0, 0, pi / 2) -- emitter +Y looks out of the nozzle
			at.Parent = p
			local fire = Instance.new("ParticleEmitter")
			fire.Texture = "rbxasset://textures/particles/fire_main.dds"
			fire.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, P.White),
				ColorSequenceKeypoint.new(0.3, P.Molten),
				ColorSequenceKeypoint.new(1, P.EmberDeep),
			})
			fire.LightEmission = 1
			fire.LightInfluence = 0
			fire.Brightness = 3
			fire.Rate = 60
			fire.Speed = NumberRange.new(10, 16)
			fire.SpreadAngle = V2(9, 9)
			fire.Lifetime = NumberRange.new(0.12, 0.26)
			fire.Rotation = NumberRange.new(0, 360)
			fire.Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 1.1),
				NumberSequenceKeypoint.new(0.3, 1.7),
				NumberSequenceKeypoint.new(1, 0.2),
			})
			fire.Enabled = false
			fire.Parent = at
			local smoke = Instance.new("ParticleEmitter")
			smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
			smoke.Color = ColorSequence.new(Color3.fromRGB(255, 190, 150), Color3.fromRGB(110, 80, 100))
			smoke.Transparency = NumberSequence.new(0.5, 1)
			smoke.Rate = 40
			smoke.Speed = NumberRange.new(4, 8)
			smoke.SpreadAngle = V2(20, 20)
			smoke.Lifetime = NumberRange.new(0.4, 0.8)
			smoke.Rotation = NumberRange.new(0, 360)
			smoke.Size = NumberSequence.new(1, 3.4)
			smoke.Enabled = false
			smoke.Parent = at
			local light = Instance.new("PointLight")
			light.Color = P.Ember
			light.Range = 14
			light.Brightness = 0
			light.Shadows = false
			light.Parent = at
			table.insert(list, { fire = fire, smoke = smoke, light = light })
		end
	end
	flames[weapon] = list
	return list
end
local function burn(m: Instance, on: boolean, power: number)
	for _, f in flamesOf(m) do
		f.fire.Enabled = on
		f.smoke.Enabled = on and power > 0.4
		f.fire.Speed = NumberRange.new(8 + 16 * power, 12 + 26 * power)
		f.fire.Rate = 40 + 90 * power
		f.light.Brightness = if on then 1.5 + 4 * power else 0
	end
end

---------------------------------------------------------------------------------------------------- moving the local character

local function impulse(v: Vector3, secs: number)
	local char = lp.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and root:IsA("BasePart") and hum) then
		return
	end
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	local a = Instance.new("Attachment")
	a.Parent = root
	local lv = Instance.new("LinearVelocity")
	lv.Attachment0 = a
	lv.MaxForce = 1e6
	lv.VectorVelocity = v
	lv.RelativeTo = Enum.ActuatorRelativeTo.World
	lv.Parent = root
	root.AssemblyLinearVelocity = v
	task.delay(secs, function()
		lv:Destroy()
		a:Destroy()
	end)
end

local function flat(v: Vector3): Vector3
	local f = V3(v.X, 0, v.Z)
	return if f.Magnitude > 0.01 then f.Unit else V3(0, 0, -1)
end

-- How far a flight may go before it would leave the ring it started in.
local function room(from: Vector3, dir: Vector3): number
	for _, a in Layout.Arenas :: any do
		local off = (from - a.center) * V3(1, 0, 1)
		local r = a.radius - 7
		if off.Magnitude < a.radius and math.abs(from.Y - a.center.Y) < 30 then
			local along = off:Dot(dir)
			local gap = along * along - off:Dot(off) + r * r
			return if gap > 0 then math.max(-along + math.sqrt(gap), 6) else 6
		end
	end
	return 60
end

-- A launch is thrown, not steered: up and over for the first half, then down hard onto the spot.
local function throwTo(dir: Vector3, dist: number, secs: number, lift: number)
	local across = dir * (dist / secs)
	impulse(across + V3(0, lift, 0), secs * 0.56)
	task.delay(secs * 0.56, function()
		impulse(across - V3(0, lift * 1.45, 0), secs * 0.44)
		task.wait(secs * 0.44)
		local char = lp.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			root.AssemblyLinearVelocity = dir * 8 - V3(0, 30, 0)
		end
	end)
end

-- Aim where the camera looks, bending onto the nearest foe in that direction. Also returns the flat distance to it.
local function launchDir(root: BasePart, hum: Humanoid): (Vector3, number?)
	local cam = Workspace.CurrentCamera
	local dir = if UserInputService.TouchEnabled and hum.MoveDirection.Magnitude > 0.1
		then flat(hum.MoveDirection)
		else flat(if cam then cam.CFrame.LookVector else root.CFrame.LookVector)
	local foe = Creatures.nearest(root.Position + dir * 24, 17)
	if foe then
		dir = flat(dir:Lerp(flat(foe.Position - root.Position), 0.85))
		return dir, ((foe.Position - root.Position) * V3(1, 0, 1)).Magnitude
	end
	return dir, nil
end

local chain, chainAt = 0, 0 -- blows landed in a row
local heatOfBlow = 1 -- how hot the rocket was at launch: the slam is as loud as the charge

-- The way into the Pit: thrown over the rail in a high arc, landing with a crater's worth of noise.
local function fling(to: Vector3, secs: number)
	local char = lp.Character
	local root = rootOf(char)
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not (root and hum) then
		return
	end
	local from = root.Position
	local goal = to + V3(0, hum.HipHeight + root.Size.Y / 2, 0)
	local g = Workspace.Gravity
	local v0 = (goal - from) / secs + V3(0, g * secs / 2, 0)
	local dir = flat(goal - from)
	local rails = {}
	local world = Workspace:FindFirstChild("World")
	for _, p in if world then world:GetChildren() else {} do
		if p.Name == "Rail" and p:IsA("BasePart") then
			p.CanCollide = false
			table.insert(rails, p)
		end
	end
	local cam = Workspace.CurrentCamera
	if cam and cam.CameraType == Enum.CameraType.Custom then
		cam.CFrame = CFrame.lookAt(from - dir * 14 + V3(0, 7, 0), from + V3(0, 1.5, 0))
	end
	local face = CFrame.lookAt(Vector3.zero, dir)
	hum.AutoRotate = false
	hum:ChangeState(Enum.HumanoidStateType.Freefall)
	puff("dust", from - V3(0, 2, 0), 16)
	puff("spark", from - V3(0, 2, 0), 24)
	Sfx.play("whoosh")
	Motion.kickFov(18)
	Motion.shake(0.4)
	local t0 = os.clock()
	while root.Parent do
		local t = os.clock() - t0
		if t >= secs then
			break
		end
		root.AssemblyLinearVelocity = v0 - V3(0, g * t, 0)
		root.AssemblyAngularVelocity = Vector3.zero
		root.CFrame = face + (from + v0 * t - V3(0, g * t * t / 2, 0))
		RunService.PreSimulation:Wait()
	end
	root.AssemblyLinearVelocity = dir * 8
	hum.AutoRotate = true
	for _, p in rails do
		p.CanCollide = true
	end
	local at = groundAt(root.Position)
	ring(at, 16, P.Ember, 0.6)
	puff("dust", at + V3(0, 0.5, 0), 26)
	puff("spark", at + V3(0, 0.5, 0), 40)
	Sfx.play("strikeBig")
	Motion.shake(0.7)
	Motion.kickFov(-8)
end

---------------------------------------------------------------------------------------------------- start

function Fx.start()
	grade.Parent = Lighting
	makePuffs()
	for _ = 1, 8 do
		table.insert(floatPool, newFloat())
	end
	for _ = 1, 6 do
		table.insert(markPool, newMark())
	end
	for _ = 1, 3 do
		table.insert(flashPool, newFlash())
	end
	for _ = 1, 14 do
		table.insert(chipPool, newChip())
	end
	task.spawn(paintMarks)
	RunService.PreSimulation:Connect(stepActs)

	local function rested(m: Instance)
		local g = gripOf(m)
		if g then
			g.C0 = REST
		end
	end
	local function onChar(c: Model)
		c.ChildAdded:Connect(function(w)
			if w.Name == "Weapon" then
				task.wait()
				rested(c)
			end
		end)
		rested(c)
	end
	lp.CharacterAdded:Connect(onChar)
	if lp.Character then
		onChar(lp.Character)
	end

	local charging = false
	Hud.onCharge = function(on: boolean, power: number)
		local m = lp.Character
		if not m then
			return
		end
		if on then
			if not charging then
				charging = true
				act(m, { { t = 0.3, cf = pose(0.9, 0.5, 0.5, -74, -10), twist = -26 } }, true)
				Motion.setFov(60, Hud.ChargeTime)
			end
			local g = gripOf(m)
			local a = g and acts[g]
			if a then
				a.shake = power
			end
			burn(m, true, power)
			if power > 0.98 then
				Motion.shake(0.02)
			end
		else
			charging = false
			burn(m, false, 0)
			Motion.setFov(70, 0.2)
			if power < 0.05 then
				act(m, { { t = 0.2, cf = REST, ease = "back" } })
			end
		end
	end

	Net.on("swing", function(d)
		Fx.swing(d.m, d.w or 0.12)
		if d.m ~= lp.Character and (d.w or 0) >= Config.Clang.WindUp then
			raised(d.m)
		end
		local root = if d.d and d.m == lp.Character then rootOf(d.m) else nil
		if root then -- turn into the blow
			root.CFrame = root.CFrame.Rotation:Lerp(CFrame.lookAt(Vector3.zero, d.d), 0.9) + root.Position
		end
		if d.m == lp.Character then
			task.delay(d.w or 0.1, function()
				Sfx.play("swingAir")
			end)
		end
	end)
	Net.on("clang", function(d)
		local mine = d.by == lp.Character
		Sfx.play("clang", { at = if mine then nil else d.p, vol = 1.2 })
		Sfx.play("heavyHit", { at = if mine then nil else d.p })
		ring(groundAt(d.p), 11, P.Bone, 0.45)
		puff("spark", d.p, 44)
		puff("star", d.p, 3)
		flashLight(d.p, 30)
		Fx.float(d.p + V3(0, 8, 0), "Clang!", P.Bone, 54, 1)
		Crater.cheer(0.7)
		act(d.m, { -- its own hammer throws it back
			{ t = 0.06, cf = pose(1.5, 1.5, 1.1, -120, 30), twist = -46, ease = "linear" },
			{ t = 0.5, cf = pose(1.4, 0.4, 0.9, -80, 40), twist = -34 },
			{ t = 0.3, cf = REST, ease = "back" },
		})
		if mine then
			Fx.hitStop(0.11)
			Motion.shake(0.55)
		end
	end)
	Net.on("special", function(d)
		if d.w then
			Fx.whirl(d.m, 0.12)
		else
			act(d.m, {
				{ t = if d.g then 0.42 else 0.14, cf = pose(0.4, 1.7, 0.3, -70, 0), twist = -22 },
				{ t = 0.05, cf = pose(0.3, 0.9, -1.4, 40), ease = "linear", trail = true },
				{ t = 0.05, cf = SLAM, ease = "linear", twist = 18, trail = true },
				{ t = 0.24, cf = SLAM, twist = 18 },
				{ t = 0.28, cf = REST, ease = "back" },
			})
		end
		local root = rootOf(d.m)
		if root then
			task.delay(if d.g then 0.5 else 0.22, function()
				local at = groundAt(root.Position + root.CFrame.LookVector * 3)
				ring(at, 13, if d.g then P.Teal else P.Ember, 0.5)
				puff("spark", at + V3(0, 0.5, 0), 26)
				puff("dust", at + V3(0, 0.5, 0), 10)
				if d.m == lp.Character then
					Motion.shake(0.45)
					Sfx.play("strikeBig")
				end
			end)
		end
	end)
	Net.on("dmg", function(d)
		if d.t then
			Fx.float(d.p, d.t, P.Bone, 26, 0.7)
			return
		end
		local cam = Workspace.CurrentCamera
		if cam and (cam.CFrame.Position - d.p).Magnitude > 130 then
			return
		end
		local color = if d.h then Color3.fromRGB(255, 104, 84) elseif d.c then P.Molten else P.Bone
		Fx.float(
			d.p + V3(0, 1.5, 0),
			if d.c then tostring(d.n) .. "!" else tostring(d.n),
			color,
			if d.c then 52 else 34
		)
		puff("star", d.p, 1)
		puff("spark", d.p, if d.c then 22 else 10)
	end)
	Net.on("hit", function(d)
		Fx.hitStop(if d.c then 0.11 else 0.06)
		Motion.shake(if d.c then 0.5 else 0.26)
		Motion.kickFov(if d.c then -5 else -2)
		-- every blow that lands inside a second and a bit climbs the scale; a graze stays small
		chain = if os.clock() - chainAt < 1.4 then chain + 1 else 0
		chainAt = os.clock()
		local n = d.n or 1
		Sfx.play(if d.c then "strikeBig" else "strike", { step = chain, power = math.min(1, 0.5 + 0.17 * n) })
	end)
	-- the foe you finished has just hit the next one: each link of the chain rings a step higher
	local bowled = 0
	Net.on("bowl", function(d)
		bowled += 1
		local my = bowled
		Sfx.play("strikeBig", { step = d.n, power = math.min(1, 0.5 + 0.15 * d.n) })
		ring(groundAt(d.p), 7, P.Molten, 0.35)
		puff("star", d.p, 2)
		puff("spark", d.p, 30)
		flashLight(d.p, 22)
		Fx.hitStop(0.05)
		Motion.shake(0.3)
		Crater.cheer(0.2)
		task.delay(0.24, function() -- one stamp for the whole chain, once it has stopped growing
			if bowled == my and d.n >= 5 then -- rare enough to stay news, and out of the way of the next blow
				Hud.blow(d.n)
			end
		end)
	end)
	Creatures.onRingOut = function(at: Vector3)
		Crater.cheer(0.8)
		Sfx.play("explosion", { at = at, vol = 0.6 })
		Fx.float(at + V3(0, 4, 0), "Out!", P.Molten, 54, 1.1)
	end
	Net.on("knock", function(d)
		impulse(d.v, 0.15)
		Motion.shake(0.4)
	end)
	Net.on("fling", function(d)
		fling(d.p, d.t)
	end)
	Net.on("boost", function(d)
		local char = lp.Character
		local root = rootOf(char)
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if root and hum then
			local dir, foeAt = launchDir(root, hum)
			local c = d.c or 0.3
			root.CFrame = CFrame.lookAt(root.Position, root.Position + dir)
			local secs = 0.4 + 0.12 * c
			local reach = d.s * (secs - 0.1)
			if foeAt then
				reach = math.clamp(foeAt, 9, reach)
			end
			task.delay(math.max(0, secs - 0.16), function()
				Sfx.duck(0.85, 0.2) -- the held breath before the slam
			end)
			throwTo(dir, math.min(reach, room(root.Position, dir)), secs, 24 + 22 * c)
			Motion.kickFov(10 + 12 * c)
			Motion.shake(0.3 + 0.25 * c)
			hum.AutoRotate = false
			task.delay(0.6, function()
				hum.AutoRotate = true
			end)
		end
	end)
	Net.on("boostfx", function(d)
		local root = rootOf(d.m)
		if not root then
			return
		end
		local c = d.c or 0.3
		act(
			d.m,
			{ { t = 0.07, cf = FLY, twist = -14, trail = true }, { t = 0.5, cf = FLY, trail = true, twist = -10 } },
			true
		)
		burn(d.m, true, 1)
		local at = root.Position - V3(0, 2, 0)
		puff("dust", at, 14)
		puff("spark", at, 26)
		ring(groundAt(root.Position), 7 + 4 * c, P.Molten, 0.35)
		flashLight(root.Position, 24)
		if d.m == lp.Character then
			heatOfBlow = c
		else
			Sfx.play("launch", { at = root.Position, vol = 0.6 })
		end
		task.delay(1.4, function()
			burn(d.m, false, 0)
		end)
	end)
	Net.on("telegraph", telegraph)
	Net.on("shock", function(d)
		local pos = groundAt(d.p)
		local mine = d.m ~= nil and d.m == lp.Character
		if d.k == "rocket" then
			act(d.m, {
				{ t = 0.06, cf = SLAM, ease = "linear", twist = 18, trail = true },
				{ t = 0.2, cf = SLAM, twist = 18 },
				{ t = 0.3, cf = REST, ease = "back" },
			})
			burn(d.m, false, 0)
			pos += flat(rootOf(d.m) and (rootOf(d.m) :: BasePart).CFrame.LookVector or V3(0, 0, -1)) * 2.6
		end
		ring(pos, d.r * 1.5, P.Molten, 0.5)
		ring(pos, d.r, P.White, 0.28, 0.4)
		puff("dust", pos + V3(0, 0.6, 0), 22)
		puff("spark", pos + V3(0, 0.6, 0), 46)
		puff("star", pos + V3(0, 1.4, 0), 2)
		chips(pos, d.r, if mine or d.k == "boss" then 14 else 6)
		flashLight(pos + V3(0, 3, 0), 34)
		crackMark(pos, d.r * 0.8)
		local root = rootOf(lp.Character)
		if mine then
			Sfx.play("greatSlam", { power = if d.k == "rocket" then 0.45 + 0.55 * heatOfBlow else 1 })
			Motion.shake(0.7)
			if (d.n or 0) > 0 then
				Fx.beat(if d.n >= 3 then 0.42 else 0.2, if d.n >= 3 then 0.14 else 0.3)
				Crater.cheer(math.min(1, 0.3 * d.n))
			end
			if (d.n or 0) >= 3 then
				task.delay(0.12, function()
					Hud.blow(d.n)
				end)
			end
		else
			Sfx.play("explosion", { at = pos, vol = 0.7 })
			if root then
				local far = (root.Position - pos).Magnitude / (d.r * 4)
				if far < 1 then
					Motion.shake(0.6 * (1 - far))
				end
			end
		end
	end)
	Net.on("loot", function(d)
		if d.text then
			Fx.float(d.p, d.text, P.Molten, 30, 1.3)
		else
			Fx.float(d.p + V3(0, 1, 0), "+" .. tostring(d.s or 0), P.Molten, 32, 1.1)
			Hud.collect(d.p, math.clamp(math.ceil((d.s or 1) / 4), 2, 8))
		end
	end)
	Net.on("wave", function(d)
		if not d.cleared then
			Crater.slam(if d.boss then 1.2 else 0.7)
		end
	end)
	Net.on("bossbar", function(d)
		if d.m then
			Crater.slam(1.2)
		end
	end)
	Net.on("meteor", function(d)
		if d.from and d.to then
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Size = V3(3, 3, 3)
			p.Material = Enum.Material.Neon
			p.Color = P.Molten
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.CFrame = CF(d.from)
			p.Parent = folder
			local f = Instance.new("Fire")
			f.Size = 12
			f.Heat = 20
			f.Color = P.Ember
			f.Parent = p
			Motion.tween(p, d.t or 1, { CFrame = CF(d.to) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			task.delay(d.t or 1, function()
				ring(d.to, 9, P.Molten, 0.5)
				puff("dust", d.to, 14)
				puff("spark", d.to, 30)
				Sfx.play("explosion", { at = d.to })
				p:Destroy()
			end)
		end
	end)
end

return Fx
