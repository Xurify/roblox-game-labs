--!strict
-- Everything that flashes, bursts or falls. Effects are chunky moulded shapes (puffs, shards, star
-- flashes, rings) so they belong to the same toy world as the mechs; a few beams carry the light.
-- The server says what happened; this decides how it looks, sounds and shakes.
local RunService = game:GetService("RunService")

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clear = require(ReplicatedStorage.Shared.Sim.Clear)
local Weight = require(ReplicatedStorage.Shared.Sim.Weight)
local Art = require(script.Parent.Art)
local CameraDrive = require(script.Parent.CameraDrive)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local Paint = require(script.Parent.Kit.Paint)
local Rig = require(script.Parent.Mech.Rig)
local Scene = require(script.Parent.Scene)
local Sfx = require(script.Parent.Kit.Sfx)

local Fx = {}
-- The HUD listens to these.
Fx.OnHit = nil :: ((amount: number, broke: boolean, pos: Vector3, victim: number) -> ())?
Fx.OnHurt = nil :: ((from: Vector3?, amount: number) -> ())?
Fx.OnShear = nil :: ((pos: Vector3, blocks: number, victim: number) -> ())?
Fx.OnClub = nil :: ((event: string, pos: Vector3, rig: Rig.Rig?) -> ())?
Fx.OnShot = nil :: ((mech: number, weapon: string) -> ())?
Fx.Solo = false -- one against one: few, clear sounds, and silence around the two that matter
Fx.Heat = 0 -- how loud the last few seconds were; music follows it

local rgb = Color3.fromRGB
local V = Vector3.new
local folder = Instance.new("Folder")
folder.Name = "ClientFx"

type Bit = {
	part: BasePart,
	kind: string,
	pos: Vector3,
	vel: Vector3,
	grav: number,
	drag: number,
	rot: CFrame,
	spin: Vector3,
	size0: Vector3,
	size1: Vector3,
	c0: Color3,
	c1: Color3,
	age: number,
	life: number,
	fade: number, -- share of life after which it vanishes
	bounce: boolean,
	delay: number,
	ease: number,
}
local templates: { [string]: MeshPart } = {}
local pool: { [string]: { BasePart } } = {}
local live: { Bit } = {}
local FAR = CFrame.new(0, -900, 0)
local MAX = 220

local function buildTemplates()
	local W = Color3.new(1, 1, 1)
	local shade = Color3.new(0.72, 0.68, 0.74)
	local made = Mesh.all({
		puff = function()
			local b = Mesh.new()
			-- round lobes round a middle, like a cloud in a picture book
			local lobes = {}
			for i = 0, 8 do
				local y = 1 - (i + 0.5) / 9 * 2
				local a, q = i * 2.4, math.sqrt(1 - y * y)
				lobes[i + 1] = V(math.cos(a) * q, y * 0.8, math.sin(a) * q) * 0.5
			end
			b:blob(V(1, 1, 1), 3, nil, W, function(d: Vector3): number
				local best = 0.7
				for i, c in lobes do
					local along, r = d:Dot(c), 0.44 + (i % 3) * 0.05
					local k = along * along - c:Dot(c) + r * r
					if k > 0 then
						best = math.max(best, along + math.sqrt(k))
					end
				end
				return best
			end)
			b:shade({ low = 0.88, high = 1.04, under = 0.14 })
			return b:build({ smooth = 50 })
		end,
		shard = function()
			local b = Mesh.new()
			b:extrude({
				Vector2.new(-0.5, -0.4),
				Vector2.new(0.4, -0.5),
				Vector2.new(0.5, 0.2),
				Vector2.new(0, 0.5),
				Vector2.new(-0.4, 0.3),
			}, 0.16, 0.03, nil, W)
			b:box(V(0.3, 0.14, 0.24), 0.03, CFrame.new(0.05, 0, 0.1), shade)
			return b:build({ smooth = 10 })
		end,
		star = function()
			local b = Mesh.new()
			for i = 1, 7 do
				local a = i * 2.4
				local tilt = CFrame.Angles(0, 0, a) * CFrame.Angles(math.sin(i * 1.7) * 0.7, 0, 0)
				b:lathe(
					{ Vector2.new(0.13, 0), Vector2.new(0.09, 0.2), Vector2.new(0, 0.5 - (i % 3) * 0.09) },
					5,
					tilt,
					W
				)
			end
			return b:build({ smooth = 10 })
		end,
		ring = function()
			local b = Mesh.new()
			local pts = {}
			for i = 0, 28 do
				local a = i / 28 * math.pi * 2
				table.insert(pts, V(math.cos(a) * 0.5, 0, math.sin(a) * 0.5))
			end
			b:tube(pts, 0.03, 5, W)
			return b:build({ smooth = 60 })
		end,
		slug = function()
			local b = Mesh.new()
			b:lathe(
				{ Vector2.new(0, -0.5), Vector2.new(0.3, -0.35), Vector2.new(0.5, 0.2), Vector2.new(0, 0.5) },
				8,
				CFrame.Angles(-math.pi / 2, 0, 0),
				W
			)
			return b:build({ smooth = 40 })
		end,
	})
	for k, m in made do
		templates[k] = m
	end
end

local function take(kind: string): BasePart?
	local list = pool[kind]
	local p = if list then table.remove(list) else nil
	if p then
		return p
	end
	local t = templates[kind]
	if t == nil then
		return nil
	end
	local c = t:Clone()
	c.Anchored = true
	c.CanCollide = false
	c.CanQuery = false
	c.CanTouch = false
	c.CastShadow = false
	c.Material = if kind == "star"
			or kind == "ring"
			or kind == "slug"
		then Enum.Material.Neon
		else Enum.Material.SmoothPlastic
	c.Parent = folder
	return c
end

type Spec = {
	vel: Vector3?,
	grav: number?,
	drag: number?,
	size: number,
	to: number?,
	stretch: Vector3?,
	c0: Color3,
	c1: Color3?,
	life: number,
	fade: number?,
	bounce: boolean?,
	delay: number?,
	rot: CFrame?,
	still: boolean?,
	ease: number?,
}
local function bit(kind: string, pos: Vector3, o: Spec)
	if #live >= MAX then
		return
	end
	local p = take(kind)
	if p == nil then
		return
	end
	-- A part's Size is its whole box, so a ring needs a thin one or it turns into a drum.
	local s = if kind == "ring" then V(1, 0.05, 1) else o.stretch or Vector3.one
	local spin = if o.still then Vector3.zero else V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 14
	p.Color = o.c0
	p.CFrame = FAR
	table.insert(live, {
		part = p,
		kind = kind,
		pos = pos,
		vel = o.vel or Vector3.zero,
		grav = o.grav or 0,
		drag = o.drag or 0,
		rot = o.rot or CFrame.Angles(math.random() * 6, math.random() * 6, math.random() * 6),
		spin = spin,
		size0 = s * o.size,
		size1 = s * (o.to or o.size),
		c0 = o.c0,
		c1 = o.c1 or o.c0,
		age = 0,
		life = o.life,
		fade = o.fade or 0.5,
		bounce = o.bounce == true,
		delay = o.delay or 0,
		ease = o.ease or 3,
	})
end

local function around(n: number): Vector3
	return V(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 2 * n
end

local function eye(): Vector3
	local cam = workspace.CurrentCamera
	return if cam then cam.CFrame.Position else Vector3.zero
end

-- Ten machines fight at once. What you do, and what is done to you, is always heard. Everyone else shares two
-- narrow lanes, one for crashes and one for steps, shots and scraps, so the yard is a background and not a wall.
-- Which machine is mine, or was last: the number outlives the wreck.
local myId: number? = nil
local nextCrash, nextBusy = 0, 0
-- In the climb sounds share a few lanes, each with a rest between two cues, so ten guns never become a wall of
-- noise. A gun that fires faster than its rest sounds on some of its shots, always together with one you see.
type Lane = { lane: string, mine: number, theirs: number }
local lanes: { [string]: number } = {}
local hushUntil = 0
local LANES: { [string]: Lane } = {
	blaster = { lane = "small", mine = 1.2, theirs = 2.2 },
	twin = { lane = "small", mine = 1.2, theirs = 2.2 },
	arc = { lane = "small", mine = 1.3, theirs = 2.2 },
	rail = { lane = "big", mine = 1.4, theirs = 1.4 },
	cannon = { lane = "big", mine = 1.4, theirs = 1.4 },
	mortar = { lane = "big", mine = 1.4, theirs = 1.4 },
	stomp = { lane = "stomp", mine = 1.6, theirs = 3.6 },
	explosion = { lane = "explosion", mine = 2, theirs = 1.8 },
	["break"] = { lane = "break", mine = 3, theirs = 3 },
	hitmark = { lane = "hit", mine = 2.8, theirs = 2.8 },
	hurt = { lane = "hurt", mine = 2.6, theirs = 2.6 },
}
local function solo(name: string, mine: boolean): string?
	local now = os.clock()
	if now < hushUntil then
		return nil
	end
	local l = LANES[name]
	if l then
		local lane = l.lane .. (if mine then "1" else "2")
		if now < (lanes[lane] or 0) then
			return nil
		end
		lanes[lane] = now + (if mine then l.mine else l.theirs)
	end
	return name
end
-- Everything that is not the moment itself holds its breath.
local function hush(time: number)
	if Fx.Solo then
		hushUntil = math.max(hushUntil, os.clock() + time)
	end
end
local function cue(name: string, mine: boolean, o: Sfx.PlayOpts)
	local as: string? = if Fx.Solo then solo(name, mine) else name
	if as then
		Sfx.play(as, o)
	end
end
local function hear(name: string, pos: Vector3, mine: boolean, o: Sfx.PlayOpts, crash: boolean?)
	if Fx.Solo then
		o.at = pos
		cue(name, mine, o)
		return
	end
	local now = os.clock()
	if not mine then
		if crash then
			if now < nextCrash then
				return
			end
			nextCrash = now + 0.5
		else
			local d = (eye() - pos).Magnitude
			if d > 170 or now < nextBusy then
				return
			end
			-- Steps are the commonest and say the least: they only fill a quiet moment, close by.
			if name == "stomp" and (d > 70 or now < nextBusy + 0.6) then
				return
			end
			nextBusy = now + (if d < 80 then 0.6 else 1.1)
		end
	end
	o.at = pos
	Sfx.play(name, o)
end
-- Close enough to rattle your own plates.
local function near(pos: Vector3, reach: number): boolean
	local r = if myId then Rig.get(myId) else nil
	return r ~= nil and (r.pos - pos).Magnitude < reach
end

local moveParts: { BasePart } = {}
local moveTo: { CFrame } = {}
local function stepBits(dt: number)
	table.clear(moveParts)
	table.clear(moveTo)
	local lens = eye()
	-- Out of the cockpit your own guns flash an arm's length away.
	local room = if Motion.level then 0.13 else 0.42
	local i = 1
	while i <= #live do
		local b = live[i]
		if b.delay > 0 then
			b.delay -= dt
			i += 1
			continue
		end
		b.age += dt
		local t = b.age / b.life
		if t >= 1 then
			b.part.CFrame = FAR
			local list = pool[b.kind]
			if list == nil then
				list = {}
				pool[b.kind] = list
			end
			table.insert(list, b.part)
			live[i] = live[#live]
			live[#live] = nil
			continue
		end
		b.vel = b.vel * math.exp(-b.drag * dt) + V(0, -b.grav * dt, 0)
		b.pos += b.vel * dt
		if b.bounce and b.pos.Y < 0.3 and b.vel.Y < 0 then
			b.pos = V(b.pos.X, 0.3, b.pos.Z)
			b.vel = V(b.vel.X * 0.55, -b.vel.Y * 0.35, b.vel.Z * 0.55)
			b.spin *= 0.5
		end
		local s = b.spin * dt
		b.rot *= CFrame.Angles(s.X, s.Y, s.Z)
		local e = 1 - (1 - t) ^ b.ease
		local size = b.size0:Lerp(b.size1, e)
		-- Shapes shrink away instead of turning see-through; it keeps them solid and cheap.
		if t > b.fade then
			size *= math.max(0.02, 1 - (t - b.fade) / (1 - b.fade))
		end
		-- Solid bursts right in front of the lens would wall off the view, so they stay small up close.
		local wide = math.max(size.X, size.Y, size.Z)
		local most = (b.pos - lens).Magnitude * room
		if wide > most then
			size *= math.max(most, 0.05) / wide
		end
		b.part.Size = size
		b.part.Color = b.c0:Lerp(b.c1, math.min(1, t * 1.6))
		table.insert(moveParts, b.part)
		table.insert(moveTo, CFrame.new(b.pos) * b.rot)
		i += 1
	end
	if #moveParts > 0 then
		workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

-- ---------------------------------------------------------------- beams
type Shot = { beam: Beam, a: Attachment, b: Attachment, w0: number, w1: number, age: number, life: number }
local shots: { Shot } = {}
local spare: { Shot } = {}
local hub: Part? = nil

local function streak(
	from: Vector3,
	to: Vector3,
	color: Color3,
	width: number,
	life: number,
	widthTo: number?,
	clear: number?
)
	local base = hub
	if base == nil then
		return
	end
	local s = table.remove(spare)
	if s == nil then
		local a, b = Instance.new("Attachment"), Instance.new("Attachment")
		a.Parent = base
		b.Parent = base
		local beam = Instance.new("Beam")
		beam.FaceCamera = true
		beam.LightEmission = 0.9
		beam.LightInfluence = 0
		beam.Brightness = 2.2
		beam.Segments = 1
		beam.Attachment0 = a
		beam.Attachment1 = b
		beam.Parent = base
		s = { beam = beam, a = a, b = b, w0 = 0, w1 = 0, age = 0, life = 1 }
	end
	local x = s :: Shot
	x.a.WorldPosition = from
	x.b.WorldPosition = to
	x.beam.Color = ColorSequence.new(color:Lerp(Color3.new(1, 1, 1), 0.35), color)
	x.beam.Width0 = width
	x.beam.Width1 = width
	x.beam.Transparency = NumberSequence.new(clear or 0.05)
	x.beam.Enabled = true
	x.w0 = width
	x.w1 = widthTo or 0
	x.age = 0
	x.life = life
	table.insert(shots, x)
end

local function stepShots(dt: number)
	local lens = eye()
	local i = 1
	while i <= #shots do
		local s = shots[i]
		s.age += dt
		local t = s.age / s.life
		if t >= 1 then
			s.beam.Enabled = false
			table.insert(spare, s)
			shots[i] = shots[#shots]
			shots[#shots] = nil
		else
			local w = s.w0 + (s.w1 - s.w0) * t
			s.beam.Width0 = w * 0.7
			s.beam.Width1 = w
			if Motion.level then
				-- Seen from the cockpit a beam starts right beside the lens: keep it thin there.
				s.beam.Width0 = math.min(w * 0.7, (s.a.WorldPosition - lens).Magnitude * 0.03)
				s.beam.Width1 = math.min(w, (s.b.WorldPosition - lens).Magnitude * 0.05)
			end
			i += 1
		end
	end
end

-- ---------------------------------------------------------------- light and sparks
local lamps: { { part: Part, light: PointLight, sparks: ParticleEmitter, left: number, power: number } } = {}
local nextLamp = 1
local function glow(pos: Vector3, color: Color3, power: number, range: number, sparks: number?)
	local l = lamps[nextLamp]
	if l == nil then
		return
	end
	nextLamp = nextLamp % #lamps + 1
	l.part.CFrame = CFrame.new(pos)
	l.light.Color = color
	-- Lamps tint what they touch; anything brighter bleaches the paint off a machine.
	local b = math.min(power * 0.22, 1.7)
	l.light.Range = range
	l.light.Brightness = b
	l.power = b
	l.left = 0.16
	if sparks and sparks > 0 then
		l.sparks:Emit(sparks)
	end
end

-- ---------------------------------------------------------------- words in the air
type WordSlot = {
	gui: BillboardGui,
	label: TextLabel,
	scale: UIScale,
	stroke: UIStroke,
	part: Part,
	age: number,
	life: number,
	pos: Vector3,
	big: boolean,
}
local words: { WordSlot } = {}
local nextWord = 1
local function say(pos: Vector3, text: string, color: Color3, big: boolean)
	local w = words[nextWord]
	if w == nil then
		return
	end
	nextWord = nextWord % #words + 1
	w.pos = pos + around(if big then 0.4 else 1.4)
	w.part.CFrame = CFrame.new(w.pos)
	w.label.Text = text
	w.label.TextColor3 = color
	w.label.TextSize = if big then 40 else 24
	w.label.Rotation = math.random(-7, 7)
	w.big = big
	w.age = 0
	w.life = if big then 0.95 else 0.6
	w.gui.Enabled = true
end
local function stepWords(dt: number)
	for _, w in words do
		if w.gui.Enabled then
			w.age += dt
			local t = w.age / w.life
			if t >= 1 then
				w.gui.Enabled = false
			else
				local up = (1 - (1 - t) ^ 3) * (if w.big then 5 else 3)
				w.part.CFrame = CFrame.new(w.pos + V(0, up, 0))
				w.scale.Scale = if t < 0.12
					then 0.4 + t / 0.12 * 0.95
					elseif t < 0.22 then 1.35 - (t - 0.12) / 0.1 * 0.35
					else 1
				local alpha = math.max(0, (t - 0.7) / 0.3)
				w.label.TextTransparency = alpha
				w.stroke.Transparency = alpha
			end
		end
	end
end

-- ---------------------------------------------------------------- compound effects
local FIRE = rgb(255, 176, 60)
local EMBER = rgb(255, 92, 30)
local SOOT = rgb(150, 146, 150)
local DUST = rgb(226, 214, 174)

-- Soft smoke that hugs the ground and thins out at once. A few sources take turns.
local mists: { ParticleEmitter } = {}
local turn = 0
local function dust(pos: Vector3, n: number, power: number, size: number)
	turn = turn % 8 + 1
	local e = mists[turn]
	if not e then
		local p = Instance.new("Part")
		p.Name = "Dust"
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = V(1, 0.2, 1)
		p.Parent = workspace
		e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Rate = 0
		e.Drag = 4
		e.Lifetime = NumberRange.new(0.35, 0.7)
		e.SpreadAngle = Vector2.new(180, 8)
		e.EmissionDirection = Enum.NormalId.Front
		e.Color = ColorSequence.new(DUST)
		e.LightInfluence = 1
		e.Transparency = NumberSequence.new(0.55, 1)
		e.Parent = p
		mists[turn] = e
	end
	(e.Parent :: Part).Position = pos + V(0, size * 0.3, 0)
	e.Speed = NumberRange.new(power * 0.6, power * 1.3)
	e.Size = NumberSequence.new(size * 0.7, size * 1.5)
	e:Emit(math.ceil(n * 1.6))
end

local function shards(pos: Vector3, n: number, color: Color3, power: number, size: number)
	for _ = 1, n do
		bit("shard", pos + around(0.6), {
			vel = around(power) + V(0, power * 0.8, 0),
			grav = 92,
			size = size * (0.5 + math.random() * 0.9),
			c0 = color,
			c1 = color:Lerp(SOOT, 0.35),
			life = 0.9 + math.random() * 0.6,
			fade = 0.75,
			bounce = true,
		})
	end
end

local function impact(pos: Vector3, color: Color3, force: number)
	glow(pos, color, 5 * force, 16 * force, math.floor(7 * force))
	bit("star", pos, {
		size = 2.2 * force,
		to = 3.4 * force,
		c0 = Color3.new(1, 1, 1):Lerp(color, 0.4),
		c1 = color,
		life = 0.12,
		fade = 0.3,
	})
	bit("puff", pos + around(0.3), {
		vel = V(0, 4, 0),
		drag = 2,
		size = 0.7 * force,
		to = 1.7 * force,
		c0 = FIRE,
		c1 = SOOT,
		life = 0.38,
		fade = 0.3,
	})
end

local function blast(pos: Vector3, radius: number, silent: boolean?, mine: boolean?)
	if Fx.Solo then
		radius = math.min(radius, 9)
		-- A shell that lands on you must not hide you.
		local me = Rig.get(myId)
		if me and (me.pos - pos).Magnitude < 9 * me.k then
			radius = math.min(radius, 4.5 * me.k)
		end
	end
	local k = math.clamp(radius / 10, 0.6, 3)
	glow(pos, FIRE, 14, radius * 4, 24)
	bit(
		"star",
		pos,
		{ size = radius * 0.9, to = radius * 1.8, c0 = Color3.new(1, 1, 0.9), c1 = FIRE, life = 0.16, fade = 0.4 }
	)
	bit("ring", V(pos.X, math.max(0.5, pos.Y - 1), pos.Z), {
		size = radius * 0.6,
		to = radius * 3,
		c0 = rgb(255, 226, 170),
		c1 = EMBER,
		life = 0.36,
		fade = 0.5,
		rot = CFrame.identity,
		still = true,
	})
	for _ = 1, math.floor(7 * k) do
		local d = around(1)
		bit("puff", pos + d * radius * 0.2, {
			vel = d * radius * 2.4 + V(0, radius * 0.7, 0),
			drag = 4,
			size = radius * 0.24,
			to = radius * (0.45 + math.random() * 0.3),
			c0 = if math.random() < 0.5 then rgb(255, 222, 120) else FIRE,
			c1 = if math.random() < 0.4 then EMBER else SOOT,
			life = 0.5 + math.random() * 0.4,
			fade = 0.3,
		})
	end
	-- With one foe in view the smoke of a big shell would hide him.
	for _ = 1, if Fx.Solo then 0 else math.floor(3 * k) do
		bit("puff", pos + around(radius * 0.2), {
			vel = V(math.random() - 0.5, 1.2, math.random() - 0.5) * 9,
			drag = 0.8,
			size = radius * 0.3,
			to = radius * 0.62,
			c0 = SOOT,
			c1 = rgb(172, 130, 128),
			life = 1.3 + math.random() * 0.6,
			fade = 0.4,
			delay = 0.08,
		})
	end
	if not silent then
		cue("explosion", mine == true, { at = pos, range = 420, power = math.clamp(k / 4, 0.3, 1) })
	end
	local d = (eye() - pos).Magnitude
	if d < 170 then
		CameraDrive.shake((1 - d / 170) * math.min(1, 0.28 * k + 0.2))
	end
	Fx.Heat = math.min(1, Fx.Heat + 0.12)
end

local function camDistToSegment(from: Vector3, to: Vector3): number
	local cam = workspace.CurrentCamera
	if not cam then
		return 60
	end
	local lens, path = cam.CFrame.Position, to - from
	local along = math.clamp((lens - from):Dot(path) / math.max(1, path:Dot(path)), 0, 1)
	return (from + path * along - lens).Magnitude
end

local function zap(from: Vector3, to: Vector3, mine: boolean)
	local gap = camDistToSegment(from, to)
	local width, life, clear = Clear.tracerStyle(0.85, 0.16, mine, gap)
	local last = from
	local n = 5
	for i = 1, n do
		local p = from:Lerp(to, i / n)
		if i < n then
			p += around(1.7)
		end
		streak(last, p, rgb(176, 120, 255), width, life, nil, clear)
		last = p
	end
	impact(to, rgb(170, 120, 255), 0.8)
	cue("arc", mine, { at = from, range = 260 })
end

local LOOKS: { [string]: { color: Color3, width: number, life: number, sound: string, force: number } } = {
	blaster = { color = rgb(255, 196, 70), width = 0.9, life = 0.1, sound = "blaster", force = 0.55 },
	rail = { color = rgb(110, 226, 255), width = 1.7, life = 0.34, sound = "rail", force = 1.3 },
	boss_cannon = { color = rgb(255, 110, 50), width = 3, life = 0.3, sound = "cannon", force = 1.5 },
}

local function own(id: any): boolean
	local r = Rig.get(id)
	return r ~= nil and r.side == "own"
end

local whirred = 0
local DRAWN: { [string]: string } = { twin = "twin", railKing = "cannon" }
local function tracer(item: { any })
	local origin, hit = item[2] :: Vector3, item[3] :: Vector3
	local id, key, weapon = item[6], item[7], item[8]
	local look = LOOKS[if type(weapon) == "string" then weapon else "blaster"] or LOOKS.blaster
	local from = origin
	if type(id) == "number" and type(key) == "number" then
		from = Rig.muzzle(id, key, 0.42) or origin
		Rig.fired(id, key, hit, look.force)
		if Fx.OnShot then
			Fx.OnShot(id, if type(weapon) == "string" then weapon else "blaster")
		end
	end
	local mine = own(id)
	local color = look.color
	local r = Rig.get(id)
	if r and r.side == "foe" and weapon ~= "rail" then
		color = rgb(255, 96, 60)
	end
	local gap = camDistToSegment(from, hit)
	local width, life, clear = Clear.tracerStyle(look.width, look.life, mine, gap)
	streak(from, hit, color, width, life, nil, clear)
	local dir = (hit - from)
	if dir.Magnitude > 1 then
		dir = dir.Unit
		local flash = 0.8 + look.force
		bit(
			"star",
			from + dir * 0.6,
			{ size = flash * 1.3, to = flash * 2, c0 = rgb(255, 244, 210), c1 = color, life = 0.08, fade = 0.4 }
		)
		glow(from, color, 5, 14)
		if (weapon == "rail" or weapon == "boss_cannon") and Clear.allowTracerSmoke(mine, gap) then
			local len = (hit - from).Magnitude
			for i = 1, math.min(10, math.floor(len / 9)) do
				bit("puff", from + dir * (i * 9), {
					vel = around(2.5),
					size = 0.8,
					to = 1.6,
					c0 = color,
					c1 = rgb(196, 206, 232),
					life = 0.5 + i * 0.02,
					fade = 0.25,
				})
			end
			if mine then
				CameraDrive.nudge(-dir * 1.3)
			end
		end
	end
	impact(hit, color, if weapon == "rail" then 1.4 else 0.75)
	local gun = if type(id) == "number" and type(key) == "number" then Rig.gun(id, key) else nil
	hear(DRAWN[gun or ""] or look.sound, from, mine, {
		range = 380,
		vol = if mine then 1 else 0.6,
		pitch = 0.92 + math.random() * 0.16,
	})
	if mine then
		CameraDrive.shake(0.05 * look.force)
	end
	Fx.Heat = math.min(1, Fx.Heat + 0.03)
end

type Mortar = {
	shell: BasePart,
	from: Vector3,
	target: Vector3,
	peak: number,
	flight: number,
	start: number,
	puffAt: number,
	last: Vector3,
}
local mortars: { Mortar } = {}

local function lob(item: { any })
	local origin, target = item[2] :: Vector3, item[3] :: Vector3
	local flight = math.max(0.2, if type(item[4]) == "number" then item[4] else 0.8)
	local from = origin
	if type(item[5]) == "number" and type(item[6]) == "number" then
		from = Rig.muzzle(item[5], item[6], 0.42) or origin
		Rig.fired(item[5], item[6], from + (target - from) * 0.3 + V(0, 26, 0), 1.2)
		if Fx.OnShot then
			Fx.OnShot(item[5], "mortar")
		end
	end
	if not (Fx.Solo and own(item[5])) then
		cue("mortar", false, { at = from, range = 340 })
	end
	bit("star", from, { size = 2.6, to = 4, c0 = rgb(255, 244, 210), c1 = FIRE, life = 0.1, fade = 0.4 })
	dust(from, 4, 6, 1.6)
	-- where it will land
	bit("ring", V(target.X, 0.5, target.Z), {
		size = 14,
		to = 3,
		c0 = rgb(255, 170, 40),
		c1 = rgb(255, 60, 30),
		life = flight,
		fade = 0.95,
		rot = CFrame.identity,
		still = true,
		ease = 1,
	})
	local shell = take("slug")
	if shell == nil then
		return
	end
	shell.Color = rgb(255, 190, 80)
	local peak = math.clamp((target - from).Magnitude * 0.28, 12, 48)
	table.insert(mortars, {
		shell = shell,
		from = from,
		target = target,
		peak = peak,
		flight = flight,
		start = os.clock(),
		puffAt = 0,
		last = from,
	})
end

local SHELL = V(1.3, 1.3, 2.6)
local function stepMortars(now: number)
	local i = 1
	local lens = eye()
	while i <= #mortars do
		local m = mortars[i]
		local t = math.clamp((now - m.start) / m.flight, 0, 1)
		local p = m.from:Lerp(m.target, t) + V(0, 4 * m.peak * t * (1 - t), 0)
		if (p - m.last).Magnitude > 0.01 then
			m.shell.CFrame = CFrame.lookAt(p, p + (p - m.last))
		end
		m.last = p
		-- A shell that is meant for you comes in right past your eyes: from the seat it would fill the window.
		m.shell.Size = SHELL * math.clamp((p - lens).Magnitude / 18, 0.05, 1)
		if now > m.puffAt then
			m.puffAt = now + 0.045
			bit("puff", p, { vel = around(1), size = 1.3, to = 0.6, c0 = FIRE, c1 = SOOT, life = 0.45, fade = 0.3 })
		end
		if t >= 1 then
			m.shell.CFrame = FAR
			local list = pool.slug or {}
			pool.slug = list
			table.insert(list, m.shell)
			mortars[i] = mortars[#mortars]
			mortars[#mortars] = nil
		else
			i += 1
		end
	end
end

-- ---------------------------------------------------------------- danger marks on the ground
local markImage: Content? = nil
type Telegraph = { part: Part, d1: Decal, d2: Decal, start: number, dur: number }
local telegraphs: { Telegraph } = {}
local telegraphPool: { { part: Part, d1: Decal, d2: Decal } } = {}

local function acquireTelegraph(): { part: Part, d1: Decal, d2: Decal }
	local slot = table.remove(telegraphPool)
	if slot then
		if markImage then
			(slot.d1 :: any).ColorMapContent = markImage;
			(slot.d2 :: any).ColorMapContent = markImage
		end
		return slot
	end
	local p = Scene.anchor(FAR, folder, V(1, 0.1, 1))
	local d1 = Instance.new("Decal")
	d1.Face = Enum.NormalId.Top
	d1.Color3 = rgb(255, 70, 30)
	d1.Transparency = 0.25
	local d2 = Instance.new("Decal")
	d2.Face = Enum.NormalId.Top
	d2.Color3 = rgb(255, 210, 60)
	d2.Transparency = 1
	if markImage then
		(d1 :: any).ColorMapContent = markImage;
		(d2 :: any).ColorMapContent = markImage
	end
	d1.Parent = p
	d2.Parent = p
	return { part = p, d1 = d1, d2 = d2 }
end

local function telegraph(kind: string, a: Vector3, b: any, windup: number)
	local dur = math.max(0.4, windup)
	local slot = acquireTelegraph()
	local p = slot.part
	local size = V(1, 0.1, 1)
	if kind == "ring" and type(b) == "number" then
		size = V(b * 2, 0.1, b * 2)
		p.CFrame = CFrame.new(a.X, 0.35, a.Z)
	elseif typeof(b) == "Vector3" then
		local flat = V(b.X, 0.35, b.Z)
		local start = V(a.X, 0.35, a.Z)
		size = V(9, 0.1, math.max(4, (flat - start).Magnitude))
		p.CFrame = CFrame.lookAt(start:Lerp(flat, 0.5), flat)
	else
		p.CFrame = CFrame.new(a.X, 0.35, a.Z)
	end
	p.Size = size
	slot.d1.Transparency = 0.45
	slot.d2.Transparency = 1
	Sfx.play("alarm", { at = a, range = 300 })
	table.insert(telegraphs, { part = p, d1 = slot.d1, d2 = slot.d2, start = os.clock(), dur = dur })
end

local function stepTelegraphs(now: number)
	local i = 1
	while i <= #telegraphs do
		local g = telegraphs[i]
		local t = (now - g.start) / g.dur
		if t >= 1 then
			g.part.CFrame = FAR
			g.d1.Transparency = 1
			g.d2.Transparency = 1
			if #telegraphPool < 8 then
				table.insert(telegraphPool, { part = g.part, d1 = g.d1, d2 = g.d2 })
			else
				g.part:Destroy()
			end
			telegraphs[i] = telegraphs[#telegraphs]
			telegraphs[#telegraphs] = nil
		else
			local pulse = math.abs(math.sin(t * t * 26))
			g.d1.Transparency = 0.45 - t * 0.35
			g.d2.Transparency = 1 - pulse * t * 0.8
			i += 1
		end
	end
end

-- Where he is about to run: a red strip that shoots out from his feet, with arrows marching along it.
type Path = {
	strip: BasePart,
	arrows: { BasePart },
	from: CFrame,
	long: number,
	wide: number,
	start: number,
	dur: number,
	flash: Highlight?, -- on him, until he runs
	warn: number,
}
local paths: { Path } = {}
local STEP = 1.1 -- arrows are this many widths apart
local function path(a: Vector3, b: Vector3, warn: number, wide: number, who: Model?)
	local from = V(a.X, 0.4, a.Z)
	local to = V(b.X, 0.4, b.Z)
	local long = math.max(4, (to - from).Magnitude)
	local function piece(color: Color3, clear: number): BasePart
		local p = Scene.anchor(FAR, folder, Vector3.one)
		p.Material = Enum.Material.Neon
		p.Color = color
		p.Transparency = clear
		p.CastShadow = false
		return p
	end
	local arrows = {}
	for _ = 1, math.min(10, math.ceil(long / (wide * STEP))) * 2 do
		table.insert(arrows, piece(rgb(255, 236, 210), 0.1))
	end
	local flash: Highlight? = nil
	if who then
		local h = Instance.new("Highlight")
		h.FillColor = rgb(255, 60, 36)
		h.OutlineColor = rgb(255, 236, 210)
		h.DepthMode = Enum.HighlightDepthMode.Occluded
		h.Adornee = who
		h.Parent = folder
		flash = h
	end
	table.insert(paths, {
		strip = piece(rgb(236, 44, 34), 0.35),
		arrows = arrows,
		from = CFrame.lookAt(from, to),
		long = long,
		wide = wide,
		start = os.clock(),
		dur = warn + 0.75,
		flash = flash,
		warn = warn,
	})
	Sfx.play("alarm", { at = a, range = 300 })
end
local function stepPaths(now: number)
	for i = #paths, 1, -1 do
		local g = paths[i]
		local age = now - g.start
		local h = g.flash
		if h then
			h.FillTransparency = 0.65 - 0.35 * math.cos(age * 22)
			if age > g.warn then
				h:Destroy()
				g.flash = nil
			end
		end
		if age > g.dur then
			g.strip:Destroy()
			for _, p in g.arrows do
				p:Destroy()
			end
			table.remove(paths, i)
			continue
		end
		local out = g.long * math.min(1, age / 0.3)
		local thin = math.clamp((g.dur - age) / 0.2, 0, 1)
		g.strip.Size = V(g.wide * thin, 0.12, out)
		g.strip.CFrame = g.from * CFrame.new(0, 0, -out / 2)
		local gap, arm = g.wide * STEP, g.wide * 0.42
		for n, p in g.arrows do
			local side = if n % 2 == 0 then 1 else -1
			local along = (((n + 1) // 2 - 1) * gap + age * g.wide * 2.2) % g.long
			if along > out - arm or along < arm or thin < 1 then
				p.CFrame = FAR
			else
				p.Size = V(g.wide * 0.13, 0.14, arm)
				p.CFrame = g.from
					* CFrame.new(side * arm * 0.33, 0.04, -along)
					* CFrame.Angles(0, side * math.rad(45), 0)
			end
		end
	end
end

-- ---------------------------------------------------------------- events
local TINTS: { [string]: Color3 } = { foe = rgb(226, 48, 40), ally = rgb(44, 104, 224) }

local function isV(v: any): boolean
	return typeof(v) == "Vector3"
end

local handlers: { [string]: (item: { any }) -> () } = {}
function handlers.tr(i)
	if isV(i[2]) and isV(i[3]) then
		tracer(i)
	end
end
function handlers.lob(i)
	if isV(i[2]) and isV(i[3]) then
		lob(i)
	end
end
function handlers.zap(i)
	if isV(i[2]) and isV(i[3]) then
		local from = i[2] :: Vector3
		if type(i[4]) == "number" and type(i[5]) == "number" then
			from = Rig.muzzle(i[4], i[5], 0.4) or from
			Rig.fired(i[4], i[5], i[3], 0.3)
			if Fx.OnShot then
				Fx.OnShot(i[4], "arc")
			end
		end
		zap(from, i[3] :: Vector3, own(i[4]))
	end
end
function handlers.boom(i)
	if isV(i[2]) then
		blast(i[2] :: Vector3, if type(i[3]) == "number" then i[3] else 10, false, own(i[4]))
	end
end
function handlers.pop(i)
	if isV(i[2]) then
		local cell = if type(i[4]) == "number" then i[4] else 2
		local color = if typeof(i[3]) == "Color3" then i[3] :: Color3 else Art.Yellow
		shards(i[2] :: Vector3, if cell > 3 then 7 else 4, color, 16, cell * 0.55)
		impact(i[2] :: Vector3, FIRE, 1)
		hear("break", i[2] :: Vector3, false, { range = 220 })
	end
end
function handlers.spark(i)
	if isV(i[2]) then
		glow(i[2] :: Vector3, FIRE, 3, 10, 6)
	end
end
-- A torn limb is heard twice: the shear up on the mech, then the part hitting the dirt where it really lands.
local function landing(from: Vector3)
	task.wait(0.15)
	local debris = workspace:FindFirstChild("Debris")
	local best: BasePart? = nil
	local gap = 26
	for _, c in if debris then debris:GetChildren() else {} do
		local p = if c:IsA("Model") and c:GetAttribute("Limb") then c.PrimaryPart else nil
		if p and (p.Position - from).Magnitude < gap and not c:GetAttribute("Heard") then
			best, gap = p, (p.Position - from).Magnitude
		end
	end
	if best == nil then
		return
	end
	local part = best :: BasePart
	if part.Parent then
		part.Parent:SetAttribute("Heard", true)
	end
	local fall = 0
	for _ = 1, 40 do
		task.wait(0.05)
		if part.Parent == nil or part.Parent:GetAttribute("HeldBy") then
			return
		end
		local v = part.AssemblyLinearVelocity.Y
		if fall < -8 and v > fall * 0.4 then
			dust(part.Position - V(0, 1.5, 0), 6, 10, 2.4)
			hear("land", part.Position, near(part.Position, 30), { range = 260 })
			return
		end
		fall = math.min(fall, v)
	end
end
function handlers.shed(i)
	if isV(i[2]) and type(i[3]) == "number" and i[3] >= 2 then
		local pos = i[2] :: Vector3
		local rig = if type(i[4]) == "number" then Rig.get(i[4]) else nil
		local tint = if rig then rig.scheme.main else TINTS.foe
		glow(pos, rgb(255, 210, 120), 16, 44, 34)
		bit("star", pos, { size = 4, to = 8, c0 = Color3.new(1, 1, 1), c1 = FIRE, life = 0.16, fade = 0.35 })
		bit(
			"ring",
			pos,
			{ size = 3, to = 15, c0 = rgb(255, 240, 200), c1 = FIRE, life = 0.3, fade = 0.4, still = true }
		)
		shards(pos, 9, tint, 26, 1.1)
		dust(pos, 5, 8, 2)
		if not Fx.Solo then
			hear("shear", pos, own(i[4]), { range = 380 }, true)
		end
		task.spawn(landing, pos)
		if rig then
			Rig.hurt(rig.id, 1)
		end
		local d = (eye() - pos).Magnitude
		if d < 140 then
			CameraDrive.shake(0.35 * (1 - d / 140))
		end
		Fx.Heat = math.min(1, Fx.Heat + 0.2)
	end
end
function handlers.crush(i)
	if isV(i[2]) then
		local pos = i[2] :: Vector3
		local rubber = i[3] == "Tyres"
		shards(pos, 10, if rubber then SOOT else rgb(214, 206, 200), 20, 0.9)
		dust(pos - V(0, 2, 0), 9, 11, 3.2)
		if not rubber then
			glow(pos, FIRE, 5, 14, 8)
		end
		hear("break", pos, near(pos, 14), { range = 240 })
		local d = (eye() - pos).Magnitude
		if d < 60 then
			CameraDrive.shake(0.3 * (1 - d / 60))
		end
	end
end
function handlers.dash(i)
	if isV(i[2]) then
		local pos = i[2] :: Vector3
		dust(V(pos.X, math.max(0.5, pos.Y - 7), pos.Z), 9, 22, 3.4)
		for k = 1, 5 do
			bit("puff", pos + around(1), {
				vel = around(6),
				drag = 3,
				size = 1.6,
				to = 2.6,
				c0 = rgb(150, 236, 255),
				c1 = rgb(220, 224, 240),
				life = 0.3 + k * 0.05,
				fade = 0.3,
			})
		end
		glow(pos, rgb(120, 230, 255), 8, 24)
		hear("dash", pos, own(i[3]), { range = 260 })
		if own(i[3]) then
			Motion.kickFov(9)
			CameraDrive.shake(0.12)
		end
	end
end
function handlers.magnet(i)
	if type(i[2]) == "number" and isV(i[3]) then
		local rig = Rig.get(i[2])
		local pos = i[3] :: Vector3
		hear("magnet", pos, own(i[2]) or (myId ~= nil and i[4] == myId), { range = 260 })
		if rig then
			for k = 0, 5 do
				task.delay(k * 0.05, function()
					local h = rig.hand.Position
					streak(h, pos:Lerp(h, k / 6) + around(1), rgb(255, 70, 60), 0.9, 0.12)
					streak(h, pos:Lerp(h, k / 6) + around(1), rgb(110, 230, 255), 0.6, 0.1)
				end)
			end
			task.delay(0.34, function()
				local h = rig.hand.Position
				impact(h, rgb(255, 210, 120), 1.6)
				if rig.side == "own" then
					CameraDrive.shake(0.3)
					Motion.kickFov(5)
				end
			end)
			local mine = i[4] == myId and myId ~= nil
			if Fx.OnClub then
				if rig.side == "own" then
					Fx.OnClub(if mine then "back" else "grab", pos, rig)
				elseif mine and rig.side == "foe" then
					Fx.OnClub("robbed", pos, rig)
				end
			end
		end
	end
end
function handlers.clubhit(i)
	if isV(i[2]) then
		local pos = i[2] :: Vector3
		blast(pos, 7, true)
		shards(pos, 10, rgb(210, 210, 220), 32, 1.2)
		bit("ring", pos, {
			size = 4,
			to = 30,
			c0 = Color3.new(1, 1, 1),
			c1 = Art.Yellow,
			life = 0.34,
			fade = 0.5,
			rot = CFrame.lookAt(pos, eye()).Rotation * CFrame.Angles(math.pi / 2, 0, 0),
			still = true,
		})
		hear("clubhit", pos, own(i[3]) or own(i[4]), { range = 400 }, true)
		if own(i[3]) then
			CameraDrive.shake(0.9)
			Motion.kickFov(-8)
			if Fx.OnClub then
				Fx.OnClub("hit", pos)
			end
		elseif own(i[4]) then
			CameraDrive.shake(1)
			Motion.kickFov(-6)
			if Fx.OnClub then
				Fx.OnClub(if i[5] == myId then "selfhit" else "clubbed", pos)
			end
		end
	end
end
function handlers.clubwarn(i)
	local rig = if type(i[2]) == "number" then Rig.get(i[2]) else nil
	if rig then
		for k = 0, 4 do
			task.delay(k * 0.09, function()
				glow(rig.hand.Position, rgb(255, 80, 50), 9, 22)
			end)
		end
		bit("ring", rig.hand.Position, {
			size = 16,
			to = 3,
			c0 = Art.Yellow,
			c1 = Art.Red,
			life = 0.45,
			fade = 0.8,
			rot = CFrame.lookAt(rig.pos, eye()).Rotation * CFrame.Angles(math.pi / 2, 0, 0),
			still = true,
		})
		-- A wind-up only matters to whoever stands under it.
		if near(rig.pos, 50) then
			Sfx.play("servo", { at = rig.pos, range = 160 })
		end
	end
end
function handlers.clubthrow(i)
	if isV(i[3]) then
		local pos = i[3] :: Vector3
		dust(pos, 4, 5, 1.8)
		hear("dash", pos, own(i[2]), { range = 260 })
		if own(i[2]) then
			CameraDrive.shake(0.35)
			Motion.kickFov(7)
			if Fx.OnClub then
				Fx.OnClub("throw", pos)
			end
		end
	end
end
-- A rival winds up to throw a torn arm. The ring closes on the fist and shuts as the arm leaves it.
function handlers.throwwarn(i)
	local rig = if type(i[2]) == "number" then Rig.get(i[2]) else nil
	if rig == nil then
		return
	end
	local mine = own(i[3])
	local len = if type(i[4]) == "number" then i[4] else 0.8
	for k = 0, 5 do
		task.delay(k * len / 6, function()
			glow(rig.hand.Position, rgb(255, 60, 40), if mine then 14 else 8, 26)
		end)
	end
	if mine then
		for k = 0, 1 do
			bit("ring", rig.hand.Position, {
				size = 34 + k * 12,
				to = 4,
				c0 = Art.Yellow,
				c1 = Art.Red,
				life = len,
				fade = 0.9,
				rot = CFrame.lookAt(rig.pos, eye()).Rotation * CFrame.Angles(math.pi / 2, 0, 0),
				still = true,
			})
		end
		Sfx.play("servo", { at = rig.pos, range = 400 })
		if Fx.OnClub then
			Fx.OnClub("incoming", rig.pos, rig)
		end
	end
end
-- The magnet snatches a flying arm out of the air.
function handlers.clubcatch(i)
	if not isV(i[3]) then
		return
	end
	local pos = i[3] :: Vector3
	local mine = own(i[2])
	impact(pos, rgb(120, 235, 255), if mine then 3 else 1.6)
	for k = 0, 1 do
		bit("ring", pos, {
			size = 26 + k * 10,
			to = 3,
			c0 = Color3.new(1, 1, 1),
			c1 = Art.Cyan,
			life = 0.24 + k * 0.1,
			fade = 0.6,
			rot = CFrame.lookAt(pos, eye()).Rotation * CFrame.Angles(math.pi / 2, 0, 0),
			still = true,
		})
	end
	hear("magnet", pos, mine, { range = 300 })
	if mine then
		CameraDrive.shake(0.7)
		Motion.kickFov(-10)
		Sfx.play("clubhit", { at = pos, range = 300 })
		if Fx.OnClub then
			Fx.OnClub("catch", pos)
		end
	end
end
function handlers.throwhit(i)
	if isV(i[2]) then
		local pos = i[2] :: Vector3
		blast(pos, 11, true)
		shards(pos, 18, rgb(210, 210, 220), 44, 1.5)
		impact(pos, rgb(255, 214, 120), 3)
		for k = 0, 1 do
			bit("ring", pos, {
				size = 5,
				to = 38 + k * 16,
				c0 = Color3.new(1, 1, 1),
				c1 = if k == 0 then Art.Yellow else Art.Red,
				life = 0.36 + k * 0.12,
				fade = 0.5,
				rot = CFrame.lookAt(pos, eye()).Rotation * CFrame.Angles(math.pi / 2, 0, 0),
				still = true,
			})
		end
		hear("clubhit", pos, own(i[3]) or own(i[4]), { range = 500 }, true)
		if own(i[3]) then
			CameraDrive.shake(1)
			Motion.kickFov(-12)
			if Fx.OnClub then
				Fx.OnClub(if i[6] == true then "return" else "bullseye", pos)
			end
		elseif own(i[4]) then
			CameraDrive.shake(1)
			if Fx.OnClub then
				Fx.OnClub(if i[5] == myId then "selfhit" else "hurled", pos)
			end
		end
	end
end
function handlers.clubbreak(i)
	if isV(i[2]) then
		shards(i[2] :: Vector3, 14, rgb(200, 60, 50), 24, 1.2)
		dust(i[2] :: Vector3, 5, 8, 2.4)
		hear("break", i[2] :: Vector3, false, { range = 220 })
	end
end
function handlers.hm(i)
	if isV(i[2]) and type(i[3]) == "number" then
		local broke = i[4] == true
		-- One against one the bar and the falling plates say enough.
		if not Fx.Solo then
			say(i[2] :: Vector3, tostring(math.floor(i[3] + 0.5)), if broke then Art.Yellow else Art.White, false)
		end
		cue("hitmark", true, { at = i[2] :: Vector3, range = 380, power = if broke then 1 else 0.5 })
		if type(i[5]) == "number" then
			Rig.hurt(i[5], if broke then 0.6 else 0.25)
		end
		if Fx.OnHit then
			Fx.OnHit(i[3], broke, i[2] :: Vector3, if type(i[5]) == "number" then i[5] else 0)
		end
	end
end
function handlers.shear(i)
	if isV(i[2]) and type(i[3]) == "number" then
		Motion.kickFov(-5)
		CameraDrive.shake(0.4)
		if Fx.OnShear then
			Fx.OnShear(i[2] :: Vector3, i[3], if type(i[4]) == "number" then i[4] else 0)
		end
	end
end
function handlers.hurt(i)
	local amount = if type(i[3]) == "number" then i[3] else 10
	cue("hurt", true, { power = math.clamp(amount / 40, 0.3, 1) })
	CameraDrive.shake(math.clamp(amount / 90, 0.12, 0.5))
	if Fx.OnHurt then
		Fx.OnHurt(if isV(i[2]) then i[2] :: Vector3 else nil, amount)
	end
	Fx.Heat = math.min(1, Fx.Heat + 0.08)
end
-- He ran past you: stars circle his head until he has his balance back.
function handlers.dizzy(i)
	local rig = if type(i[2]) == "number" then Rig.get(i[2]) else nil
	local time = tonumber(i[3]) or 2
	if rig then
		for n = 0, math.floor(time / 0.09) do
			task.delay(n * 0.09, function()
				if rig.model.Parent == nil then
					return
				end
				for side = 0, 1 do
					local a = n * 0.5 + side * math.pi
					local at = rig.pos + V(math.cos(a) * 3.4, 7.6, math.sin(a) * 3.4) * rig.k
					bit("star", at, {
						size = 1.5 * rig.k,
						to = 0.5 * rig.k,
						c0 = Art.Yellow,
						c1 = Art.White,
						life = 0.5,
						fade = 0.3,
						still = true,
					})
				end
			end)
		end
	end
end
-- He ran into you.
function handlers.ram(i)
	if isV(i[2]) then
		local pos = i[2] :: Vector3
		Sfx.play("clubhit", { at = pos, range = 300 })
		dust(V(pos.X, math.max(0.5, pos.Y - 7), pos.Z), 14, 26, 4)
		CameraDrive.shake(0.8)
	end
end
function handlers.path(i)
	local rig = if type(i[6]) == "number" then Rig.get(i[6]) else nil
	if isV(i[2]) and isV(i[3]) then
		path(i[2] :: Vector3, i[3] :: Vector3, tonumber(i[4]) or 1, tonumber(i[5]) or 9, rig and rig.folder)
	end
end
function handlers.telegraph(i)
	if type(i[2]) == "string" and isV(i[3]) then
		telegraph(i[2], i[3] :: Vector3, i[4], if type(i[5]) == "number" then i[5] else 1.4)
	end
end

function Fx.handleBatch(batch: any)
	if type(batch) ~= "table" then
		return
	end
	for _, item in batch :: { any } do
		if type(item) == "table" then
			local h = handlers[tostring(item[1])]
			if h then
				h(item :: { any })
			end
		end
	end
end

-- A limb is pulled over to a shoulder: cables, a rising pull, and quiet for the slam.
function handlers.boltfly(i)
	local rig = if type(i[2]) == "number" then Rig.get(i[2]) else nil
	if rig and isV(i[3]) then
		local pos = i[3] :: Vector3
		Sfx.play("reel")
		hush(0.9)
		for k = 0, 5 do
			task.delay(k * 0.05, function()
				local h = rig.root.Position + V(0, 3 * rig.k, 0)
				streak(h, pos:Lerp(h, k / 6) + around(1.5), Art.Yellow, 1.1, 0.12)
			end)
		end
	end
end

-- An arm comes off, theirs or yours.
function Fx.tear(mine: boolean)
	Sfx.play("tearoff", { pitch = if mine then 0.8 else 1 })
	hush(0.75)
	Rig.hold(0.07)
	Motion.kickFov(if mine then 7 else -7)
	CameraDrive.shake(0.6)
end

Fx.dust = dust
Fx.shards = shards
Fx.say = say

function Fx.init()
	folder.Parent = workspace
	hub = Scene.anchor(CFrame.identity, folder)
	for _ = 1, 10 do
		local p = Scene.anchor(FAR, folder)
		local light = Instance.new("PointLight")
		light.Brightness = 0
		light.Shadows = false
		light.Parent = p
		local e = Scene.emitter(p, {
			Texture = "rbxasset://textures/particles/sparkles_main.dds",
			Rate = 0,
			Lifetime = NumberRange.new(0.25, 0.6),
			Speed = NumberRange.new(18, 46),
			SpreadAngle = Vector2.new(180, 180),
			Acceleration = V(0, -70, 0),
			Drag = 1.5,
			Size = NumberSequence.new(0.8, 0.05),
			LightEmission = 1,
			LightInfluence = 0,
			Color = ColorSequence.new(rgb(255, 238, 190), rgb(255, 120, 30)),
		})
		table.insert(lamps, { part = p, light = light, sparks = e, left = 0, power = 0 })
	end
	for _ = 1, 14 do
		local p = Scene.anchor(FAR, folder)
		local g = Instance.new("BillboardGui")
		g.AlwaysOnTop = true
		g.MaxDistance = 400
		g.Size = UDim2.fromOffset(260, 70)
		g.Enabled = false
		g.ResetOnSpawn = false
		g.Parent = p
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency = 1
		t.Size = UDim2.fromScale(1, 1)
		t.FontFace = Art.DisplayItalic
		t.Text = ""
		t.Parent = g
		local sc = Instance.new("UIScale")
		sc.Parent = t
		local st = Instance.new("UIStroke")
		st.Thickness = 3
		st.Color = Art.Black
		st.Parent = t
		table.insert(words, {
			gui = g,
			label = t,
			scale = sc,
			stroke = st,
			part = p,
			age = 0,
			life = 1,
			pos = Vector3.zero,
			big = false,
		})
	end
	task.spawn(function()
		buildTemplates()
		-- Hatched danger tile: bold border, diagonal bars, clear middle.
		markImage = Paint.image(128, 128, function(x: number, y: number): (number, number, number, number)
			local u, v = math.abs(x / 128 - 0.5) * 2, math.abs(y / 128 - 0.5) * 2
			local e = math.max(u, v)
			local bars = (x + y) % 26 < 11
			local a = if e > 0.93 then 1 elseif bars then 0.5 * e else 0.08
			return 1, 1, 1, a
		end)
	end)
	local heavy = false
	Rig.OnStomp = function(rig, pos: Vector3, force: number)
		local d = (eye() - pos).Magnitude
		if d > 190 then
			return
		end
		local mine = rig.side == "own"
		local w = Weight.stomp(if rig.boss then 3.2 else rig.k, force, mine)
		dust(pos, w.puffs, w.push, w.size)
		if mine then
			if not CameraDrive.cockpit() then
				CameraDrive.shake(w.shake)
			end
			-- At a run only every second footfall sounds: a walking beat, not a drum roll.
			heavy = not heavy or force < 0.6
			if not heavy then
				return
			end
		end
		hear("stomp", pos, mine or rig.boss, {
			range = 190,
			-- the taller it is, the more there is under the step: first rubble, then the ground itself
			power = if rig.boss then 1 else math.clamp(0.3 + math.min(1, force) * 0.15 + rig.k * 0.26, 0.3, 1),
			vol = w.vol,
			pitch = w.pitch,
		})
	end
	Rig.OnLift = function(rig)
		if rig.side == "own" and not Fx.Solo and os.clock() - whirred > 2.4 then
			whirred = os.clock()
			Sfx.play("servo", { at = rig.pos, range = 110, vol = 0.5 })
		end
	end
	Rig.OnBare = function(pos: Vector3, tint: Color3, size: Vector3)
		shards(pos, 4, tint, 15, size.X * 0.45)
		glow(pos, FIRE, 5, 14, 8)
		hear("break", pos, false, { range = 200 })
	end
	Rig.OnSpark = function(pos: Vector3)
		glow(pos, FIRE, 4, 9, 9)
	end
	Rig.OnLand = function(rig: Rig.Rig)
		local at = rig.pos - V(0, 9.5 * rig.k, 0)
		Sfx.play("dropin", { at = rig.pos, range = 420, pitch = 1.15 - rig.k * 0.14 })
		-- low, light and gone in half a second: you must see who has landed
		dust(at, 16, 28 * rig.k, 3 * rig.k)
		bit("ring", at + V(0, 0.6, 0), {
			size = 8 * rig.k,
			to = 58 * rig.k,
			c0 = rgb(255, 226, 180),
			c1 = DUST,
			life = 0.5,
			fade = 0.4,
			rot = CFrame.identity,
			still = true,
		})
		CameraDrive.shake(math.clamp(0.35 + rig.k * 0.3, 0, 1))
	end
	Rig.OnGrow = function(rig: Rig.Rig, grew: boolean)
		if rig.side ~= "own" then
			return
		end
		if not grew then
			return
		end
		-- The slam: white flash at the socket, a ring over the ground, a beat of stillness.
		local at = Rig.socket(rig, rig.socket)
		Sfx.play("bolton", { pitch = 1.1 - rig.goal * 0.12 })
		hush(0.7)
		Rig.hold(0.1)
		glow(at, rgb(255, 236, 170), 26, 60, 46)
		bit("star", at, {
			size = 3.4 * rig.goal,
			to = 7.5 * rig.goal,
			c0 = Color3.new(1, 1, 1),
			c1 = Art.Yellow,
			life = 0.2,
			fade = 0.35,
		})
		shards(at, 10, Art.Yellow, 24, 0.8)
		local foot = rig.pos - V(0, 9.5 * rig.goal, 0)
		dust(foot, 12, 20 * rig.goal, 3.4 * rig.goal)
		bit("ring", foot + V(0, 0.6, 0), {
			size = 5 * rig.goal,
			to = 34 * rig.goal,
			c0 = Color3.new(1, 1, 1),
			c1 = Art.Yellow,
			life = 0.4,
			fade = 0.4,
			rot = CFrame.identity,
			still = true,
		})
		CameraDrive.shake(0.65)
		Motion.kickFov(-9)
		CameraDrive.lookAtMe(1.5)
	end
	Rig.OnSwing = function(rig)
		Sfx.play("swing", { at = rig.pos, range = 220 })
	end
	local smokeAt = 0
	RunService.RenderStepped:Connect(function(dt: number)
		local now = os.clock()
		dt = math.min(dt, 0.05)
		stepBits(dt)
		stepShots(dt)
		stepWords(dt)
		if #mortars > 0 then
			stepMortars(now)
		end
		if #telegraphs > 0 then
			stepTelegraphs(now)
		end
		if #paths > 0 then
			stepPaths(now)
		end
		if Fx.Heat > 0 then
			Fx.Heat = math.max(0, Fx.Heat - dt * 0.09)
		end
		for _, l in lamps do
			if l.left > 0 then
				l.left -= dt
				l.light.Brightness = math.max(0, l.left / 0.16) * l.power
			end
		end
		-- Hurt machines smoke and spit sparks.
		if now > smokeAt then
			smokeAt = now + 0.13
			local cam = eye()
			for _, rig in Rig.All do
				if rig.side == "own" and not rig.still then
					myId = rig.id
				end
				local hp = (rig.model:GetAttribute("Health") :: number?) or 1
				if rig.model:GetAttribute("Melt") and rig.model.Parent and (rig.pos - cam).Magnitude < 200 then
					glow(rig.pos + around(1.5), FIRE, 6, 18, 9)
					bit("puff", rig.pos + V(0, 3, 0) + around(1.8), {
						vel = V(0, 14, 0) + rig.vel * 0.4,
						drag = 0.7,
						size = 1.2,
						to = 3.4,
						c0 = EMBER,
						c1 = SOOT,
						life = 0.9,
						fade = 0.3,
					})
				end
				if not rig.still and rig.model.Parent and hp < 0.62 and (rig.pos - cam).Magnitude < 170 then
					if math.random() < 0.95 - hp then
						bit("puff", rig.pos + V(0, 3, 0) + around(1.4), {
							vel = V(math.random() * 3 - 1.5, 8, math.random() * 3 - 1.5) + rig.vel * 0.3,
							drag = 0.7,
							size = 0.8,
							to = 2.6,
							c0 = if hp < 0.42 and math.random() < 0.4 then EMBER else SOOT,
							c1 = rgb(170, 130, 128),
							life = 1.1,
							fade = 0.35,
						})
					end
					if math.random() < 0.12 then
						glow(rig.pos + around(3), FIRE, 4, 12, 7)
					end
				end
			end
		end
	end)
end

return Fx
