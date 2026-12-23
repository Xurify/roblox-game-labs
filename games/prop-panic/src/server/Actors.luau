--!strict
-- Actors: one record per human or bot taking part in rounds. Owns disguises,
-- hearts, exposure, boxing and the replicated ActorInfo the HUD reads.

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local World = require(script.Parent.World.World)
local PropCatalog = require(script.Parent.World.PropCatalog)

local Config = Deps.Config
local Net = Deps.Net
local Mutations = Deps.Mutations
local Events = Deps.Events

export type Stats = {
	keys: number,
	rescues: number,
	catches: number,
	taunts: number,
	rareForm: boolean,
	paidCoins: number,
	paidXp: number,
}

export type Actor = {
	id: string,
	isBot: boolean,
	player: Player?,
	name: string,
	role: string, -- "none" | "prop" | "hunter"
	state: string, -- "free" | "boxed"
	hearts: number,
	exposedUntil: number,
	stunUntil: number,
	slowUntil: number,
	shiftUntil: number,
	lastTag: number,
	lastAbility: number,
	lastDisguise: number,
	lastRattle: number,
	lastMoveAt: number,
	lastPos: Vector3?,
	noise: number,
	model: Model?,
	kind: string?,
	mutation: string?,
	scale: number,
	locked: boolean,
	hunterType: string,
	class: string,
	stats: Stats,
	channel: { kind: string, endsAt: number, target: Instance? }?,
	info: Configuration,
	brain: any,
	boxedAt: number,
	rookie: boolean,
	flashlight: Instance?,
	highlight: Highlight?,
	tickle: { level: number, lastPinch: number },
	lastSneeze: number,
	sniffUntil: number,
	sniffedAt: number,
	closeCalls: number,
	booUntil: number, -- the chance to jump out at him
	boos: number,
	nextKind: string?,
	gear: { Instance },
}

local Actors = {}
Actors.list = {} :: { Actor }
Actors.byPlayer = {} :: { [Player]: Actor }

local nextId = 0
local rng = Random.new()
local botRng = Deps.Rng.new(os.time())
local botPity = { dry = 0 }

local function rt(): number
	return Workspace:GetServerTimeNow()
end
Actors.rt = rt

local function freshStats(): Stats
	return { keys = 0, rescues = 0, catches = 0, taunts = 0, rareForm = false, paidCoins = 0, paidXp = 0 }
end

function Actors.character(a: Actor): (Model?, Humanoid?, BasePart?)
	local p = a.player
	if not p then
		return nil, nil, nil
	end
	local char = p.Character
	if not char then
		return nil, nil, nil
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if hum and root and root:IsA("BasePart") and hum.Health > 0 then
		return char, hum, root
	end
	return char, nil, nil
end

-- Ground-level position of an actor (disguise pivots sit on the floor).
function Actors.position(a: Actor): Vector3?
	if a.isBot then
		local m = a.model
		return if m then m:GetPivot().Position else nil
	end
	local _, hum, root = Actors.character(a)
	if hum and root then
		return root.Position - Vector3.new(0, root.Size.Y / 2 + hum.HipHeight, 0)
	end
	return nil
end

function Actors.facing(a: Actor): Vector3
	local cf: CFrame? = nil
	if a.isBot then
		cf = if a.model then (a.model :: Model):GetPivot() else nil
	else
		local _, _, root = Actors.character(a)
		cf = if root then root.CFrame else nil
	end
	if cf == nil then
		return Vector3.new(0, 0, -1)
	end
	local look = (cf :: CFrame).LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	return if flat.Magnitude > 0.01 then flat.Unit else Vector3.new(0, 0, -1)
end

function Actors.isMoving(a: Actor): boolean
	return rt() - a.lastMoveAt < 1
end

function Actors.makeNoise(a: Actor, amount: number)
	a.noise = math.max(a.noise, amount)
end

function Actors.sync(a: Actor)
	local info = a.info
	info:SetAttribute("Name", a.name)
	info:SetAttribute("Role", a.role)
	info:SetAttribute("State", a.state)
	info:SetAttribute("Hearts", a.hearts)
	info:SetAttribute("IsBot", a.isBot)
	info:SetAttribute("Kind", a.kind or "")
	info:SetAttribute("Mutation", a.mutation or "")
	info:SetAttribute("Class", a.class)
	info:SetAttribute("HunterType", a.hunterType)
	info:SetAttribute("Locked", a.locked)
	info:SetAttribute("Keys", a.stats.keys)
	info:SetAttribute("Catches", a.stats.catches)
	info:SetAttribute("UserId", if a.player then a.player.UserId else 0)
	info:SetAttribute("ExposedUntil", a.exposedUntil)
	info:SetAttribute("StunUntil", a.stunUntil)
	info:SetAttribute("LastAbility", a.lastAbility)
	local profile = if a.player then Data.get(a.player) else nil
	info:SetAttribute("Skin", if profile then profile.skin else "Classic")
end

local function newActor(id: string, name: string, isBot: boolean, player: Player?): Actor
	local info = Instance.new("Configuration")
	info.Name = id
	local a: Actor = {
		id = id,
		isBot = isBot,
		player = player,
		name = name,
		role = "none",
		state = "free",
		hearts = Config.Round.PropHearts,
		exposedUntil = 0,
		stunUntil = 0,
		slowUntil = 0,
		shiftUntil = 0,
		lastTag = 0,
		lastAbility = -999,
		lastDisguise = 0,
		lastRattle = 0,
		lastMoveAt = 0,
		lastPos = nil,
		noise = 0,
		tickle = { level = 0, lastPinch = -10 },
		lastSneeze = 0,
		sniffUntil = 0,
		sniffedAt = 0,
		closeCalls = 0,
		booUntil = 0,
		boos = 0,
		nextKind = nil,
		model = nil,
		kind = nil,
		mutation = nil,
		scale = 1,
		locked = false,
		hunterType = "Collector",
		class = "Decoy",
		stats = freshStats(),
		channel = nil,
		info = info,
		brain = nil,
		boxedAt = 0,
		rookie = false,
		flashlight = nil,
		highlight = nil,
		gear = {},
	}
	Actors.sync(a)
	info.Parent = Net.ActorInfo
	table.insert(Actors.list, a)
	return a
end

function Actors.forPlayer(player: Player): Actor
	local existing = Actors.byPlayer[player]
	if existing then
		return existing
	end
	local a = newActor("P" .. player.UserId, player.DisplayName, false, player)
	Actors.byPlayer[player] = a
	return a
end

local BOT_NAMES = {
	"Bramble",
	"Pickle",
	"Noodle",
	"Biscuit",
	"Waffles",
	"Pip",
	"Mochi",
	"Turnip",
	"Juniper",
	"Sprocket",
	"Tofu",
	"Clementine",
}

function Actors.newBot(role: string): Actor
	nextId += 1
	local name = BOT_NAMES[rng:NextInteger(1, #BOT_NAMES)] .. " (bot)"
	local a = newActor("B" .. nextId, name, true, nil)
	a.role = role
	a.class = Config.Classes[rng:NextInteger(1, #Config.Classes)].id
	Actors.sync(a)
	return a
end

function Actors.get(id: string): Actor?
	for _, a in Actors.list do
		if a.id == id then
			return a
		end
	end
	return nil
end

function Actors.ofModel(inst: Instance?): Actor?
	if inst == nil then
		return nil
	end
	for _, a in Actors.list do
		local m = a.model
		if m and (inst == m or inst:IsDescendantOf(m)) then
			return a
		end
		if a.player and a.player.Character and inst:IsDescendantOf(a.player.Character :: Model) then
			return a
		end
	end
	return nil
end

function Actors.inRole(role: string, freeOnly: boolean?): { Actor }
	local out = {}
	for _, a in Actors.list do
		if a.role == role and (not freeOnly or a.state == "free") then
			table.insert(out, a)
		end
	end
	return out
end

-- Character visibility ------------------------------------------------------

local function setCharacterHidden(char: Model, hidden: boolean)
	local disguise = char:FindFirstChild("Disguise")
	for _, d in char:GetDescendants() do
		if disguise and d:IsDescendantOf(disguise) then
			continue
		end
		if d:IsA("BasePart") then
			if d.Name == "HumanoidRootPart" then
				continue
			end
			if hidden then
				if d:GetAttribute("OrigT") == nil then
					d:SetAttribute("OrigT", d.Transparency)
				end
				d.Transparency = 1
			else
				local o = d:GetAttribute("OrigT")
				if type(o) == "number" then
					d.Transparency = o
					d:SetAttribute("OrigT", nil)
				end
			end
		elseif d:IsA("Decal") then
			if hidden then
				if d:GetAttribute("OrigT") == nil then
					d:SetAttribute("OrigT", d.Transparency)
				end
				d.Transparency = 1
			else
				local o = d:GetAttribute("OrigT")
				if type(o) == "number" then
					d.Transparency = o
					d:SetAttribute("OrigT", nil)
				end
			end
		end
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.DisplayDistanceType = if hidden
			then Enum.HumanoidDisplayDistanceType.None
			else Enum.HumanoidDisplayDistanceType.Viewer
		hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
	end
end

local function clearHighlight(a: Actor)
	if a.highlight then
		a.highlight:Destroy()
		a.highlight = nil
	end
end

function Actors.dropModel(a: Actor)
	clearHighlight(a)
	if a.model then
		a.model:Destroy()
		a.model = nil
	end
end

-- Disguises -----------------------------------------------------------------

function Actors.baseScale(): number
	local round = Ctx.Round
	return if round and round.modifiers and round.modifiers.GiantProps then 1.6 else 1
end

local function rollForm(a: Actor, kind: string, force: boolean?): string?
	local week = Events.weekIndex(Config, Clock.now())
	local featured = Events.featuredKind(Config, week)
	if a.player then
		local p = Data.get(a.player)
		if p == nil then
			return nil
		end
		return Mutations.roll(Config, botRng, p.pity, kind, featured, force)
	end
	return Mutations.roll(Config, botRng, botPity, kind, featured, force)
end

local function announceForm(a: Actor, mutation: string, kind: string)
	local display = Mutations.displayName(Config, mutation, kind)
	Net.Notify:FireAllClients("announce", {
		text = string.format("%s rolled a rare %s!", a.name, display),
		color = Color3.fromRGB(255, 210, 90),
	})
	if a.player then
		local p = Data.get(a.player)
		if p then
			p.rareForms[mutation .. ":" .. kind] = true
			Deps.Profile.bumpStat(p, "rareForms", 1)
			Data.touch(a.player)
		end
	end
	a.stats.rareForm = true
end

-- Builds the disguise model for `a` at the actor's spot. Human disguises are
-- welded to the root part; bot disguises are anchored and moved by Bots.
export type DressOpts = { roll: boolean?, at: CFrame?, forceRare: boolean? }

function Actors.dress(a: Actor, kind: string, opts: DressOpts?)
	local o: DressOpts = opts or {}
	local mutation = a.mutation
	if o.roll then
		mutation = rollForm(a, kind, o.forceRare)
	end
	if a.kind ~= kind and o.roll == nil then
		mutation = nil
	end
	Actors.dropModel(a)
	a.kind = kind
	a.mutation = mutation
	local scale = a.scale * Actors.baseScale()
	if a.isBot then
		local at = o.at or CFrame.new(Actors.position(a) or Vector3.zero)
		local m = PropCatalog.build(kind, at, nil)
		if scale ~= 1 then
			m:ScaleTo(scale)
		end
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanTouch = false
			end
		end
		m:SetAttribute("ActorId", a.id)
		if mutation then
			PropCatalog.applyMutation(m, mutation)
		end
		m.Parent = World.bots
		a.model = m
	else
		local char, hum, root = Actors.character(a)
		if not (char and hum and root) then
			return
		end
		local h = hum :: Humanoid
		local r = root :: BasePart
		setCharacterHidden(char :: Model, true)
		local ground = r.Position - Vector3.new(0, r.Size.Y / 2 + h.HipHeight, 0)
		local look = Actors.facing(a)
		local at = CFrame.lookAt(ground, ground + look)
		local m = PropCatalog.build(kind, at, nil)
		m.Name = "Disguise"
		if scale ~= 1 then
			m:ScaleTo(scale)
		end
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.CanCollide = false
				d.CanTouch = false
				d.Massless = true
				d.Anchored = false
				local w = Instance.new("WeldConstraint")
				w.Part0 = d
				w.Part1 = r
				w.Parent = d
			end
		end
		m:SetAttribute("ActorId", a.id)
		if mutation then
			PropCatalog.applyMutation(m, mutation)
		end
		m.Parent = char
		a.model = m
		local p = a.player and Data.get(a.player :: Player)
		if p and o.roll then
			local first = not p.forms[kind]
			p.forms[kind] = true
			Deps.Profile.bumpStat(p, "disguises", 1)
			if first then
				Deps.Profile.bumpWeekly(p, "forms", 1)
				Ctx.Payout.give(a.player, Config.Rewards.FirstDisguiseCoins, 5, "New toy met")
			end
			Data.touch(a.player :: Player)
		end
	end
	if mutation and o.roll then
		announceForm(a, mutation, kind)
	end
	Actors.sync(a)
end

function Actors.undress(a: Actor)
	Actors.dropModel(a)
	a.kind = nil
	a.mutation = nil
	a.scale = 1
	a.locked = false
	if not a.isBot then
		local char, _, root = Actors.character(a)
		if char then
			setCharacterHidden(char, false)
		end
		if root then
			root.Anchored = false
		end
	end
	Actors.sync(a)
end

function Actors.setLocked(a: Actor, on: boolean)
	a.locked = on
	if not a.isBot then
		local _, _, root = Actors.character(a)
		if root then
			root.Anchored = on
		end
	end
	Actors.sync(a)
end

-- Hunter gear: mallet, hat cosmetic, Lights Out flashlight.
local function weldTo(part: BasePart, target: BasePart, offset: CFrame)
	part.CFrame = target.CFrame * offset
	part.Anchored = false
	part.CanCollide = false
	part.Massless = true
	local w = Instance.new("WeldConstraint")
	w.Part0 = part
	w.Part1 = target
	w.Parent = part
end

local function gearPart(a: Actor, size: Vector3, color: Color3, mat: Enum.Material, shape: Enum.PartType?): Part
	local p = Instance.new("Part")
	p.Size = size
	p.Color = color
	p.Material = mat
	if shape then
		p.Shape = shape
	end
	p.CanTouch = false
	p.CanQuery = false
	table.insert(a.gear, p)
	return p
end

function Actors.clearGear(a: Actor)
	for _, g in a.gear do
		g:Destroy()
	end
	a.gear = {}
	if a.flashlight then
		a.flashlight:Destroy()
		a.flashlight = nil
	end
end

function Actors.equipHunter(a: Actor, hat: string?)
	Actors.clearGear(a)
	if a.isBot then
		return
	end
	a.info:SetAttribute("Hat", hat or "")
	local char, _, root = Actors.character(a)
	if not (char and root) then
		return
	end
	local hand = char:FindFirstChild("RightHand") or char:FindFirstChild("Right Arm")
	local head = char:FindFirstChild("Head")
	if hand and hand:IsA("BasePart") then
		local handle = gearPart(a, Vector3.new(0.4, 3.2, 0.4), Color3.fromRGB(120, 80, 50), Enum.Material.Wood)
		weldTo(handle, hand, CFrame.new(0, -1.4, -0.6) * CFrame.Angles(math.rad(90), 0, 0))
		handle.Parent = char
		local mallet = gearPart(a, Vector3.new(1.6, 1.2, 1.2), Color3.fromRGB(220, 60, 60), Enum.Material.SmoothPlastic)
		weldTo(mallet, handle, CFrame.new(0, 1.8, 0))
		mallet.Parent = char
	end
	if head and head:IsA("BasePart") and hat and hat ~= "" then
		if hat == "Halo" then
			local ring = gearPart(a, Vector3.new(0.2, 2, 2), Color3.fromRGB(255, 230, 120), Enum.Material.Neon)
			ring.Shape = Enum.PartType.Cylinder
			weldTo(ring, head, CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0, math.rad(90)))
			ring.Parent = char
		elseif hat == "Antlers" then
			for _, side in { -1, 1 } do
				local horn = gearPart(a, Vector3.new(0.25, 1.6, 0.25), Color3.fromRGB(150, 110, 70), Enum.Material.Wood)
				weldTo(horn, head, CFrame.new(side * 0.5, 1.2, 0) * CFrame.Angles(0, 0, math.rad(-side * 25)))
				horn.Parent = char
			end
		elseif hat == "Lantern" then
			local lamp = gearPart(a, Vector3.new(0.8, 0.8, 0.8), Color3.fromRGB(140, 255, 200), Enum.Material.Neon)
			lamp.Shape = Enum.PartType.Ball
			weldTo(lamp, head, CFrame.new(0.9, 1.1, 0))
			local light = Instance.new("PointLight")
			light.Color = lamp.Color
			light.Range = 8
			light.Parent = lamp
			lamp.Parent = char
		elseif hat == "Crown" then
			local crown =
				gearPart(a, Vector3.new(0.7, 1.4, 1.4), Color3.fromRGB(240, 140, 40), Enum.Material.SmoothPlastic)
			crown.Shape = Enum.PartType.Cylinder
			weldTo(crown, head, CFrame.new(0, 0.9, 0) * CFrame.Angles(0, 0, math.rad(90)))
			crown.Parent = char
		end
	end
end

function Actors.giveFlashlight(a: Actor)
	local target: BasePart? = nil
	if a.isBot and a.model then
		target = (a.model :: Model):FindFirstChild("Head") :: BasePart?
	else
		local char = a.player and a.player.Character
		target = char and char:FindFirstChild("Head") :: BasePart?
	end
	if target then
		local light = Instance.new("SpotLight")
		light.Name = "Flashlight"
		light.Angle = 50
		light.Range = 36
		light.Brightness = 3
		light.Face = Enum.NormalId.Front
		light.Color = Color3.fromRGB(255, 245, 210)
		light.Parent = target
		a.flashlight = light
	end
end

-- Hits, exposure, boxing ------------------------------------------------------

function Actors.expose(a: Actor, seconds: number)
	a.exposedUntil = rt() + seconds
	clearHighlight(a)
	local target: Instance? = a.model
	if target == nil and a.player then
		target = a.player.Character
	end
	if target then
		local h = Instance.new("Highlight")
		h.FillColor = Color3.fromRGB(255, 60, 60)
		h.OutlineColor = Color3.fromRGB(255, 255, 255)
		h.FillTransparency = 0.45
		h.Adornee = target
		h.Parent = target
		a.highlight = h
	end
	Actors.sync(a)
end

function Actors.box(a: Actor, toyBox: Vector3)
	a.state = "boxed"
	a.hearts = 0
	a.boxedAt = rt()
	a.channel = nil
	a.exposedUntil = 0
	clearHighlight(a)
	local spot = toyBox + Vector3.new(rng:NextNumber(-2.5, 2.5), 0, rng:NextNumber(-2.5, 2.5))
	if a.isBot then
		local kind = a.kind or "Crate"
		Actors.dress(a, kind, { at = CFrame.new(spot - Vector3.new(0, 3, 0)) })
	else
		Actors.undress(a)
		local char, _, root = Actors.character(a)
		if char and root then
			char:PivotTo(CFrame.new(spot))
			root.Anchored = true
		end
	end
	Actors.sync(a)
end

function Actors.free(a: Actor, at: Vector3)
	a.state = "free"
	a.hearts = 1
	if a.isBot then
		Actors.dress(a, a.kind or "Crate", { at = CFrame.new(at - Vector3.new(0, 3, 0)) })
	else
		local char, _, root = Actors.character(a)
		if char and root then
			root.Anchored = false
			char:PivotTo(CFrame.new(at))
		end
		local kind = a.kind or "Crate"
		task.defer(function()
			if a.state == "free" and a.role == "prop" then
				Actors.dress(a, kind, nil)
			end
		end)
	end
	Actors.expose(a, Config.Round.ExposedSeconds)
end

-- Resets per-round fields when an actor joins a round in `role`.
function Actors.setRole(a: Actor, role: string)
	a.role = role
	a.state = "free"
	a.hearts = Config.Round.PropHearts
	a.exposedUntil = 0
	a.stunUntil = 0
	a.slowUntil = 0
	a.shiftUntil = 0
	a.lastTag = 0
	a.lastAbility = -999
	a.noise = 0
	a.tickle.level = 0
	a.lastSneeze = 0
	a.sniffUntil = 0
	a.sniffedAt = 0
	a.closeCalls = 0
	a.booUntil = 0
	a.boos = 0
	a.info:SetAttribute("BooUntil", 0)
	a.info:SetAttribute("Tickle", 0)
	a.channel = nil
	a.stats = freshStats()
	a.scale = 1
	a.brain = nil
	if role ~= "prop" then
		Actors.undress(a)
	end
	if a.player then
		local p = Data.get(a.player)
		if p then
			a.class = p.class
			a.hunterType = p.hunterType
			a.rookie = Deps.Profile.isRookie(Config, p)
		end
	end
	Actors.sync(a)
end

function Actors.remove(a: Actor)
	Actors.dropModel(a)
	Actors.clearGear(a)
	a.info:Destroy()
	local i = table.find(Actors.list, a)
	if i then
		table.remove(Actors.list, i)
	end
	if a.player then
		Actors.byPlayer[a.player] = nil
	end
end

-- Per-frame upkeep: movement tells, speeds, noise decay, exposure expiry.
function Actors.step(dt: number)
	local now = rt()
	for _, a in Actors.list do
		a.noise = math.max(0, a.noise - dt * 0.35)
		local pos = Actors.position(a)
		if pos and a.lastPos and (pos - a.lastPos).Magnitude > 0.08 then
			a.lastMoveAt = now
		end
		a.lastPos = pos
		if a.highlight and now > a.exposedUntil then
			clearHighlight(a)
		end
		if a.shiftUntil > 0 and now > a.shiftUntil then
			a.shiftUntil = 0
			a.scale = 1
			if a.kind and a.state == "free" then
				Actors.dress(a, a.kind :: string, { at = if a.isBot and a.model then a.model:GetPivot() else nil })
			end
		end
		if not a.isBot then
			local _, hum = Actors.character(a)
			if hum then
				local speed = Config.Prop.WalkSpeed
				if a.role == "hunter" then
					speed = Config.Hunter.WalkSpeed
					if now < a.slowUntil then
						speed = Config.Hunter.WhiffSlowSpeed
					end
				elseif a.role == "prop" and now < a.exposedUntil then
					speed = Config.Prop.ExposedBoostSpeed
				end
				if now < a.stunUntil or a.locked or a.state == "boxed" then
					speed = 0
				end
				local round = Ctx.Round
				if a.role == "hunter" and round and round.phase == "Hide" then
					speed = Config.Hunter.WalkSpeed
				end
				if hum.WalkSpeed ~= speed then
					hum.WalkSpeed = speed
				end
				local wantJump = if speed == 0 then 0 else 50
				if hum.JumpPower ~= wantJump then
					hum.JumpPower = wantJump
				end
				if not hum.UseJumpPower then
					hum.UseJumpPower = true
				end
			end
		end
	end
end

Players.PlayerRemoving:Connect(function(player)
	local a = Actors.byPlayer[player]
	if a then
		Actors.remove(a)
	end
end)

return Actors
