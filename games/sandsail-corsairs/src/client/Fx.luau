--!strict
-- Fx: comic punctuation. Inked puffs, spiky bursts, iron balls, rope arcs and lettered noise. No glow, no
-- fading ghosts: everything pops in, squashes and shrinks away like it was drawn on twos.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Client = script.Parent
local Dunes = require(game:GetService("ReplicatedStorage").Shared.Sim.Dunes)
local Mesh = require(Client.Kit.Mesh)
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local Theme = require(Client.Theme)
local Ink = require(Client.Look.Ink)
local SkyDecor = require(Client.Look.SkyDecor)
local Walkers = require(Client.Look.Walkers)
local Corsairs = require(Client.Look.Corsairs)
local Caption = require(Client.Ui.Caption)
local VoyageHud = require(Client.Ui.VoyageHud)
local Plate = require(Client.Ui.Plate)

local Fx = {}
local me = Players.LocalPlayer
local K, C = Ink.C, Theme.C
local V, CN, CA = Vector3.new, CFrame.new, CFrame.Angles

local folder = Instance.new("Folder")
folder.Name = "Fx"
local t: { [string]: MeshPart } = {}

local function lump(color: Color3, seed: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local r = Random.new(seed)
		b:blob(V(2, 1.8, 2), 2, nil, color)
		for i = 1, 5 do
			local a = i / 5 * math.pi * 2 + r:NextNumber()
			local s = r:NextNumber(0.9, 1.35)
			b:blob(V(s, s, s), 1, CN(math.cos(a) * 0.85, r:NextNumber(-0.3, 0.5), math.sin(a) * 0.85), color)
		end
		return Ink.done(b, { line = 0.13, low = 0.8, name = "Puff" })
	end
end

local function spiky(color: Color3, n: number, seed: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local r = Random.new(seed)
		b:blob(V(1.3, 1.3, 1.3), 1, nil, color)
		for i = 1, n do
			local y = 1 - (i - 0.5) / n * 2
			local a = i * 2.4
			local q = math.sqrt(1 - y * y)
			local d = V(math.cos(a) * q, y, math.sin(a) * q)
			local at = CFrame.lookAt(Vector3.zero, d) * CA(-math.pi / 2, 0, 0)
			b:lathe({ Vector2.new(0.34, 0.3), Vector2.new(0, r:NextNumber(1.3, 2.4)) }, 5, at, color)
		end
		return Ink.done(b, { line = 0.12, flat = true, name = "Burst" })
	end
end

function Fx.jobs(): { [string]: () -> MeshPart? }
	return {
		fx_smoke = lump(K.cream, 3),
		fx_dust = lump(K.duneLit, 7),
		fx_plume = lump(K.dune, 9),
		fx_soot = lump(K.plum, 11),
		fx_burst = spiky(K.saffron, 18, 5),
		fx_flash = spiky(K.cream, 14, 8),
		fx_red = spiky(K.coral, 16, 2),
		fx_shard = function()
			local b = Mesh.new()
			b:lathe(
				{ Vector2.new(0, -1.4), Vector2.new(0.4, -0.3), Vector2.new(0.3, 0.5), Vector2.new(0, 1.5) },
				5,
				nil,
				K.sky
			)
			return Ink.done(b, { line = 0.08, flat = true, name = "Shard" })
		end,
		fx_gust = function()
			local b = Mesh.new()
			b:box(V(0.22, 0.5, 26), 0.1, nil, K.cream)
			b:box(V(0.2, 0.3, 14), 0.08, CN(0, 1.4, 8), K.duneLit)
			return b:build({ name = "Gust" })
		end,
		fx_plank = function()
			local b = Mesh.new()
			b:box(V(0.5, 0.24, 2.6), 0.06, nil, K.wood)
			b:box(V(0.44, 0.26, 0.5), 0.05, CN(0.1, 0, 1.2) * CA(0, 0.5, 0), K.woodPale)
			return Ink.done(b, { line = 0.09, name = "Plank" })
		end,
		fx_dash = function()
			local b = Mesh.new()
			b:box(V(3.4, 0.5, 1.5), 0.12, nil, K.coral)
			return Ink.done(b, { line = 0.32, flat = true, name = "Dash" })
		end,
		fx_ball = function()
			local b = Mesh.new()
			b:blob(V(2.2, 2.2, 2.2), 2, nil, K.ink)
			b:blob(V(0.6, 0.5, 0.3), 1, CN(-0.45, 0.6, -0.72), K.cream)
			return Ink.done(b, { line = 0.1, tint = K.cream, name = "Ball" })
		end,
	}
end

type Bit = {
	kind: string,
	part: MeshPart,
	base: Vector3,
	pos: Vector3,
	vel: Vector3,
	rot: CFrame,
	spin: Vector3,
	born: number,
	life: number,
	from: number,
	to: number,
	drag: number,
	grav: number,
	hold: number,
}
local bits: { Bit } = {}
local bitPool: { [string]: { MeshPart } } = {}
local PARK_CF = CN(0, -1000, 0)
local MAX_POOL_PER_KIND = 32

local function takeBit(kind: string, tpl: MeshPart): MeshPart
	local list = bitPool[kind]
	if list and #list > 0 then
		local p = list[#list]
		list[#list] = nil
		return p
	end
	local p = tpl:Clone()
	p.CastShadow = false
	p.Parent = folder
	return p
end

local function releaseBit(kind: string, part: MeshPart)
	local list = bitPool[kind]
	if not list then
		list = {}
		bitPool[kind] = list
	end
	if #list < MAX_POOL_PER_KIND then
		part.CFrame = PARK_CF
		list[#list + 1] = part
	else
		part:Destroy()
	end
end

local function emit(
	kind: string,
	pos: Vector3,
	vel: Vector3,
	life: number,
	from: number,
	to: number,
	o: { [string]: number }?
)
	local tpl = t["fx_" .. kind]
	if not tpl or #bits > 260 then
		return
	end
	local cam = workspace.CurrentCamera
	if not cam or (cam.CFrame.Position - pos).Magnitude > 700 then
		return
	end
	local p = takeBit(kind, tpl)
	p.Size = tpl.Size * from
	p.CFrame = CN(pos)
	local q: { [string]: number } = o or {}
	local spin = q.spin or 1.5
	table.insert(bits, {
		kind = kind,
		part = p,
		base = tpl.Size,
		pos = pos,
		vel = vel,
		rot = if q.along
			then CFrame.lookAt(Vector3.zero, vel).Rotation
			else CA(math.random() * 6, math.random() * 6, math.random() * 6),
		spin = V((math.random() - 0.5) * spin, (math.random() - 0.5) * spin, (math.random() - 0.5) * spin),
		born = os.clock(),
		life = life,
		from = from,
		to = to,
		drag = q.drag or 3,
		grav = q.grav or 0,
		hold = q.hold or 0.35,
	})
end
Fx.emit = emit

local function rnd(s: number): number
	return (math.random() - 0.5) * 2 * s
end

local function burst(pos: Vector3, size: number, kind: string?)
	emit(kind or "burst", pos, Vector3.zero, 0.26, size * 0.25, size * 0.5, { hold = 0.5, spin = 0.4 })
	emit("flash", pos, Vector3.zero, 0.15, size * 0.2, size * 0.38, { hold = 0.6, spin = 0.4 })
end

local function planks(pos: Vector3, n: number, power: number)
	for _ = 1, n do
		emit(
			"plank",
			pos + V(rnd(2), rnd(1), rnd(2)),
			V(rnd(power), 10 + math.random() * power, rnd(power)),
			1.1,
			1,
			1,
			{
				spin = 22,
				grav = 60,
				drag = 0.4,
				hold = 0.8,
			}
		)
	end
end

local function dustRing(pos: Vector3, n: number, power: number, size: number)
	for i = 1, n do
		local a = i / n * math.pi * 2 + math.random() * 0.4
		emit(
			if i % 3 == 0 then "plume" else "dust",
			pos + V(math.cos(a), 0.3, math.sin(a)) * size,
			V(math.cos(a) * power, power * (0.25 + math.random() * 0.5), math.sin(a) * power),
			0.7 + math.random() * 0.6,
			size * 0.5,
			size * (0.9 + math.random() * 0.6),
			{ drag = 3.2 }
		)
	end
end

local function near(pos: Vector3, reach: number): number
	local cam = workspace.CurrentCamera
	return if cam then math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / reach, 0, 1) else 0
end

type ActiveRope = {
	a: () -> Vector3?,
	b: () -> Vector3?,
	pa: Attachment,
	pb: Attachment,
	made: { Beam },
	t0: number,
	time: number,
	hold: number,
}
type ActiveBall = {
	ball: MeshPart,
	from: Vector3,
	to: Vector3,
	t0: number,
	time: number,
	arc: number,
}
type ActiveMark = {
	parts: { BasePart },
	at: { CFrame },
	origin: Vector3,
	radius: number,
	time: number,
	t0: number,
	spark: number,
	rig: any,
	lay: (number, number, number, number) -> (),
}
type ActiveLeg = {
	a: BasePart,
	b: BasePart,
	ra: CFrame,
	rb: CFrame,
	vel: Vector3,
	spin: Vector3,
	pos: Vector3,
	rot: CFrame,
	down: number,
	t0: number,
}
type ActiveZip = {
	hrp: BasePart,
	deck: BasePart,
	from: Vector3,
	time: number,
	t0: number,
}

local activeRopes: { ActiveRope } = {}
local activeBalls: { ActiveBall } = {}
local activeMarks: { ActiveMark } = {}
local activeLegs: { ActiveLeg } = {}
local activeZips: { ActiveZip } = {}

-- Two beams make an inked rope that whips out, holds, and lets go.
local function rope(a: () -> Vector3?, b: () -> Vector3?, time: number, hold: number)
	local pa, pb = Instance.new("Attachment"), Instance.new("Attachment")
	pa.Parent = workspace.Terrain
	pb.Parent = workspace.Terrain
	local made: { Beam } = {}
	for i = 1, 2 do
		local beam = Instance.new("Beam")
		beam.Attachment0 = pa
		beam.Attachment1 = pb
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.Segments = 18
		beam.Color = ColorSequence.new(if i == 1 then K.ink else K.rope)
		beam.Transparency = NumberSequence.new(0)
		beam.Width0 = if i == 1 then 0.75 else 0.38
		beam.Width1 = beam.Width0
		beam.ZOffset = if i == 1 then 0 else 0.1
		beam.Parent = folder
		made[i] = beam
	end
	table.insert(activeRopes, {
		a = a,
		b = b,
		pa = pa,
		pb = pb,
		made = made,
		t0 = os.clock(),
		time = time,
		hold = hold,
	})
end
Fx.rope = rope

local lastWord = 0
local wordSide = -1
local function word(pos: Vector3, text: string, color: Color3, size: number, gap: number?)
	local now = os.clock()
	if now - lastWord < (gap or 0.5) then
		return
	end
	lastWord = now
	Caption.word(pos, text, color, size, 0.75)
end

local BOOMS = { "THOOM!", "KRAKK!", "WHAM!" }
local volley = 0

local function cannon(d: any): ()
	local from: Vector3, to: Vector3 = d.from, d.to
	local rig = if d.shipId then Walkers.byId(d.shipId) else nil
	if rig then
		local side = if typeof(d.side) == "number" and d.side ~= 0 then d.side else 1
		Walkers.fire(rig, side, d.gun or 1)
		local m = Walkers.muzzle(rig, side, d.gun or 1)
		if m then
			from = m.Position
		end
	end
	local dir = (to - from).Unit
	local n = near(from, 420)
	emit("burst", from + dir * 3, dir * 14, 0.2, 1.4, 3.6, { hold = 0.6 })
	emit("flash", from + dir * 2, dir * 10, 0.12, 0.9, 2.4, { hold = 0.6 })
	for i = 1, 8 do
		emit(
			if i % 4 == 0 then "soot" else "smoke",
			from + dir * (1 + i * 1.6),
			dir * (56 - i * 5) + V(rnd(9), 4 + rnd(6), rnd(9)),
			0.8 + math.random() * 0.8,
			1,
			2.2 + math.random() * 1.8,
			{ drag = 4.5 }
		)
	end
	Sfx.play("cannon", { at = from, pitch = 0.92 + math.random() * 0.16, vol = 0.5 + n * 0.5 })
	if rig and rig.mine then
		Motion.shake(0.2)
		volley += 1
	end
	local tpl = t.fx_ball
	if not tpl then
		return
	end
	local ball = tpl:Clone()
	ball.CastShadow = false
	ball.CFrame = CN(from)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position = V(0, 0.8, 0)
	a1.Position = V(0, -0.8, 0)
	a0.Parent = ball
	a1.Parent = ball
	local trail = Instance.new("Trail")
	trail.Attachment0 = a0
	trail.Attachment1 = a1
	trail.FaceCamera = true
	trail.LightInfluence = 0
	trail.Lifetime = 0.28
	trail.Color = ColorSequence.new(if d.enemy then K.coral else K.cream)
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Transparency = NumberSequence.new(0)
	trail.Parent = ball
	ball.Parent = folder
	local time = math.max(0.12, tonumber(d.duration) or 0.5)
	local arc = math.min(26, (to - from).Magnitude * 0.1)
	table.insert(activeBalls, {
		ball = ball,
		from = from,
		to = to,
		t0 = os.clock(),
		time = time,
		arc = arc,
	})
end

-- The patch of sand a volley will land on: a red ring that closes as the balls come, with a cross in it.
local RING, CROSS = 18, 6
local function mark(d: any)
	local tpl = t.fx_dash
	local at: Vector3 = d.pos
	local cam = workspace.CurrentCamera
	if not tpl or not cam or (cam.CFrame.Position - at).Magnitude > 700 then
		return
	end
	local radius, time = tonumber(d.radius) or 15, tonumber(d.duration) or 2
	local parts: { BasePart }, at_: { CFrame } = {}, {}
	for i = 1, RING + CROSS do
		local p = tpl:Clone()
		p.CastShadow = false
		if i > RING then
			p.Size *= 0.9
		end
		p.CFrame = CN(at)
		p.Parent = folder
		parts[i] = p
	end
	local function lay(i: number, x: number, z: number, yaw: number)
		local y = Dunes.height(x, z)
		local e = 1.5
		local n =
			V(Dunes.height(x - e, z) - Dunes.height(x + e, z), 2 * e, Dunes.height(x, z - e) - Dunes.height(x, z + e))
		local f = CA(0, yaw, 0).LookVector
		at_[i] = CFrame.lookAt(V(x, y + 0.5, z), V(x, y + 0.5, z) + f - n.Unit * f:Dot(n.Unit), n)
	end
	for i = 1, CROSS do
		local k = (i - 1) % 3 - 1
		local a = if i <= 3 then 0.785 else -0.785
		lay(RING + i, at.X + math.cos(a) * k * 4.2, at.Z - math.sin(a) * k * 4.2, a)
	end
	local rig = if d.shipId then Walkers.byId(d.shipId) else nil
	local own = Walkers.own()
	local mine = own ~= nil and own.model ~= nil and own.model:GetAttribute("ShipId") == d.targetId
	if mine then
		Sfx.play("drum", { pitch = 1.25, vol = 0.7 })
	end
	table.insert(activeMarks, {
		parts = parts,
		at = at_,
		origin = at,
		radius = radius,
		time = time,
		t0 = os.clock(),
		spark = 0,
		rig = rig,
		lay = lay,
	})
end

-- A leg shot off a walker: it cartwheels away, stands in the sand for a while, then the desert takes it.
local function leg(rig: any, femur: BasePart, tibia: BasePart, out: Vector3)
	local a, b = femur:Clone(), tibia:Clone()
	a.Transparency, b.Transparency = 0, 0
	a.Parent, b.Parent = folder, folder
	local mid = CN(femur.Position:Lerp(tibia.Position, 0.5))
	local ra, rb = mid:ToObjectSpace(femur.CFrame), mid:ToObjectSpace(tibia.CFrame)
	local vel = out * (24 + math.random() * 14) + V(rnd(8), 40 + math.random() * 12, rnd(8)) + rig.vel * 0.6
	local spin = vel.Unit:Cross(Vector3.yAxis) * -(6 + math.random() * 3)
	local pos, rot, down, t0 = mid.Position, CFrame.identity, -1, os.clock()
	burst(femur.Position, 9)
	planks(femur.Position, 4, 30)
	Sfx.play("collapse", { at = femur.Position, pitch = 1.55, vol = 0.7 })
	if not rig.mine and rig.sinkT < 0 then
		lastWord = os.clock() + 0.5
		Caption.hush()
		-- on the far side of the raider from our own hull, so both hulls and the health bar stay in view
		local cam, own = workspace.CurrentCamera, Walkers.own()
		local right = if cam then cam.CFrame.RightVector else V(1, 0, 0)
		local away = if own and (mid.Position - own.body.Position):Dot(right) < 0 then -32 else 32
		Caption.word(mid.Position + right * away, "SNAP!", C.sky, 66, 0.9)
	end
	table.insert(activeLegs, {
		a = a,
		b = b,
		ra = ra,
		rb = rb,
		vel = vel,
		spin = spin,
		pos = pos,
		rot = rot,
		down = down,
		t0 = t0,
	})
end

local function dodged()
	local own = Walkers.own()
	if not own then
		return
	end
	lastWord = os.clock() + 0.6
	Caption.shout("DODGED!", C.sky, 1.1)
	VoyageHud.ready()
	Sfx.play("slash", { pitch = 0.7 })
	Motion.kickFov(3)
end

local freeze = 0
local function impact(d: any)
	local pos: Vector3 = d.pos
	local rig = if d.shipId then Walkers.byId(d.shipId) else nil
	if rig then
		Walkers.hit(rig, d.from or pos, pos)
	end
	burst(pos, 13, if rig and rig.mine then "red" else nil)
	planks(pos, 5, 26)
	for i = 1, 3 do
		emit(if i == 1 then "soot" else "smoke", pos, V(rnd(18), 10 + rnd(8), rnd(18)), 1, 1.2, 3)
	end
	Sfx.play("impact", { at = pos, pitch = 0.9 + math.random() * 0.2 })
	if d.mine == me.UserId then
		-- the word lands beside the hull so the foe stays readable
		local cam = workspace.CurrentCamera
		local right = if cam then cam.CFrame.RightVector else V(1, 0, 0)
		wordSide = -wordSide
		word(pos + right * 26 * wordSide + V(0, -4, 0), BOOMS[math.random(#BOOMS)], C.saffron, 80, 0.7)
		if typeof(d.damage) == "number" and d.damage >= 1 then
			Plate.hurt(d.damage)
		end
		Motion.shake(0.16)
		Motion.kickFov(-1.6)
	elseif rig and rig.mine then
		word(pos + V(0, 5, 0), "CLANG!", C.coral, 70, 0.8)
		Motion.shake(0.34)
	end
end

-- Eight tons of timber under your own feet.
local function crunch(d: any, pos: Vector3)
	local own = Walkers.own()
	local mine = own ~= nil and own.model ~= nil and own.model:GetAttribute("ShipId") == d.under
	Sfx.play("impact", { at = pos, pitch = 0.62 })
	Sfx.play("collapse", { at = pos, pitch = 0.85 })
	burst(pos, 15)
	planks(pos, 13, 62)
	dustRing(pos - V(0, 7, 0), 7, 52, 5)
	task.defer(function()
		planks(pos, 13, 62)
		dustRing(pos - V(0, 7, 0), 7, 52, 5)
	end)
	lastWord = os.clock() + 1
	Caption.shout("CRUNCH!", C.saffron, 1.5)
	if mine then
		Walkers.hold = 0.09
		freeze = 0.09
		Motion.shake(0.9)
		Motion.kickFov(9)
	else
		Motion.shake(0.4 * near(pos, 500))
	end
	task.delay(0.75, function()
		-- the far feet come down
		dustRing(pos - V(0, 7, 0), 20, 40, 4)
		planks(pos - V(0, 5, 0), 8, 30)
		Motion.shake((if mine then 0.6 else 0.2) * near(pos, 500))
		Sfx.play("sand", { at = pos, pitch = 0.6 })
	end)
end

local function fall(d: any)
	local pos: Vector3 = d.pos
	if d.under then
		crunch(d, pos)
		return
	end
	Sfx.play("collapse", { at = pos })
	burst(pos + V(0, 3, 0), 16)
	planks(pos, 8, 44)
	dustRing(pos - V(0, 6, 0), 8, 34, 3.4)
	task.defer(function()
		planks(pos, 8, 44)
		dustRing(pos - V(0, 6, 0), 8, 34, 3.4)
	end)
	Motion.shake(0.55 * near(pos, 600))
	Motion.kickFov(-5)
	lastWord = os.clock() + 0.6
	Caption.shout("CRASH!", C.coral, 1.3)
	task.delay(0.9, function()
		-- the hull meets the sand
		dustRing(pos - V(0, 7, 0), 20, 40, 5)
		planks(pos - V(0, 5, 0), 9, 34)
		Motion.shake(0.4 * near(pos, 500))
		Sfx.play("sand", { at = pos, pitch = 0.7 })
	end)
end

local raining, storming = false, false
local WIND = V(0.8, 0, 0.6)

function Fx.handle(kind: string, data: any)
	if typeof(data) ~= "table" then
		return
	end
	local d = data :: any
	if kind == "cannon" then
		cannon(d)
	elseif kind == "impact" then
		impact(d)
	elseif kind == "mark" then
		mark(d)
	elseif kind == "dodged" then
		dodged()
	elseif kind == "fired" then
		VoyageHud.fired(tonumber(d.reload) or 2.5)
		Sfx.play("broadside")
		local own = Walkers.own()
		if own then
			Walkers.rear(own, 0.5)
		end
		Motion.kickFov(4)
	elseif kind == "hurt" then
		VoyageHud.hurt()
	elseif kind == "sand" then
		local size = tonumber(d.size) or 3
		for i = 1, 6 do
			emit(
				if i % 2 == 0 then "plume" else "dust",
				d.pos + V(rnd(2), 0, rnd(2)),
				V(rnd(10), 18 + math.random() * 22, rnd(10)),
				0.9,
				0.5,
				size * 0.5 + math.random(),
				{
					drag = 2,
					grav = 40,
				}
			)
		end
		Sfx.play("sand", { at = d.pos :: Vector3 })
	elseif kind == "fall" then
		fall(d)
	elseif kind == "legSnap" then
		if d.pos then
			burst(d.pos + V(0, 3, 0), 8)
			word(d.pos + V(0, 7, 0), "LEG SNAPPED!", C.coral, 58, 0.75)
		end
		Sfx.play("clang", { at = d.pos :: Vector3, pitch = 0.78 })
		Motion.shake(0.24)
	elseif kind == "hit" then
		if d.pos then
			burst(d.pos + V(0, 1.5, 0), 4)
			word(d.pos + V(0, 4, 0), "SLASH!", C.saffron, 56, 0.5)
		end
		Sfx.play("clang", { pitch = 0.95 + math.random() * 0.15 })
		Motion.shake(0.2)
		freeze = 0.05
	elseif kind == "swing" then
		Sfx.play("slash")
	elseif kind == "boom" then
		local s = tonumber(d.size) or 4
		burst(d.pos, s * 0.9)
		for _ = 1, 4 do
			emit("smoke", d.pos, V(rnd(12), rnd(6) + 8, rnd(12)), 0.6, 0.4, s * 0.2)
		end
		Sfx.play("impact", { at = d.pos :: Vector3, pitch = 1.3, vol = 0.5 })
	elseif kind == "zip" then
		local a, b = d.from, d.to
		rope(function()
			return a
		end, function()
			return b + V(0, 5, 0)
		end, 0.16, 0.45)
		Sfx.play("rope", { at = a :: Vector3 })
	elseif kind == "telegraph" then
		local t0 = os.clock()
		local time = tonumber(d.duration) or 1.5
		Caption.shout("BOARDERS!", C.coral, 1.1)
		rope(function()
			return d.from
		end, function()
			return d.to
		end, time * 0.7, time * 0.4)
		local _ = t0
		Sfx.play("rope", { at = d.from :: Vector3, pitch = 0.8 })
	elseif kind == "event" then
		if d.kind == "glassrain" then
			raining = d.active == true
		elseif d.kind == "sandstorm" then
			storming = d.active == true
		end
	elseif kind == "emote" then
		local p = Players:GetPlayerByUserId(tonumber(d.userId) or 0)
		local char = p and p.Character
		local h = char and char:FindFirstChild("HumanoidRootPart")
		if h and h:IsA("BasePart") then
			Caption.word(h.Position + V(0, 5, 0), "YO-HO!", C.sky, 60, 1.2)
		end
	end
end

-- Coyote boarding: the client flies the arc and lands on the live, moving deck.
function Fx.zipToShip(d: any)
	if typeof(d) ~= "table" or typeof(d.shipId) ~= "number" then
		return
	end
	local char = me.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local rig = Walkers.byId(d.shipId)
	local deck = rig and rig.model and rig.model:FindFirstChild("Deck")
	if not char or not hrp or not hrp:IsA("BasePart") or not deck or not deck:IsA("BasePart") then
		return
	end
	local from = hrp.Position
	local time = math.max(0.3, tonumber(d.duration) or 0.45)
	local t0 = os.clock()
	hrp.Anchored = true
	Sfx.play("rope")
	Motion.kickFov(10)
	rope(function()
		return hrp.Position + V(0, 1.5, 0)
	end, function()
		return if deck.Parent then deck.Position + V(0, 16, 0) else nil
	end, 0.08, time)
	table.insert(activeZips, {
		hrp = hrp,
		deck = deck,
		from = from,
		time = time,
		t0 = t0,
	})
end

-- One thud per full stride, and a creak of rope halfway: a gait you can walk with for an hour.
local STRIDE = { 1, 0.88, 1.06, 0.94, 0.82 }
local steps: { [any]: { n: number, at: number, walked: number } } = setmetatable({}, { __mode = "k" }) :: any
local function tread(rig: any, pos: Vector3, n: number)
	local now = os.clock()
	local s = steps[rig]
	if not s then
		s = { n = 0, at = now, walked = 0 }
		steps[rig] = s
	end
	if now - s.at > 2.5 then
		s.n, s.walked = 0, 0
	end
	s.at = now
	local legs = math.max(2, #rig.legs)
	local beat = s.n % legs
	s.n += 1
	if beat == 0 then
		s.walked += 1
		local pitch = STRIDE[s.walked % #STRIDE + 1]
		if rig.mine then
			-- setting off is heavy; a long march settles into the background
			Sfx.play("leg_own", { at = pos, vol = math.max(0.45, 0.95 - s.walked * 0.08), pitch = pitch })
		else
			Sfx.play(
				"leg",
				{ at = pos, vol = 0.3 + n * 0.4, pitch = pitch * (if rig.kind == "corsair" then 1 else 1.25) }
			)
		end
	elseif rig.mine and beat == legs // 2 then
		Sfx.play("rope", { at = pos, vol = 0.22, pitch = 0.7 + (s.walked % 3) * 0.08 })
	end
end

function Fx.start(all: { [string]: MeshPart })
	for n, p in all do
		if n:sub(1, 3) == "fx_" then
			t[n] = p
		end
	end
	folder.Parent = workspace
	Walkers.onStep = function(pos: Vector3, rig: any)
		local n = near(pos, 260)
		if n <= 0 then
			return
		end
		local v = rig.vel
		for i = 1, if rig.mine then 3 else 2 do
			emit(
				if i == 2 then "plume" else "dust",
				pos + V(rnd(0.8), 0.4, rnd(0.8)),
				V(rnd(5) - v.X * 0.12, 5 + math.random() * 5, rnd(5) - v.Z * 0.12),
				0.65 + math.random() * 0.5,
				0.35,
				0.8 + math.random() * 0.8
			)
		end
		tread(rig, pos, n)
	end
	Walkers.onLeg = leg
	Walkers.onFall = function(rig: any)
		dustRing(rig.body.Position - V(0, 7, 0), 8, 22, 3)
	end
	local acc: number, haze: number, lastHaze: number, smoulder: number = 0, 0, -1, 0
	local bitParts: { BasePart } = {}
	local bitFrames: { CFrame } = {}
	local shipsFolder: Instance? = workspace:FindFirstChild("Ships")
	local atmosphere: Atmosphere? = Lighting:FindFirstChildOfClass("Atmosphere")
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		-- consolidated effect trackers
		local ri = 1
		while ri <= #activeRopes do
			local r = activeRopes[ri]
			local elapsed = now - r.t0
			local p, q = r.a(), r.b()
			if elapsed > r.time + r.hold or not p or not q then
				r.pa:Destroy()
				r.pb:Destroy()
				for _, m in r.made do
					m:Destroy()
				end
				activeRopes[ri] = activeRopes[#activeRopes]
				activeRopes[#activeRopes] = nil
			else
				local f = math.min(1, elapsed / r.time)
				local at = p:Lerp(q, f)
				local sag = (p - at).Magnitude * (if f < 1 then 0.16 else 0.05) * math.cos(elapsed * 24)
				r.pa.WorldPosition = p
				r.pb.WorldPosition = at
				r.pa.WorldAxis = Vector3.yAxis
				r.pb.WorldAxis = Vector3.yAxis
				for _, m in r.made do
					m.CurveSize0 = -sag
					m.CurveSize1 = sag
				end
				ri += 1
			end
		end
		local bi = 1
		while bi <= #activeBalls do
			local b = activeBalls[bi]
			local f = math.min(1, (now - b.t0) / b.time)
			b.ball.CFrame = CN(b.from:Lerp(b.to, f) + V(0, math.sin(f * math.pi) * b.arc, 0))
			if f >= 1 then
				local deadBall = b.ball
				deadBall.Transparency = 1
				task.delay(0.3, function()
					deadBall:Destroy()
				end)
				activeBalls[bi] = activeBalls[#activeBalls]
				activeBalls[#activeBalls] = nil
			else
				bi += 1
			end
		end
		local mi = 1
		while mi <= #activeMarks do
			local mk = activeMarks[mi]
			local elapsed = now - mk.t0
			local f = elapsed / mk.time
			if f >= 1 then
				for _, p in mk.parts do
					p:Destroy()
				end
				activeMarks[mi] = activeMarks[#activeMarks]
				activeMarks[#activeMarks] = nil
			else
				local pop = math.min(1, elapsed / 0.18)
				local r = mk.radius * (1 + 0.9 * (1 - f) ^ 1.6) * (0.6 + 0.4 * pop)
				for k = 1, RING do
					local a = k / RING * math.pi * 2 + (1 - f) * 0.9
					mk.lay(k, mk.origin.X + math.cos(a) * r, mk.origin.Z + math.sin(a) * r, -a - math.pi / 2)
				end
				workspace:BulkMoveTo(mk.parts, mk.at, Enum.BulkMoveMode.FireCFrameChanged)
				if mk.rig and mk.rig.sinkT < 0 and elapsed > mk.spark and f < 0.85 then
					mk.spark = elapsed + 0.09
					local side = if mk.rig.body:PointToObjectSpace(mk.origin).X < 0 then -1 else 1
					local m = Walkers.muzzle(mk.rig, side, math.random(1, 2))
					if m then
						emit(
							"flash",
							m.Position,
							V(rnd(5), 6 + rnd(4), rnd(5)),
							0.28,
							0.35 + f * 0.6,
							0.6 + f * 1.4,
							{ hold = 0.5 }
						)
					end
				end
				mi += 1
			end
		end
		local li = 1
		while li <= #activeLegs do
			local lg = activeLegs[li]
			if now - lg.t0 > 14 or not lg.a.Parent then
				lg.a:Destroy()
				lg.b:Destroy()
				activeLegs[li] = activeLegs[#activeLegs]
				activeLegs[#activeLegs] = nil
			else
				local moved = false
				if lg.down < 0 then
					lg.vel -= V(0, 78 * dt, 0)
					lg.pos += lg.vel * dt
					lg.rot = CFrame.fromAxisAngle(lg.spin.Unit, lg.spin.Magnitude * dt) * lg.rot
					local floor = Dunes.height(lg.pos.X, lg.pos.Z)
					if lg.pos.Y < floor + 3 and lg.vel.Y < 0 then
						lg.down = now
						dustRing(V(lg.pos.X, floor, lg.pos.Z), 9, 18, 2)
						Sfx.play("sand", { at = lg.pos, pitch = 0.85 })
					end
					moved = true
				elseif now - lg.down > 7 then
					lg.pos -= V(0, 3 * dt, 0)
					moved = true
				end
				if moved then
					lg.a.CFrame = CN(lg.pos) * lg.rot * lg.ra
					lg.b.CFrame = CN(lg.pos) * lg.rot * lg.rb
				end
				li += 1
			end
		end
		local zi = 1
		while zi <= #activeZips do
			local z = activeZips[zi]
			local f = math.min(1, (now - z.t0) / z.time)
			if not z.deck.Parent or not z.hrp.Parent then
				z.hrp.Anchored = false
				activeZips[zi] = activeZips[#activeZips]
				activeZips[#activeZips] = nil
			else
				local dest = (z.deck.CFrame * CN(0, 4.5, 0)).Position
				local at = z.from:Lerp(dest, f) + V(0, math.sin(f * math.pi) * 16, 0)
				local look = V(dest.X - z.from.X, 0, dest.Z - z.from.Z)
				z.hrp.CFrame = if look.Magnitude > 1
					then CFrame.lookAt(at, at + look) * CA(math.sin(f * math.pi) * -0.5, 0, 0)
					else CN(at)
				if f >= 1 then
					z.hrp.Anchored = false
					z.hrp.AssemblyLinearVelocity = Vector3.zero
					burst(dest - V(0, 3, 0), 5)
					dustRing(dest - V(0, 3.4, 0), 6, 10, 0.8)
					Motion.shake(0.3)
					Sfx.play("impact", { pitch = 1.2, vol = 0.6 })
					Corsairs.slash(me)
					activeZips[zi] = activeZips[#activeZips]
					activeZips[#activeZips] = nil
				else
					zi += 1
				end
			end
		end
		if freeze > 0 then
			freeze -= dt
			for _, b in bits do
				b.born += dt
			end
			return
		end
		local movedCount = 0
		local i = 1
		while i <= #bits do
			local b = bits[i]
			local f = (now - b.born) / b.life
			if f >= 1 then
				releaseBit(b.kind, b.part)
				bits[i] = bits[#bits]
				bits[#bits] = nil
			else
				b.vel = b.vel * math.exp(-b.drag * dt) - V(0, b.grav * dt, 0)
				b.pos += b.vel * dt
				b.rot *= CA(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt)
				local s = if f < b.hold
					then b.from + (b.to - b.from) * (1 - (1 - f / b.hold) ^ 2)
					else b.to * (1 - ((f - b.hold) / (1 - b.hold)) ^ 2)
				b.part.Size = b.base * math.max(0.03, s)
				movedCount += 1
				bitParts[movedCount] = b.part
				bitFrames[movedCount] = CN(b.pos) * b.rot
				i += 1
			end
		end
		if movedCount > 0 then
			for j = #bitParts, movedCount + 1, -1 do
				bitParts[j] = nil
				bitFrames[j] = nil
			end
			workspace:BulkMoveTo(bitParts, bitFrames, Enum.BulkMoveMode.FireCFrameChanged)
		end
		-- a crawling raider burns
		smoulder += dt
		if smoulder > 0.14 then
			smoulder = 0
			if not shipsFolder or not shipsFolder.Parent then
				shipsFolder = workspace:FindFirstChild("Ships")
			end
			if shipsFolder then
				for _, m in shipsFolder:GetChildren() do
					local deck = m:GetAttribute("Lame") and not m:GetAttribute("Sinking") and m:FindFirstChild("Deck")
					if deck and deck:IsA("BasePart") then
						local at = deck.Position + V(rnd(5), 3, rnd(5))
						emit(
							if math.random() < 0.6 then "soot" else "smoke",
							at,
							V(rnd(3), 17 + rnd(4), rnd(3)),
							1.9,
							1.4,
							4.6
						)
						emit("flash", at, V(rnd(3), 7, rnd(3)), 0.45, 1.6, 0.4)
					end
				end
			end
		end
		-- weather
		local gale = storming or VoyageHud.stormy
		SkyDecor.storm(gale)
		local cam = workspace.CurrentCamera
		acc += dt
		if cam and acc > 0.05 and (raining or gale) then
			acc = 0
			local at = cam.CFrame.Position
			if raining then
				emit(
					"shard",
					at + V(rnd(110), 60, rnd(110)),
					V(-14, -90, 4),
					1.1,
					0.9,
					1,
					{ drag = 0, hold = 0.9, spin = 3 }
				)
			end
			if gale then
				local look = cam.CFrame.LookVector * V(1, 0, 1)
				-- low rollers along the sand, thin gusts tearing across the frame
				if math.random() < 0.5 then
					emit(
						"plume",
						at - WIND * 150 + look * (90 + math.random() * 170) + V(0, -34 + rnd(6), 0),
						WIND * 150,
						2,
						1.6,
						4.6,
						{ drag = 0, hold = 0.5 }
					)
				end
				for _ = 1, 2 do
					emit(
						"gust",
						at - WIND * 120 + look * (28 + math.random() * 130) + V(0, rnd(34) - 6, 0),
						WIND * 260 + V(0, rnd(10), 0),
						0.95,
						0.7 + math.random() * 0.7,
						1.2,
						{ drag = 0, hold = 0.8, spin = 0, along = 1 }
					)
				end
			end
		end
		haze += ((if gale then 0.24 else 0) - haze) * math.min(1, dt)
		if math.abs(haze - lastHaze) > 1e-4 then
			if not atmosphere or not atmosphere.Parent then
				atmosphere = Lighting:FindFirstChildOfClass("Atmosphere")
			end
			if atmosphere then
				atmosphere.Offset = haze
				lastHaze = haze
			end
		end
	end)
end

return Fx
