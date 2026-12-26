--!strict
-- Sculpted balls. The house ball is gold with a paper stripe; every special has its own silhouette so
-- you can name it from across the court. Also owns trails, and shows loose and held balls.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Kit = script.Parent:WaitForChild("Kit", 10) :: Folder
local Mesh = require(Kit:WaitForChild("Mesh", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Images = require(script.Parent:WaitForChild("Images", 10) :: ModuleScript) :: any
local Theme = require(script.Parent:WaitForChild("Theme", 10) :: ModuleScript) :: any

local BallArt = {}

local rgb = Color3.fromRGB
local V3 = Vector3.new
local V2 = Vector2.new
local PI = math.pi

BallArt.tint = {
	standard = Theme.gold,
	bomb = rgb(255, 90, 40),
	cage = rgb(70, 214, 255),
	gravity = rgb(176, 104, 255),
	sniper = rgb(255, 236, 110),
	boomerang = rgb(120, 232, 96),
	cannonball = rgb(255, 150, 40),
} :: { [string]: Color3 }

local MUTATION: { [string]: { base: Color3, vein: Color3, glow: Color3 } } = {
	volcanic = { base = rgb(58, 32, 44), vein = rgb(255, 120, 30), glow = rgb(255, 100, 30) },
	void = { base = rgb(32, 20, 62), vein = rgb(190, 110, 255), glow = rgb(150, 70, 255) },
	glacial = { base = rgb(150, 222, 250), vein = rgb(255, 255, 255), glow = rgb(170, 236, 255) },
	prismatic = { base = rgb(255, 120, 200), vein = rgb(110, 230, 255), glow = rgb(255, 140, 230) },
	solar = { base = rgb(255, 168, 30), vein = rgb(255, 248, 190), glow = rgb(255, 214, 90) },
	toxic = { base = rgb(46, 84, 42), vein = rgb(170, 255, 70), glow = rgb(140, 255, 70) },
}

local function seamed(b: any, base: Color3, stripe: Color3, seam: Color3, detail: number)
	b:blob(V3(2, 2, 2), detail, nil, base)
	b:paint(function(p: Vector3): Color3
		local u = p.Unit
		local s = math.abs(u.Y + 0.18 * math.sin(math.atan2(u.Z, u.X) * 2))
		if s < 0.2 then
			return stripe
		elseif s < 0.28 then
			return seam
		end
		return base
	end)
end

local BUILD: { [string]: () -> any } = {}

function BUILD.standard()
	local b = Mesh.new()
	seamed(b, Theme.gold, Theme.paper, Theme.ink, 4)
	return b
end

function BUILD.bomb()
	local b = Mesh.new()
	b:blob(V3(1.9, 1.9, 1.9), 3, nil, rgb(40, 38, 62))
	b:lathe({ V2(0.95, -0.16), V2(1.02, -0.12), V2(1.02, 0.12), V2(0.95, 0.16) }, 24, nil, Theme.coral)
	b:lathe({ V2(0.4, 0.82), V2(0.42, 1.08), V2(0.3, 1.14), V2(0, 1.14) }, 14, nil, Theme.gold)
	b:tube(
		Mesh.curve({ V3(0, 1.1, 0), V3(0.1, 1.45, 0), V3(0.45, 1.6, 0.1), V3(0.6, 1.95, 0) }, 4),
		0.09,
		7,
		Theme.paper
	)
	for i = 0, 5 do
		local a = i / 6 * PI * 2
		b:blob(V3(0.3, 0.3, 0.3), 1, CFrame.new(math.cos(a) * 1, 0, math.sin(a) * 1), Theme.paper)
	end
	return b
end

function BUILD.cage()
	local b = Mesh.new()
	b:blob(V3(1.3, 1.3, 1.3), 2, nil, rgb(120, 236, 255))
	for i = 0, 2 do
		local a = i / 3 * PI
		local pts = {}
		for k = 0, 20 do
			local t = k / 20 * PI * 2
			table.insert(pts, V3(math.cos(t) * math.cos(a), math.sin(t), math.cos(t) * math.sin(a)) * 1.02)
		end
		b:tube(pts, 0.1, 6, Theme.ink)
	end
	for _, y in { -0.5, 0.5 } do
		local pts = {}
		for k = 0, 20 do
			local t = k / 20 * PI * 2
			table.insert(pts, V3(math.cos(t) * 0.89, y, math.sin(t) * 0.89))
		end
		b:tube(pts, 0.1, 6, Theme.paper)
	end
	return b
end

function BUILD.gravity()
	local b = Mesh.new()
	b:blob(V3(1.4, 1.4, 1.4), 3, nil, rgb(84, 40, 150))
	b:paint(function(p: Vector3): Color3
		return rgb(66, 30, 128):Lerp(rgb(206, 140, 255), math.clamp(0.5 + 0.5 * math.sin(p.Y * 9 + p.X * 3), 0, 1) ^ 3)
	end)
	b:lathe(
		{ V2(0.95, -0.05), V2(1.35, -0.05), V2(1.35, 0.05), V2(0.95, 0.05), V2(0.95, -0.05) },
		28,
		CFrame.Angles(0.42, 0, 0.2),
		rgb(255, 214, 120)
	)
	return b
end

function BUILD.sniper()
	local b = Mesh.new()
	b:lathe(
		{ V2(0, -1.5), V2(0.24, -1.1), V2(0.58, -0.3), V2(0.62, 0.25), V2(0.4, 0.9), V2(0.3, 1.1), V2(0, 1.12) },
		16,
		CFrame.Angles(PI / 2, 0, 0),
		{ Theme.coral, Theme.coral, Theme.gold, Theme.paper, Theme.gold, Theme.ink, Theme.ink }
	)
	for i = 0, 3 do
		b:box(
			V3(0.1, 0.62, 0.8),
			0.04,
			CFrame.Angles(0, 0, i * PI / 2) * CFrame.new(0, 0.6, 0.85) * CFrame.Angles(-0.45, 0, 0),
			Theme.ink
		)
	end
	return b
end

function BUILD.boomerang()
	local b = Mesh.new()
	b:tube(
		Mesh.curve(
			{ V3(-1.25, 0, 0.75), V3(-0.55, 0, -0.35), V3(0, 0, -0.62), V3(0.55, 0, -0.35), V3(1.25, 0, 0.75) },
			5
		),
		function(t: number): number
			return 0.26 + 0.16 * math.sin(t * PI)
		end,
		9,
		rgb(88, 206, 92)
	)
	b:paint(function(p: Vector3): Color3
		local k = math.abs(p.X)
		return if k > 1.02 then Theme.ink elseif k > 0.72 and k < 0.9 then Theme.paper else rgb(88, 206, 92)
	end)
	return b
end

function BUILD.cannonball()
	return BUILD.standard()
end

for id, m in MUTATION do
	BUILD["m_" .. id] = function()
		local b = Mesh.new()
		local rough = if id == "glacial" or id == "solar" then 0.14 else 0.05
		b:blob(V3(2.1, 2.1, 2.1), 3, nil, m.base, Mesh.rough(rough, 2.4, #id))
		b:paint(function(p: Vector3): Color3
			local n = math.abs(math.noise(p.X * 1.7 + 3, p.Y * 1.7, p.Z * 1.7 + #id))
			if id == "prismatic" then
				return Color3.fromHSV((p.Y * 0.3 + p.X * 0.16) % 1, 0.62, 1)
			end
			return m.base:Lerp(m.vein, math.clamp(1 - n * 9, 0, 1))
		end)
		return b
	end
end

local templates: { [string]: MeshPart } = {}
local holder: Folder

local CORE_BALLS = { "standard", "bomb", "cage", "gravity", "sniper", "boomerang", "cannonball" }

function BallArt.load()
	holder = Instance.new("Folder")
	holder.Name = "BallArt"
	holder.Parent = workspace
	local function bake(name: string)
		local build = BUILD[name]
		if not build then
			return
		end
		local b = build()
		if string.sub(name, 1, 2) ~= "m_" then
			b:shade({ low = 0.82, tint = Theme.violet, grain = 0.01 })
		end
		local part = b:build({ smooth = if name == "m_glacial" then 10 else 70, name = "Ball" })
		if part then
			templates[name] = part
		end
	end
	task.spawn(function()
		local left = #CORE_BALLS
		for _, name in CORE_BALLS do
			task.spawn(function()
				bake(name)
				left -= 1
			end)
		end
		while left > 0 do
			task.wait()
		end
		for name in BUILD do
			if string.sub(name, 1, 2) == "m_" then
				bake(name)
				task.wait()
			end
		end
	end)
end

-- Bought ball skins: the same seamed ball in the skin's colour, built the first time someone needs it.
local asked: { [string]: boolean } = {}
function BallArt.skin(color: Color3): MeshPart?
	local key = "s_" .. color:ToHex()
	if not asked[key] then
		asked[key] = true
		task.spawn(function()
			local b = Mesh.new()
			local _, _, v = color:ToHSV()
			local pale = select(2, color:ToHSV()) < 0.2 and v > 0.8
			seamed(b, color, if pale then Theme.coral else Theme.paper, Theme.ink, 4)
			b:shade({ low = 0.82, tint = Theme.violet, grain = 0.01 })
			templates[key] = b:build({ smooth = 70, name = "Ball" })
		end)
	end
	return templates[key]
end

function BallArt.template(kind: string, mutation: string?): MeshPart?
	return templates[if mutation and mutation ~= "" then "m_" .. mutation else kind] or templates.standard
end

function BallArt.color(kind: string, mutation: string?): Color3
	local m = if mutation then MUTATION[mutation] else nil
	return if m then m.glow else (BallArt.tint[kind] or Theme.gold)
end

function BallArt.emitter(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.LightInfluence = 0
	for k, v in props do
		(e :: any)[k] = v
	end
	e.Parent = parent
	return e
end

-- A new ball picture. Move it with art.part.CFrame = cf * art.offset.
export type Ball = { part: BasePart, scale: number, kind: string }

function BallArt.make(kind: string, mutation: string?, size: number, parent: Instance?, skin: Color3?): Ball
	local t = if skin and kind == "standard" and not mutation then BallArt.skin(skin) else nil
	t = t or BallArt.template(kind, mutation)
	local part: BasePart
	if t then
		part = t:Clone()
		part.Size = t.Size * (size / 2)
	else
		local p = Instance.new("Part")
		p.Shape = Enum.PartType.Ball
		p.Size = Vector3.one * size
		p.Color = Theme.gold
		part = p
	end
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = true
	part.Parent = parent or holder
	if kind ~= "standard" or mutation then
		local c = BallArt.color(kind, mutation)
		BallArt.emitter(part, {
			Name = "Aura",
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Rate = if mutation then 16 else 7,
			Lifetime = NumberRange.new(0.4, 0.8),
			Speed = NumberRange.new(1, 3),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new(0.7, 0),
			LightEmission = 0.8,
			Color = ColorSequence.new(c),
		})
		local light = Instance.new("PointLight")
		light.Color = c
		light.Range = 9
		light.Brightness = 1.4
		light.Shadows = false
		light.Parent = part
	end
	if kind == "bomb" and not mutation then
		local tip = Instance.new("Attachment")
		tip.Position = Vector3.new(0.6, 1.45, 0) * (size / 2)
		tip.Parent = part
		BallArt.emitter(tip, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Rate = 40,
			Lifetime = NumberRange.new(0.15, 0.3),
			Speed = NumberRange.new(3, 7),
			SpreadAngle = Vector2.new(180, 180),
			Size = NumberSequence.new(0.5, 0),
			LightEmission = 1,
			Color = ColorSequence.new(rgb(255, 240, 170), rgb(255, 120, 40)),
		})
	end
	return { part = part, scale = size / 2, kind = kind }
end

-- The name a player earned from a beaten rival, stuck to every ball they hold or throw.
function BallArt.sticker(ball: Ball, name: string?)
	local old = ball.part:FindFirstChild("Sticker")
	if old and (old :: any):GetAttribute("Name") == name then
		return
	end
	if old then
		old:Destroy()
	end
	if not name or name == "" then
		return
	end
	local gui = Theme.make("BillboardGui", {
		Name = "Sticker",
		Size = UDim2.fromScale(ball.scale * 2.5, ball.scale * 2.5),
		LightInfluence = 0.6,
		Parent = ball.part,
	})
	gui:SetAttribute("Name", name)
	gui.StudsOffset = Vector3.new(0, 0, ball.scale * 1.5)
	local star = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		Rotation = -10,
		ImageColor3 = Theme.gold,
		Parent = gui,
	})
	Images.apply(star, "star")
	Theme.make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.62, 0.36),
		TextScaled = true,
		FontFace = Theme.big,
		TextColor3 = Theme.ink,
		Text = name:upper(),
		Parent = star,
	})
end

-- The sticker a fighter plays with; only real players earn them.
function BallArt.stickerOf(id: string?): string?
	local key = tostring(id)
	local n = if key:sub(1, 1) == "p" then tonumber(key:sub(2)) else nil
	local pl = if n then Players:GetPlayerByUserId(n) else nil
	return if pl then pl:GetAttribute("Sticker") :: any else nil
end

-- Takes every match ball out of the picture while a poster shot is on.
function BallArt.hide(on: boolean)
	holder.Parent = if on then nil else workspace
end

-- The rally count that rides over a ball coming straight back, bigger and hotter each time. It is drawn on
-- the screen, not in the world, so it stays the same size at both ends of the court.
local rallyLayer: ScreenGui? = nil
function BallArt.count(ball: Ball, n: number)
	local layer = rallyLayer or Screen.layer("Rally", 8, true)
	rallyLayer = layer
	layer:ClearAllChildren()
	local tag = Theme.make("Frame", {
		Name = "Rally",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(144, 104),
		Visible = false,
		Parent = layer,
	})
	-- set once: autoScale would leave a layout listener behind for every rally hit
	local fit = Instance.new("UIScale")
	fit.Scale = Screen.scale() * (if Screen.compact() then 0.7 else 1)
	fit.Parent = tag
	local hot = if n >= 5 then Theme.coral elseif n >= 3 then rgb(255, 128, 46) else Theme.gold
	local num = Theme.text(tag, "big", tostring(n), math.min(62 + n * 6, 100), hot, { Size = UDim2.new(1, 0, 1, -28) })
	Theme.stroke(num, Theme.ink, 6, true)
	local word = Theme.text(tag, "marker", "RALLY", 28, Theme.paper, {
		Position = UDim2.new(0, 0, 1, -38),
		Size = UDim2.new(1, 0, 0, 34),
	})
	Theme.stroke(word, Theme.ink, 3, true)
	Motion.enter(num, 2, 6, 0.4)
	task.spawn(function()
		local began = os.clock()
		local last: Vector3? = nil
		local ended: number? = nil
		while tag.Parent do
			RunService.RenderStepped:Wait()
			local now = os.clock()
			local at = ball.part.Position
			-- a fresh ball sits at the world origin until it reaches the thrower's hand
			local live = ball.part.Parent ~= nil and ball.part.LocalTransparencyModifier < 1 and now - began < 4
			if live and at.Magnitude > 0.01 then
				last = at
			elseif not live and not ended then
				ended = now
				Motion.pop(num, 2.4)
			end
			local cam = workspace.CurrentCamera
			if last and cam then
				-- Ride well above fighter heads and nameplates so rally count never overlaps a name.
				local p, on = cam:WorldToViewportPoint(last + V3(0, 3.6 + ball.scale, 0))
				tag.Visible = on
				local view = cam.ViewportSize
				tag.Position =
					UDim2.fromOffset(math.clamp(p.X, 90, view.X - 90), math.clamp(p.Y, view.Y * 0.16, view.Y * 0.72))
			end
			if ended and now - ended > 0.75 then
				break
			end
		end
		tag:Destroy()
	end)
end

-- Trail for a thrown ball: a wide colour ribbon with a white-hot core. A heated ball gets a flame instead:
-- thin ribbons stacked from edge to core, so it has no hard side, no wider than the ball at the front.
local TAPER = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 0.9),
	NumberSequenceKeypoint.new(0.14, 1),
	NumberSequenceKeypoint.new(0.6, 0.45),
	NumberSequenceKeypoint.new(1, 0),
})
local FLAME = 7
function BallArt.trail(ball: Ball, color: Color3, power: number, heated: boolean, rally: number?)
	local heat = math.clamp(((rally or 1) - 1) / 5, 0, 1)
	color = color:Lerp(rgb(255, 120, 40), heat * 0.8)
	power += heat
	local function ribbon(width: number, c0: Color3, c1: Color3, life: number, alpha: number, texture: string?)
		local a0 = Instance.new("Attachment")
		a0.Position = Vector3.yAxis * width
		a0.Parent = ball.part
		local a1 = Instance.new("Attachment")
		a1.Position = Vector3.yAxis * -width
		a1.Parent = ball.part
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Lifetime = life
		t.MinLength = 0.05
		t.LightInfluence = 0
		t.LightEmission = 0.25
		t.FaceCamera = true
		t.Color = ColorSequence.new(c0, c1)
		t.WidthScale = NumberSequence.new(1, 0)
		t.Transparency = NumberSequence.new(alpha, 1)
		if texture then
			t.Texture = texture
			t.TextureMode = Enum.TextureMode.Stretch
		end
		t.Parent = ball.part
		return t
	end
	if not heated and heat <= 0.3 then
		local r = (1 + heat * 0.5) * ball.scale * (0.8 + power * 0.25)
		ribbon(r, color, color:Lerp(Theme.violet, 0.4), 0.22 + power * 0.12, 0.25)
		ribbon(r * 0.4, Theme.paper, color, 0.16 + power * 0.08, 0.1)
		return
	end
	local r = ball.scale * (1.05 + heat * 0.15)
	local life = 0.3 + math.min(power, 2) * 0.1
	local core, edge = rgb(255, 244, 196), color:Lerp(rgb(255, 84, 40), 0.6)
	for i = 1, FLAME do
		local k = i / FLAME
		local c = if k < 0.5 then core:Lerp(Theme.gold, k * 2) else Theme.gold:Lerp(edge, k * 2 - 1)
		local t = ribbon(r * k, c, edge, life * (0.55 + 0.45 * k), 0.66)
		t.WidthScale = TAPER
		t.LightEmission = 0.5
	end
	-- licks of fire along the ribbon, then sparks that are thrown off and fall
	BallArt.emitter(ball.part, {
		Texture = "rbxasset://textures/particles/fire_main.dds",
		Rate = 60,
		Lifetime = NumberRange.new(0.16, 0.34),
		Speed = NumberRange.new(0, 2),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(ball.scale * 1.5, 0.1),
		LightEmission = 0.8,
		Color = ColorSequence.new(rgb(255, 210, 110), rgb(255, 84, 50)),
		Transparency = NumberSequence.new(0.45, 1),
	})
	BallArt.emitter(ball.part, {
		Texture = "rbxasset://textures/particles/sparkles_main.dds",
		Orientation = Enum.ParticleOrientation.VelocityParallel,
		Rate = 60 + heat * 40,
		Lifetime = NumberRange.new(0.25, 0.6),
		Speed = NumberRange.new(5, 15),
		SpreadAngle = Vector2.new(180, 180),
		Drag = 2,
		Acceleration = V3(0, -26, 0),
		Size = NumberSequence.new(1.1, 0.3),
		Squash = NumberSequence.new(1.1),
		LightEmission = 1,
		Color = ColorSequence.new(rgb(255, 236, 150), rgb(255, 150, 50)),
		Transparency = NumberSequence.new(0, 0.6),
	})
end

type Shown = {
	server: BasePart,
	art: Ball?,
	spin: number,
	seed: number,
	lastKind: string,
	lastMutation: string?,
	lastSkin: Color3?,
	skinReady: boolean,
	lastSticker: string?,
	stickerInit: boolean,
	hidden: boolean,
}
local shown: { [Instance]: Shown } = {}
local BALL_HIDE = CFrame.new(0, -500, 0)

-- Set by the Athlete module: where a fighter's ball hand is right now.
BallArt.handOf = nil :: ((id: string) -> CFrame?)?

local function track(inst: Instance)
	if not inst:IsA("BasePart") or shown[inst] then
		return
	end
	inst.LocalTransparencyModifier = 1
	inst.CastShadow = false
	local s: Shown = {
		server = inst,
		art = nil,
		spin = 0,
		seed = math.random() * 6,
		lastKind = "",
		lastMutation = nil,
		lastSkin = nil,
		skinReady = false,
		lastSticker = nil,
		stickerInit = false,
		hidden = false,
	}
	shown[inst] = s
end

local function untrack(inst: Instance)
	local s = shown[inst]
	if s then
		shown[inst] = nil
		if s.art then
			s.art.part:Destroy()
		end
	end
end

function BallArt.watch()
	for _, i in CollectionService:GetTagged("Ball") do
		track(i)
	end
	CollectionService:GetInstanceAddedSignal("Ball"):Connect(track)
	CollectionService:GetInstanceRemovedSignal("Ball"):Connect(untrack)
end

function BallArt.step(dt: number, clock: number)
	if templates.standard == nil then
		return
	end
	for inst, s in shown do
		local p = s.server
		if not inst.Parent then
			untrack(inst)
			continue
		end
		if p.LocalTransparencyModifier ~= 1 then
			p.LocalTransparencyModifier = 1
		end
		local kind = tostring(p:GetAttribute("Kind") or "standard")
		local mutation = p:GetAttribute("Mutation") :: string?
		if mutation == "" then
			mutation = nil
		end
		local skin = p:GetAttribute("Skin") :: Color3?
		local skinReady = if skin then BallArt.skin(skin) ~= nil else false
		if
			not s.art
			or kind ~= s.lastKind
			or mutation ~= s.lastMutation
			or skin ~= s.lastSkin
			or skinReady ~= s.skinReady
		then
			if s.art then
				s.art.part:Destroy()
			end
			s.lastKind = kind
			s.lastMutation = mutation
			s.lastSkin = skin
			s.skinReady = skinReady
			s.stickerInit = false
			s.hidden = false
			s.art = BallArt.make(kind, mutation, p.Size.X, nil, skin)
		end
		local art = s.art :: Ball
		local state = p:GetAttribute("State")
		local cf: CFrame? = nil
		if state == "loose" then
			s.spin += dt * 1.4
			if not s.stickerInit or s.lastSticker ~= nil then
				s.stickerInit = true
				s.lastSticker = nil
				BallArt.sticker(art, nil)
			end
			local bob = math.sin(clock * 2.6 + s.seed) * 0.16
			cf = CFrame.new(p.Position + Vector3.new(0, bob, 0)) * CFrame.Angles(0.35, s.spin, 0)
		elseif state == "held" then
			local id = p:GetAttribute("Holder") :: any
			local hand = if BallArt.handOf and type(id) == "string" then BallArt.handOf(id) else nil
			cf = hand or p.CFrame
			local wantSticker = BallArt.stickerOf(id)
			if not s.stickerInit or wantSticker ~= s.lastSticker then
				s.stickerInit = true
				s.lastSticker = wantSticker
				BallArt.sticker(art, wantSticker)
			end
		end
		if cf then
			s.hidden = false
			art.part.CFrame = cf
			if art.part.LocalTransparencyModifier ~= 0 then
				art.part.LocalTransparencyModifier = 0
			end
		elseif not s.hidden then
			s.hidden = true
			art.part.CFrame = BALL_HIDE
		end
	end
end

return BallArt
