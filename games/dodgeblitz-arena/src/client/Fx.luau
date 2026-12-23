--!strict
-- What a rally looks and sounds like: the balls in flight, impacts, catches, slow motion and the crowd.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent
local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any
local Sim = Shared:WaitForChild("Sim", 10) :: Folder
local Trajectory = require(Sim:WaitForChild("Trajectory", 10) :: ModuleScript) :: any
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local BallArt = require(Client:WaitForChild("BallArt", 10) :: ModuleScript) :: any
local Cam = require(Client:WaitForChild("Cam", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local World = require(Client:WaitForChild("World", 10) :: ModuleScript) :: any

local Fx = {
	targetId = nil :: string?,
	targetModel = nil :: Model?,
	incomingAt = 0,
	incomingId = nil :: string?,
	incomingLesson = false,
	rally = 0, -- catches in a row by anybody
	heat = 0, -- 0..1 how hot the match is
	kos = 0,
	stats = { catches = 0, perfects = 0, throws = 0, hits = 0, kos = 0 },
	-- set by the HUD
	met = {} :: { [string]: boolean }, -- special balls already introduced
	callout = function(_text: string, _color: Color3, _sub: string?, _size: number?) end,
	onHurt = function() end,
	onHit = function() end,
	onLesson = function(_stage: string, _from: string?) end,
	onPerfect = function() end,
	log = nil :: ((string) -> ())?,
}

local player = Players.LocalPlayer
local folder = Instance.new("Folder")
folder.Name = "ClientFx"
folder.Parent = workspace

local ZERO = Vector3.zero

type Ghost = {
	id: string,
	art: any,
	base: Vector3,
	plan: any,
	startAt: number,
	endVel: Vector3,
	freezeUntil: number,
	pos: Vector3,
	target: string?,
	mine: boolean,
	threat: boolean,
	flight: string,
	spin: number,
	whizzed: boolean,
	thrower: string?,
	rally: number?,
}

local ghosts: { [string]: Ghost } = {}
local stopUntil, slowUntil = 0, 0
local slowness = 1
local lastKo = 0
local streak = 0
local predictedThrow = 0

local function v3(t: any): Vector3
	if typeof(t) == "Vector3" then
		return t
	end
	return Vector3.new(t.x, t.y, t.z)
end

local me = "p" .. player.UserId
Fx.me = me

local function say(s: string)
	if Fx.log then
		Fx.log(s)
	end
end

local cachedChar: Model? = nil
local cachedRoot: BasePart? = nil
local cachedHum: Humanoid? = nil

local function character(): (Model?, BasePart?, Humanoid?)
	local c = player.Character
	if c ~= cachedChar then
		cachedChar = c
		cachedRoot = nil
		cachedHum = nil
	end
	if not c then
		return nil, nil, nil
	end
	if not cachedRoot or cachedRoot.Parent ~= c then
		local r = c:FindFirstChild("HumanoidRootPart")
		cachedRoot = if r and r:IsA("BasePart") then r else nil
	end
	if not cachedHum or cachedHum.Parent ~= c then
		cachedHum = c:FindFirstChildOfClass("Humanoid")
	end
	return c, cachedRoot, cachedHum
end

function Fx.fighter(id: string?): Model?
	if not id then
		return nil
	end
	local p = Athlete.byId[id]
	if p and p.model then
		return p.model
	end
	for _, m in CollectionService:GetTagged("Fighter") do
		if m:IsA("Model") and m:GetAttribute("FighterId") == id then
			return m
		end
	end
	return nil
end

local function nameOf(id: string?): string
	local m = Fx.fighter(id)
	return if m then tostring(m:GetAttribute("DisplayName") or "") else ""
end

local function teamOf(id: string?): string
	local m = Fx.fighter(id)
	return if m then tostring(m:GetAttribute("Team") or "") else ""
end

local function side(team: string): number
	return if team == "A" then -1 elseif team == "B" then 1 else 0
end

-- Time tricks ---------------------------------------------------------------------------------------

function Fx.hitstop(seconds: number)
	stopUntil = math.max(stopUntil, os.clock() + seconds)
	Cam.freeze(seconds)
end

function Fx.slowmo(seconds: number)
	slowUntil = math.max(slowUntil, os.clock() + seconds)
end

-- Sprites and particles -----------------------------------------------------------------------------

-- An impact may never hide the player it happened to. Fully grown, a star or ring stays under this share of
-- the screen height; a blast or a well may be larger, because it shows the area to stay out of.
local FLASH, RING, AREA = 0.16, 0.2, 0.3
local BEHIND = -3.5 -- studs: a star opens behind the body, never on top of it
-- In pixels, measured once, so the camera's zoom punch cannot blow it up afterwards.
local function pixels(pos: Vector3, size: number, share: number): number
	local cam = workspace.CurrentCamera
	local away = math.max(2, (cam.CFrame.Position - pos).Magnitude)
	return math.min(size / (away * 2 * math.tan(math.rad(cam.FieldOfView / 2))), share) * cam.ViewportSize.Y
end

-- A flat comic shape that pops in the world and always faces the camera.
type SpriteRig = { holder: Attachment, gui: BillboardGui, img: ImageLabel, token: number }
local spritePool: { SpriteRig } = {}
local MAX_SPRITES = 24

local function acquireSprite(): SpriteRig
	local rig = table.remove(spritePool)
	if rig then
		rig.token += 1
		return rig
	end
	local holder = Instance.new("Attachment")
	holder.Parent = workspace.Terrain
	local gui = Theme.make("BillboardGui", {
		AlwaysOnTop = false,
		LightInfluence = 0,
		Brightness = 1.4,
		Adornee = holder,
		ResetOnSpawn = false,
		Enabled = false,
		Parent = player:FindFirstChild("PlayerGui"),
	})
	local img = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.25, 0.25),
		Parent = gui,
	})
	return { holder = holder, gui = gui, img = img, token = 1 }
end

local function sprite(
	pos: Vector3,
	image: string,
	color: Color3,
	size: number,
	seconds: number,
	grow: number?,
	share: number?
)
	local g = grow or 1.1
	local most = math.max(g, 1.1) -- 1.1 is how far the pop overshoots
	local px = pixels(pos, size * most, share or (if image == "ring" then RING else FLASH)) / most
	local rig = acquireSprite()
	local myToken = rig.token
	local holder, gui, img = rig.holder, rig.gui, rig.img
	if not gui.Parent then
		gui.Parent = player:FindFirstChild("PlayerGui")
	end
	holder.WorldPosition = pos
	gui.Size = UDim2.fromOffset(px, px)
	gui.StudsOffset = Vector3.new(0, 0, if image == "star" then BEHIND else 1.4)
	gui.Enabled = true
	img.Size = UDim2.fromScale(0.25, 0.25)
	img.ImageColor3 = color
	img.ImageTransparency = 0
	img.Rotation = math.random(-40, 40)
	Images.apply(img, image)
	Motion.tween(img, seconds * 0.35, { Size = UDim2.fromScale(1, 1) }, Enum.EasingStyle.Back)
	task.delay(seconds * 0.45, function()
		if rig.token ~= myToken then
			return
		end
		Motion.tween(img, seconds * 0.55, {
			ImageTransparency = 1,
			Size = UDim2.fromScale(g, g),
			Rotation = img.Rotation + 20,
		})
	end)
	task.delay(seconds + 0.1, function()
		if rig.token ~= myToken then
			return
		end
		gui.Enabled = false
		if #spritePool < MAX_SPRITES then
			table.insert(spritePool, rig)
		else
			gui:Destroy()
			holder:Destroy()
		end
	end)
end
Fx.sprite = sprite

-- The comic burst at the point of impact, with a hand-lettered word on it.
-- What a special ball does, said once, the first time you hold it.
local TRICKS: { [string]: string } = {
	boomerang = "CURVES IN AND COMES BACK",
	gravity = "PULLS THEM TOGETHER",
	cage = "LOCKS THEM IN PLACE",
	sniper = "FAST AND STRAIGHT",
	bomb = "BLOWS UP ON LANDING",
	cannonball = "HEAVY. KNOCKS THEM FLYING",
}
local WORDS = { "BONK!", "POW!", "SMACK!", "BOP!", "WHAM!" }
local wordAt = 0

type ComicRig = {
	holder: Attachment,
	gui: BillboardGui,
	group: Frame,
	zoom: UIScale,
	front: ImageLabel,
	label: TextLabel,
	token: number,
}
local comicPool: { ComicRig } = {}
local MAX_COMICS = 8

local function acquireComic(): ComicRig
	local rig = table.remove(comicPool)
	if rig then
		rig.token += 1
		return rig
	end
	local holder = Instance.new("Attachment")
	holder.Parent = workspace.Terrain
	local gui = Theme.make("BillboardGui", {
		AlwaysOnTop = true,
		LightInfluence = 0,
		Adornee = holder,
		ResetOnSpawn = false,
		Enabled = false,
		Parent = player:FindFirstChild("PlayerGui"),
	})
	local group = Theme.make("Frame", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Rotation = -24,
		Parent = gui,
	})
	local zoom = Theme.make("UIScale", { Scale = 0.35, Parent = group })
	local back = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.53, 0.55),
		Size = UDim2.fromScale(1.1, 1.1),
		ImageColor3 = Theme.ink,
		Parent = group,
	})
	Images.apply(back, "star")
	local front = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
		Parent = group,
	})
	Images.apply(front, "star")
	local label = Theme.make("TextLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 0.4),
		FontFace = Theme.big,
		TextColor3 = Theme.paper,
		ZIndex = 3,
		Parent = group,
	})
	Theme.stroke(label, Theme.ink, 3, true)
	return { holder = holder, gui = gui, group = group, zoom = zoom, front = front, label = label, token = 1 }
end

local function comic(pos: Vector3, color: Color3, size: number, word: string?, above: boolean?)
	wordAt += 1
	local rig = acquireComic()
	local myToken = rig.token
	local holder, gui, group, zoom, front, label = rig.holder, rig.gui, rig.group, rig.zoom, rig.front, rig.label
	if not gui.Parent then
		gui.Parent = player:FindFirstChild("PlayerGui")
	end
	holder.WorldPosition = pos
	-- sized in pixels once, so the lettering is laid out at its final size and stays crisp
	local cam = workspace.CurrentCamera
	local away = math.max(6, (cam.CFrame.Position - pos).Magnitude)
	local px = size / away * cam.ViewportSize.Y / (2 * math.tan(math.rad(cam.FieldOfView / 2)))
	px = math.clamp(px, cam.ViewportSize.Y * 0.14, cam.ViewportSize.Y * FLASH)
	gui.Size = UDim2.fromOffset(px, px)
	gui.SizeOffset = Vector2.new(0, if above then 0.5 else 0) -- stands on the point instead of over it
	gui.Enabled = true
	Motion.stop(group)
	Motion.stop(zoom)
	group.Rotation = -24
	zoom.Scale = 0.35
	front.ImageColor3 = color
	local text = word or WORDS[wordAt % #WORDS + 1]
	label.TextSize = math.min(100, px * 0.92 / #text)
	label.Text = text
	local lean = if wordAt % 2 == 0 then -8 else 7
	Motion.spring(group, { Rotation = lean }, 7, 0.45)
	Motion.spring(zoom, { Scale = 1 }, 7, 0.45)
	task.delay(0.26, function()
		if rig.token ~= myToken then
			return
		end
		Motion.tween(zoom, 0.1, { Scale = 0 }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	end)
	task.delay(0.4, function()
		if rig.token ~= myToken then
			return
		end
		gui.Enabled = false
		if #comicPool < MAX_COMICS then
			table.insert(comicPool, rig)
		else
			gui:Destroy()
			holder:Destroy()
		end
	end)
end

type EmitterRig = { at: Attachment, emitter: ParticleEmitter }
local burstPool: { EmitterRig } = {}
local dustPool: { EmitterRig } = {}
local MAX_EMITTERS = 16

local function burst(
	pos: Vector3,
	color: Color3,
	count: number,
	speed: number,
	size: number?,
	life: number?,
	drop: number?
)
	-- up close the same sparks would fill the screen, so they shrink with the distance to the camera
	local camera = workspace.CurrentCamera
	local far = if camera then math.clamp((camera.CFrame.Position - pos).Magnitude / 40, 0.3, 1) else 1
	count = math.max(math.floor(count * far + 0.5), 4)
	local rig: EmitterRig
	local pooled = table.remove(burstPool)
	if pooled then
		rig = pooled
	else
		local at = Instance.new("Attachment")
		at.Parent = workspace.Terrain
		local e: ParticleEmitter = BallArt.emitter(at, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			LightEmission = 0.5,
			SpreadAngle = Vector2.new(180, 180),
			Drag = 4,
			Rate = 0,
		})
		rig = { at = at, emitter = e }
	end
	local at, e = rig.at, rig.emitter
	at.WorldPosition = pos
	e.Color = ColorSequence.new(Theme.paper, color)
	e.Lifetime = NumberRange.new((life or 0.45) * 0.5, life or 0.45)
	e.Speed = NumberRange.new(speed * 0.4, speed)
	e.Acceleration = Vector3.new(0, -(drop or 10), 0)
	e.Size = NumberSequence.new((size or 1) * far, 0)
	e:Emit(count)
	task.delay(1.4, function()
		if #burstPool < MAX_EMITTERS then
			table.insert(burstPool, rig)
		else
			at:Destroy()
		end
	end)
end

local function dust(pos: Vector3, count: number, size: number?)
	local rig: EmitterRig
	local pooled = table.remove(dustPool)
	if pooled then
		rig = pooled
	else
		local at = Instance.new("Attachment")
		at.Parent = workspace.Terrain
		local e: ParticleEmitter = BallArt.emitter(at, {
			Texture = "rbxasset://textures/particles/smoke_main.dds",
			Color = ColorSequence.new(Color3.fromRGB(255, 226, 206)),
			LightEmission = 0.1,
			LightInfluence = 0.6,
			Lifetime = NumberRange.new(0.3, 0.6),
			Speed = NumberRange.new(4, 10),
			SpreadAngle = Vector2.new(80, 80),
			Drag = 6,
			Transparency = NumberSequence.new(0.55, 1),
			Rate = 0,
		})
		rig = { at = at, emitter = e }
	end
	local at, e = rig.at, rig.emitter
	at.WorldPosition = pos
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.6),
		NumberSequenceKeypoint.new(1, size or 2.4),
	})
	e:Emit(count)
	task.delay(1.2, function()
		if #dustPool < MAX_EMITTERS then
			table.insert(dustPool, rig)
		else
			at:Destroy()
		end
	end)
end
Fx.dust = dust

-- Paper confetti: small flat squares that tumble down.
type ConfettiRig = { part: Part, emitters: { ParticleEmitter } }
local confettiPool: { ConfettiRig } = {}
local MAX_CONFETTI = 8
local CONFETTI_SQUASH = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1.6),
	NumberSequenceKeypoint.new(0.25, -1.6),
	NumberSequenceKeypoint.new(0.5, 1.6),
	NumberSequenceKeypoint.new(0.75, -1.6),
	NumberSequenceKeypoint.new(1, 1.6),
})

local function makeConfettiEmitter(part: Part): ParticleEmitter
	return BallArt.emitter(part, {
		Texture = "rbxasset://textures/particles/SquareParticle.png",
		LightInfluence = 0.4,
		Lifetime = NumberRange.new(1.4, 2.6),
		Speed = NumberRange.new(14, 34),
		SpreadAngle = Vector2.new(50, 50),
		Drag = 2.4,
		Acceleration = Vector3.new(0, -16, 0),
		Size = NumberSequence.new(0.34),
		Squash = CONFETTI_SQUASH,
		Rotation = NumberRange.new(0, 360),
		RotSpeed = NumberRange.new(-260, 260),
		Rate = 0,
	})
end

function Fx.confetti(pos: Vector3, colors: { Color3 }, count: number, spread: number?)
	local rig: ConfettiRig
	local pooled = table.remove(confettiPool)
	if pooled then
		rig = pooled
	else
		local part: Part = Theme.make("Part", {
			Anchored = true,
			CanCollide = false,
			CanQuery = false,
			CanTouch = false,
			CastShadow = false,
			Transparency = 1,
			Parent = folder,
		})
		local emitters: { ParticleEmitter } = {}
		for i = 1, 4 do
			emitters[i] = makeConfettiEmitter(part)
		end
		rig = { part = part, emitters = emitters }
	end
	local part = rig.part
	part.Size = Vector3.new(spread or 6, 1, spread or 6)
	part.CFrame = CFrame.new(pos)
	local each = math.floor(count / math.max(#colors, 1))
	for i, c in colors do
		local e = rig.emitters[i]
		if not e then
			e = makeConfettiEmitter(part)
			rig.emitters[i] = e
		end
		e.Color = ColorSequence.new(c)
		e:Emit(each)
	end
	task.delay(3, function()
		if #confettiPool < MAX_CONFETTI then
			table.insert(confettiPool, rig)
		else
			part:Destroy()
		end
	end)
end

-- Flat painted markers on the floor: one under the rival you are locked on, one under you when a ball comes.
local function floorMarker(image: string, color: Color3): (Part, Decal)
	local part = Theme.make("Part", {
		Name = "Marker",
		Anchored = true,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		CastShadow = false,
		Transparency = 1,
		Size = Vector3.new(6, 0.05, 6),
		CFrame = CFrame.new(0, -400, 0),
		Parent = folder,
	})
	local decal = Theme.make("Decal", { Face = Enum.NormalId.Top, Color3 = color, Parent = part })
	Images.with(image, function(c)
		pcall(function()
			(decal :: any).ColorMapContent = c
		end)
	end)
	return part, decal
end

local lockPart, lockDecal = floorMarker("target", Theme.gold)
local warnPart, warnDecal = floorMarker("ring", Theme.paper)

-- Events --------------------------------------------------------------------------------------------

local function heatUp(n: number)
	Fx.heat = math.clamp(Fx.heat + n, 0, 1)
end

local function removeGhost(id: string)
	local g = ghosts[id]
	if g then
		ghosts[id] = nil
		-- let the trail fade out where it is instead of blinking off
		local part = g.art.part :: BasePart
		part.LocalTransparencyModifier = 1
		for _, d in part:GetDescendants() do
			if d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("BillboardGui") then
				(d :: any).Enabled = false
			end
		end
		task.delay(0.4, function()
			part:Destroy()
		end)
	end
end

local ON: { [string]: (any) -> () } = {}
local lastRally = 1 -- how many times the ball in the air came straight back

function ON.throw(d)
	removeGhost(d.id)
	local mutation = if d.mutation ~= "" then d.mutation else nil
	local art = BallArt.make(d.kind, mutation, (tonumber(d.size) or 2.2) * 1.12, folder, d.skin)
	local team = teamOf(d.thrower)
	local color = if d.kind == "standard" and not mutation then Theme.team(team) else BallArt.color(d.kind, mutation)
	local power = tonumber(d.charge) or 0
	local rally = math.max(1, tonumber(d.rally) or 1)
	BallArt.trail(art, color, power, d.heated == true, rally)
	BallArt.sticker(art, BallArt.stickerOf(d.thrower))
	lastRally = rally
	if rally >= 2 then
		BallArt.count(art, rally)
		heatUp(math.min(0.08 * rally, 0.4))
		Sound.play("rally", { at = v3(d.p0), step = rally - 2 })
		World.Stands.roar(0, math.min(0.3 + rally * 0.18, 1.4))
	end
	local from = v3(d.p0)
	local hand = if type(d.thrower) == "string" then Athlete.handOf(d.thrower) else nil
	art.part.CFrame = CFrame.new(if hand then hand.Position else from)
	local threat = d.target == me and (d.flight == "throw" or d.flight == "cannon")
	-- the whoosh is as high as the ball is fast
	local pace = (v3(d.p1) - from).Magnitude + (v3(d.p2) - v3(d.p1)).Magnitude
	pace /= math.max(tonumber(d.duration) or 1, 0.1)
	local tone = math.clamp(0.62 + pace / 190, 0.7, 1.7)
	Sound.release()
	if (d.heated or rally >= 2) and (d.flight == "throw" or d.flight == "cannon") then
		Sound.breath((tonumber(d.duration) or 0.6) + 0.1, if threat then 1 else 0.55)
	end
	ghosts[d.id] = {
		id = d.id,
		art = art,
		base = art.part.Size,
		plan = { p0 = d.p0, p1 = d.p1, p2 = d.p2, duration = d.duration },
		startAt = d.startAt,
		endVel = v3(d.endVel),
		freezeUntil = 0,
		pos = from,
		target = d.target,
		mine = d.thrower == me,
		threat = threat,
		flight = d.flight,
		spin = 0,
		whizzed = false,
		thrower = d.thrower,
		rally = rally,
	}
	if threat then
		Fx.incomingAt = d.startAt + d.duration
		Fx.incomingId = d.id
		Fx.incomingLesson = d.lesson == true
		Fx.incomingFor = d.duration + 0.12
	end
	heatUp(0.03)
	if d.thrower == me then
		Fx.stats.throws += 1
		if os.clock() - predictedThrow > 0.5 then
			Athlete.act(me, "throw")
			Sound.play(if d.heated then "throwHot" else "throw", { at = from, pitch = tone, power = 0.4 + power * 0.6 })
		end
	else
		Athlete.act(d.thrower, "throw")
		Sound.play(
			if d.heated then "throwHot" else "throw",
			{ at = from, pitch = tone, power = 0.4 + power * 0.6, vol = if threat then 1 else 0.6 }
		)
	end
end

-- Called by the controls the moment the button is released, before the server answers.
function Fx.predictThrow(charge: number, heated: boolean)
	predictedThrow = os.clock()
	Athlete.act(me, "throw")
	Sound.play(if heated then "throwHot" else "throw", { pitch = 0.94 + charge * 0.3, power = 0.4 + charge * 0.6 })
	Motion.kickFov(3 + charge * 6)
	Motion.shake(0.14 + charge * 0.16)
end

function Fx.predictCatch()
	Athlete.act(me, "catch")
	Sound.play("whiff")
end

function ON.flightEnd(d)
	local g = ghosts[d.id]
	if g and d.result == "land" and d.pos then
		local pos = v3(d.pos)
		Sound.play("bounce", { at = pos })
		local floor = Vector3.new(pos.X, math.min(pos.Y, 1) + 0.2, pos.Z)
		dust(floor, if g.mine then 12 else 5, if g.mine then 4 else nil)
		if g.mine then
			-- a miss still lands: the court thumps, the crowd gasps and the rival you missed gloats
			sprite(pos, "ring", Theme.paper, 7, 0.32, 1.5)
			burst(floor, Theme.team(teamOf(me)), 12, 26, 0.9)
			Motion.shake(0.12)
			Sound.play("ooh", { vol = 0.8 })
			local at = Athlete.chestOf(tostring(g.target or ""))
			if at and (at.Position - pos).Magnitude < 34 then
				Athlete.act(tostring(g.target), "cheer")
				comic(at.Position + Vector3.new(0, 4.4, 0), Theme.inkSoft, 6, "NOPE!")
			end
		end
	end
	removeGhost(d.id)
	if d.id == Fx.incomingId then
		Fx.incomingId = nil
	end
end

function ON.pending(d)
	local g = ghosts[d.id]
	if g then
		g.freezeUntil = os.clock() + 0.06
	end
end

-- The crowd saves its voice: it roars for you, murmurs for the others, and rests in between, so a big
-- moment is louder than the one before it.
local quietUntil = 0
local function crowd(vol: number)
	local now = os.clock()
	if vol < 0.9 and now < quietUntil then
		return
	end
	quietUntil = now + (if vol >= 0.9 then 3 else 2.2)
	Sound.play("roar", { vol = vol })
end

function ON.hit(d)
	local pos = v3(d.pos)
	local rally = lastRally
	if rally >= 3 then
		-- a long rally ends with a bang everybody feels
		burst(pos, Theme.coral, 14 + rally * 5, 60, 2, 0.7)
		sprite(pos, "ring", Theme.gold, 8 + rally, 0.4, 1.7)
		Motion.shake(math.min(0.12 + rally * 0.05, 0.4))
		Sound.play("ko", { at = pos, pitch = 0.8, vol = 0.7 })
	end
	lastRally = 1
	Athlete.act(d.id, "hurt")
	Athlete.flash(d.id)
	local mine = d.id == me
	local byMe = d.by == me and not mine
	if byMe then
		sprite(pos, "star", Theme.gold, 6, 0.15)
		burst(pos, Theme.gold, 18, 56, 1.3, 0.4)
	elseif mine then
		comic(pos + Vector3.new(0, 2.4, 0), Theme.coral, 5, "OOF!")
		burst(pos, Theme.gold, 14, 34, 1)
	else
		sprite(pos, "star", Theme.gold, 5, 0.15)
		burst(pos, Theme.gold, 14, 34, 1)
	end
	Sound.play("hit", { at = pos, vol = if mine or byMe then 1 else 0.4, power = if mine or byMe then 1 else 0.5 })
	Fx.rally = 0
	if mine then
		Fx.hitstop(0.07)
		Motion.shake(0.45)
		Fx.onHurt()
	end
	if byMe then
		Fx.stats.hits += 1
		Fx.hitstop(0.085)
		Motion.shake(0.34)
		Motion.kickFov(-9)
		World.Stands.roar(side(teamOf(me)), 0.8)
		Fx.onHit()
		say("hit")
	end
end

function ON.ko(d)
	local pos = v3(d.pos)
	local mine = d.by == me and d.id ~= me
	local team = teamOf(d.id)
	local cheering = if team == "A" then 1 else -1
	Athlete.act(d.id, "hurt")
	burst(pos, Theme.gold, 14, 52, 1.2, 0.5)
	dust(pos - Vector3.new(0, 2.4, 0), 10, 3.4)
	Sound.play("ko", { at = pos })
	World.Stands.roar(cheering, if mine then 1.2 else 0.8)
	crowd(if mine then 1 else 0.3)
	heatUp(0.16)
	Fx.confetti(
		Vector3.new(pos.X, 20, cheering * 30),
		{ Theme.team(if team == "A" then "B" else "A"), Theme.gold, Theme.paper },
		if mine then 60 else 24,
		16
	)
	if mine then
		local now = os.clock()
		streak = if now - lastKo < 7 then streak + 1 else 1
		lastKo = now
		Fx.kos += 1
		Fx.stats.kos += 1
		Fx.hitstop(0.09)
		Fx.slowmo(0.4)
		World.Stands.startWave()
		comic(pos + Vector3.new(0, 4, 0), Theme.coral, 9, nil, true)
		Motion.shake(0.5)
		Motion.kickFov(-14)
		-- thrown from over their head, and less of it up close, so the fall stays in view
		local far = (workspace.CurrentCamera.CFrame.Position - pos).Magnitude / 40
		local paper = math.floor(50 * math.clamp(far, 0.3, 1))
		Fx.confetti(pos + Vector3.new(0, 7, 0), { Theme.coral, Theme.gold, Theme.teal, Theme.paper }, paper, 3)
		local name = nameOf(d.id):upper()
		local word = if d.kind == "heated"
			then "RETURNED!"
			elseif streak >= 4 then "ON FIRE!"
			elseif streak == 3 then "TRIPLE!"
			elseif streak == 2 then "DOUBLE!"
			else "KNOCKOUT!"
		Fx.callout(word, Theme.gold, name .. " IS OUT", if streak > 1 or d.kind == "heated" then 1.15 else 1)
		Sound.answer({ 0, 2, 4, 4 + streak })
		say("ko " .. word)
	elseif d.id == me then
		streak = 0
		Fx.hitstop(0.1)
		Motion.shake(0.7)
		Fx.callout("KNOCKED OUT", Theme.coral, if d.by and d.by ~= me then "BY " .. nameOf(d.by):upper() else nil, 0.9)
	end
end

function ON.catch(d)
	local pos = v3(d.pos)
	local mine = d.id == me
	Fx.rally += 1
	heatUp(if d.perfect then 0.3 else 0.12)
	Athlete.act(d.id, "caught")
	sprite(pos, "ring", if d.perfect then Theme.gold else Theme.paper, if d.perfect then 8 else 6, 0.35, 1.5)
	burst(pos, if d.perfect then Theme.gold else Theme.team(teamOf(d.id)), if d.perfect then 34 else 14, 30, 1.1)
	Sound.play("catch", { at = pos, vol = if mine then 1 else 0.6 })
	if d.perfect then
		Sound.play("perfect", { at = pos, vol = if mine then 1 else 0.6 })
	elseif mine then
		crowd(0.45)
	end
	World.Stands.roar(side(teamOf(d.id)), if d.perfect then 1.4 else 0.5)
	if mine then
		Fx.stats.catches += 1
		Fx.incomingId = nil
		if d.perfect then
			Fx.stats.perfects += 1
			Fx.hitstop(0.09)
			Fx.slowmo(0.55)
			Motion.kickFov(-16)
			Motion.shake(0.3)
			World.Stands.roar(0, 1.5)
			World.Stands.startWave()
			task.delay(0.24, crowd, 1)
			for _, z in { -30, 30 } do
				Fx.confetti(
					Vector3.new(pos.X * 0.5, 20, z),
					{ Theme.coral, Theme.gold, Theme.teal, Theme.paper },
					70,
					26
				)
			end
			Fx.callout("PERFECT!", Theme.gold, "ONE-HIT BALL", 1.35)
			Fx.onPerfect()
			say("perfect catch")
		else
			Fx.hitstop(0.05)
			Motion.shake(0.18)
			Motion.kickFov(-5)
			Fx.callout("CAUGHT!", Theme.teal, nil, 0.95)
			say("catch")
		end
	end
end

function ON.parry(d)
	local pos = v3(d.pos)
	Athlete.act(d.id, "parry")
	Fx.rally += 1
	heatUp(0.18)
	sprite(pos, "star", Theme.paper, 7, 0.18)
	burst(pos, Theme.gold, 24, 40, 1.2)
	Sound.play("parry", { at = pos })
	if d.id == me then
		Fx.hitstop(0.08)
		Motion.shake(0.35)
		Fx.callout("PARRY!", Theme.gold, nil, 1.1)
		say("parry")
	end
end

function ON.bonk(d)
	Athlete.act(d.id, "hurt")
	Sound.play("bonk", { at = v3(d.pos) })
	sprite(v3(d.pos), "star", Theme.paper, 4, 0.15)
	if d.id == me then
		Motion.shake(0.2)
	end
end

function ON.dodge(d)
	if d.id == me then
		Fx.callout("DODGED", Theme.paper, nil, 0.7)
		heatUp(0.06)
	end
end

function ON.blocked(d)
	sprite(v3(d.pos), "ring", Theme.paper, 7, 0.3)
	Sound.play("block", { at = v3(d.pos) })
end

function ON.explode(d)
	local pos = v3(d.pos)
	local r = tonumber(d.radius) or 10
	local color = if typeof(d.color) == "Color3" then d.color else Theme.coral
	sprite(pos + Vector3.new(0, 2, 0), "star", color, r * 2, 0.6, 1.2, AREA)
	sprite(pos + Vector3.new(0, 1, 0), "ring", Theme.paper, r * 2.2, 0.45, 1.3, AREA)
	burst(pos, Color3.fromRGB(255, 140, 50), 40, r * 5, 2.4, 0.8)
	dust(pos, 14, 6)
	Sound.play("explode", { at = pos })
	Motion.shake(0.6)
end

function ON.well(d)
	local pos = v3(d.pos)
	local r = tonumber(d.radius) or 14
	Sound.play("well", { at = pos })
	for i = 0, 3 do
		task.delay(i * 0.14, function()
			sprite(pos, "ring", Color3.fromRGB(176, 120, 255), r * (2 - i * 0.4), 0.5, 0.2, AREA)
		end)
	end
	burst(pos, Color3.fromRGB(150, 90, 255), 30, 26, 1.6, 0.7, 0)
end

function ON.cage(d)
	Athlete.cage(d.id, tonumber(d.seconds) or 2.5)
	local at = Athlete.chestOf(d.id)
	if at then
		Sound.play("cage", { at = at.Position })
	end
end

function ON.dash(d)
	local at = Athlete.chestOf(d.id)
	if d.id ~= me then
		Athlete.act(d.id, "dash")
	end
	if at then
		dust(at.Position - Vector3.new(0, 2.6, 0), 6)
		if d.id ~= me then
			Sound.play("dash", { at = at.Position, vol = 0.5 })
		end
	end
end

function ON.fake(d)
	Athlete.act(d.id, "fake")
	local at = Athlete.handOf(d.id)
	if at then
		Sound.play("whiff", { at = at.Position })
	end
end

function ON.pickup(d)
	local at = Athlete.handOf(d.id) or Athlete.chestOf(d.id)
	if d.id == me then
		Sound.play(if d.kind == "standard" then "pickup" else "special")
		if d.kind ~= "standard" then
			local c = BallArt.color(d.kind, nil)
			if not Fx.met[d.kind] then
				Fx.met[d.kind] = true
				Fx.callout(tostring(d.kind):upper() .. " BALL", c, TRICKS[d.kind], 0.8)
			end
			if at then
				sprite(at.Position, "ring", c, 7, 0.35, 1.4)
			end
		end
	end
end

function ON.receive(d)
	Athlete.act(d.id, "caught")
end

function ON.cannon(d)
	Athlete.act(d.id, "throw")
end

function ON.knock(d)
	local _, root = character()
	if root then
		local dir = v3(d.dir)
		local flat = Vector3.new(dir.X, 0, dir.Z)
		flat = if flat.Magnitude > 0.01 then flat.Unit else Vector3.zAxis
		root.AssemblyLinearVelocity = flat * (tonumber(d.power) or 28) + Vector3.new(0, if d.ko then 28 else 14, 0)
	end
end

function ON.lesson(d)
	Fx.onLesson(d.stage, d.from)
	if d.stage == "catch" and d.from then
		Athlete.act(d.from, "windup", 1.4)
	end
	say("lesson " .. tostring(d.stage))
end

function Fx.handle(kind: string, data: any)
	local d = if type(data) == "table" then data else {}
	local f = ON[kind]
	if f then
		f(d)
	end
end

-- Lock-on -------------------------------------------------------------------------------------------

local MARKER_HIDE = CFrame.new(0, -400, 0)
local lockShown = false
local lockTrans = -1
local lockColor: Color3? = nil
local lockSize = -1
local warnShown = false
local warnColor: Color3? = nil

local function updateLock(dt: number, char: Model?, root: BasePart?)
	local cam = workspace.CurrentCamera
	if not char or not root or not Cam.active then
		Fx.targetId, Fx.targetModel = nil, nil
		Cam.aimPoint = nil
		if lockShown then
			lockShown = false
			lockPart.CFrame = MARKER_HIDE
		end
		return
	end
	local team = char:GetAttribute("Team")
	local look = Cam.look()
	local bestId, bestModel, bestScore, bestRoot = nil :: string?, nil :: Model?, math.huge, nil :: BasePart?
	local myPos = root.Position
	for id, p in Athlete.byId do
		local m = p.model :: Model?
		local r = p.root :: BasePart?
		if
			not m
			or not r
			or m == char
			or m:GetAttribute("InMatch") ~= true
			or m:GetAttribute("KO") == true
			or m:GetAttribute("Curled") == true
			or m:GetAttribute("Team") == team
		then
			continue
		end
		local to = r.Position - myPos
		local d = to.Magnitude
		if d <= Config.Fighter.LockRange and d > 0.1 then
			local flat = Vector3.new(to.X, 0, to.Z)
			local cos = if flat.Magnitude > 0 then flat.Unit:Dot(look) else 1
			-- the closer to the crosshair the better; distance only breaks ties
			local score = (1 - cos) * 900 + d * 0.35 + (if cos < 0.4 then 1000 else 0)
			if m == Fx.targetModel then
				score *= 0.8
			end
			if score < bestScore then
				bestScore, bestId, bestModel, bestRoot = score, id, m, r
			end
		end
	end
	if bestId ~= Fx.targetId and bestId then
		Sound.play("tick", { vol = 0.35 })
	end
	Fx.targetId, Fx.targetModel = bestId, bestModel
	if bestRoot and bestModel then
		lockShown = true
		Cam.aimPoint = bestRoot.Position
		local _, y = lockPart.CFrame:ToOrientation()
		local ground = bestRoot.Position.Y - 2.85
		lockPart.CFrame = CFrame.new(bestRoot.Position.X, ground, bestRoot.Position.Z)
			* CFrame.Angles(0, y + dt * 1.6, 0)
		local held = (char:GetAttribute("Holding") or "") ~= ""
		local wantTrans = if held then 0 else 0.55
		if wantTrans ~= lockTrans then
			lockTrans = wantTrans
			lockDecal.Transparency = wantTrans
		end
		local wantColor = if char:GetAttribute("Heated") then Theme.coral else Theme.gold
		if wantColor ~= lockColor then
			lockColor = wantColor
			lockDecal.Color3 = wantColor
		end
		local s = if held then 6.2 - Athlete.charge * 1.6 else 5.4
		if math.abs(s - lockSize) > 0.005 then
			lockSize = s
			lockPart.Size = Vector3.new(s, 0.05, s)
		end
	else
		Cam.aimPoint = nil
		if lockShown then
			lockShown = false
			lockPart.CFrame = MARKER_HIDE
		end
	end
	if cam and Fx.targetId then
		Athlete.aim = Cam.aimPoint
	end
end

-- Per frame -----------------------------------------------------------------------------------------

local stepAt, lastDir = 0, ZERO
local function footsteps(dt: number, char: Model?, root: BasePart?, hum: Humanoid?)
	if not char or not root or not hum or char:GetAttribute("KO") then
		return
	end
	local vel = root.AssemblyLinearVelocity
	local flat = Vector3.new(vel.X, 0, vel.Z)
	if flat.Magnitude > 5 and hum.FloorMaterial ~= Enum.Material.Air then
		stepAt -= dt * flat.Magnitude / 18
		if stepAt <= 0 then
			stepAt = 0.29
			Sound.play("step", { vol = 0.5 })
		end
		if hum.MoveDirection.Magnitude > 0.1 then
			if lastDir.Magnitude > 0.1 and lastDir:Dot(hum.MoveDirection) < 0.2 then
				Sound.play("squeak", { vol = 0.6 })
				dust(root.Position - Vector3.new(0, 2.7, 0), 3, 1.6)
			end
			lastDir = hum.MoveDirection
		end
	else
		stepAt = 0.05
		lastDir = ZERO
	end
end

local beatClock = 0
local gradeProps = { Saturation = 0.04, Contrast = 0.1 }
local lastGradeSat, lastGradeCon = 0.04, 0.1
function Fx.step(dt: number)
	local now = workspace:GetServerTimeNow()
	local clock = os.clock()

	-- slow motion is only for the eyes: the server keeps its own time
	local goal = if clock < stopUntil then 0.02 elseif clock < slowUntil then 0.22 else 1
	if math.abs(goal - slowness) > 1e-4 then
		slowness += (goal - slowness) * math.min(dt * (if goal < slowness then 60 else 7), 1)
	else
		slowness = goal
	end
	Athlete.speed = slowness
	World.speed = slowness
	local wantSat = 0.04 + (1 - slowness) * (if clock < slowUntil then -0.35 else 0)
	local wantCon = 0.1 + (1 - slowness) * 0.12
	if math.abs(wantSat - lastGradeSat) > 1e-4 or math.abs(wantCon - lastGradeCon) > 1e-4 then
		lastGradeSat, lastGradeCon = wantSat, wantCon
		gradeProps.Saturation = wantSat
		gradeProps.Contrast = wantCon
		World.setGrade(gradeProps)
	end

	local char, root, hum = character()
	local fastest = 0
	local danger: Ghost? = nil
	for id, g in ghosts do
		if clock < g.freezeUntil or clock < stopUntil then
			continue
		end
		local t = now - g.startAt
		local pos: Vector3
		if t < 0 then
			local hand = if g.thrower then Athlete.handOf(g.thrower) else nil
			pos = if hand then hand.Position else v3(g.plan.p0)
		elseif t <= g.plan.duration then
			pos = v3(Trajectory.sample(g.plan, t / g.plan.duration))
			-- the server throws from the chest; blend out of the hand so the ball leaves the fingers
			local k = math.clamp(1 - t / 0.12, 0, 1)
			local hand = if k > 0 and g.thrower then Athlete.handOf(g.thrower) else nil
			if hand then
				pos = pos:Lerp(hand.Position + (pos - v3(g.plan.p0)), k)
			end
		else
			pos = v3(g.plan.p2) + g.endVel * (t - g.plan.duration)
			if t > g.plan.duration + 1.2 then
				removeGhost(id)
				continue
			end
		end
		local vel = pos - g.pos
		g.pos = pos
		g.spin += dt * 22
		local art = g.art
		local base = g.base
		if vel.Magnitude > 0.05 then
			-- stretch along the flight, roll around the side axis
			local along = CFrame.lookAt(pos, pos + vel)
			local speed = math.clamp(vel.Magnitude / math.max(dt, 1 / 240) / 110, 0, 1)
			art.part.Size =
				Vector3.new(base.X * (1 - speed * 0.14), base.Y * (1 - speed * 0.14), base.Z * (1 + speed * 0.34))
			art.part.CFrame = along * CFrame.Angles(0, 0, g.spin * 0.6)
		else
			art.part.CFrame = CFrame.new(pos)
		end
		if root and not g.mine and not g.whizzed and (pos - root.Position).Magnitude < 8 and t > 0.05 then
			g.whizzed = true
			Sound.play("whiz", { at = pos, vol = 0.7 })
		end
		if g.threat and g.id == Fx.incomingId then
			danger = g
		end
		if dt > 0 then
			fastest = math.max(fastest, vel.Magnitude / dt)
		end
	end

	-- the ring on the floor closes on your feet as the ball arrives
	if danger and root and now < Fx.incomingAt + 0.15 then
		warnShown = true
		Cam.ballPoint = danger.pos
		local left = math.max(Fx.incomingAt - now, 0)
		local s = 5 + left * 16
		warnPart.Size = Vector3.new(s, 0.05, s)
		warnPart.CFrame = CFrame.new(root.Position - Vector3.new(0, 2.8, 0))
		local wc = if left < 0.3 then Theme.gold else Theme.paper
		if wc ~= warnColor then
			warnColor = wc
			warnDecal.Color3 = wc
		end
	else
		Cam.ballPoint = nil
		if warnShown then
			warnShown = false
			warnPart.CFrame = MARKER_HIDE
		end
	end

	updateLock(dt, char, root)
	footsteps(dt, char, root, hum)

	Fx.heat = math.max(0, Fx.heat - dt * 0.028)
	World.Stands.heat = Fx.heat
	local playing = Cam.owner == "play" and char ~= nil and char:GetAttribute("InMatch") == true
	Sound.place(if Cam.owner == "play" and not playing then "plaza" else "court")
	Sound.crowd(dt, playing, fastest, Fx.heat)
	Sound.intensity(if not playing then 0 elseif Fx.heat > 0.55 then 3 elseif Fx.heat > 0.2 then 2 else 1)
	beatClock = (clock * 92 / 60) % 1
	World.beat = (1 - beatClock) ^ 3 * (if playing then 1 else 0.4)
end

return Fx
