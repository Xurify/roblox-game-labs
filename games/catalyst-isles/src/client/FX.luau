--!strict
-- Spells, reactions and hazards, drawn as glazed ceramic: tinted puffs, crystals, chips and painted ground marks.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BotBrain = require(ReplicatedStorage.Shared.Sim.BotBrain)
local Art = require(script.Parent.Art)
local Audio = require(script.Parent.Audio)
local Blaze = require(script.Parent.Blaze)
local Mages = require(script.Parent.Mages)
local Icons = require(script.Parent.Kit.Icons)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local Paint = require(script.Parent.Kit.Paint)
local Scenery = require(script.Parent.Scenery)
local Sfx = require(script.Parent.Kit.Sfx)
local Theme = require(script.Parent.Theme)

local LocalPlayer = Players.LocalPlayer
local FX = {}
-- Wired by Main: (name, colour, chain) for reactions this player caused, and world position of banked shards.
FX.onGrand = function(_name: string, _color: Color3) end
FX.onReaction = function(_name: string, _color: Color3, _chain: number?, _urn: boolean?) end
FX.onBank = function(_at: Vector3) end
FX.guide = function(_at: Vector3?, _bank: boolean?) end

local V3, V2 = Vector3.new, Vector2.new
local rad, sin, cos, pi, clamp, rnd = math.rad, math.sin, math.cos, math.pi, math.clamp, math.random
local WHITE = Color3.new(1, 1, 1)
local HOT = Color3.fromRGB(255, 246, 206)
local PLUM = Color3.fromRGB(96, 44, 108)

local folder: Folder
local T: { [string]: MeshPart } = {}
local marks: { [string]: Content } = {}

local function myId(): string
	return `p:{LocalPlayer.UserId}`
end
local function myPos(): Vector3?
	return Mages.position(myId())
end
local function nearness(p: Vector3): number
	local me = myPos()
	return if me then clamp(1.15 - (me - p).Magnitude / 90, 0, 1) else 0.4
end
local function outCubic(k: number): number
	return 1 - (1 - k) ^ 3
end

-- Timeline ----------------------------------------------------------------------------------------------

type Job = { at: number, life: number, step: (number, number) -> (), done: (() -> ())? }
local jobs: { Job } = {}
-- Runs step(k, dt) with k from 0 to 1, after an optional delay.
local function run(life: number, step: (number, number) -> (), done: (() -> ())?, delay: number?)
	table.insert(jobs, { at = os.clock() + (delay or 0), life = life, step = step, done = done })
end
local function later(delay: number, fn: () -> ())
	run(0, function() end, fn, delay)
end
local function stepJobs(dt: number)
	local now = os.clock()
	for i = #jobs, 1, -1 do
		local j = jobs[i]
		if now >= j.at then
			local k = if j.life > 0 then (now - j.at) / j.life else 1
			j.step(math.min(k, 1), dt)
			if k >= 1 then
				table.remove(jobs, i)
				if j.done then
					j.done()
				end
			end
		end
	end
end

-- Pools -------------------------------------------------------------------------------------------------

local pools: { [string]: { BasePart } } = {}
local HIDE = CFrame.new(0, -900, 0)
local function setup(p: BasePart)
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = folder
end
local function take(name: string, make: () -> BasePart?): BasePart?
	local pool = pools[name]
	if pool and #pool > 0 then
		return table.remove(pool)
	end
	local p = make()
	if p then
		setup(p)
	end
	return p
end
local function give(name: string, p: BasePart)
	p.CFrame = HIDE
	local pool = pools[name] or {}
	pools[name] = pool
	table.insert(pool, p)
end
local function mesh(name: string): MeshPart?
	return take(name, function(): BasePart?
		local t = T[name]
		return if t then t:Clone() else nil
	end) :: MeshPart?
end
local function put(p: BasePart, name: string, cf: CFrame, sx: number, sy: number?)
	local t = T[name]
	local s = V3(sx, sy or sx, sx)
	p.Size = t.Size * s
	p.CFrame = cf * CFrame.new(((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * s)
end

-- A painted mark lying on the ground.
local function mark(
	name: string,
	at: Vector3,
	color: Color3,
	life: number,
	size: (number) -> number,
	alpha: (number) -> number,
	spin: number?
)
	local image = marks[name]
	if not image then
		return
	end
	local p = take("mark", function()
		local part = Instance.new("Part")
		part.Transparency = 1
		part.Size = V3(1, 0.05, 1)
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Top
		d.Parent = part
		return part
	end)
	if not p then
		return
	end
	local decal = p:FindFirstChildOfClass("Decal")
	if not decal then
		return
	end
	decal.ColorMapContent = image
	decal.Color3 = color
	local turn = rnd() * 6
	local lift = 0.16 + rnd() * 0.05
	run(life, function(k)
		local s = math.max(0.1, size(k) * 2)
		p.Size = V3(s, 0.05, s)
		p.CFrame = CFrame.new(at.X, at.Y + lift, at.Z) * CFrame.Angles(0, turn + (spin or 0) * k, 0)
		decal.Transparency = 1 - alpha(k)
	end, function()
		give("mark", p)
	end)
end
local function ring(at: Vector3, r: number, color: Color3, life: number?)
	mark("ring", at, color, life or 0.45, function(k)
		return r * (0.25 + 0.85 * outCubic(k))
	end, function(k)
		return (1 - k) ^ 1.3
	end, 0.5)
end

-- Shared emitters, moved to wherever the next burst happens.
type Emit = { at: Attachment, e: ParticleEmitter }
local emitters: { [string]: { Emit } } = {}
local cursor: { [string]: number } = {}
local function seq(...: number): NumberSequence
	local v = { ... }
	local keys = {}
	for i, x in v do
		keys[i] = NumberSequenceKeypoint.new((i - 1) / (#v - 1), x)
	end
	return NumberSequence.new(keys)
end
local function buildEmitters()
	local base = Instance.new("Part")
	base.Size = Vector3.one
	base.Transparency = 1
	setup(base)
	base.CFrame = CFrame.new()
	local function kind(name: string, count: number, tune: (ParticleEmitter) -> ())
		emitters[name] = {}
		cursor[name] = 0
		for i = 1, count do
			local at = Instance.new("Attachment")
			at.Parent = base
			local e = Instance.new("ParticleEmitter")
			e.Enabled = false
			e.Rate = 0
			e.SpreadAngle = V2(180, 180)
			tune(e)
			e.Parent = at
			emitters[name][i] = { at = at, e = e }
		end
	end
	kind("spark", 12, function(e)
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Size = seq(0.9, 0.5, 0)
		e.Lifetime = NumberRange.new(0.3, 0.75)
		e.Drag = 3
		e.Acceleration = V3(0, -30, 0)
		e.LightEmission = 0.6
		e.Transparency = seq(0, 0.1, 1)
	end)
	kind("smoke", 12, function(e)
		e.Texture = "rbxasset://textures/particles/smoke_main.dds"
		e.Size = seq(2, 5, 7)
		e.Lifetime = NumberRange.new(0.6, 1.2)
		e.Drag = 3
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-50, 50)
		e.Transparency = seq(0.55, 0.75, 1)
		e.LightInfluence = 0.6
	end)
	kind("fire", 8, function(e)
		e.Texture = "rbxasset://textures/particles/fire_main.dds"
		e.Size = seq(1.4, 2.4, 0.4)
		e.Lifetime = NumberRange.new(0.25, 0.5)
		e.Drag = 2
		e.Acceleration = V3(0, 14, 0)
		e.Rotation = NumberRange.new(-30, 30)
		e.LightEmission = 0.5
		e.Transparency = seq(0.15, 0.3, 1)
	end)
end
local function emit(name: string, at: Vector3, color: Color3, count: number, speed: number, scale: number?)
	local list = emitters[name]
	if not list then
		return
	end
	cursor[name] = cursor[name] % #list + 1
	local it = list[cursor[name]]
	it.at.WorldPosition = at
	it.e.Color = ColorSequence.new(color:Lerp(WHITE, 0.35), color)
	it.e.Speed = NumberRange.new(speed * 0.3, speed)
	it.e:Emit(math.max(1, math.floor(count * (scale or 1))))
end

local lamps: { PointLight } = {}
local lampAt: { Part } = {}
local lampN = 0
local function lamp(at: Vector3, color: Color3, bright: number, range: number, life: number)
	lampN = lampN % 3 + 1
	local p, l = lampAt[lampN], lamps[lampN]
	if not p then
		p = Instance.new("Part")
		p.Size = Vector3.one * 0.2
		p.Transparency = 1
		setup(p)
		l = Instance.new("PointLight")
		l.Shadows = false
		l.Parent = p
		lampAt[lampN], lamps[lampN] = p, l
	end
	p.CFrame = CFrame.new(at)
	l.Color = color
	l.Range = range
	run(life, function(k)
		l.Brightness = bright * (1 - k) ^ 2
	end)
end

-- Building blocks ---------------------------------------------------------------------------------------

-- One lump of painted cloud that swells, cools and tears apart. The colour picks an element's ramp.
local function puff(at: Vector3, move: Vector3, r: number, color: Color3, life: number, delay: number?, cold: boolean?)
	-- Never let a cloud swallow the lens or hide either fighter.
	local cam = Workspace.CurrentCamera
	local veil = 0
	if cam then
		local eye = cam.CFrame.Position
		r = math.min(r, math.max(0.6, (eye - at).Magnitude * 0.18))
		local fighters: { { x: number, y: number, z: number } } = {}
		local char = LocalPlayer.Character
		local root = char and char.PrimaryPart
		if root then
			table.insert(fighters, { x = root.Position.X, y = root.Position.Y, z = root.Position.Z })
		end
		for _, model in CollectionService:GetTagged("Combatant") do
			if model:IsA("Model") and model ~= char then
				local modelRoot = model.PrimaryPart
				if modelRoot then
					local pos = modelRoot.Position
					if (pos - at).Magnitude < 36 then
						table.insert(fighters, { x = pos.X, y = pos.Y, z = pos.Z })
					end
				end
			end
		end
		veil = BotBrain.blastVeil(eye.X, eye.Y, eye.Z, at.X, at.Y, at.Z, r, fighters)
	end
	local s: Blaze.Sprite? = nil
	life *= 1.1
	local from = if cold then 0.3 else 0
	run(life, function(k)
		local it = s or Blaze.cloud(color)
		s = it
		local grow = 0.3 + 0.7 * outCubic(math.min(1, k / 0.5))
		local where = at + move * outCubic(k) + V3(0, k * r * 0.5, 0)
		Blaze.poseCloud(it, where, r * grow, clamp(from + k * (1 - from), 0, 0.99), veil)
	end, function()
		if s then
			Blaze.give(s)
		end
	end, delay)
end

local function flash(at: Vector3, color: Color3, r: number)
	local s = Blaze.burst()
	run(0.2, function(k)
		Blaze.poseBurst(s, at, r * (0.9 + 1.5 * outCubic(k)), HOT:Lerp(color, k), 1 - k * k)
	end, function()
		Blaze.give(s)
	end)
end

local function streak(from: Vector3, to: Vector3, color: Color3, width: number, life: number, fade: boolean?)
	local d = (to - from).Magnitude
	if not (d >= 0.1 and d < 400) then
		return
	end
	local p = take("streak", function()
		local b = Instance.new("Part")
		b.Material = Enum.Material.Neon
		return b
	end)
	if not p then
		return
	end
	p.Color = color
	local cf = CFrame.lookAt((from + to) / 2, to) * CFrame.Angles(0, 0, pi / 4)
	run(life, function(k)
		local w = width * (1 - k * k)
		p.Size = V3(w, w, d + width * 0.5)
		p.CFrame = cf
		p.Transparency = if fade then k else k * 0.4
	end, function()
		give("streak", p)
	end)
end

local function bolt(from: Vector3, to: Vector3, color: Color3, width: number)
	local length = (to - from).Magnitude
	-- Someone knocked out of the world can be any distance away; a bolt never needs to follow them.
	if not (length < 160) then
		return
	end
	for pass = 0, 1 do
		later(pass * 0.06, function()
			local n = math.clamp(math.floor(length / 4), 3, 24)
			local last = from
			for i = 1, n do
				local jag = if i == n then 0 else 1.5
				local p = from:Lerp(to, i / n)
					+ V3((rnd() - 0.5) * jag * 2, (rnd() - 0.5) * jag * 2, (rnd() - 0.5) * jag * 2)
				streak(last, p, color, width, 0.14)
				if pass == 0 then
					streak(last, p, WHITE, width * 0.4, 0.1)
				end
				if i < n and rnd() < 0.3 then
					streak(p, p + V3((rnd() - 0.5) * 5, rnd() * 2, (rnd() - 0.5) * 5), color, width * 0.5, 0.1)
				end
				last = p
			end
		end)
	end
end

-- Things that thrust out of the floor, hold, then sink.
local function sprout(
	name: string,
	at: Vector3,
	dir: Vector3,
	size: number,
	color: Color3?,
	hold: number,
	delay: number
)
	local p = mesh(name)
	if not p then
		return
	end
	if color then
		p.Color = color
	end
	p.CFrame = HIDE
	local out = if dir.Magnitude > 0.01 then dir.Unit else Vector3.xAxis
	local tilt = CFrame.fromAxisAngle(V3(out.Z, 0, -out.X), 0.35 + rnd() * 0.2) * CFrame.Angles(0, rnd() * 6, 0)
	run(hold, function(k)
		local up = if k < 0.16
			then outCubic(k / 0.16) * 1.12
			elseif k < 0.25 then 1.12 - (k - 0.16) / 0.09 * 0.12
			elseif k > 0.75 then 1 - ((k - 0.75) / 0.25) ^ 2
			else 1
		put(p, name, CFrame.new(at) * tilt, size * (0.6 + 0.4 * up), math.max(0.01, size * up))
	end, function()
		give(name, p)
	end, delay)
end

-- The house explosion: a skirt of cloud races out along the floor while a head climbs over a painted star.
local function boom(at: Vector3, color: Color3, r: number, tier: number)
	local deep = color:Lerp(PLUM, 0.42)
	local hot = color:Lerp(Color3.fromRGB(255, 214, 120), 0.35)
	flash(at + V3(0, r * 0.25, 0), color, r * 0.6)
	local n = 5 + tier * 2
	for i = 1, n do
		local a = i / n * 2 * pi + rnd() * 0.5
		local out = V3(cos(a), 0.12 + rnd() * 0.2, sin(a)) * r * (0.62 + rnd() * 0.22)
		puff(at + V3(0, r * 0.1, 0), out, r * (0.2 + rnd() * 0.1), color, 0.45 + rnd() * 0.25, rnd() * 0.04)
	end
	for i = 1, 1 + tier do
		local up = V3((rnd() - 0.5) * r * 0.5, r * (0.35 + i * 0.3), (rnd() - 0.5) * r * 0.5)
		puff(at + V3(0, r * 0.15, 0), up, r * (0.5 - i * 0.07), color, 0.7 + i * 0.09, i * 0.03)
	end
	mark("star", at, color, 0.5, function(k)
		return r * (0.5 + 0.75 * outCubic(k))
	end, function(k)
		return 1 - k * k
	end)
	mark("scorch", at, deep, 2.6, function()
		return r * 0.7
	end, function(k)
		return 0.5 * (1 - k)
	end)
	ring(at, r * 1.25, color:Lerp(WHITE, 0.4))
	emit("spark", at + V3(0, 1, 0), hot, 14 + tier * 6, 26 + tier * 8)
	lamp(at + V3(0, 3, 0), color, 3 + tier, 14 + r * 2, 0.4)
	Mages.chips(at + V3(0, 1, 0), 5 + tier * 4, color:Lerp(WHITE, 0.35), 24 + tier * 8, 1, at.Y)
end

-- A mage thrown by an urn drags a comet of that urn's colour through the sky, then hits the sea.
local function comet(id: string, color: Color3)
	for i = 1, 26 do
		later(0.08 + i * 0.05, function()
			local p = Mages.position(id)
			if p and p.Y > 5 then
				puff(p - V3(0, 0.5, 0), V3(0, -0.6, 0), 1.9 - i * 0.03, color, 0.5, 0)
				if i % 4 == 0 then
					emit("spark", p, color, 4, 8)
				end
			end
		end)
	end
end

-- Casts -------------------------------------------------------------------------------------------------

local function groundOf(p: Vector3): Vector3
	return V3(p.X, if p.Y > -8 and p.Y < 14 then 0.02 else p.Y - 3, p.Z)
end
local function flatDir(from: Vector3, to: Vector3): Vector3
	local d = V3(to.X - from.X, 0, to.Z - from.Z)
	return if d.Magnitude > 0.05 then d.Unit else V3(0, 0, -1)
end
local function turned(d: Vector3, a: number): Vector3
	return V3(d.X * cos(a) - d.Z * sin(a), 0, d.X * sin(a) + d.Z * cos(a))
end

type Cast = {
	el: string,
	from: Vector3,
	to: Vector3,
	r: number,
	range: number,
	angle: number,
	points: { any },
	mine: boolean,
}
local CASTS: { [string]: (Cast, Color3) -> () } = {
	Cone = function(c, color)
		local d = flatDir(c.from, c.to)
		local half = rad(c.angle / 2)
		if c.el == "Wind" then
			for i = 0, 2 do
				local p = mesh("crescent")
				if p then
					p.Color = color
					p.CFrame = HIDE
					local side = (i - 1) * half * 0.55
					local dir = turned(d, side)
					run(0.42, function(k)
						local e = outCubic(k)
						p.Transparency = 0.25 + 0.75 * k * k
						put(
							p,
							"crescent",
							CFrame.lookAt(c.from + dir * (2 + c.range * 0.85 * e), c.from + dir * 200)
								* CFrame.Angles(0, 0, sin(i * 2) * 0.35),
							1.2 + e * 3.2
						)
					end, function()
						p.Transparency = 0
						give("crescent", p)
					end, i * 0.05)
				end
			end
			emit("smoke", c.from + d * 6, color, 6, 20)
			emit("spark", c.from + d * 4, color, 10, 34)
			return
		end
		for i = 1, 11 do
			local a = (rnd() - 0.5) * 2 * half
			local reach = c.range * (0.35 + 0.6 * i / 11)
			local dir = turned(d, a)
			puff(
				c.from + d * 1.6 + V3(0, 0.3, 0),
				dir * reach + V3(0, rnd() * 1.6, 0),
				0.8 + reach * 0.075,
				Color3.fromRGB(255, 170, 60):Lerp(color, rnd()),
				0.38 + rnd() * 0.16,
				i * 0.012
			)
		end
		for i = 1, 3 do
			emit("fire", c.from + d * (3 + i * 4), color, 5, 9)
		end
		mark("scorch", groundOf(c.from + d * c.range * 0.55), Color3.fromRGB(70, 26, 24), 1.8, function()
			return c.range * 0.36
		end, function(k)
			return 0.3 * (1 - k)
		end)
		lamp(c.from + d * 6, color, 3, 26, 0.3)
	end,
	Zone = function(c, color)
		local g = groundOf(c.to)
		streak(c.from, g + V3(0, 1, 0), color, 0.8, 0.16, true)
		ring(g, c.r * 1.1, color)
		mark("frost", g, WHITE, 1.3, function(k)
			return c.r * math.min(1, 0.4 + outCubic(math.min(1, k * 4)) * 0.65)
		end, function(k)
			return 0.85 * (1 - k * k)
		end)
		for i = 1, 10 do
			local a = i * 2.4
			local q = c.r * 0.88 * math.sqrt(i / 10)
			local out = V3(cos(a), 0, sin(a))
			sprout(
				"crystal",
				g + out * q,
				out,
				1.35 - q / c.r * 0.6 + rnd() * 0.3,
				color:Lerp(WHITE, rnd() * 0.35),
				0.85,
				q / c.r * 0.12
			)
		end
		emit("spark", g + V3(0, 1, 0), color, 16, 18)
		emit("smoke", g + V3(0, 1, 0), Color3.fromRGB(220, 245, 255), 4, 8)
	end,
	Chain = function(c, color)
		local last = c.from
		for _, p in c.points do
			if typeof(p) == "Vector3" then
				bolt(last, p, color, 0.55)
				emit("spark", p, color, 12, 26)
				mark("star", groundOf(p), color, 0.35, function(k)
					return 2.5 + 2 * k
				end, function(k)
					return 1 - k
				end)
				lamp(p, color, 4, 20, 0.22)
				last = p
			end
		end
	end,
	Cloud = function(c, color)
		local g = groundOf(c.to)
		local vial = mesh("vial")
		if vial then
			vial.Color = color
			local spin = rnd() * 6
			run(0.2, function(k)
				local p = c.from:Lerp(g, k) + V3(0, sin(k * pi) * 7, 0)
				put(vial, "vial", CFrame.new(p) * CFrame.Angles(k * 9, spin, 0), 1.1)
			end, function()
				give("vial", vial)
				Mages.chips(g + V3(0, 0.6, 0), 6, WHITE, 18, 0.7, g.Y)
				for i = 1, 6 do
					local a = i / 6 * 2 * pi
					puff(g, V3(cos(a) * c.r * 0.6, 1.4, sin(a) * c.r * 0.6), c.r * 0.26, color, 0.6 + rnd() * 0.3)
				end
				ring(g, c.r, color)
			end)
		end
	end,
	Slam = function(c, color)
		local g = groundOf(c.to)
		local start = groundOf(c.from)
		local d = flatDir(start, g)
		local len = (g - start).Magnitude
		local n = math.floor(clamp(len / 3.4, 1, 8))
		for i = 1, n do
			sprout(
				"spike",
				start + d * (len * i / (n + 1)) + turned(d, pi / 2) * (rnd() - 0.5) * 1.6,
				d,
				0.55 + i / n * 0.35,
				color,
				0.6,
				i * 0.014
			)
		end
		for i = 1, 8 do
			local a = i / 8 * 2 * pi + rnd() * 0.4
			local out = V3(cos(a), 0, sin(a))
			sprout(
				"spike",
				g + out * c.r * 0.6,
				out,
				1.15 + rnd() * 0.5,
				color:Lerp(WHITE, rnd() * 0.2),
				0.95,
				0.11 + rnd() * 0.05
			)
		end
		later(0.11, function()
			ring(g, c.r * 1.25, color)
			mark("scorch", g, Color3.fromRGB(92, 66, 46), 2.4, function()
				return c.r * 0.9
			end, function(k)
				return 0.5 * (1 - k)
			end)
			emit("smoke", g + V3(0, 1, 0), color, 8, 16)
			Mages.chips(g + V3(0, 1, 0), 8, color, 30, 1.2, g.Y)
			Motion.shake(0.35 * nearness(g))
		end)
	end,
}

local predicted, predictedEl = 0, ""
-- The caster's own hand moves and rings out at once, before the server has answered.
function FX.predict(element: string, aim: Vector3)
	predicted, predictedEl = os.clock(), element
	local at = Mages.cast(myId(), element, aim)
	Sfx.play(element, { vol = 0.8 })
	if at then
		emit("spark", at, Art.element(element), 8, 12)
	end
	Audio.heat(0.12)
end

local function playCast(p: { [string]: any })
	local from, to = p.from, p.to
	if typeof(from) ~= "Vector3" or typeof(to) ~= "Vector3" then
		return
	end
	local el = tostring(p.el)
	local mine = p.by == myId()
	local color = Art.element(el)
	local hand: Vector3? = nil
	if mine and predictedEl == el and os.clock() - predicted < 0.6 then
		predictedEl = ""
	else
		hand = Mages.cast(p.by, el, to)
		Sfx.play(el, { at = from, vol = if mine then 0.8 else 0.4 })
	end
	local start = hand or (from + V3(0, 0.6, 0))
	local fn = CASTS[tostring(p.shape)]
	if fn then
		fn({
			el = el,
			from = start,
			to = to,
			r = tonumber(p.r) or 8,
			range = tonumber(p.range) or 22,
			angle = tonumber(p.angle) or 60,
			points = (if type(p.points) == "table" then p.points else { to }) :: { any },
			mine = mine,
		}, color)
	end
	if p.mut then
		emit("spark", start, Art.Gold, 10, 16)
	end
	if mine then
		Motion.shake(0.08)
	end
end

-- Reactions ---------------------------------------------------------------------------------------------

local KINDS: { [string]: (Vector3, Color3, number, number) -> () } = {
	Freeze = function(at, color, r)
		for i = 1, 9 do
			local a = i / 9 * 2 * pi
			local out = V3(cos(a), 0, sin(a))
			sprout("crystal", at + out * r * 0.45, out, 1.5 + rnd() * 0.7, color:Lerp(WHITE, 0.3), 1.1, rnd() * 0.06)
		end
		mark("frost", at, WHITE, 1.8, function(k)
			return r * math.min(1.1, 0.4 + k * 5)
		end, function(k)
			return 1 - k * k
		end)
		emit("spark", at + V3(0, 2, 0), color, 20, 22)
		ring(at, r * 1.2, color)
		Sfx.play("freeze", { at = at })
	end,
	Stun = function(at, color, r)
		for i = 1, 5 do
			local a = i / 5 * 2 * pi + rnd()
			bolt(at + V3(0, 2, 0), at + V3(cos(a) * r, 0.3, sin(a) * r), color, 0.5)
		end
		flash(at + V3(0, 2, 0), color, r * 0.4)
		mark("star", at, color, 0.6, function(k)
			return r * (0.7 + k * 0.5)
		end, function(k)
			return 1 - k
		end)
		ring(at, r * 1.2, color)
		lamp(at + V3(0, 3, 0), color, 5, 28, 0.3)
		Sfx.play("crackle", { at = at })
	end,
	Pull = function(at, color, r)
		Sfx.play("vortex", { at = at })
		for w = 0, 2 do
			later(w * 0.09, function()
				mark("ring", at, color, 0.35, function(k)
					return r * 1.3 * (1 - outCubic(k)) + 0.5
				end, function(k)
					return 0.3 + k * 0.7
				end, -3)
			end)
		end
		later(0.3, function()
			boom(at, color, r * 0.5, 1)
		end)
	end,
	Wall = function(at, color, r)
		for i = -3, 3 do
			sprout(
				"spike",
				at + V3(i * r * 0.28, 0, 0),
				V3(i, 0, 0.4),
				1.4 + rnd() * 0.4,
				color,
				1.4,
				math.abs(i) * 0.03
			)
		end
		emit("smoke", at + V3(0, 1, 0), color, 8, 14)
		ring(at, r, color)
	end,
	Steam = function(at, color, r)
		for i = 1, 9 do
			local a = i / 9 * 2 * pi
			puff(
				at,
				V3(cos(a) * r * 0.7, 3 + rnd() * 5, sin(a) * r * 0.7),
				r * 0.3,
				WHITE,
				0.9 + rnd() * 0.5,
				rnd() * 0.12
			)
		end
		ring(at, r * 1.1, color)
		Sfx.play("steam", { at = at })
	end,
	Slow = function(at, color, r)
		for i = 1, 8 do
			local a = i / 8 * 2 * pi
			puff(at, V3(cos(a) * r * 0.55, 0.4, sin(a) * r * 0.55), r * 0.22, color, 0.7, 0)
		end
		mark("star", at, color, 1.2, function()
			return r
		end, function(k)
			return 1 - k
		end)
		Mages.chips(at + V3(0, 1, 0), 6, color, 18, 1, at.Y)
	end,
}
KINDS.Shred = KINDS.Stun

local function playReact(p: { [string]: any })
	if p.urn then
		FX.guide(nil)
	end
	local pos = p.pos
	if typeof(pos) ~= "Vector3" then
		return
	end
	local rgb = p.color
	local color = if type(rgb) == "table"
		then Color3.fromRGB(tonumber(rgb[1]) or 255, tonumber(rgb[2]) or 255, tonumber(rgb[3]) or 255)
		else Art.Gold
	local r = clamp(tonumber(p.r) or 6, 5, 18)
	local tier = clamp(tonumber(p.tier) or 1, 1, 3)
	local at = groundOf(pos)
	local mine = p.by == myId()
	local close = nearness(at)
	if p.name == "Shattered" then
		Mages.chips(at + V3(0, 3, 0), 16, Art.Porcelain, 26, 1.8, at.Y)
		emit("smoke", at + V3(0, 2, 0), Art.Porcelain, 8, 12)
		Sfx.play("shatter", { at = pos } :: any)
		Motion.shake(0.3 * close)
		return
	end
	local kind = tostring(p.kind)
	local special = KINDS[kind]
	if special and not p.urn then
		special(at, color, r, tier)
	else
		boom(at, color, if p.urn then r * 1.15 else r * 0.85, if p.urn then 3 else tier)
		if kind == "Launch" or kind == "Tornado" then
			puff(at, V3(0, 14, 0), r * 0.35, color, 0.7)
			puff(at, V3(0, 9, 0), r * 0.42, color, 0.6, 0.04)
		elseif kind == "Burn" then
			emit("fire", at + V3(0, 1, 0), color, 16, 14)
		end
	end
	local chain = tonumber(p.chain)
	if p.urn then
		Mages.chips(at + V3(0, 2, 0), 10, Art.Porcelain, 40, 1.6, at.Y)
		if type(p.thrown) == "table" then
			for _, id in p.thrown do
				comet(tostring(id), color)
			end
		end
	end
	Audio.react(
		tostring(p.name),
		pos,
		if p.urn then math.min(1, 0.7 + (chain or 1) * 0.06) else 0.25 + tier * 0.25,
		mine or p.tune == true,
		p.urn ~= nil
	)
	Motion.shake((0.18 + tier * 0.16 + (if p.urn then 0.35 else 0)) * close)
	if mine then
		Motion.kickFov(if p.urn then 7 else 2 + tier * 1.4)
		Audio.heat(0.2 + tier * 0.12)
	end
	Scenery.pulse(color, tier * 0.5 + (if p.urn then 1 else 0))
	if mine then
		FX.onReaction(tostring(p.name), color, chain, p.urn ~= nil)
	end
end

-- Numbers -----------------------------------------------------------------------------------------------

type Num = { gui: BillboardGui, label: TextLabel, at: Attachment, scale: UIScale, busy: number }
local nums: { Num } = {}
local function number(pos: Vector3, text: string, color: Color3, size: number)
	local best = nums[1]
	for _, n in nums do
		if n.busy < best.busy then
			best = n
		end
	end
	if not best then
		return
	end
	local now = os.clock()
	best.busy = now
	best.label.Text = text
	best.label.TextColor3 = color
	best.label.TextSize = size
	best.gui.Enabled = true
	local side = (rnd() - 0.5) * 5
	run(0.75, function(k)
		if best.busy ~= now then
			return
		end
		best.at.WorldPosition = pos + V3(side * k, 2.5 + 5.5 * outCubic(k), 0)
		best.scale.Scale = if k < 0.12 then 0.4 + k / 0.12 * 1 elseif k < 0.25 then 1.4 - (k - 0.12) / 0.13 * 0.4 else 1
		local fade = clamp((k - 0.65) / 0.35, 0, 1)
		best.label.TextTransparency = fade
		local s = best.label:FindFirstChildOfClass("UIStroke")
		if s then
			s.Transparency = fade
		end
	end, function()
		if best.busy == now then
			best.gui.Enabled = false
		end
	end)
end
local function buildNumbers()
	local base = Instance.new("Part")
	base.Transparency = 1
	base.Size = Vector3.one * 0.1
	setup(base)
	base.CFrame = CFrame.new()
	local pg = LocalPlayer:WaitForChild("PlayerGui", 10)
	for i = 1, 14 do
		local at = Instance.new("Attachment")
		at.Parent = base
		local g = Instance.new("BillboardGui")
		g.Name = "Number"
		g.Size = UDim2.fromOffset(160, 60)
		g.AlwaysOnTop = true
		g.LightInfluence = 0
		g.Adornee = at
		g.Enabled = false
		g.ResetOnSpawn = false
		g.Parent = pg
		local l = Instance.new("TextLabel")
		l.BackgroundTransparency = 1
		l.AnchorPoint = V2(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5, 0.5)
		l.Size = UDim2.fromScale(1, 1)
		l.FontFace = Theme.Bold
		l.Text = ""
		l.Parent = g
		local s = Instance.new("UIStroke")
		s.Color = Theme.Ink
		s.Thickness = 2.5
		s.Parent = l
		local sc = Instance.new("UIScale")
		sc.Parent = l
		nums[i] = { gui = g, label = l, at = at, scale = sc, busy = 0 }
	end
end

-- Payloads ----------------------------------------------------------------------------------------------

local telegraphs: { [string]: number } = {}
local function telegraph(p: { [string]: any })
	local pos, r, secs = p.pos, tonumber(p.r) or 10, tonumber(p.seconds) or 1
	if typeof(pos) ~= "Vector3" then
		return
	end
	local at = groundOf(pos)
	telegraphs[tostring(p.id)] = os.clock()
	mark("rune", at, Art.Pink, secs, function()
		return r
	end, function(k)
		return 0.65 + 0.35 * sin(k * 30)
	end, 1.6)
	mark("disc", at, Art.Pink, secs, function(k)
		return r * k
	end, function()
		return 0.42
	end)
	Sfx.play("warn", { at = pos })
	local target = Mages.position(p.id)
	if target then
		Mages.cast(p.id, "", at)
	end
end

-- The Catalyst: two flasks spiral up from the mage's hands, circle each other over the target,
-- drag the crowd in and come down as one star.
local function rgbOf(v: any, other: Color3): Color3
	return if type(v) == "table"
		then Color3.fromRGB(tonumber(v[1]) or 255, tonumber(v[2]) or 255, tonumber(v[3]) or 255)
		else other
end
local function pour(p: { [string]: any })
	local pos, from = p.pos, p.from
	if typeof(pos) ~= "Vector3" or typeof(from) ~= "Vector3" then
		return
	end
	local wait, r = tonumber(p.wait) or 1, tonumber(p.r) or 13
	local a, b = Art.element(tostring(p.a)), Art.element(tostring(p.b))
	local at = groundOf(pos)
	local team = tonumber(LocalPlayer:GetAttribute("Team")) or 0
	local mine = p.by == myId()
	local foe = not mine and (team == 0 or p.team ~= team)
	mark("rune", at, if foe then Art.Pink else a, wait, function(k)
		return r * (0.6 + 0.4 * outCubic(math.min(1, k * 3)))
	end, function(k)
		return 0.75 + 0.25 * sin(k * 30)
	end, 2.4)
	mark("rune", at, if foe then Art.Pink else b, wait, function(k)
		return r * 0.7 * (0.6 + 0.4 * outCubic(math.min(1, k * 3)))
	end, function()
		return 0.8
	end, -3.4)
	mark("disc", at, if foe then Art.Pink else a:Lerp(b, 0.5), wait, function(k)
		return r * k
	end, function()
		return if foe then 0.42 else 0.3
	end)
	for w = 0, 2 do
		later(wait - 0.34 + w * 0.08, function()
			mark("ring", at, if w == 1 then b else a, 0.26, function(k)
				return r * 1.25 * (1 - outCubic(k)) + 0.5
			end, function(k)
				return 0.4 + k * 0.6
			end, -3)
		end)
	end
	Mages.cast(p.by, tostring(p.b), at)
	Mages.panic(at, r, wait, p.by, tonumber(p.team))
	Sfx.play("vortex", { at = pos, vol = if mine then 1 else 0.7 })
	if foe then
		Sfx.play("warn", { at = pos })
	end
	if mine then
		Sfx.play("Wind", { vol = 0.5 })
		Motion.kickFov(-5)
		Sfx.duck(0.7, wait + 0.3, 1.2)
	end
	local hang = at + V3(0, 15, 0)
	local flasks = { mesh("vial"), mesh("vial") }
	local colors = { a, b }
	local last, shed = { from, from }, 0
	run(wait, function(k, dt)
		shed += dt
		local drop = clamp((k - 0.86) / 0.14, 0, 1)
		local rise = outCubic(math.min(1, k / 0.62))
		local mid = (from + V3(0, 3, 0)):Lerp(hang, rise) + V3(0, sin(rise * pi) * 6, 0)
		mid = mid:Lerp(at, drop * drop)
		local wide = 3.6 * sin(clamp(k * 1.5, 0, 1) * pi / 2) * (1 - drop) * (1 - 0.55 * clamp((k - 0.5) / 0.36, 0, 1))
		local turn = k * k * 21 + 1
		for i, f in flasks do
			local s = if i == 1 then 1 else -1
			local where = mid + V3(cos(turn) * wide * s, sin(turn * 2) * 0.6 * s, sin(turn) * wide * s)
			if f then
				f.Color = colors[i]
				put(f, "vial", CFrame.new(where) * CFrame.Angles(turn * 0.6 * s, turn, 0.5 * s), 1.7)
			end
			if (where - last[i]).Magnitude > 0.5 then
				streak(last[i], where, colors[i], 0.9, 0.34, true)
				last[i] = where
			end
			if shed > 0.05 then
				emit("spark", where, colors[i], 2, 7)
			end
		end
		if shed > 0.05 then
			shed = 0
		end
	end, function()
		for _, f in flasks do
			if f then
				give("vial", f)
			end
		end
	end)
end

local function grand(p: { [string]: any })
	local pos = p.pos
	if typeof(pos) ~= "Vector3" then
		return
	end
	local at, r = groundOf(pos), tonumber(p.r) or 13
	local a, b = Art.element(tostring(p.a)), Art.element(tostring(p.b))
	local color = rgbOf(p.color, a:Lerp(b, 0.5))
	local close, mine = nearness(at), p.by == myId()
	-- A column of both colours that can be seen from any isle.
	for i, c in { a, b, WHITE } do
		streak(at, at + V3(0, 90, 0), c, if i == 3 then 1.6 else 6 - i * 1.4, 0.42 + i * 0.04)
	end
	flash(at + V3(0, 4, 0), WHITE, r * 1.1)
	boom(at, a, r * 0.8, 3)
	later(0.07, function()
		boom(at, b, r, 3)
		ring(at, r * 1.9, a, 0.7)
	end)
	later(0.16, function()
		ring(at, r * 2.4, b, 0.8)
	end)
	for i = 1, 14 do
		local d = i / 14 * 2 * pi + rnd() * 0.3
		local out = V3(cos(d), 0.25 + rnd() * 0.5, sin(d))
		streak(at + out * r * 0.35, at + out * r * (1 + rnd() * 0.5), if i % 2 == 0 then a else b, 0.8, 0.3)
	end
	for i = 1, 5 do
		puff(at, V3(0, 5 + i * 5, 0), r * (0.42 - i * 0.045), if i % 2 == 0 then a else b, 0.8 + i * 0.06, i * 0.03)
	end
	Mages.chips(at + V3(0, 2, 0), 18, color:Lerp(WHITE, 0.4), 46, 1.4, at.Y)
	lamp(at + V3(0, 7, 0), color, 9, 60, 0.6)
	if type(p.thrown) == "table" then
		for i, id in p.thrown do
			comet(tostring(id), if i % 2 == 0 then a else b)
		end
	end
	Sfx.play("blast", { at = pos, power = 1, pitch = 0.7, vol = 1.2, range = 220 } :: any)
	Sfx.play("thunder", { at = pos, vol = 0.6 })
	Sfx.play(tostring(p.a), { at = pos, vol = 0.6, power = 1 })
	Sfx.play(tostring(p.b), { at = pos, vol = 0.6, power = 1 })
	Motion.shake(1 * close)
	Scenery.pulse(color, 2)
	if close > 0.35 then
		Scenery.impact(close)
	end
	if mine then
		Motion.kickFov(11)
		Audio.heat(0.6)
		FX.onGrand(tostring(p.name), color)
	end
end

local function push(v: Vector3, isDash: boolean)
	local char = LocalPlayer.Character
	local root = if char then char:FindFirstChild("HumanoidRootPart") else nil
	if not char or not root or not root:IsA("BasePart") then
		return
	end
	if isDash then
		root.AssemblyLinearVelocity = V3(v.X, math.max(root.AssemblyLinearVelocity.Y, 6), v.Z)
		Sfx.play("dash")
		Motion.kickFov(6)
		local back = if v.Magnitude > 1 then -v.Unit else Vector3.zAxis
		for i = 1, 5 do
			puff(
				root.Position - V3(0, 2, 0) + V3((rnd() - 0.5) * 2, rnd(), (rnd() - 0.5) * 2),
				back * (2 + i),
				0.9,
				WHITE,
				0.35 + rnd() * 0.15,
				i * 0.02
			)
		end
	else
		local hum = char:FindFirstChildOfClass("Humanoid")
		if hum and v.Magnitude > 45 then
			hum:ChangeState(Enum.HumanoidStateType.Freefall)
		end
		root.AssemblyLinearVelocity = v
		if v.Magnitude > 40 then
			Motion.shake(0.4)
		end
	end
end

local weatherPart: Part? = nil
local function setWeather(name: string)
	if weatherPart then
		weatherPart:Destroy()
		weatherPart = nil
	end
	if name == "" or name == "Clear" or name == "nil" then
		return
	end
	local p = Instance.new("Part")
	p.Size = V3(80, 1, 80)
	p.Transparency = 1
	setup(p)
	local e = Instance.new("ParticleEmitter")
	e.EmissionDirection = Enum.NormalId.Bottom
	e.LightInfluence = 0.5
	if name == "Rain" then
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = NumberSequence.new(3)
		e.Size = NumberSequence.new(0.35)
		e.Speed = NumberRange.new(80, 95)
		e.Lifetime = NumberRange.new(0.6)
		e.Rate = 190
		e.Color = ColorSequence.new(Color3.fromRGB(190, 226, 245))
		e.Transparency = NumberSequence.new(0.35)
	elseif name == "Snow" then
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Size = NumberSequence.new(0.5)
		e.Speed = NumberRange.new(9, 16)
		e.Lifetime = NumberRange.new(3)
		e.Rate = 70
		e.SpreadAngle = V2(25, 25)
		e.Color = ColorSequence.new(WHITE)
		e.Transparency = seq(0.1, 0.2, 1)
	else
		local hot = name == "Heatwave"
		e.Texture = if hot
			then "rbxasset://textures/particles/sparkles_main.dds"
			else "rbxasset://textures/particles/smoke_main.dds"
		e.Size = if hot then seq(0.3, 0.6, 0) else seq(4, 8, 10)
		e.Speed = NumberRange.new(3, 9)
		e.Lifetime = NumberRange.new(2.4)
		e.Rate = if hot then 45 else 12
		e.SpreadAngle = V2(80, 80)
		e.Color = ColorSequence.new(if hot then Art.element("Fire") else Color3.fromRGB(172, 196, 96))
		e.Transparency = if hot then seq(0, 0.2, 1) else seq(1, 0.72, 1)
	end
	e.Parent = p
	weatherPart = p
	Sfx.play("thunder")
end

function FX.handle(p: any)
	if type(p) ~= "table" then
		return
	end
	local t = p.t
	if t == "cast" then
		playCast(p)
	elseif t == "react" then
		playReact(p)
	elseif t == "pour" then
		pour(p)
	elseif t == "grand" then
		grand(p)
	elseif t == "hit" then
		local mine = p.by == myId()
		local onMe = p.id == myId()
		local pos = p.pos
		if typeof(pos) ~= "Vector3" then
			return
		end
		Mages.hurt(p.id, if p.by then Mages.position(p.by) else nil)
		local n = math.floor((tonumber(p.n) or 0) + 0.5)
		if mine and n > 0 then
			number(
				pos,
				tostring(n),
				if p.react then Color3.fromRGB(255, 214, 92) else Art.Porcelain,
				if p.react then 40 else 30
			)
			Sfx.play("tick", { vol = 0.8 })
		elseif onMe and n > 0 then
			number(pos, `-{n}`, Color3.fromRGB(255, 120, 130), 28)
			Sfx.play("ouch")
			Motion.shake(0.3)
			Audio.heat(0.15)
		end
		if mine or onMe or nearness(pos) > 0.6 then
			emit("spark", pos, Art.Porcelain, 5, 18)
		end
	elseif t == "ko" then
		local pos = p.pos
		if typeof(pos) == "Vector3" then
			Mages.shatter(p.id, pos)
			if p.by ~= p.id then
				Mages.cheer(p.by)
			end
			ring(groundOf(pos), 7, Art.Porcelain)
			emit("smoke", pos, Art.Porcelain, 6, 10)
			Sfx.play("shatter", { at = pos } :: any)
			if p.by == myId() then
				Motion.shake(0.3)
				emit("spark", pos, Art.Gold, 24, 30)
				Sfx.play("trophy")
			end
		end
	elseif t == "telegraph" then
		telegraph(p)
	elseif t == "slam" then
		if typeof(p.pos) == "Vector3" then
			local at = groundOf(p.pos)
			local r = tonumber(p.r) or 12
			boom(at, Art.Pink, r * 0.7, 2)
			for i = 1, 9 do
				local a = i / 9 * 2 * pi
				local out = V3(cos(a), 0, sin(a))
				sprout("spike", at + out * r * 0.8, out, 1.5, Art.Porcelain, 0.8, 0)
			end
			Sfx.play("blast", { at = p.pos, pitch = 0.75 } :: any)
			Motion.shake(0.9 * nearness(at))
		end
	elseif t == "aura" then
		if typeof(p.pos) == "Vector3" and type(p.aura) == "string" then
			emit("spark", p.pos, Art.element(p.aura), 6, 10)
		end
	elseif t == "bank" then
		if typeof(p.pos) == "Vector3" then
			emit("spark", p.pos, Art.Gold, 26, 22)
			ring(groundOf(p.pos), 6, Art.Gold, 0.7)
			if p.by == myId() then
				Sfx.play("bank")
				FX.onBank(p.pos)
			end
		end
	elseif t == "mutation" then
		local at = Mages.position(p.by)
		if at then
			local c = if type(p.color) == "table" then Color3.fromRGB(p.color[1], p.color[2], p.color[3]) else Art.Gold
			emit("spark", at, c, 40, 34)
			ring(groundOf(at), 12, c, 0.9)
			Scenery.pulse(c, 1.5)
			Sfx.play("mutation", { vol = if p.by == myId() then 1 else 0.4 })
		end
	elseif t == "weather" then
		setWeather(tostring(p.weather))
	elseif t == "impulse" and typeof(p.v) == "Vector3" then
		push(p.v, false)
	elseif t == "dash" and typeof(p.v) == "Vector3" then
		push(p.v, true)
	elseif t == "splash" and typeof(p.pos) == "Vector3" then
		local at = V3(p.pos.X, -29.6, p.pos.Z)
		for i = 1, 8 do
			local a = i / 8 * 2 * pi
			puff(at, V3(cos(a) * 5, 5 + rnd() * 7, sin(a) * 5), 1.6 + rnd(), WHITE, 0.7 + rnd() * 0.4)
		end
		puff(at, V3(0, 20, 0), 3, WHITE, 0.9)
		puff(at, V3(0, 11, 0), 3.6, WHITE, 0.8)
		for w = 0, 2 do
			later(w * 0.16, function()
				ring(at, 14, WHITE, 1.1)
			end)
		end
		Sfx.play("splash", { at = p.pos, vol = 1.2, range = 200 })
	end
end

-- Lingering things --------------------------------------------------------------------------------------

type Linger = { step: (number, number) -> (), stop: () -> () }
local lingers: { [Instance]: Linger } = {}

local function keepPart(name: string, color: Color3): MeshPart?
	local p = mesh(name)
	if p then
		p.Color = color
	end
	return p
end

local HAZARDS: { [string]: (BasePart, number, Color3) -> Linger } = {
	tornado = function(src, r, color)
		local spirals: { MeshPart } = {}
		for i = 1, 3 do
			local m = keepPart("tornado", if i == 2 then color:Lerp(WHITE, 0.6) else color)
			if m then
				m.Transparency = 0.12
				spirals[i] = m
			end
		end
		local snd = Sfx.loop({ s = "air", pitch = 1, vol = 0.5, low = -4, trem = 5 }, src, "world")
		local born, tick = os.clock(), 0
		return {
			step = function(t, dt)
				local k = clamp((t - born) / 0.35, 0.02, 1)
				local base = CFrame.new(src.Position.X, 0.1, src.Position.Z)
				for i, m in spirals do
					put(
						m,
						"tornado",
						base * CFrame.Angles(sin(t * 3 + i) * 0.07, t * (9 + i * 1.7) + i * 2.1, cos(t * 2.6) * 0.07),
						r / 5 * k * (0.75 + i * 0.13),
						(0.9 + i * 0.14) * k
					)
				end
				tick -= dt
				if tick < 0 then
					tick = 0.14
					local a = rnd() * 6
					puff(
						base * V3(cos(a) * r * 0.5, 0.4, sin(a) * r * 0.5),
						V3(-sin(a) * 4, 3, cos(a) * 4),
						1.1,
						WHITE,
						0.5
					)
				end
			end,
			stop = function()
				snd.stop(0.3)
				for _, m in spirals do
					m.Transparency = 0
					give("tornado", m)
				end
			end,
		}
	end,
	cloud = function(src, r, color)
		local tick = 0
		return {
			step = function(_, dt)
				tick -= dt
				if tick < 0 then
					tick = 0.17
					local a, q = rnd() * 6.28, math.sqrt(rnd()) * r * 0.85
					puff(
						V3(src.Position.X + cos(a) * q, 0.4, src.Position.Z + sin(a) * q),
						V3(0, 1.8 + rnd() * 2, 0),
						1.4 + rnd() * 1.3,
						color,
						1.1 + rnd() * 0.5
					)
					mark("disc", V3(src.Position.X, 0, src.Position.Z), color, 0.5, function()
						return r
					end, function(k)
						return 0.16 * sin(k * pi)
					end)
				end
			end,
			stop = function() end,
		}
	end,
	wall = function(src, r, color)
		local parts: { MeshPart } = {}
		local cfs: { CFrame } = {}
		for i = -4, 4 do
			local m = keepPart("spike", color:Lerp(WHITE, rnd() * 0.2))
			if m then
				table.insert(parts, m)
				table.insert(
					cfs,
					CFrame.new(i * r * 0.23, -4, (rnd() - 0.5) * 1.2)
						* CFrame.Angles((rnd() - 0.5) * 0.3, rnd() * 6, -i * 0.05)
				)
			end
		end
		local born = os.clock()
		return {
			step = function(t)
				local k = outCubic(clamp((t - born) / 0.3, 0.02, 1))
				for i, m in parts do
					put(m, "spike", src.CFrame * cfs[i], 1.6 + (i % 3) * 0.2, (1.8 + (i % 2) * 0.4) * k)
				end
			end,
			stop = function()
				Mages.chips(src.Position - V3(0, 2, 0), 10, color, 20, 1.4)
				for _, m in parts do
					give("spike", m)
				end
			end,
		}
	end,
}

local function addLinger(tag: string, make: (BasePart) -> Linger?)
	local function add(inst: Instance)
		if inst:IsA("BasePart") and not lingers[inst] and inst:IsDescendantOf(Workspace) then
			local l = make(inst)
			if l then
				lingers[inst] = l
			end
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(add)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(function(inst)
		local l = lingers[inst]
		if l then
			lingers[inst] = nil
			l.stop()
		end
	end)
	for _, inst in CollectionService:GetTagged(tag) do
		add(inst)
	end
end

local lock: Model? = nil
local lockMark: Part? = nil
local lockHidden = true
function FX.setLockTarget(model: Model?)
	if model ~= lock then
		lock = model
		Mages.setLocked(model)
	end
end
local function stepLock(t: number)
	local m = lockMark
	if not m then
		if not marks.lock then
			return
		end
		m = Instance.new("Part")
		m.Transparency = 1
		setup(m)
		local d = Instance.new("Decal")
		d.Face = Enum.NormalId.Top
		d.ColorMapContent = marks.lock
		d.Color3 = Art.Pink
		d.Parent = m
		lockMark = m
		lockHidden = false
	end
	local target = if lock and lock.Parent then Mages.freeAt(lock) else nil
	if target and m then
		lockHidden = false
		local s = (if lock and lock:GetAttribute("Boss") then 13 else 6.4) + sin(t * 6) * 0.25
		m.Size = V3(s, 0.05, s)
		m.CFrame = CFrame.new(target.X, 0.2, target.Z) * CFrame.Angles(0, t * 1.2, 0)
	elseif m and not lockHidden then
		lockHidden = true
		m.CFrame = HIDE
	end
end

-- A beacon over the one thing worth walking to: a flask bobbing above a turning rune.
local guideAt: Vector3? = nil
local guideBank = false
local guide: { root: Part, gui: BillboardGui, flame: ImageLabel, shard: ImageLabel, decal: Decal, shafts: { Beam } }? =
	nil
function FX.guide(at: Vector3?, bank: boolean?)
	guideAt = at
	guideBank = bank == true
	if not at or guide or not marks.rune then
		return
	end
	local p = Instance.new("Part")
	p.Transparency = 1
	setup(p)
	local d = Instance.new("Decal")
	d.Face = Enum.NormalId.Top
	d.ColorMapContent = marks.rune
	d.Color3 = Art.Element.Fire
	d.Parent = p
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a1.Position = V3(0, 34, 0)
	a0.Parent, a1.Parent = p, p
	-- Three nested shafts read as one soft column of light.
	local shafts: { Beam } = {}
	for i, w in { 1.5, 3.4, 6.6 } do
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.Width0, beam.Width1 = w, w * 0.6
		beam.FaceCamera = true
		beam.LightInfluence = 0
		beam.LightEmission = 0.2 -- it stands before a bright sky, where added light would vanish
		beam.Color = ColorSequence.new(Color3.fromRGB(255, 172, 30), Color3.fromRGB(255, 206, 80))
		beam.Transparency = NumberSequence.new(({ 0.12, 0.55, 0.76 })[i], 1)
		beam.Parent = p
		table.insert(shafts, beam)
	end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(104, 132)
	g.LightInfluence = 0
	g.AlwaysOnTop = true
	g.Adornee = p
	g.Parent = p
	local disc = Theme.image(g, "disc", UDim2.fromOffset(84, 84), UDim2.new(0.5, 0, 0, 46), nil, Vector2.new(0.5, 0.5))
	local flame =
		Theme.glyph(disc, "Fire", 54, UDim2.new(0.5, 0, 0.5, -2), Theme.elementInk("Fire"), Vector2.new(0.5, 0.5))
	local shard =
		Theme.image(disc, "shardIcon", UDim2.fromOffset(56, 56), UDim2.fromScale(0.5, 0.48), nil, Vector2.new(0.5, 0.5))
	local arrow = Icons.make(g, "chevron-large-down", 40, Theme.Porcelain)
	arrow.AnchorPoint = V2(0.5, 0)
	arrow.Position = UDim2.new(0.5, 0, 0, 88)
	guide = { root = p, gui = g, flame = flame, shard = shard, decal = d, shafts = shafts }
end
local guideHidden = false
local function stepGuide(t: number)
	local g = guide
	if not g then
		return
	end
	local at = guideAt
	if at then
		if guideHidden then
			guideHidden = false
			g.gui.Enabled = true
			for _, b in g.shafts do
				b.Enabled = true
			end
		end
		g.flame.Visible, g.shard.Visible = not guideBank, guideBank
		g.decal.Color3 = if guideBank then Theme.Sea else Art.Element.Fire
		local s = 11 + sin(t * 4) * 0.7
		g.root.Size = V3(s, 0.05, s)
		g.root.CFrame = CFrame.new(at.X, 0.2, at.Z) * CFrame.Angles(0, t * 0.7, 0)
		g.gui.StudsOffsetWorldSpace = V3(0, 9.5 + math.abs(sin(t * 3.2)) * 1.1, 0)
	elseif not guideHidden then
		guideHidden = true
		g.gui.Enabled = false
		for _, b in g.shafts do
			b.Enabled = false
		end
		g.root.CFrame = HIDE
	end
end

-- Templates ---------------------------------------------------------------------------------------------

local function buildMeshes()
	local white = WHITE
	local list: { [string]: () -> MeshPart? } = {
		crystal = function()
			local b = Mesh.new()
			b:lathe({ V2(0.5, -0.3), V2(0.62, 1.6), V2(0.2, 2.8), V2(0, 3) }, 6, nil, white)
			b:lathe(
				{ V2(0.3, -0.2), V2(0.36, 0.9), V2(0, 1.7) },
				5,
				CFrame.new(0.5, 0, 0.2) * CFrame.Angles(0.2, 0, -0.4),
				white
			)
			b:lathe(
				{ V2(0.26, -0.2), V2(0.3, 0.7), V2(0, 1.3) },
				5,
				CFrame.new(-0.4, 0, 0.35) * CFrame.Angles(0.35, 0, 0.35),
				white
			)
			b:shade({ low = 0.66, high = 1.15, under = 0.1, grain = 0.03, tint = Color3.fromRGB(40, 90, 170) })
			return b:build({ smooth = 0, material = Enum.Material.SmoothPlastic, reflectance = 0.12 })
		end,
		spike = function()
			local b = Mesh.new()
			b:blob(V3(1.8, 4.4, 1.7), 1, CFrame.new(0, 1.3, 0), white, function(d)
				return (if d.Y > 0 then 1 - d.Y * 0.12 else 1) * (0.86 + 0.28 * ((d.X * 7.3 + d.Z * 5.1) % 1))
			end)
			b:shade({ low = 0.6, high = 1.12, under = 0.2, grain = 0.08, tint = Color3.fromRGB(60, 50, 90) })
			return b:build({ smooth = 0, material = Enum.Material.SmoothPlastic })
		end,
		crescent = function()
			local b = Mesh.new()
			local path = {}
			for i = 0, 14 do
				local a = rad(-62 + 124 * i / 14)
				path[i + 1] = V3(sin(a) * 2, 0, 1 - cos(a) * 2)
			end
			b:tube(path, function(t)
				return 0.02 + 0.24 * sin(t * pi)
			end, 6, white)
			return b:build({ smooth = 60, material = Enum.Material.SmoothPlastic })
		end,
		vial = function()
			local b = Mesh.new()
			b:lathe(
				{ V2(0, -0.8), V2(0.6, -0.6), V2(0.72, -0.1), V2(0.5, 0.35), V2(0.22, 0.5), V2(0.24, 0.85) },
				12,
				nil,
				white
			)
			b:lathe({ V2(0.3, 0.8), V2(0.3, 1.05), V2(0, 1.1) }, 10, nil, Art.Gold)
			return b:build({ smooth = 40, material = Enum.Material.SmoothPlastic, reflectance = 0.1 })
		end,
		tornado = function()
			local b = Mesh.new()
			for arm = 0, 1 do
				local path = {}
				for i = 0, 34 do
					local t = i / 34
					local a = t * 5.2 * pi / 1.4 + arm * pi
					local r = 0.9 + t ^ 1.3 * 4.1
					path[i + 1] = V3(cos(a) * r, 0.2 + t * 11, sin(a) * r)
				end
				b:tube(path, function(t)
					return 0.06 + 0.62 * sin(clamp(t * 1.05, 0, 1) * pi) ^ 0.7 * (0.5 + t * 0.6)
				end, 6, white)
			end
			b:shade({ low = 0.8, high = 1.08, under = 0.2, grain = 0 })
			return b:build({ smooth = 70, material = Enum.Material.SmoothPlastic })
		end,
		shard = function()
			local b = Mesh.new()
			b:extrude(
				{ V2(0, 1), V2(-0.62, 0.3), V2(-0.4, -0.72), V2(0.3, -0.9), V2(0.7, 0.1) },
				0.34,
				0.1,
				nil,
				Color3.fromRGB(66, 178, 214)
			)
			b:extrude(
				{ V2(0, 0.66), V2(-0.36, 0.2), V2(-0.22, -0.42), V2(0.18, -0.52), V2(0.42, 0.08) },
				0.46,
				0.06,
				nil,
				Color3.fromRGB(196, 244, 250)
			)
			b:shade({ low = 0.75, high = 1.1, under = 0.1, grain = 0 })
			return b:build({ smooth = 20, material = Enum.Material.SmoothPlastic, reflectance = 0.12 })
		end,
	}
	for k, v in Mesh.all(list) do
		T[k] = v
	end
end

local function buildMarks()
	local S = 128
	local function polar(fn: (number, number) -> number): Content?
		return Paint.image(S, S, function(x, y)
			local dx, dy = (x - S / 2) / (S / 2), (y - S / 2) / (S / 2)
			local r = math.sqrt(dx * dx + dy * dy)
			return 1, 1, 1, clamp(fn(r, math.atan2(dy, dx)), 0, 1)
		end)
	end
	local function band(r: number, at: number, w: number): number
		return clamp((w - math.abs(r - at)) * 30 + 0.5, 0, 1)
	end
	local list: { [string]: (number, number) -> number } = {
		ring = function(r, a)
			local rough = Paint.fbm(cos(a) * 3, sin(a) * 3, 4, 2) * 0.05
			return band(r, 0.86 + rough, 0.06)
				+ band(r, 0.72, 0.012) * 0.7
				+ clamp(1 - math.abs(r - 0.8) * 5, 0, 1) * 0.25
		end,
		star = function(r, a)
			local spoke = 0.46 + 0.4 * math.abs(cos(a * 5)) ^ 3 + 0.12 * math.abs(cos(a * 5 + pi / 2)) ^ 6
			return clamp((spoke - r) * 22, 0, 1) * (0.45 + 0.55 * clamp(r * 1.6, 0, 1))
		end,
		scorch = function(r, a)
			local edge = 0.72 + Paint.fbm(cos(a) * 2.4, sin(a) * 2.4, 11, 3) * 0.3
			return clamp((edge - r) * 4, 0, 1)
		end,
		frost = function(r, a)
			local arm = math.abs(((a / (pi / 3)) % 1) - 0.5) * 2 -- 1 on each of six arms
			local v = clamp((arm - (0.86 + r * 0.06)) * 14, 0, 1) * clamp((0.98 - r) * 9, 0, 1)
			local twig = band((r * 5) % 1, 0.5 + (1 - arm) * 0.9, 0.09)
				* clamp((arm - 0.45) * 8, 0, 1)
				* clamp((0.92 - r) * 9, 0, 1)
			return math.max(v, twig * 0.85, clamp(1 - r, 0, 1) * 0.45, band(r, 0.93, 0.02) * 0.6)
		end,
		disc = function(r)
			return clamp((0.97 - r) * 30, 0, 1)
		end,
		rune = function(r, a)
			local tick = if math.abs(((a / (pi / 12)) % 1) - 0.5) < 0.16 then 1 else 0
			return band(r, 0.95, 0.03)
				+ band(r, 0.8, 0.014)
				+ tick * band(r, 0.875, 0.045)
				+ clamp((0.95 - r) * 30, 0, 1) * 0.14
		end,
		lock = function(r, a)
			local gap = if ((a / (pi / 2)) % 1) < 0.68 then 1 else 0
			local tip = clamp((0.16 - math.abs(((a / (pi / 2)) % 1) - 0.84) * 0.9) * 12, 0, 1) * band(r, 0.8, 0.1)
			return band(r, 0.88, 0.05) * gap + tip * 0.9
		end,
	}
	for name, fn in list do
		local c = polar(fn)
		if c then
			marks[name] = c
		end
	end
end

function FX.start()
	folder = Instance.new("Folder")
	folder.Name = "FX"
	folder.Parent = Workspace
	buildEmitters()
	Blaze.build()
	buildMeshes()
	buildMarks()
	buildNumbers()
	addLinger("Hazard", function(src)
		local make = HAZARDS[tostring(src:GetAttribute("Kind"))]
		local tint = src:GetAttribute("Tint")
		return if make
			then make(src, tonumber(src:GetAttribute("Radius")) or 6, if typeof(tint) == "Color3" then tint else WHITE)
			else nil
	end)
	addLinger("Orb", function(src)
		local m = keepPart("shard", WHITE)
		if not m then
			return nil
		end
		local seed, born = rnd() * 6, os.clock()
		return {
			step = function(t)
				local k = clamp((t - born) / 0.4, 0.05, 1)
				local hop = sin(k * pi) * 3
				put(
					m,
					"shard",
					CFrame.new(src.Position + V3(0, sin(t * 2.6 + seed) * 0.35 + hop, 0))
						* CFrame.Angles(0, t * 2.4 + seed, 0.2),
					0.95 * k
				)
			end,
			stop = function()
				emit("spark", m.Position, Art.Sea, 8, 14)
				give("shard", m)
			end,
		}
	end)
	RunService.RenderStepped:Connect(function(dt)
		local t = os.clock()
		stepJobs(dt)
		for _, l in lingers do
			l.step(t, dt)
		end
		stepLock(t)
		stepGuide(t)
		local w, cam = weatherPart, Workspace.CurrentCamera
		if w and cam then
			w.CFrame = CFrame.new(cam.CFrame.Position + V3(0, 26, 0) + cam.CFrame.LookVector * 26)
		end
	end)
	setWeather(tostring(Workspace:GetAttribute("Weather") or ""))
end

return FX
