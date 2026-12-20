--!strict
-- Fighter records for players and bots: rigs, teams, damage, KO + respawn, curl/carry, cosmetics.
-- Nobody really dies: a KO is a timed ragdoll, then a respawn with a spawn shield.
local CollectionService = game:GetService("CollectionService")

local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)

type Fighter = Ctx.Fighter

local Config = Ctx.Config
local F = Config.Fighter

local Fighters = {}

Fighters.TEAM_COLORS = {
	A = Color3.fromRGB(70, 150, 255),
	B = Color3.fromRGB(255, 95, 70),
	hub = Color3.fromRGB(220, 220, 230),
}
local SCRAMBLE_HUES = { 0.0, 0.08, 0.16, 0.3, 0.48, 0.58, 0.72, 0.86 }

local folder = Ctx.folder("Fighters")
local nextBot = 0

local function weld(a: BasePart, b: BasePart)
	local w = Instance.new("WeldConstraint")
	w.Part0 = a
	w.Part1 = b
	w.Parent = b
end

local function motor(name: string, p0: BasePart, p1: BasePart, c0: CFrame, c1: CFrame)
	local m = Instance.new("Motor6D")
	m.Name = name
	m.Part0 = p0
	m.Part1 = p1
	m.C0 = c0
	m.C1 = c1
	m.Parent = p0
end

local function limb(model: Model, name: string, size: Vector3, color: Color3, collide: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.Color = color
	p.Material = Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.CanCollide = collide
	p.Massless = not collide
	p.Parent = model
	return p
end

-- Block-built bot body; the client animates its Motor6Ds (Fx).
local function buildRig(name: string, body: Color3): (Model, BasePart, Humanoid, BasePart)
	local model = Instance.new("Model")
	model.Name = name
	local root = limb(model, "HumanoidRootPart", Vector3.new(2, 2, 1), body, false)
	root.Transparency = 1
	root.Massless = false
	local torso = limb(model, "Torso", Vector3.new(2, 2, 1), body, true)
	local head = limb(model, "Head", Vector3.new(1.2, 1.2, 1.2), Color3.fromRGB(255, 214, 170), false)
	local skin = Color3.fromRGB(255, 214, 170)
	local la = limb(model, "Left Arm", Vector3.new(1, 2, 1), skin, false)
	local ra = limb(model, "Right Arm", Vector3.new(1, 2, 1), skin, false)
	local ll = limb(model, "Left Leg", Vector3.new(1, 2, 1), Color3.fromRGB(40, 44, 60), false)
	local rl = limb(model, "Right Leg", Vector3.new(1, 2, 1), Color3.fromRGB(40, 44, 60), false)
	model.PrimaryPart = root
	motor("RootJoint", root, torso, CFrame.new(), CFrame.new())
	motor("Neck", torso, head, CFrame.new(0, 1, 0), CFrame.new(0, -0.6, 0))
	motor("Left Shoulder", torso, la, CFrame.new(-1.5, 0.75, 0), CFrame.new(0, 0.75, 0))
	motor("Right Shoulder", torso, ra, CFrame.new(1.5, 0.75, 0), CFrame.new(0, 0.75, 0))
	motor("Left Hip", torso, ll, CFrame.new(-0.5, -1, 0), CFrame.new(0, 1, 0))
	motor("Right Hip", torso, rl, CFrame.new(0.5, -1, 0), CFrame.new(0, 1, 0))
	-- face: two eyes so bots read as characters, not crates
	for _, x in { -0.25, 0.25 } do
		local eye = limb(model, "Eye", Vector3.new(0.18, 0.28, 0.05), Color3.fromRGB(20, 20, 30), false)
		eye.CFrame = head.CFrame * CFrame.new(x, 0.1, -0.61)
		weld(head, eye)
	end
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = 2
	hum.WalkSpeed = F.WalkSpeed
	hum.UseJumpPower = true
	hum.JumpPower = 45
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.Parent = model
	return model, root, hum, ra
end

local function billboard(f: Fighter)
	local head = f.model:FindFirstChild("Head")
	if not (head and head:IsA("BasePart")) then
		return
	end
	local old = head:FindFirstChild("Tag")
	if old then
		old:Destroy()
	end
	local gui = Instance.new("BillboardGui")
	gui.Name = "Tag"
	gui.Size = UDim2.fromOffset(160, 46)
	gui.StudsOffset = Vector3.new(0, 2.6, 0)
	gui.AlwaysOnTop = true
	gui.MaxDistance = 140
	gui.LightInfluence = 0
	local name = Instance.new("TextLabel")
	name.Name = "Name"
	name.Size = UDim2.fromScale(1, 0.55)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBold
	name.TextScaled = true
	name.TextStrokeTransparency = 0.2
	name.TextColor3 = f.color
	name.Text = f.name
	name.Parent = gui
	local hp = Instance.new("TextLabel")
	hp.Name = "Hp"
	hp.Position = UDim2.fromScale(0, 0.55)
	hp.Size = UDim2.fromScale(1, 0.45)
	hp.BackgroundTransparency = 1
	hp.Font = Enum.Font.GothamBold
	hp.TextScaled = true
	hp.TextStrokeTransparency = 0.3
	hp.TextColor3 = Color3.fromRGB(255, 240, 200)
	hp.Text = ""
	hp.Parent = gui
	gui.Parent = head
end

local function refreshTag(f: Fighter)
	local head = f.model:FindFirstChild("Head")
	local gui = head and head:FindFirstChild("Tag")
	if not gui then
		return
	end
	local name = gui:FindFirstChild("Name")
	if name and name:IsA("TextLabel") then
		name.TextColor3 = f.color
		local crew = f.look.crewTag
		name.Text = if crew then `[{crew}] {f.name}` else f.name
	end
	local hp = gui:FindFirstChild("Hp")
	if hp and hp:IsA("TextLabel") then
		if f.inMatch and not f.ko then
			hp.Text = string.rep("●", f.hp) .. string.rep("○", math.max(F.MaxHp - f.hp, 0))
		elseif f.ko then
			hp.Text = "KO"
		else
			hp.Text = ""
		end
	end
end

local function blankStats(): Ctx.Stats
	return { kos = 0, catches = 0, perfects = 0, specialKos = 0, hits = 0 }
end

local function record(id: string, name: string, model: Model, root: BasePart, hum: Humanoid, hand: BasePart): Fighter
	return {
		id = id,
		name = name,
		player = nil,
		isBot = true,
		model = model,
		root = root,
		humanoid = hum,
		hand = hand,
		team = "hub",
		hp = F.MaxHp,
		ko = false,
		koUntil = 0,
		shieldUntil = 0,
		holding = nil,
		carrying = nil,
		carriedBy = nil,
		curled = false,
		curlUntil = 0,
		lastCurl = -100,
		lastDash = -100,
		iframesUntil = 0,
		lastThrow = 0,
		lastFake = 0,
		holdSince = 0,
		press = nil,
		cagedUntil = 0,
		charged = false,
		stats = blankStats(),
		skill = "regular",
		rookie = false,
		perk = "none",
		inMatch = false,
		brain = { nextThink = 0, lastFakeAt = -100 },
		lastHitBy = nil,
		look = {},
		color = Fighters.TEAM_COLORS.hub,
		userId = 0,
	}
end

local function tagModel(f: Fighter)
	f.model:SetAttribute("FighterId", f.id)
	f.model:SetAttribute("IsBot", f.isBot)
	f.model:SetAttribute("DisplayName", f.name)
	CollectionService:AddTag(f.model, "Fighter")
end

function Fighters.syncAttributes(f: Fighter)
	local m = f.model
	m:SetAttribute("Team", f.team)
	m:SetAttribute("Hp", f.hp)
	m:SetAttribute("KO", f.ko)
	m:SetAttribute("Curled", f.curled)
	m:SetAttribute("Carried", f.carriedBy ~= nil)
	m:SetAttribute("InMatch", f.inMatch)
	m:SetAttribute("Holding", if f.holding then f.holding.kind elseif f.carrying then "ally" else "")
	m:SetAttribute("TeamColor", f.color)
	refreshTag(f)
end

function Fighters.addBot(name: string?, skill: string?): Fighter
	nextBot += 1
	local names = Config.BotNames
	local botName = name or names[(nextBot - 1) % #names + 1]
	local model, root, hum, hand = buildRig(botName, Fighters.TEAM_COLORS.hub)
	local f = record("b" .. nextBot, botName, model, root, hum, hand)
	f.skill = skill or "regular"
	model:PivotTo(CFrame.new(0, 3, -170))
	model.Parent = folder
	tagModel(f)
	billboard(f)
	Ctx.fighters[f.id] = f
	task.defer(function()
		if root.Parent then
			pcall(function()
				root:SetNetworkOwner(nil)
			end)
		end
	end)
	Fighters.syncAttributes(f)
	return f
end

function Fighters.remove(f: Fighter)
	if Ctx.hooks.dropHeld then
		Ctx.hooks.dropHeld(f)
	end
	if f.carrying then
		Fighters.uncurl(f.carrying, nil)
	end
	if f.carriedBy then
		f.carriedBy.carrying = nil
	end
	Ctx.fighters[f.id] = nil
	if f.isBot then
		f.model:Destroy()
	end
end

-- Binds a (re)spawned character to the player's fighter record.
function Fighters.attachPlayer(player: Player, character: Model): Fighter?
	local root = character:WaitForChild("HumanoidRootPart", 10)
	local hum = character:WaitForChild("Humanoid", 10)
	if not (root and root:IsA("BasePart") and hum and hum:IsA("Humanoid")) then
		warn("[Dodgeblitz Arena] character missing parts for", player.Name)
		return nil
	end
	local hand = character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm") or root
	local id = "p" .. player.UserId
	local f = Ctx.fighters[id]
	if f then
		f.model, f.root, f.humanoid, f.hand = character, root, hum, hand :: BasePart
		f.holding = nil
		f.carrying = nil
		f.carriedBy = nil
		f.curled = false
		f.ko = false
	else
		f = record(id, player.DisplayName, character, root, hum, hand :: BasePart)
		f.player = player
		f.isBot = false
		f.userId = player.UserId
		Ctx.fighters[id] = f
	end
	local fighter = f :: Fighter
	hum.BreakJointsOnDeath = false
	hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	hum.UseJumpPower = true
	hum.JumpPower = 45
	pcall(function()
		hum:SetStateEnabled(Enum.HumanoidStateType.Dead, false)
	end)
	hum.WalkSpeed = Fighters.walkSpeed(fighter)
	tagModel(fighter)
	billboard(fighter)
	Fighters.applyLook(fighter, fighter.look)
	Fighters.syncAttributes(fighter)
	return fighter
end

function Fighters.byPlayer(player: Player): Fighter?
	return Ctx.fighters["p" .. player.UserId]
end

function Fighters.setTeam(f: Fighter, team: string, index: number?)
	f.team = team
	if team == "A" or team == "B" or team == "hub" then
		f.color = Fighters.TEAM_COLORS[team]
	else
		local hue = SCRAMBLE_HUES[((index or 1) - 1) % #SCRAMBLE_HUES + 1]
		f.color = Color3.fromHSV(hue, 0.75, 1)
	end
	if f.isBot then
		local torso = f.model:FindFirstChild("Torso")
		if torso and torso:IsA("BasePart") then
			torso.Color = f.look.outfit or f.color
		end
	end
	local band = f.model:FindFirstChild("TeamBand")
	if band and band:IsA("BasePart") then
		band.Color = f.color
	end
	Fighters.syncAttributes(f)
end

function Fighters.walkSpeed(f: Fighter): number
	if f.ko or f.carriedBy then
		return 0
	end
	if Ctx.now() < f.cagedUntil then
		return 0
	end
	local s = F.WalkSpeed
	if f.perk == "sprinter" then
		s *= 1.12
	elseif f.perk == "anchor" then
		s *= 0.9
	end
	if f.curled then
		s *= 0.6
	end
	return s
end

function Fighters.place(f: Fighter, pos: Vector3, face: Vector3?)
	local look = face or (pos + Vector3.new(0, 0, -1))
	local flat = Vector3.new(look.X, pos.Y, look.Z)
	if (flat - pos).Magnitude < 0.1 then
		flat = pos + Vector3.new(0, 0, -1)
	end
	f.root.AssemblyLinearVelocity = Vector3.zero
	f.model:PivotTo(CFrame.lookAt(pos, flat))
end

local function shield(f: Fighter, seconds: number)
	f.shieldUntil = Ctx.now() + seconds
	local old = f.model:FindFirstChildOfClass("ForceField")
	if old then
		old:Destroy()
	end
	local ff = Instance.new("ForceField")
	ff.Visible = true
	ff.Parent = f.model
	task.delay(seconds, function()
		if ff.Parent then
			ff:Destroy()
		end
	end)
end

-- Fresh state for a new round (keeps cosmetics and identity).
function Fighters.resetCombat(f: Fighter)
	if f.curled then
		Fighters.uncurl(f, nil)
	end
	f.hp = F.MaxHp
	f.ko = false
	f.koUntil = 0
	f.press = nil
	f.cagedUntil = 0
	f.charged = false
	f.iframesUntil = 0
	f.lastHitBy = nil
	f.stats = blankStats()
	f.humanoid.PlatformStand = false
	f.humanoid.WalkSpeed = Fighters.walkSpeed(f)
	Fighters.syncAttributes(f)
end

function Fighters.spawnAt(f: Fighter, pos: Vector3, face: Vector3?, shieldSeconds: number?)
	Fighters.place(f, pos, face)
	if shieldSeconds and shieldSeconds > 0 then
		shield(f, shieldSeconds)
	end
end

-- Applies damage; returns true when it knocked the fighter out.
function Fighters.damage(f: Fighter, amount: number, by: Fighter?, kind: string, dir: Vector3): boolean
	if f.ko or not f.inMatch then
		return false
	end
	local now = Ctx.now()
	if now < f.shieldUntil then
		Net.fxAll("blocked", { id = f.id, pos = f.root.Position })
		return false
	end
	f.hp = math.max(f.hp - amount, 0)
	f.lastHitBy = by
	if by then
		by.stats.hits += 1
	end
	Net.fxAll("hit", { id = f.id, pos = f.root.Position, dir = dir, dmg = amount, kind = kind })
	if f.hp <= 0 then
		Fighters.ko(f, by, dir, kind)
		return true
	end
	-- light stagger knockback
	if f.isBot then
		f.root.AssemblyLinearVelocity = dir.Unit * 26 + Vector3.new(0, 14, 0)
	elseif f.player then
		Net.fx(f.player, "knock", { dir = dir, power = 26 })
	end
	Fighters.syncAttributes(f)
	return false
end

function Fighters.ko(f: Fighter, by: Fighter?, dir: Vector3, kind: string)
	if f.ko then
		return
	end
	if Ctx.hooks.dropHeld then
		Ctx.hooks.dropHeld(f)
	end
	if f.carrying then
		Fighters.uncurl(f.carrying, f.root.Position)
	end
	if f.curled then
		Fighters.uncurl(f, nil)
	end
	f.ko = true
	f.hp = 0
	f.koUntil = Ctx.now() + F.KoSeconds
	f.humanoid.WalkSpeed = 0
	f.humanoid.PlatformStand = true
	local d = if dir.Magnitude > 0.01 then dir.Unit else Vector3.new(0, 0, 1)
	if f.isBot then
		f.root.AssemblyLinearVelocity = d * 55 + Vector3.new(0, 30, 0)
		f.root.AssemblyAngularVelocity = Vector3.new(d.Z, 0, -d.X) * 8
	elseif f.player then
		Net.fx(f.player, "knock", { dir = d, power = 55, ko = true })
	end
	Net.fxAll("ko", { id = f.id, by = by and by.id, pos = f.root.Position, kind = kind })
	Fighters.syncAttributes(f)
	if Ctx.hooks.onKo then
		Ctx.hooks.onKo(f, by, kind)
	end
end

-- Cannonball: curl into a ball an ally can pick up and throw.
function Fighters.curl(f: Fighter): boolean
	local now = Ctx.now()
	if f.ko or f.curled or f.holding or f.carrying or not f.inMatch then
		return false
	end
	if now - f.lastCurl < F.CurlCooldown then
		return false
	end
	f.curled = true
	f.curlUntil = now + F.CurlMaxSeconds
	local shell = Instance.new("Part")
	shell.Name = "CurlShell"
	shell.Shape = Enum.PartType.Ball
	shell.Size = Vector3.new(6.5, 6.5, 6.5)
	shell.Color = f.color
	shell.Material = Enum.Material.ForceField
	shell.Transparency = 0.1
	shell.CanCollide = false
	shell.CanQuery = false
	shell.Massless = true
	shell.CFrame = f.root.CFrame
	weld(f.root, shell)
	shell.Parent = f.model
	f.humanoid.WalkSpeed = Fighters.walkSpeed(f)
	Net.fxAll("curl", { id = f.id })
	Fighters.syncAttributes(f)
	return true
end

function Fighters.uncurl(f: Fighter, at: Vector3?)
	local carrier = f.carriedBy
	if carrier then
		carrier.carrying = nil
		Fighters.syncAttributes(carrier)
	end
	f.carriedBy = nil
	f.curled = false
	f.lastCurl = Ctx.now()
	local shell = f.model:FindFirstChild("CurlShell")
	if shell then
		shell:Destroy()
	end
	f.root.Anchored = false
	if at then
		Fighters.place(f, at + Vector3.new(0, 3, 0), nil)
	end
	f.humanoid.WalkSpeed = Fighters.walkSpeed(f)
	Fighters.syncAttributes(f)
end

function Fighters.carry(carrier: Fighter, rider: Fighter): boolean
	if carrier.holding or carrier.carrying or carrier.ko or carrier.curled then
		return false
	end
	if not rider.curled or rider.carriedBy or rider.ko then
		return false
	end
	carrier.carrying = rider
	carrier.holdSince = Ctx.now()
	rider.carriedBy = carrier
	rider.root.Anchored = true
	rider.humanoid.WalkSpeed = 0
	Net.fxAll("carry", { id = carrier.id, rider = rider.id })
	Fighters.syncAttributes(carrier)
	Fighters.syncAttributes(rider)
	return true
end

-- Cosmetics: outfit vest, crew banner, trail and win-streak aura. All built from parts/effects.
function Fighters.applyLook(f: Fighter, look: { [string]: any })
	f.look = look
	local torso = f.model:FindFirstChild("UpperTorso") or f.model:FindFirstChild("Torso")
	if not (torso and torso:IsA("BasePart")) then
		return
	end
	for _, n in { "Vest", "TeamBand", "Banner" } do
		local old = f.model:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	local band = Instance.new("Part")
	band.Name = "TeamBand"
	band.Size = Vector3.new(torso.Size.X + 0.15, 0.35, torso.Size.Z + 0.15)
	band.Material = Enum.Material.Neon
	band.Color = f.color
	band.CanCollide = false
	band.CanQuery = false
	band.Massless = true
	band.CFrame = torso.CFrame * CFrame.new(0, -torso.Size.Y / 2 + 0.25, 0)
	weld(torso, band)
	band.Parent = f.model
	if look.outfit then
		local vest = Instance.new("Part")
		vest.Name = "Vest"
		vest.Size = Vector3.new(torso.Size.X + 0.1, torso.Size.Y * 0.6, torso.Size.Z + 0.1)
		vest.Color = look.outfit
		vest.Material = Enum.Material.Fabric
		vest.CanCollide = false
		vest.CanQuery = false
		vest.Massless = true
		vest.CFrame = torso.CFrame * CFrame.new(0, torso.Size.Y * 0.18, 0)
		weld(torso, vest)
		vest.Parent = f.model
	end
	if look.banner then
		local b = look.banner
		local flag = Instance.new("Part")
		flag.Name = "Banner"
		flag.Size = Vector3.new(1.4, 1.8, 0.1)
		flag.Color = b.c1
		flag.Material = Enum.Material.Fabric
		flag.CanCollide = false
		flag.CanQuery = false
		flag.Massless = true
		flag.CFrame = torso.CFrame * CFrame.new(0, 0.6, torso.Size.Z / 2 + 0.1)
		weld(torso, flag)
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.LightInfluence = 0
		gui.CanvasSize = Vector2.new(70, 90)
		local stripe = Instance.new("Frame")
		stripe.BorderSizePixel = 0
		stripe.BackgroundColor3 = b.c2
		if b.pattern == "stripes" then
			stripe.Size = UDim2.fromScale(1, 0.25)
			stripe.Position = UDim2.fromScale(0, 0.375)
		elseif b.pattern == "split" then
			stripe.Size = UDim2.fromScale(0.5, 1)
		elseif b.pattern == "chevron" then
			stripe.Size = UDim2.fromScale(0.6, 0.6)
			stripe.Position = UDim2.fromScale(0.2, 0.2)
			stripe.Rotation = 45
		elseif b.pattern == "star" then
			stripe.Size = UDim2.fromScale(0.4, 0.4)
			stripe.Position = UDim2.fromScale(0.3, 0.3)
			stripe.Rotation = 45
		else
			stripe.Size = UDim2.fromScale(1, 0.12)
			stripe.Position = UDim2.fromScale(0, 0.88)
		end
		stripe.Parent = gui
		local tag = Instance.new("TextLabel")
		tag.BackgroundTransparency = 1
		tag.Size = UDim2.fromScale(1, 0.4)
		tag.Position = UDim2.fromScale(0, 0.6)
		tag.Font = Enum.Font.GothamBlack
		tag.TextScaled = true
		tag.TextColor3 = Color3.new(1, 1, 1)
		tag.TextStrokeTransparency = 0.2
		tag.Text = b.tag or ""
		tag.Parent = gui
		gui.Parent = flag
		flag.Parent = f.model
	end
	-- trail between two root attachments
	local root = f.root
	for _, n in { "TrailA", "TrailB", "Trail", "Aura" } do
		local old = root:FindFirstChild(n)
		if old then
			old:Destroy()
		end
	end
	if look.trail then
		local a0 = Instance.new("Attachment")
		a0.Name = "TrailA"
		a0.Position = Vector3.new(0, 0.8, 0)
		a0.Parent = root
		local a1 = Instance.new("Attachment")
		a1.Name = "TrailB"
		a1.Position = Vector3.new(0, -1.2, 0)
		a1.Parent = root
		local t = Instance.new("Trail")
		t.Name = "Trail"
		t.Attachment0 = a0
		t.Attachment1 = a1
		t.Lifetime = 0.35
		t.LightEmission = 0.8
		t.Color = ColorSequence.new(look.trail[1], look.trail[2] or look.trail[1])
		t.Transparency = NumberSequence.new(0.2, 1)
		t.Parent = root
	end
	if look.aura then
		local p = Instance.new("ParticleEmitter")
		p.Name = "Aura"
		p.Rate = 18
		p.Lifetime = NumberRange.new(0.6, 1.1)
		p.Speed = NumberRange.new(1, 3)
		p.SpreadAngle = Vector2.new(180, 180)
		p.Size = NumberSequence.new(0.6, 0)
		p.LightEmission = 1
		p.Color = ColorSequence.new(look.aura :: Color3)
		p.Parent = root
	end
	refreshTag(f)
end

-- Per-frame upkeep: respawns, curl timers, carried riders, cages and ring-outs.
function Fighters.step(now: number)
	local arena = Ctx.arena
	for _, f in Ctx.fighters do
		if not f.model.Parent then
			continue
		end
		if f.ko then
			if now >= f.koUntil then
				f.ko = false
				f.hp = F.MaxHp
				f.humanoid.PlatformStand = false
				f.root.AssemblyAngularVelocity = Vector3.zero
				local pos = if Ctx.hooks.spawnPoint then Ctx.hooks.spawnPoint(f) else Vector3.new(0, 3, -170)
				Fighters.spawnAt(f, pos, if arena then arena.center else nil, F.SpawnShield)
				f.humanoid.WalkSpeed = Fighters.walkSpeed(f)
				Fighters.syncAttributes(f)
				if Ctx.hooks.respawned then
					Ctx.hooks.respawned(f)
				end
			end
			continue
		end
		if f.curled and not f.carriedBy and now >= f.curlUntil then
			Fighters.uncurl(f, nil)
		end
		local rider = f.carrying
		if rider then
			if rider.carriedBy ~= f or not rider.curled then
				f.carrying = nil
			elseif now - f.holdSince > F.CurlMaxSeconds then
				Fighters.uncurl(rider, f.root.Position + f.root.CFrame.LookVector * 4)
			else
				rider.root.CFrame = f.root.CFrame * CFrame.new(0, 5.5, 0)
			end
		end
		local want = Fighters.walkSpeed(f)
		if math.abs(f.humanoid.WalkSpeed - want) > 0.01 then
			f.humanoid.WalkSpeed = want
		end
		local y = f.root.Position.Y
		if f.inMatch and arena and y < arena.killY and not f.carriedBy then
			local by = f.lastHitBy
			f.lastHitBy = nil
			Fighters.ko(f, by, Vector3.new(0, 1, 0), "ringout")
		elseif not f.inMatch and y < -40 then
			Fighters.place(f, Vector3.new(0, 4, -170), nil)
		end
	end
end

return Fighters
