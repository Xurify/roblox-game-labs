--!strict
-- Dresses, animates and knocks out everyone on the show. Server bots are plain block rigs and players keep their
-- own avatar; this module puts the 70s on top. Puppets are the same people without a server: dancers, KOs, models.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Mesh = require(Client:WaitForChild("Kit", 10):WaitForChild("Mesh", 10))
local Dress = require(Client:WaitForChild("Kit", 10):WaitForChild("Dress", 10))
local P = require(Client:WaitForChild("Palette", 10))
local Config = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Config", 10))

local Cast = {}
Cast.templates = {} :: { [string]: MeshPart }
Cast.onKO = nil :: ((Vector3, Model) -> ())?
Cast.onPoof = nil :: ((Vector3) -> ())?
Cast.panicAt = {} :: { Vector3 }

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local rgb = Color3.fromRGB
local SKIN =
	{ rgb(255, 214, 180), rgb(232, 178, 138), rgb(188, 128, 92), rgb(128, 84, 60), rgb(96, 62, 48), rgb(244, 194, 156) }
local HAIR =
	{ rgb(52, 32, 30), rgb(110, 54, 34), rgb(206, 128, 50), rgb(36, 28, 36), rgb(236, 190, 108), rgb(170, 62, 38) }
local STYLES = { "Afro", "Bob", "Mullet", "Quiff", "Buns", "Afro", "Quiff" }
local SHIRTS = { P.Mustard, P.Tomato, P.Teal, P.Orange, rgb(214, 104, 126), rgb(112, 132, 64), rgb(92, 126, 176) }
local PANTS = { P.Chocolate, rgb(120, 66, 42), P.TealDark, rgb(196, 160, 116), rgb(92, 52, 74) }

export type Look = {
	skin: Color3,
	hair: Color3,
	style: string,
	face: number,
	shirt: Color3,
	pants: Color3,
	hat: string?,
	number: number,
	mutation: string?,
}

function Cast.look(outfitId: string?, mutation: string?, seed: number): Look
	local rng = Random.new(seed * 7919 + 13)
	local o = (Config.Outfits :: any)[outfitId or "Contestant"] or Config.Outfits.Contestant
	local plain = outfitId == nil or outfitId == "Contestant"
	local style = STYLES[rng:NextInteger(1, #STYLES)]
	local hat: string? = nil
	if not plain then
		hat = o.hat
		if hat == "Bob" then
			hat, style = "Bow", "Bob"
		else
			style = "Short"
		end
	end
	local shirt = if plain then SHIRTS[rng:NextInteger(1, #SHIRTS)] else Color3.new(o.color[1], o.color[2], o.color[3])
	local _, _, v = shirt:ToHSV()
	local pants = PANTS[rng:NextInteger(1, #PANTS)]
	if v < 0.35 then
		pants = P.CreamDark
	end
	return {
		skin = SKIN[rng:NextInteger(1, #SKIN)],
		hair = HAIR[rng:NextInteger(1, #HAIR)],
		style = style,
		face = rng:NextInteger(1, 5),
		shirt = shirt,
		pants = pants,
		hat = hat,
		number = rng:NextInteger(1, 99),
		mutation = mutation,
	}
end

local function particles(parent: Instance, props: { [string]: any })
	local e = Instance.new("ParticleEmitter") :: any
	e.LightInfluence = 0.2
	e.SpreadAngle = Vector2.new(180, 180)
	for k, v in props do
		e[k] = v
	end
	e.Parent = parent
end

-- Rare finishes: the whole suit changes, not a badge on it.
local function finish(id: string?, suit: { MeshPart }, torso: BasePart, list: { Instance })
	if not id then
		return
	end
	local holder = Instance.new("Attachment")
	holder.Parent = torso
	table.insert(list, holder)
	if id == "Golden" then
		for _, m in suit do
			m.Material = Enum.Material.Metal
			m.Color = rgb(255, 196, 70)
			m.Reflectance = 0.25
		end
		particles(holder, {
			Color = ColorSequence.new(P.Light),
			Size = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0),
				NumberSequenceKeypoint.new(0.3, 0.28),
				NumberSequenceKeypoint.new(1, 0),
			}),
			Rate = 9,
			Lifetime = NumberRange.new(0.6, 1),
			Speed = NumberRange.new(1, 3),
			LightEmission = 0.8,
		})
	elseif id == "VoidForged" then
		for _, m in suit do
			m.Color = rgb(58, 34, 92)
			m.Reflectance = 0.12
		end
		particles(holder, {
			Color = ColorSequence.new(rgb(180, 110, 255), rgb(50, 20, 90)),
			Size = NumberSequence.new(0.7, 0),
			Rate = 16,
			Lifetime = NumberRange.new(0.7, 1.2),
			Speed = NumberRange.new(1, 2),
			LightEmission = 0.5,
		})
	elseif id == "Prismatic" then
		for i, m in suit do
			m.Color = Color3.fromHSV((i * 0.17) % 1, 0.5, 1)
			m:SetAttribute("Prism", i * 0.17)
			m.Reflectance = 0.15
		end
	elseif id == "Volcanic" then
		for _, m in suit do
			m.Color = rgb(255, 120, 60)
			m.Material = Enum.Material.CrackedLava
		end
		particles(holder, {
			Color = ColorSequence.new(rgb(255, 190, 80), rgb(230, 60, 30)),
			Size = NumberSequence.new(0.5, 0),
			Rate = 18,
			Lifetime = NumberRange.new(0.5, 1),
			Speed = NumberRange.new(2, 4),
			Acceleration = V3(0, 6, 0),
			LightEmission = 0.7,
		})
	elseif id == "Static" then
		for _, m in suit do
			m.Color = rgb(196, 208, 214)
			m.Material = Enum.Material.DiamondPlate
		end
		particles(holder, {
			Color = ColorSequence.new(rgb(220, 250, 255)),
			Size = NumberSequence.new(0.22),
			Rate = 26,
			Lifetime = NumberRange.new(0.08, 0.2),
			Speed = NumberRange.new(5, 10),
			LightEmission = 0.9,
		})
	end
end

type Limbs = { Torso: BasePart, Head: BasePart, LA: BasePart, RA: BasePart, LL: BasePart, RL: BasePart }

local function numberOn(trim: MeshPart, n: number)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Back
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.MaxDistance = 110
	g.LightInfluence = 1
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Position = UDim2.fromScale(0.5, 0.45)
	l.Size = UDim2.fromScale(0.6, 0.42)
	l.FontFace = Font.new("rbxasset://fonts/families/JosefinSans.json", Enum.FontWeight.Bold)
	l.TextScaled = true
	l.TextColor3 = P.TomatoDark
	l.Text = tostring(n)
	l.Parent = g
	g.Parent = trim
end

local function dressLimbs(l: Limbs, look: Look, list: { Instance }): { MeshPart }
	local T = Cast.templates
	local suit: { MeshPart } = {}
	local function on(name: string, to: BasePart, color: Color3?, isSuit: boolean?): MeshPart?
		local t = T[name]
		if not t then
			return nil
		end
		local m = Mesh.attach(t, to)
		m.CastShadow = false
		if color then
			m.Color = color
		end
		if isSuit then
			table.insert(suit, m)
		end
		table.insert(list, m)
		return m
	end
	local torso = on("Torso", l.Torso, look.shirt, true)
	if torso then
		torso.CastShadow = true
	end
	local trim = on("TorsoTrim", l.Torso)
	if trim then
		numberOn(trim, look.number)
	end
	for _, a in { l.LA, l.RA } do
		on("Arm", a, look.shirt, true)
		on("Hand", a, look.skin)
	end
	for _, a in { l.LL, l.RL } do
		local m = on("Leg", a, look.pants, true)
		if m then
			m.CastShadow = true
		end
		on("Shoe", a)
	end
	local h = on("Head", l.Head, look.skin)
	if h then
		h.CastShadow = true
	end
	on("Face" .. look.face, l.Head)
	on("Hair" .. look.style, l.Head, look.hair)
	if look.hat then
		on("Hat" .. look.hat, l.Head, look.shirt)
	end
	finish(look.mutation, suit, l.Torso, list)
	return suit
end

local function gear(hand: BasePart, off: BasePart?, bow: boolean, sharp: boolean, list: { Instance })
	local T = Cast.templates
	local drop = hand.Size.Y / 2
	local m: MeshPart? = T[if sharp then "GoldMallet" else "Mallet"]
	if m then
		local w = Mesh.attach(m, hand, CF(0, -drop, -0.1) * ANG(math.rad(-104), 0, 0), 0.92)
		w.Name = "HeldMallet"
		table.insert(list, w)
	end
	local launcher: MeshPart? = T.Launcher
	if bow and off and launcher then
		table.insert(list, Mesh.attach(launcher, off, CF(0, -off.Size.Y / 2, -0.2) * ANG(math.rad(-90), 0, 0)))
	end
end

-- ------------------------------------------------------------------ poses
export type Pose = { root: CFrame, neck: CFrame, la: CFrame, ra: CFrame, ll: CFrame, rl: CFrame }
local sin, cos, pi = math.sin, math.cos, math.pi
local ID = CFrame.identity

function Cast.idle(t: number, k: number): Pose
	local s = sin(t * 2.1 + k)
	return {
		root = CF(0, s * 0.04, 0) * ANG(0, 0, s * 0.03),
		neck = ANG(sin(t * 1.3 + k) * 0.05, sin(t * 0.7 + k) * 0.3, 0),
		la = ANG(0.05 + s * 0.06, 0, -0.1),
		ra = ANG(0.5 + s * 0.05, 0, 0.12),
		ll = ANG(0, 0, -s * 0.03 - 0.04),
		rl = ANG(0, 0, -s * 0.03 + 0.04),
	}
end
function Cast.run(t: number, speed: number): Pose
	local w = t * 11 * math.clamp(speed / 16, 0.5, 1.4)
	local a = math.clamp(speed / 14, 0.2, 1)
	local s, c = sin(w), cos(w)
	return {
		root = CF(0, math.abs(c) * 0.28 * a, 0) * ANG(-0.14 * a, s * 0.14, s * 0.05),
		neck = ANG(0.1, -s * 0.12, 0),
		la = ANG(-s * 1.05 * a, 0, -0.14),
		ra = ANG(0.55 + s * 0.6 * a, 0, 0.16),
		ll = ANG(s * 1.05 * a, 0, 0),
		rl = ANG(-s * 1.05 * a, 0, 0),
	}
end
function Cast.panic(t: number, speed: number): Pose
	local p = Cast.run(t * 1.35, math.max(speed, 8))
	local s = sin(t * 19)
	p.la = ANG(2.85 + s * 0.24, 0, -0.35 - s * 0.2)
	p.ra = ANG(2.85 - s * 0.24, 0, 0.35 - s * 0.2)
	p.neck = ANG(0.2, sin(t * 9) * 0.5, 0)
	return p
end
-- Four floor-fillers, all on a 104 bpm beat so the whole stage moves together.
function Cast.dance(t: number, kind: number): Pose
	local b = t * 104 / 60 * pi
	local s, c = sin(b), cos(b)
	local hop = math.abs(s) * 0.22
	if kind == 1 then
		-- point to the lights
		local up = if s > 0 then 1 else 0
		return {
			root = CF(s * 0.18, hop, 0) * ANG(0, s * 0.3, s * 0.12),
			neck = ANG(0.1, s * 0.3, 0),
			la = ANG(0.2, 0, -0.7),
			ra = ANG(0.5 + up * 2.1, 0, 0.5 - up * 0.9),
			ll = ANG(0, 0, -0.16 - s * 0.12),
			rl = ANG(0, 0, 0.16 - s * 0.12),
		}
	elseif kind == 2 then
		-- roll the hands
		return {
			root = CF(0, hop, 0) * ANG(0.08, s * 0.35, 0),
			neck = ANG(0, -s * 0.2, s * 0.1),
			la = ANG(1.3 + sin(b * 2) * 0.35, 0.5, 0),
			ra = ANG(1.3 + cos(b * 2) * 0.35, -0.5, 0),
			ll = ANG(s * 0.4, 0, -0.1),
			rl = ANG(-s * 0.4, 0, 0.1),
		}
	elseif kind == 3 then
		-- bump
		return {
			root = CF(s * 0.35, hop * 0.5, 0) * ANG(0, 0, -s * 0.2),
			neck = ANG(0, 0, s * 0.2),
			la = ANG(0.9, 0, -0.9 - c * 0.2),
			ra = ANG(0.9, 0, 0.9 - c * 0.2),
			ll = ANG(0, 0, s * 0.24 - 0.08),
			rl = ANG(0, 0, s * 0.24 + 0.08),
		}
	end
	-- jump and clap
	local up = math.max(0, s)
	return {
		root = CF(0, up * 0.9, 0),
		neck = ANG(0.15, 0, 0),
		la = ANG(2.5 + c * 0.2, 0, 0.1 - up * 0.45),
		ra = ANG(2.5 + c * 0.2, 0, -0.1 + up * 0.45),
		ll = ANG(up * 0.5, 0, -0.1),
		rl = ANG(-up * 0.4, 0, 0.1),
	}
end
function Cast.cheer(t: number, k: number): Pose
	return Cast.dance(t + k * 0.1, 4)
end
-- 0..1 through a big two-handed overhead whack
local function whack(p: Pose, u: number)
	local a = if u < 0.28 then 0.6 + (u / 0.28) * 2.6 else math.max(0.35, 3.2 - ((u - 0.28) / 0.22) * 3)
	if u > 0.62 then
		a = 0.35 + (u - 0.62) * 0.5
	end
	p.ra = ANG(a, 0, -0.1)
	p.la = ANG(a * 0.85, 0, 0.35)
	p.root *= ANG(if u < 0.28 then u * 0.9 else -0.34 * math.max(0, 1 - (u - 0.28) * 1.6), (u - 0.3) * 0.5, 0)
end

-- ------------------------------------------------------------------ puppets
export type Puppet = { model: Model, limbs: Limbs, scale: number, look: Look }
local function limb(model: Model, name: string, size: Vector3): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Parent = model
	return p
end
local HEAD_J0, HEAD_J1 = CF(0, 1, 0), CF(0, 0.7, 0)
local LA_J0, LA_J1 = CF(-1.32, 0.62, 0), CF(0, -0.62, 0)
local RA_J0, RA_J1 = CF(1.32, 0.62, 0), CF(0, -0.62, 0)
local LL_J0, LL_J1 = CF(-0.45, -0.95, 0), CF(0, -1, 0)
local RL_J0, RL_J1 = CF(0.45, -0.95, 0), CF(0, -1, 0)

function Cast.pose(p: Puppet, at: CFrame, pose: Pose)
	local limbs = p.limbs
	local torso = at * pose.root
	limbs.Torso.CFrame = torso
	limbs.Head.CFrame = torso * HEAD_J0 * pose.neck * HEAD_J1
	limbs.LA.CFrame = torso * LA_J0 * pose.la * LA_J1
	limbs.RA.CFrame = torso * RA_J0 * pose.ra * RA_J1
	limbs.LL.CFrame = torso * LL_J0 * pose.ll * LL_J1
	limbs.RL.CFrame = torso * RL_J0 * pose.rl * RL_J1
end
-- `at` is the torso centre: feet are 3 studs below. Pose it before adding to a viewport.
function Cast.puppet(look: Look, at: CFrame, pose: Pose, parent: Instance?, withGear: boolean?): Puppet
	local model = Instance.new("Model")
	model.Name = "Puppet"
	local l: Limbs = {
		Torso = limb(model, "Torso", V3(2, 2, 1)),
		Head = limb(model, "Head", V3(1.6, 1.4, 1.4)),
		LA = limb(model, "LA", V3(1, 2, 1)),
		RA = limb(model, "RA", V3(1, 2, 1)),
		LL = limb(model, "LL", V3(1, 2, 1)),
		RL = limb(model, "RL", V3(1, 2, 1)),
	}
	model.PrimaryPart = l.Torso
	local p: Puppet = { model = model, limbs = l, scale = 1, look = look }
	Cast.pose(p, at, pose)
	dressLimbs(l, look, {})
	if withGear then
		gear(l.RA, l.LA, false, false, {})
	end
	model.Parent = parent
	return p
end

-- ------------------------------------------------------------------ live people
type Motors = {
	root: Motor6D?,
	neck: Motor6D?,
	la: Motor6D?,
	ra: Motor6D?,
	ll: Motor6D?,
	rl: Motor6D?,
}
type Person = {
	model: Model,
	root: BasePart?,
	block: boolean,
	sig: string,
	list: { Instance },
	ghostParts: { BasePart },
	ghostGuis: { SurfaceGui },
	prisms: { { part: MeshPart, phase: number } },
	motors: Motors?,
	r15Ra: Motor6D?,
	r15La: Motor6D?,
	swingAt: number,
	seed: number,
	dead: boolean,
	look: Look?,
	tag: BillboardGui?,
	card: CanvasGroup?,
	tagShown: boolean,
	tagAlpha: number,
	ghost: boolean?,
	bar: Frame?,
	last: Vector3?,
	speed: number,
	hurtAt: number,
	hp: number,
}
local people: { [Model]: Person } = {}
local LIMB = { "Torso", "Head", "Left Arm", "Right Arm", "Left Leg", "Right Leg" }

local function seedOf(name: string): number
	local h = 7
	for i = 1, #name do
		h = (h * 31 + name:byte(i)) % 1000003
	end
	return h
end

Cast.seedOf = seedOf

local function fit(t: MeshPart, to: BasePart, grow: number, color: Color3, list: { Instance }, cf: CFrame?): MeshPart
	local m = t:Clone()
	m.Size = to.Size * grow
	m.CFrame = to.CFrame * (cf or ID)
	m.Anchored = false
	m.Massless = true
	m.CanCollide = false
	m.CanQuery = false
	m.CanTouch = false
	m.Color = color
	m.CastShadow = false
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = to, m
	w.Parent = m
	m.Parent = to
	table.insert(list, m)
	return m
end

-- A lower third for one person: team tab, name, and a strip of health along the foot.
local function nameTag(person: Person)
	local head = person.model:FindFirstChild("Head") :: BasePart?
	if not head then
		return
	end
	local ally = person.model:GetAttribute("Ally") == true or person.model.Name:sub(1, 7) == "Co-Star"
	local name = string.upper((person.model.Name:gsub("^Co%-Star ", "")))
	-- a rival wears the running score
	local me = Players.LocalPlayer
	local rival = me:GetAttribute("Rival") == person.model.Name
	if rival then
		name = `RIVAL {name}  {me:GetAttribute("RivalScore")}`
	end
	local px = 17
	local wide = math.max(64, #name * px * (if rival then 0.58 else 0.66) + 34)
	local g = Instance.new("BillboardGui")
	g.Name = "NameTag"
	g.Size = UDim2.fromOffset(wide, 30)
	g.StudsOffsetWorldSpace = V3(0, 2.5, 0)
	g.LightInfluence = 0
	g.Enabled = false
	local card = Instance.new("CanvasGroup")
	card.Name = "Card"
	card.Size = UDim2.fromScale(1, 1)
	card.BackgroundColor3 = P.ChocolateDark
	card.BorderSizePixel = 0
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0, 7)
	round.Parent = card
	local tab = Instance.new("Frame")
	tab.Size = UDim2.new(0, 10, 1, 0)
	tab.BorderSizePixel = 0
	tab.BackgroundColor3 = if ally then P.Teal elseif rival then P.Tomato else P.Mustard
	tab.Parent = card
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Position = UDim2.fromOffset(10, 1)
	l.Size = UDim2.new(1, -10, 1, -4)
	l.FontFace = Font.new("rbxasset://fonts/families/JosefinSans.json", Enum.FontWeight.Bold)
	l.TextSize = px
	l.TextColor3 = P.Cream
	l.Text = name
	l.Parent = card
	local back = Instance.new("Frame")
	back.AnchorPoint = Vector2.new(0, 1)
	back.Position = UDim2.new(0, 10, 1, 0)
	back.Size = UDim2.new(1, -10, 0, 5)
	back.BackgroundColor3 = P.Walnut
	back.BorderSizePixel = 0
	back.Visible = false
	local fill = Instance.new("Frame")
	fill.Name = "Fill"
	fill.Size = UDim2.fromScale(1, 1)
	fill.BorderSizePixel = 0
	fill.BackgroundColor3 = if ally then P.Teal else P.Tomato
	fill.Parent = back
	back.Parent = card
	card.Parent = g
	g.Parent = head
	person.tag, person.card, person.bar = g, card, back
	person.tagShown = false
	person.tagAlpha = -1
end

-- Only the few people nearest the lens are captioned, and captions fade with distance.
-- Nobody may stand between the lens and the player: anyone in the way turns to glass.
local function ghosts()
	local cam = Workspace.CurrentCamera
	local me = Players.LocalPlayer.Character
	local mine = me and me:FindFirstChild("HumanoidRootPart")
	if not cam or not (mine and mine:IsA("BasePart")) then
		return
	end
	local eye = cam.CFrame.Position
	local ray = mine.Position + V3(0, 1.5, 0) - eye
	local long = ray.Magnitude
	local scripted = cam.CameraType == Enum.CameraType.Scriptable or long > 40 or long < 1
	local dir = if long > 0 then ray / long else Vector3.zero
	for model, person in people do
		local root = person.root
		if model == me or not root or not root.Parent then
			continue
		end
		local rel = root.Position - eye
		local along = rel:Dot(dir)
		local off = (rel - dir * along).Magnitude
		local was = person.ghost == true
		-- Hysteresis margin keeps anyone near the cone edge from flipping back and forth.
		local inWay = if scripted
			then false
			elseif was then (along > -2.4 and along < long - 0.35 and off < 4.7)
			else (along > -1.8 and along < long - 0.7 and off < 4.0)
		if inWay ~= was then
			person.ghost = inWay
			local mod = if inWay then 0.8 else 0
			for _, part in person.ghostParts do
				part.LocalTransparencyModifier = mod
			end
			for _, sg in person.ghostGuis do
				sg.Enabled = not inWay
			end
		end
	end
end

local TAGS, TAG_NEAR, TAG_FAR = 4, 24, 46
local function captions()
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	-- the control room draws its own name tags
	local quiet = Players.LocalPlayer:GetAttribute("IsDirector") == true
	local list: { { p: Person, g: BillboardGui, d: number, at: Vector3 } } = {}
	for _, person in people do
		local g = person.tag
		local head = g and g.Parent
		if g and head and head:IsA("BasePart") then
			local at, seen = cam:WorldToViewportPoint(head.Position)
			local d = (head.Position - cam.Focus.Position).Magnitude
			if seen and d < TAG_FAR and not quiet then
				table.insert(list, { p = person, g = g, d = d, at = at })
			elseif person.tagShown then
				person.tagShown = false
				g.Enabled = false
			end
		end
	end
	table.sort(
		list,
		function(
			x: { p: Person, g: BillboardGui, d: number, at: Vector3 },
			y: { p: Person, g: BillboardGui, d: number, at: Vector3 }
		)
			return x.d < y.d
		end
	)
	local shown: { Vector3 } = {}
	for _, x in list do
		-- one tag per patch of screen: the nearest name wins and the rest wait their turn
		local room = #shown < TAGS
		for _, o in shown do
			if math.abs(o.X - x.at.X) < 130 and math.abs(o.Y - x.at.Y) < 44 then
				room = false
			end
		end
		if x.p.tagShown ~= room then
			x.p.tagShown = room
			x.g.Enabled = room
		end
		if room then
			table.insert(shown, x.at)
			local card = x.p.card
			if card then
				local alpha = math.clamp((x.d - TAG_NEAR) / (TAG_FAR - TAG_NEAR), 0, 1)
				if math.abs(alpha - x.p.tagAlpha) > 0.01 then
					x.p.tagAlpha = alpha
					card.GroupTransparency = alpha
				end
			end
		end
	end
end

local function cacheVisuals(person: Person)
	local parts: { BasePart } = {}
	local guis: { SurfaceGui } = {}
	local prisms: { { part: MeshPart, phase: number } } = {}
	for _, x in person.list do
		if x:IsA("BasePart") then
			table.insert(parts, x)
			if x:IsA("MeshPart") then
				local ph = x:GetAttribute("Prism")
				if type(ph) == "number" then
					table.insert(prisms, { part = x, phase = ph })
				end
			end
		end
		for _, d in x:GetDescendants() do
			if d:IsA("SurfaceGui") then
				table.insert(guis, d)
			elseif d:IsA("BasePart") then
				table.insert(parts, d)
			end
		end
	end
	person.ghostParts = parts
	person.ghostGuis = guis
	person.prisms = prisms
end

local function cacheMotors(person: Person)
	local model = person.model
	local root = model:FindFirstChild("HumanoidRootPart")
	person.root = if root and root:IsA("BasePart") then root else nil
	if person.block then
		local torso = model:FindFirstChild("Torso")
		local function m6(host: Instance?, name: string): Motor6D?
			local m = host and host:FindFirstChild(name)
			return if m and m:IsA("Motor6D") then m else nil
		end
		person.motors = {
			root = m6(root, "RootJoint"),
			neck = m6(torso, "Neck"),
			la = m6(torso, "Left Shoulder"),
			ra = m6(torso, "Right Shoulder"),
			ll = m6(torso, "Left Hip"),
			rl = m6(torso, "Right Hip"),
		}
	else
		local raHost = model:FindFirstChild("RightUpperArm")
		local laHost = model:FindFirstChild("LeftUpperArm")
		local ra = raHost and raHost:FindFirstChild("RightShoulder")
		local la = laHost and laHost:FindFirstChild("LeftShoulder")
		person.r15Ra = if ra and ra:IsA("Motor6D") then ra else nil
		person.r15La = if la and la:IsA("Motor6D") then la else nil
	end
end

local function redress(person: Person)
	for _, x in person.list do
		x:Destroy()
	end
	person.list = {}
	person.ghost = nil
	local model = person.model
	local outfit = model:GetAttribute("Outfit") :: string?
	local mutation = model:GetAttribute("Mutation") :: string?
	local look = Cast.look(outfit, mutation, person.seed)
	person.look = look
	local bow, sharp, armed =
		model:GetAttribute("HasBow") == true,
		model:GetAttribute("SharpAxe") == true,
		model:GetAttribute("Armed") == true
	if person.block then
		local got: { BasePart } = {}
		for i, n in LIMB do
			local p = model:FindFirstChild(n) :: BasePart?
			if not p then
				return
			end
			got[i] = p
			Dress.hide(p)
		end
		dressLimbs(
			{ Torso = got[1], Head = got[2], LA = got[3], RA = got[4], LL = got[5], RL = got[6] },
			look,
			person.list
		)
		if armed then
			gear(got[4], got[3], bow, sharp, person.list)
		end
		if not person.tag then
			nameTag(person)
		end
		cacheVisuals(person)
		cacheMotors(person)
		return
	end
	-- a player's own avatar: show costume shells over it, their head stays theirs
	local T = Cast.templates
	local upper = model:FindFirstChild("UpperTorso") :: BasePart?
	local shell: MeshPart? = T.ShellTorso
	if not (upper and shell) then
		return
	end
	local shirt = if outfit == nil or outfit == "Contestant" then P.Mustard else look.shirt
	-- the show dresses you: body and clothes make way for the costume, face and hair stay yours
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Head" and d.Parent ~= nil then
			local worn = d.Parent
			if worn:IsA("Accessory") then
				local onHead = d:FindFirstChildWhichIsA("WrapLayer") == nil
					and (
						d:FindFirstChild("HatAttachment")
						or d:FindFirstChild("HairAttachment")
						or d:FindFirstChild("FaceFrontAttachment")
						or d:FindFirstChild("FaceCenterAttachment")
					)
				if not onHead then
					Dress.hide(d)
					d.Transparency = 1 -- the camera resets LocalTransparencyModifier on avatars
					local wrap = d:FindFirstChildWhichIsA("WrapLayer")
					if wrap then
						wrap.Enabled = false
					end
				end
			elseif worn == model and d.Name ~= "HumanoidRootPart" then
				d.LocalTransparencyModifier = 1
				d.Transparency = 1
			end
		end
	end
	local suit = { fit(shell, upper, 1.14, shirt, person.list) }
	local lower = model:FindFirstChild("LowerTorso") :: BasePart?
	if lower then
		table.insert(suit, fit(shell, lower, 1.12, look.pants, person.list, CF(0, 0.05, 0)))
	end
	for _, side in { "Left", "Right" } do
		for _, spec in
			{
				{ "UpperArm", "ShellUpper", 1.16, shirt },
				{ "LowerArm", "ShellFlare", 1.24, shirt },
				{ "UpperLeg", "ShellUpper", 1.16, look.pants },
				{ "LowerLeg", "ShellFlare", 1.34, look.pants },
			}
		do
			local p = model:FindFirstChild(side .. (spec[1] :: string)) :: BasePart?
			if p then
				table.insert(suit, fit(T[spec[2] :: string], p, spec[3] :: number, spec[4] :: Color3, person.list))
			end
		end
		local hand = model:FindFirstChild(side .. "Hand") :: BasePart?
		local mitt: MeshPart? = T.Hand
		if hand and mitt then
			local m = fit(mitt, hand, 1, P.Cream, person.list)
			m.Size = mitt.Size * (hand.Size.X / mitt.Size.X) * 1.15
		end
		local foot = model:FindFirstChild(side .. "Foot") :: BasePart?
		local boot: MeshPart? = T.Shoe
		if foot and boot then
			local m = fit(boot, foot, 1, Color3.new(1, 1, 1), person.list)
			local k = foot.Size.X / boot.Size.X * 1.15
			m.Size = boot.Size * k
			m.CFrame = foot.CFrame * CF(0, (m.Size.Y - foot.Size.Y) / 2, -0.12)
		end
	end
	if T.TorsoTrim then
		local k = upper.Size / V3(2, 1.6, 1)
		local m = fit(T.TorsoTrim, upper, 1, Color3.new(1, 1, 1), person.list)
		m.Size = T.TorsoTrim.Size * V3(k.X * 1.14, k.Y * 0.86, k.Z * 1.16)
		numberOn(m, look.number)
	end
	local head = model:FindFirstChild("Head") :: BasePart?
	if head and look.hat and T["Hat" .. look.hat] then
		local m = Mesh.attach(T["Hat" .. look.hat], head, CF(0, 0.12, 0), head.Size.X / 1.3)
		m.Color = shirt
		table.insert(person.list, m)
	end
	finish(mutation, suit, upper, person.list)
	local hand = model:FindFirstChild("RightHand") :: BasePart?
	if hand and armed then
		gear(hand, model:FindFirstChild("LeftHand") :: BasePart?, bow, sharp, person.list)
	end
	cacheVisuals(person)
	cacheMotors(person)
end

local flying: { { p: Puppet, at: CFrame, vel: Vector3, spin: Vector3, born: number, floor: number, landed: number? } } =
	{}
-- Cartoon exit: they sail off, bounce once and vanish in a puff.
function Cast.knock(look: Look, at: CFrame, dir: Vector3)
	if #flying > 6 then
		return
	end
	local p = Cast.puppet(look, at, Cast.panic(0, 16), Workspace)
	table.insert(flying, {
		p = p,
		at = at,
		vel = dir * 26 + V3(0, 44, 0),
		spin = V3(-9, 3, 2),
		born = os.clock(),
		floor = at.Position.Y - 1.6,
	})
end

function Cast.swing(model: Model)
	local p = people[model]
	if p then
		p.swingAt = os.clock()
	end
end
-- Everyone on the show right now, for the tape machine.
function Cast.each(fn: (Model, Look, CFrame, number) -> ())
	for model, person in people do
		local root = model.PrimaryPart
		local look = person.look
		if look and root and not person.dead then
			local on = person.block
			if not on then
				local plr = Players:GetPlayerFromCharacter(model)
				on = plr ~= nil and plr:GetAttribute("InMatch") == true and plr:GetAttribute("IsDirector") ~= true
			end
			if on then
				local v = root.AssemblyLinearVelocity * V3(1, 0, 1)
				fn(model, look, root.CFrame, if person.block then person.speed else v.Magnitude)
			end
		end
	end
end
-- A contestant at a given moment; `u` is how far through a mallet swing they are.
function Cast.actor(t: number, speed: number, u: number): Pose
	local pose = if speed > 1.5 then Cast.run(t, speed) else Cast.idle(t, 0)
	if u > 0 and u < 1 then
		whack(pose, u)
	end
	return pose
end
function Cast.lookOf(model: Model): Look?
	local p = people[model]
	return p and p.look
end

local function watch(model: Model, block: boolean)
	local known = people[model]
	local who: Person = known
		or {
			model = model,
			root = nil,
			block = block,
			sig = "",
			list = {},
			ghostParts = {},
			ghostGuis = {},
			prisms = {},
			motors = nil,
			r15Ra = nil,
			r15La = nil,
			swingAt = -9,
			seed = seedOf(model.Name),
			dead = false,
			tagShown = false,
			tagAlpha = -1,
			speed = 0,
			hurtAt = -9,
			hp = 100,
		}
	if not known then
		people[model] = who
		local hum = model:FindFirstChildOfClass("Humanoid")
		if hum and block then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			who.hp = hum.Health
			hum.HealthChanged:Connect(function(h)
				if h < who.hp - 0.5 then
					who.hurtAt = os.clock()
				end
				who.hp = h
				local bar = who.bar
				if bar then
					bar.Visible = h < hum.MaxHealth
					local f = bar:FindFirstChild("Fill") :: Frame?
					if f then
						f.Size = UDim2.fromScale(math.clamp(h / hum.MaxHealth, 0, 1), 1)
					end
				end
				if h <= 0 and not who.dead then
					who.dead = true
					local root = model.PrimaryPart
					if root and who.look then
						local cam = Workspace.CurrentCamera
						local away = if cam then (root.Position - cam.CFrame.Position) * V3(1, 0, 1) else V3(0, 0, -1)
						local dir = (if away.Magnitude > 0.1 then away.Unit else V3(0, 0, -1))
							+ V3(sin(who.seed), 0, cos(who.seed)) * 0.5
						for _, d in model:GetDescendants() do
							if d:IsA("BasePart") then
								d.LocalTransparencyModifier = 1
							elseif d:IsA("BillboardGui") or d:IsA("SurfaceGui") then
								d.Enabled = false
							end
						end
						Cast.knock(who.look, root.CFrame, dir)
						local ko = Cast.onKO
						if ko then
							ko(root.Position, model)
						end
					end
				end
			end)
		end
	end
	local a = model
	local sig = `{a:GetAttribute("Outfit")}|{a:GetAttribute("Mutation")}|{a:GetAttribute("HasBow")}|{a:GetAttribute(
		"SharpAxe"
	)}|{a:GetAttribute("Armed")}`
	if sig ~= who.sig and not who.dead then
		who.sig = sig
		redress(who)
	end
end

local function apply(motors: Motors, pose: Pose)
	if motors.root then
		motors.root.Transform = pose.root
	end
	if motors.neck then
		motors.neck.Transform = pose.neck
	end
	if motors.la then
		motors.la.Transform = pose.la
	end
	if motors.ra then
		motors.ra.Transform = pose.ra
	end
	if motors.ll then
		motors.ll.Transform = pose.ll
	end
	if motors.rl then
		motors.rl.Transform = pose.rl
	end
end

local function stepPeople(dt: number)
	local now = os.clock()
	local cam = Workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	for model, person in people do
		if not model.Parent then
			people[model] = nil
			continue
		end
		if person.dead then
			continue
		end
		local root = person.root
		if not root or not root.Parent then
			cacheMotors(person)
			root = person.root
		end
		if not root then
			continue
		end
		if #person.prisms > 0 then
			for _, pr in person.prisms do
				pr.part.Color = Color3.fromHSV((pr.phase + now * 0.25) % 1, 0.5, 1)
			end
		end
		local u = (now - person.swingAt) / 0.5
		if not person.block then
			if u < 1 then
				local pose = Cast.idle(0, 0)
				whack(pose, u)
				if person.r15Ra then
					person.r15Ra.Transform = pose.ra
				end
				if person.r15La then
					person.r15La.Transform = pose.la
				end
			end
			continue
		end
		if (root.Position - eye).Magnitude > 260 then
			continue
		end
		local last = person.last or root.Position
		local v = ((root.Position - last) * V3(1, 0, 1)).Magnitude / math.max(dt, 1 / 240)
		person.last = root.Position
		person.speed += (math.min(v, 30) - person.speed) * math.min(1, dt * 10)
		local scared = false
		for _, at in Cast.panicAt do
			if (at - root.Position).Magnitude < 22 then
				scared = true
				break
			end
		end
		local t = now + person.seed % 10
		local pose = if scared
			then Cast.panic(t, person.speed)
			elseif person.speed > 1.5 then Cast.run(t, person.speed)
			else Cast.idle(t, person.seed % 6)
		if u < 1 then
			whack(pose, u)
		end
		local h = (now - person.hurtAt) / 0.3
		if h < 1 then
			pose.root *= CF(0, 0, 0.5 * (1 - h)) * ANG(0.45 * (1 - h), 0, sin(h * 20) * 0.15)
			pose.neck *= ANG(-0.5 * (1 - h), 0, 0)
		end
		if person.motors then
			apply(person.motors, pose)
		end
	end
end

local function stepFlying(dt: number)
	local now = os.clock()
	for i = #flying, 1, -1 do
		local f = flying[i]
		local age = now - f.born
		if not f.landed then
			f.vel += V3(0, -110 * dt, 0)
			f.at = CF(f.vel * dt) * f.at
			f.at *= ANG(f.spin.X * dt, f.spin.Y * dt, f.spin.Z * dt)
			if f.at.Position.Y < f.floor and f.vel.Y < 0 then
				if f.vel.Y < -34 then
					f.vel = V3(f.vel.X * 0.5, 17, f.vel.Z * 0.5)
					f.spin *= 0.6
				else
					f.landed = now
				end
			end
		end
		Cast.pose(
			f.p,
			f.at,
			if f.landed
				then {
					root = ID,
					neck = ANG(0.3, 0, 0),
					la = ANG(0, 0, -1.4),
					ra = ANG(0, 0, 1.4),
					ll = ANG(0, 0, -0.4),
					rl = ANG(0, 0, 0.4),
				}
				else Cast.panic(now, 14)
		)
		if (f.landed and now - f.landed > 0.7) or age > 4 then
			local poof = Cast.onPoof
			if poof then
				poof(f.at.Position)
			end
			f.p.model:Destroy()
			table.remove(flying, i)
		end
	end
end

function Cast.start(templates: { [string]: MeshPart })
	Cast.templates = templates
	RunService.Stepped:Connect(function(_, dt)
		stepPeople(dt)
		stepFlying(dt)
	end)
	task.spawn(function()
		while true do
			for _, plr in Players:GetPlayers() do
				local ch = plr.Character
				if ch and ch.Parent and ch:FindFirstChild("Head") then
					watch(ch, false)
				end
			end
			local folder = Workspace:FindFirstChild("MatchRuntime")
			if folder then
				for _, m in folder:GetChildren() do
					if m:IsA("Model") and m:GetAttribute("BlockRig") then
						watch(m, true)
					end
				end
			end
			captions()
			for _ = 1, 3 do
				ghosts()
				task.wait(0.07)
			end
		end
	end)
end

return Cast
