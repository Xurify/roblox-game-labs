--!strict
-- Client visuals and game feel: spell primitives, reaction explosions, hit-stop camera kick,
-- telegraphs, weather particles, overhead HP/aura/armor bars and soft-lock highlights.
local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config)
local Theme = require(script.Parent.Theme)

local LocalPlayer = Players.LocalPlayer

local FX = {}

local fxFolder: Folder
do
	local existing = Workspace:FindFirstChild("ClientFX")
	if existing and existing:IsA("Folder") then
		fxFolder = existing
	else
		local f = Instance.new("Folder")
		f.Name = "ClientFX"
		f.Parent = Workspace
		fxFolder = f
	end
end

local shakeTrauma = 0
local hitStopUntil = 0
local lockModel: Model? = nil
local lockHighlight: Highlight? = nil
local lockRing: Part? = nil
local weatherPart: Part? = nil

type BarHandles = {
	gui: BillboardGui,
	nameLabel: TextLabel,
	hpFill: Frame,
	armorBg: Frame,
	armorFill: Frame,
	auraBadge: TextLabel,
	conns: { RBXScriptConnection },
}

local bars: { [Model]: BarHandles } = {}

local function myId(): string
	return `p:{LocalPlayer.UserId}`
end

local function makePart(
	size: Vector3,
	cframe: CFrame,
	color: Color3,
	material: Enum.Material,
	shape: Enum.PartType?
): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = cframe
	p.Color = color
	p.Material = material
	if shape then
		p.Shape = shape
	end
	p.Parent = fxFolder
	return p
end

local function burstParticles(parent: BasePart, color: Color3, count: number, speed: number, lifetime: number)
	local pe = Instance.new("ParticleEmitter")
	pe.Color = ColorSequence.new(color, Color3.new(1, 1, 1))
	pe.LightEmission = 0.85
	pe.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.9),
		NumberSequenceKeypoint.new(1, 0),
	})
	pe.Lifetime = NumberRange.new(lifetime * 0.5, lifetime)
	pe.Speed = NumberRange.new(speed * 0.4, speed)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Rate = 0
	pe.Parent = parent
	pe:Emit(count)
end

local function addShake(amount: number)
	shakeTrauma = math.min(1, shakeTrauma + amount)
end

local function floatingText(pos: Vector3, text: string, color: Color3, big: boolean, duration: number)
	local anchor = makePart(Vector3.new(0.2, 0.2, 0.2), CFrame.new(pos), color, Enum.Material.SmoothPlastic)
	anchor.Transparency = 1
	local bb = Instance.new("BillboardGui")
	bb.Size = if big then UDim2.fromOffset(220, 48) else UDim2.fromOffset(110, 32)
	bb.AlwaysOnTop = true
	bb.MaxDistance = 160
	bb.Parent = anchor

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.Text = text
	label.TextColor3 = color
	label.TextStrokeTransparency = 0.15
	label.TextStrokeColor3 = Color3.fromRGB(10, 12, 18)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Parent = bb

	TweenService:Create(
		anchor,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ CFrame = CFrame.new(pos + Vector3.new(0, if big then 7 else 4.2, 0)) }
	):Play()
	TweenService:Create(
		label,
		TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ TextTransparency = 1, TextStrokeTransparency = 1 }
	):Play()
	Debris:AddItem(anchor, duration + 0.05)
end

local function expandingRing(pos: Vector3, startR: number, endR: number, color: Color3, duration: number)
	local ring = makePart(
		Vector3.new(0.4, startR * 2, startR * 2),
		CFrame.new(pos + Vector3.new(0, 0.3, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		color,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	ring.Transparency = 0.25
	TweenService:Create(ring, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.15, endR * 2, endR * 2),
		Transparency = 1,
	}):Play()
	Debris:AddItem(ring, duration + 0.05)
end

local function beamSegment(a: Vector3, b: Vector3, color: Color3, width: number, duration: number)
	local diff = b - a
	local len = diff.Magnitude
	if len < 0.2 then
		return
	end
	local seg = makePart(Vector3.new(width, width, len), CFrame.lookAt((a + b) * 0.5, b), color, Enum.Material.Neon)
	seg.Transparency = 0.1
	TweenService:Create(seg, TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.new(0.05, 0.05, len),
		Transparency = 1,
	}):Play()
	Debris:AddItem(seg, duration + 0.05)
end

local function trailColor(payload: { [string]: any }, fallback: Color3): Color3
	if payload.mut == "Prismatic" then
		return Color3.fromHSV((os.clock() * 0.8) % 1, 0.85, 1)
	end
	local trailName = payload.trail
	if type(trailName) == "string" and trailName ~= "Default" then
		local trails: { [string]: { number } } = Config.Trails :: any
		local t = trails[trailName]
		if t then
			return Color3.fromRGB(t[1], t[2], t[3])
		end
	end
	return fallback
end

local function playCast(payload: { [string]: any })
	local element = tostring(payload.el or "Fire")
	local baseColor = Theme.elementColor(element)
	local accentColor = trailColor(payload, baseColor)
	local shape = tostring(payload.shape or "Zone")
	local fromPos = if typeof(payload.from) == "Vector3" then payload.from else nil
	local toPos = if typeof(payload.to) == "Vector3" then payload.to else nil
	if not fromPos or not toPos then
		return
	end
	if shape == "Cone" then
		local range = tonumber(payload.range) or 22
		local angle = tonumber(payload.angle) or 60
		local flatDir = Vector3.new(toPos.X - fromPos.X, 0, toPos.Z - fromPos.Z)
		local unit = if flatDir.Magnitude > 0.1 then flatDir.Unit else Vector3.new(0, 0, -1)
		for i = -2, 2 do
			local yaw = math.rad(i * (angle / 4))
			local dir = (CFrame.Angles(0, yaw, 0):VectorToWorldSpace(unit)).Unit
			local mid = fromPos + dir * (range * 0.5)
			local jet = makePart(
				Vector3.new(2.2, 1.4, range),
				CFrame.lookAt(mid, mid + dir),
				if i == 0 then accentColor else baseColor,
				Enum.Material.Neon
			)
			jet.Transparency = 0.35
			if i == 0 then
				burstParticles(jet, accentColor, 14, 24, 0.4)
			end
			TweenService:Create(jet, TweenInfo.new(0.28, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Size = Vector3.new(4.2, 2.2, range * 1.05),
				Transparency = 1,
			}):Play()
			Debris:AddItem(jet, 0.32)
		end
	elseif shape == "Chain" then
		local pts = payload.points
		if type(pts) == "table" and #pts >= 2 then
			for i = 1, #pts - 1 do
				local p1 = pts[i]
				local p2 = pts[i + 1]
				if typeof(p1) == "Vector3" and typeof(p2) == "Vector3" then
					local mid = (p1 + p2) * 0.5 + Vector3.new(math.random(-2, 2), math.random(1, 3), math.random(-2, 2))
					beamSegment(p1, mid, accentColor, 0.55, 0.28)
					beamSegment(mid, p2, baseColor, 0.55, 0.28)
					expandingRing(p2, 0.8, 4.5, accentColor, 0.25)
				end
			end
		else
			beamSegment(fromPos, toPos, accentColor, 0.55, 0.25)
		end
	else -- Zone, Cloud, Slam
		local radius = tonumber(payload.r) or 8
		beamSegment(fromPos, toPos + Vector3.new(0, 1.2, 0), accentColor, 0.35, 0.18)
		expandingRing(toPos, 1.5, radius, baseColor, 0.35)
		local core = makePart(
			Vector3.new(radius * 0.7, if shape == "Slam" then 4 else 2, radius * 0.7),
			CFrame.new(toPos + Vector3.new(0, 1.2, 0)),
			accentColor,
			Enum.Material.Neon,
			Enum.PartType.Ball
		)
		core.Transparency = 0.45
		burstParticles(core, baseColor, if shape == "Cloud" then 18 else 12, 16, 0.55)
		TweenService:Create(core, TweenInfo.new(0.35, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.new(radius * 1.5, 1, radius * 1.5),
			Transparency = 1,
		}):Play()
		Debris:AddItem(core, 0.4)
		if shape == "Slam" and payload.by == myId() then
			addShake(0.28)
		end
	end
end

local function playReact(payload: { [string]: any })
	local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
	if not pos then
		return
	end
	local color = Theme.rgb(payload.color)
	local radius = math.max(tonumber(payload.r) or 6, 4)
	local tier = tonumber(payload.tier) or 1
	local name = tostring(payload.name or "REACTION")
	local cross = payload.cross == true

	expandingRing(pos, 1.5, radius * 1.15, color, 0.45)
	local orb = makePart(
		Vector3.new(2, 2, 2),
		CFrame.new(pos + Vector3.new(0, 1.5, 0)),
		color,
		Enum.Material.Neon,
		Enum.PartType.Ball
	)
	orb.Transparency = 0.2
	burstParticles(orb, color, 12 + tier * 10, 18 + tier * 8, 0.65)
	TweenService:Create(orb, TweenInfo.new(0.4, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
		Size = Vector3.new(radius * 1.3, radius * 1.3, radius * 1.3),
		Transparency = 1,
	}):Play()
	Debris:AddItem(orb, 0.45)

	local label = if cross then `COMBO: {string.upper(name)}!` else `{string.upper(name)}!`
	floatingText(pos + Vector3.new(0, 3.5, 0), label, if cross then Theme.Gold else color, tier >= 2 or cross, 1.05)

	if payload.by == myId() or cross then
		addShake(0.18 + tier * 0.16)
		if tier >= 2 then
			hitStopUntil = os.clock() + Config.Combat.HitStopSeconds
		end
	end
end

local function playTelegraph(payload: { [string]: any })
	local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
	if not pos then
		return
	end
	local radius = tonumber(payload.r) or 12
	local seconds = tonumber(payload.seconds) or 1.2

	-- Outer danger outline ring
	local outer = makePart(
		Vector3.new(0.25, radius * 2, radius * 2),
		CFrame.new(pos + Vector3.new(0, 0.15, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Theme.Red,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	outer.Transparency = 0.72

	-- Inner fill expanding to outer edge over `seconds` (1.2 s read window)
	local fill = makePart(
		Vector3.new(0.32, 1, 1),
		CFrame.new(pos + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color3.fromRGB(255, 70, 50),
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	fill.Transparency = 0.45
	TweenService:Create(fill, TweenInfo.new(seconds, Enum.EasingStyle.Linear), {
		Size = Vector3.new(0.32, radius * 2, radius * 2),
		Transparency = 0.2,
	}):Play()
	Debris:AddItem(outer, seconds + 0.08)
	Debris:AddItem(fill, seconds + 0.08)
end

local function applyVelocity(v: Vector3, isDash: boolean)
	local char = LocalPlayer.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not root or not root:IsA("BasePart") then
		return
	end
	if isDash then
		root.AssemblyLinearVelocity = Vector3.new(v.X, math.max(root.AssemblyLinearVelocity.Y, 6), v.Z)
		local p = makePart(Vector3.new(2, 3, 2), root.CFrame, Theme.Accent, Enum.Material.Neon)
		p.Transparency = 0.45
		TweenService:Create(p, TweenInfo.new(0.25), { Transparency = 1, Size = Vector3.new(0.5, 3, 0.5) }):Play()
		Debris:AddItem(p, 0.3)
	else
		root.AssemblyLinearVelocity = v
	end
end

local function setWeather(weather: string)
	if weatherPart then
		weatherPart:Destroy()
		weatherPart = nil
	end
	if weather == "Clear" or weather == "" then
		return
	end
	local p = makePart(Vector3.new(70, 1, 70), CFrame.new(0, 40, 0), Color3.new(1, 1, 1), Enum.Material.SmoothPlastic)
	p.Transparency = 1
	local pe = Instance.new("ParticleEmitter")
	pe.EmissionDirection = Enum.NormalId.Bottom
	pe.Lifetime = NumberRange.new(1.2, 2.2)
	pe.Rate = 75
	if weather == "Rain" then
		pe.Color = ColorSequence.new(Color3.fromRGB(130, 190, 255))
		pe.Speed = NumberRange.new(38, 52)
		pe.Size = NumberSequence.new(0.25)
	elseif weather == "Snow" then
		pe.Color = ColorSequence.new(Color3.fromRGB(235, 250, 255))
		pe.Speed = NumberRange.new(10, 18)
		pe.Size = NumberSequence.new(0.55)
	elseif weather == "Heatwave" then
		pe.Color = ColorSequence.new(Color3.fromRGB(255, 130, 40))
		pe.Speed = NumberRange.new(8, 16)
		pe.Size = NumberSequence.new(0.45)
		pe.LightEmission = 0.9
	else -- Smog
		pe.Color = ColorSequence.new(Color3.fromRGB(130, 220, 70))
		pe.Speed = NumberRange.new(6, 12)
		pe.Size = NumberSequence.new(1.1)
	end
	pe.Parent = p
	weatherPart = p
end

function FX.handle(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local t = payload.t
	if t == "cast" then
		playCast(payload)
	elseif t == "react" then
		playReact(payload)
	elseif t == "hit" then
		local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
		if pos then
			local n = tonumber(payload.n) or 0
			local react = payload.react == true
			local jitter = Vector3.new(math.random(-15, 15) * 0.1, 2.5, math.random(-15, 15) * 0.1)
			floatingText(
				pos + jitter,
				tostring(n),
				if react then Theme.Gold else Color3.fromRGB(255, 245, 230),
				react,
				0.75
			)
		end
	elseif t == "ko" then
		local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
		if pos then
			expandingRing(pos, 1, 10, Theme.Gold, 0.5)
			floatingText(pos + Vector3.new(0, 4, 0), `KO! {tostring(payload.name or "")}`, Theme.Gold, true, 1.1)
			if payload.by == myId() then
				addShake(0.45)
			end
		end
	elseif t == "telegraph" then
		playTelegraph(payload)
	elseif t == "slam" then
		local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
		if pos then
			local r = tonumber(payload.r) or 12
			expandingRing(pos, 2, r * 1.15, Theme.Red, 0.45)
			addShake(0.4)
		end
	elseif t == "aura" then
		local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
		local aura = tostring(payload.aura or "")
		if pos and aura ~= "" then
			local c = Theme.elementColor(aura)
			expandingRing(pos, 2, 11, c, 0.5)
			floatingText(pos + Vector3.new(0, 8, 0), `AURA: {string.upper(aura)}`, c, true, 1.2)
		end
	elseif t == "bank" then
		local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
		if pos then
			expandingRing(pos, 1, 12, Theme.Accent, 0.55)
			floatingText(pos + Vector3.new(0, 5, 0), "SHARDS BANKED!", Theme.Accent, true, 1.1)
		end
	elseif t == "mutation" then
		local color = Theme.rgb(payload.color)
		local char = LocalPlayer.Character
		local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			expandingRing(root.Position, 1, 14, color, 0.7)
			floatingText(
				root.Position + Vector3.new(0, 6, 0),
				`MUTATION: {tostring(payload.name or "")}!`,
				color,
				true,
				1.5
			)
		end
	elseif t == "weather" then
		setWeather(tostring(payload.weather or "Clear"))
	elseif t == "impulse" and typeof(payload.v) == "Vector3" then
		applyVelocity(payload.v, false)
	elseif t == "dash" and typeof(payload.v) == "Vector3" then
		applyVelocity(payload.v, true)
	end
end

---------------------------------------------------------------------------
-- Combatant overhead HP / Armor / Elemental Aura bars + soft-lock visual
---------------------------------------------------------------------------

local function updateBar(model: Model)
	local h = bars[model]
	if not h then
		return
	end
	local ko = model:GetAttribute("KO") == true
	h.gui.Enabled = not ko
	local hp = tonumber(model:GetAttribute("HP")) or 100
	local maxHp = math.max(1, tonumber(model:GetAttribute("MaxHP")) or 100)
	local frac = math.clamp(hp / maxHp, 0, 1)
	h.hpFill.Size = UDim2.fromScale(frac, 1)

	local maxArmor = tonumber(model:GetAttribute("MaxArmor")) or 0
	if maxArmor > 0 then
		h.armorBg.Visible = true
		local armor = tonumber(model:GetAttribute("Armor")) or 0
		h.armorFill.Size = UDim2.fromScale(math.clamp(armor / maxArmor, 0, 1), 1)
		h.armorFill.BackgroundColor3 = if armor > 0 then Theme.Accent else Theme.Gold
	else
		h.armorBg.Visible = false
	end

	local aura = tostring(model:GetAttribute("Aura") or "")
	if aura ~= "" then
		h.auraBadge.Visible = true
		h.auraBadge.Text = string.upper(aura)
		local c = Theme.elementColor(aura)
		h.auraBadge.BackgroundColor3 = c
		h.auraBadge.TextColor3 = Color3.fromRGB(16, 20, 30)
	else
		h.auraBadge.Visible = false
	end
end

local function attachBar(inst: Instance)
	if not inst:IsA("Model") or bars[inst] then
		return
	end
	if inst == LocalPlayer.Character then
		return
	end
	local root = inst:FindFirstChild("HumanoidRootPart") or inst.PrimaryPart
	if not root or not root:IsA("BasePart") then
		return
	end
	local isBoss = inst:GetAttribute("Boss") == true
	local bb = Instance.new("BillboardGui")
	bb.Name = "CombatantHud"
	bb.Adornee = root
	bb.Size = if isBoss then UDim2.fromOffset(180, 62) else UDim2.fromOffset(130, 48)
	bb.StudsOffsetWorldSpace = Vector3.new(0, if isBoss then 11.5 else 4.8, 0)
	bb.AlwaysOnTop = isBoss
	bb.MaxDistance = if isBoss then 180 else 110
	bb.Parent = root

	local auraBadge = Instance.new("TextLabel")
	auraBadge.Size = UDim2.fromOffset(78, 18)
	auraBadge.Position = UDim2.fromScale(0.5, 0)
	auraBadge.AnchorPoint = Vector2.new(0.5, 0)
	auraBadge.Font = Enum.Font.GothamBlack
	auraBadge.TextSize = 12
	auraBadge.Visible = false
	Theme.corner(auraBadge, 6)
	auraBadge.Parent = bb

	local nameLabel = Instance.new("TextLabel")
	nameLabel.Size = UDim2.new(1, 0, 0, 16)
	nameLabel.Position = UDim2.fromOffset(0, 19)
	nameLabel.BackgroundTransparency = 1
	nameLabel.Text = tostring(inst:GetAttribute("DisplayName") or inst.Name)
	nameLabel.TextColor3 = if isBoss then Theme.Gold else Theme.Text
	nameLabel.TextStrokeTransparency = 0.2
	nameLabel.Font = Enum.Font.GothamBold
	nameLabel.TextSize = if isBoss then 14 else 12
	nameLabel.Parent = bb

	local hpBg = Instance.new("Frame")
	hpBg.Size = UDim2.new(1, 0, 0, 8)
	hpBg.Position = UDim2.fromOffset(0, 36)
	hpBg.BackgroundColor3 = Color3.fromRGB(20, 24, 34)
	hpBg.BorderSizePixel = 0
	Theme.corner(hpBg, 4)
	hpBg.Parent = bb

	local hpFill = Instance.new("Frame")
	hpFill.Size = UDim2.fromScale(1, 1)
	hpFill.BackgroundColor3 = if isBoss then Theme.Orange else Theme.Red
	hpFill.BorderSizePixel = 0
	Theme.corner(hpFill, 4)
	hpFill.Parent = hpBg

	local armorBg = Instance.new("Frame")
	armorBg.Size = UDim2.new(1, 0, 0, 6)
	armorBg.Position = UDim2.fromOffset(0, 46)
	armorBg.BackgroundColor3 = Color3.fromRGB(16, 20, 30)
	armorBg.BorderSizePixel = 0
	armorBg.Visible = false
	Theme.corner(armorBg, 3)
	armorBg.Parent = bb

	local armorFill = Instance.new("Frame")
	armorFill.Size = UDim2.fromScale(1, 1)
	armorFill.BackgroundColor3 = Theme.Accent
	armorFill.BorderSizePixel = 0
	Theme.corner(armorFill, 3)
	armorFill.Parent = armorBg

	local conns: { RBXScriptConnection } = {}
	for _, attr in { "HP", "MaxHP", "Armor", "MaxArmor", "Aura", "KO" } do
		table.insert(
			conns,
			inst:GetAttributeChangedSignal(attr):Connect(function()
				updateBar(inst)
			end)
		)
	end
	bars[inst] = {
		gui = bb,
		nameLabel = nameLabel,
		hpFill = hpFill,
		armorBg = armorBg,
		armorFill = armorFill,
		auraBadge = auraBadge,
		conns = conns,
	}
	updateBar(inst)
end

local function detachBar(inst: Instance)
	if not inst:IsA("Model") then
		return
	end
	local h = bars[inst]
	if not h then
		return
	end
	bars[inst] = nil
	for _, conn in h.conns do
		conn:Disconnect()
	end
	if h.gui.Parent then
		h.gui:Destroy()
	end
end

function FX.setLockTarget(model: Model?)
	if model == lockModel then
		return
	end
	lockModel = model
	if lockHighlight then
		lockHighlight:Destroy()
		lockHighlight = nil
	end
	if lockRing then
		lockRing:Destroy()
		lockRing = nil
	end
	if not model then
		return
	end
	local hl = Instance.new("Highlight")
	hl.Name = "SoftLockHighlight"
	hl.FillTransparency = 0.85
	hl.FillColor = Theme.Gold
	hl.OutlineColor = Theme.Gold
	hl.OutlineTransparency = 0
	hl.Adornee = model
	hl.Parent = fxFolder
	lockHighlight = hl

	local ring = makePart(
		Vector3.new(0.2, 6, 6),
		CFrame.new(0, -100, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Theme.Gold,
		Enum.Material.Neon,
		Enum.PartType.Cylinder
	)
	ring.Transparency = 0.35
	lockRing = ring
end

function FX.start()
	for _, inst in CollectionService:GetTagged("Combatant") do
		attachBar(inst)
	end
	CollectionService:GetInstanceAddedSignal("Combatant"):Connect(attachBar)
	CollectionService:GetInstanceRemovedSignal("Combatant"):Connect(detachBar)

	RunService.RenderStepped:Connect(function(dt: number)
		-- Keep soft-lock ring glued under the locked target
		if lockRing and lockModel then
			local root = lockModel:FindFirstChild("HumanoidRootPart") or lockModel.PrimaryPart
			if root and root:IsA("BasePart") and lockModel:GetAttribute("KO") ~= true then
				local isBoss = lockModel:GetAttribute("Boss") == true
				local dia = if isBoss then 13 else 5.5
				local pulse = 1 + math.sin(os.clock() * 8) * 0.06
				lockRing.Size = Vector3.new(0.2, dia * pulse, dia * pulse)
				lockRing.CFrame = CFrame.new(
					root.Position.X,
					root.Position.Y - (if isBoss then 6.5 else 2.6),
					root.Position.Z
				) * CFrame.Angles(0, 0, math.rad(90))
			else
				FX.setLockTarget(nil)
			end
		end

		-- Weather emitter tracks above the player
		if weatherPart then
			local char = LocalPlayer.Character
			local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
			if root and root:IsA("BasePart") then
				weatherPart.CFrame = CFrame.new(root.Position + Vector3.new(0, 34, 0))
			end
		end

		-- Camera micro-shake + hit-stop punch via Humanoid.CameraOffset (mobile-safe)
		local char = LocalPlayer.Character
		local hum = if char then char:FindFirstChildOfClass("Humanoid") else nil
		if hum then
			if shakeTrauma > 0.01 then
				local power = shakeTrauma * shakeTrauma * (if os.clock() < hitStopUntil then 1.3 else 0.7)
				hum.CameraOffset = Vector3.new((math.random() - 0.5) * 2 * power, (math.random() - 0.5) * 2 * power, 0)
				shakeTrauma = math.max(0, shakeTrauma - dt * 2.8)
			elseif hum.CameraOffset.Magnitude > 0.001 then
				hum.CameraOffset = Vector3.zero
			end
		end
	end)
end

return FX
