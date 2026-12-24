--!strict
--[[ People: your relatives during the round, both families at the end. Look/Doll draws them, this file moves them.

  local p = Folk.new(name, family, parent)        never yields: the doll appears as soon as it is drawn
  p:place(position of the feet, yaw, speed, dt)   call it every frame
  p:light(on)  p:jump()  p:fade(0 to 1)  p:destroy()
  p:look(yaw, pitch)  turns the head, seen from the body; p:look() = where it likes      p:wave(on)  lifts the left hand
  Folk.load()                                     draws everybody ahead of time, yields ]]
local Doll = require(script.Parent.Doll)
local Lantern = require(script.Parent.Lantern)
local Make = require(script.Parent.Make)
local Paint = require(script.Parent.Paint)

local Folk = {}
Folk.__index = Folk

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, clamp, pi = math.sin, math.cos, math.clamp, math.pi

export type Person = typeof(setmetatable(
	{} :: {
		rig: Make.Rig,
		who: Doll.Look,
		size: number,
		phase: number,
		seed: number,
		t: number,
		hop: number,
		walk: number,
		reach: number,
		want: number,
		wish: Vector2?,
		head: Vector2,
		blink: number,
		up: number,
		waving: boolean,
		clear: number,
		drawn: boolean,
		breath: ParticleEmitter?,
		air: number,
		lantern: Lantern.Lantern,
		pos: Vector3,
		yaw: number,
	},
	Folk
))

function Folk.load()
	Doll.load()
end

function Folk.new(name: string, family: number, parent: Instance): Person
	local who = Doll.of(name, family)
	local rig = Make.rig(name, C(0, -500, 0), parent)
	for _, g in { "thighL", "thighR", "shinL", "shinR", "armL", "armR", "head", "lids", "hat" } do
		rig.joint(g, CFrame.identity)
	end
	-- name tags hang on this one
	local core = rig.add("body", V(0.2, 0.2, 0.2), C(0, 3 * who.size, 0), Paint.Ink)
	core.Transparency = 1
	core.CastShadow = false
	core.Name = "Core"
	local self = setmetatable({
		rig = rig,
		who = who,
		size = who.size,
		phase = math.random() * 6,
		seed = math.random() * 60,
		t = 0,
		hop = 9,
		walk = 0,
		reach = 1,
		want = 1,
		wish = nil,
		head = Vector2.zero,
		blink = math.random() * 4,
		up = 0,
		waving = false,
		clear = 0,
		drawn = false,
		breath = nil,
		air = math.random() * 3,
		lantern = Lantern.new(family, parent),
		pos = V(0, -500, 0),
		yaw = 0,
	}, Folk) :: Person
	task.spawn(function()
		local parts = Doll.parts(who)
		if not rig.model.Parent then
			return
		end
		local k = who.size
		rig.mesh("body", parts.body, nil, k)
		for _, side in { "L", "R" } do
			rig.mesh("thigh" .. side, parts.thigh, nil, k)
			rig.mesh("shin" .. side, parts.shin, nil, k)
		end
		rig.mesh("armL", parts.armL, nil, k)
		rig.mesh("armR", parts.armR, nil, k)
		rig.mesh("head", parts.head, nil, k)
		rig.mesh("lids", parts.lids, nil, k)
		if parts.hat then
			rig.mesh("hat", parts.hat, nil, k)
		end
		self.drawn = true
		if family == 2 then
			local e = Instance.new("ParticleEmitter") -- breath in the cold
			e.Texture = "rbxasset://textures/particles/smoke_main.dds"
			e.Rate = 0
			e.Lifetime = NumberRange.new(1, 1.7)
			e.Speed = NumberRange.new(0.8, 1.6)
			e.Drag = 1.6
			e.EmissionDirection = Enum.NormalId.Front
			e.SpreadAngle = Vector2.new(12, 12)
			e.Size = NumberSequence.new(0.2 * k, 1.1 * k)
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, 0.86),
				NumberSequenceKeypoint.new(1, 1),
			})
			local mouth = Instance.new("Attachment")
			mouth.Position = V(0, 1.4 * k, -0.85 * k)
			mouth.Parent = core
			e.Parent = mouth
			self.breath = e
		end
		if self.clear > 0 then
			self:fade(1 - self.clear)
		end
	end)
	return self
end

local function around(p: Vector3, turn: CFrame): CFrame
	return C(p) * turn * C(-p)
end

function Folk.place(self: Person, pos: Vector3, yaw: number, speed: number, dt: number)
	self.t += dt
	self.hop += dt
	local s, gait, t = self.size, self.who.gait, self.t
	self.walk += (clamp(speed / 8, 0, 1.25) - self.walk) * math.min(1, dt * 9)
	self.reach += (self.want - self.reach) * math.min(1, dt * 7)
	local walk = self.walk
	self.phase += dt * speed * 0.66 / (gait.stride * s)
	local ph = self.phase
	self.pos, self.yaw = pos, yaw

	-- weight: the body sinks as a foot lands, leans over the foot it stands on and turns against the shoulders
	local step = sin(ph)
	local sink = -0.15 * walk * gait.bob * (0.5 + 0.5 * cos(ph * 2 - 0.7))
	local roll = 0.075 * walk * gait.roll * cos(ph) + 0.018 * sin(t * 0.55 + self.seed) * (1 - math.min(walk, 1))
	local twist = 0.13 * walk * step
	local breath = sin(t * 1.7 + self.seed) * 0.014
	local up, scared = 0, clamp(1 - (self.hop - 0.5) / 0.9, 0, 1)
	if self.hop < 0.5 then
		up = 1.15 * sin(self.hop / 0.5 * pi)
	elseif self.hop < 0.75 then
		sink -= 0.22 * sin((self.hop - 0.5) / 0.25 * pi) -- the landing
	end
	local shiver = if self.hop < 2 then sin(self.hop * 52) * 0.035 * (2 - self.hop) else 0

	local r = self.rig
	r.base = C(pos + V(0, up, 0)) * A(0, yaw, 0)
	local hips = V(0, 2.1 * s, 0)
	local trunk = C(shiver - roll * 1.2 * s, sink * s, 0)
		* around(hips, A(-0.07 * walk + breath - 0.12 * scared, twist * 0.6, roll))
	r.turn("body", trunk)

	-- legs: they swing from the hip, the knee bends while the foot is in the air
	for i, side in { "L", "R" } do
		local e = if i == 1 then 1 else -1
		local swing = sin(ph) * e
		local lift = math.max(0, cos(ph) * e)
		local x = (if i == 1 then -0.34 else 0.34) * self.who.wide * s
		local hip, knee = V(x, 2.1 * s, 0), V(x, 1.1 * s, 0)
		local thigh = C(-roll * 0.5 * s, sink * 0.55 * s, 0)
			* around(hip, A(swing * 0.62 * walk + lift * 0.3 * walk + 0.4 * up, 0, -0.05 * (if i == 1 then 1 else -1)))
		r.turn("thigh" .. side, thigh * C(x, 0, 0))
		r.turn("shin" .. side, thigh * around(knee, A(-lift * 0.95 * walk - 0.7 * up, 0, 0)) * C(x, 0, 0))
	end

	-- the left arm swings, the right one carries the lantern
	self.up += ((if self.waving then 1 else 0) - self.up) * math.min(1, dt * 6)
	local wide = self.who.wide * 0.64 * s
	local shoulderL, shoulderR = V(-wide, 3.68 * s, 0), V(wide, 3.68 * s, 0)
	local free = trunk
		* C(shoulderL)
		* A(-step * 0.6 * walk + 2.5 * scared + 0.05, 0, -0.14 - 0.5 * scared - self.up * (2.5 + 0.22 * sin(t * 7)))
	r.turn("armL", free)
	local carry = trunk
		* C(shoulderR)
		* A(1.5 * self.reach + step * (0.06 + 0.5 * (1 - self.reach)) * walk + 0.9 * scared, 0, 0.12 - 0.1 * self.reach)
	r.turn("armR", carry)

	-- the head stays level while the body rolls; it looks where it was told or wanders
	local wander = Vector2.new(
		(math.noise(t * 0.33, self.seed) * 1.3) * (1 - 0.5 * walk),
		math.noise(t * 0.4, self.seed + 9) * 0.3 - 0.03
	)
	local goal = self.wish or wander
	self.head = self.head:Lerp(goal, math.min(1, dt * (if self.wish then 3.4 else 5)))
	local neck = V(0, 4.12 * s, 0)
	local head = trunk
		* C(neck)
		* A(0, self.head.X - twist * 0.6, 0)
		* A(self.head.Y + 0.05 * walk + 0.25 * scared, 0, -roll * 0.75 + self.head.X * 0.08)
		* C(0, (0.74 + 0.1 * scared) * s, 0)
	r.turn("head", head)

	-- eyelids: they rest as low as the person is sleepy, blink, and fly open in a fright
	self.blink -= dt
	if self.blink < 0 then
		self.blink = 1.6 + math.random() * 3.8
	end
	local shut = if self.blink < 0.16 then sin(self.blink / 0.16 * pi) else 0
	local low = clamp(self.who.lid + shut, 0, 1) * (1 - scared)
	r.turn("lids", head * C(V(0, Doll.eye.Y, Doll.eye.Z) * s) * A(0.95 - low * 1.25, 0, 0))

	self.air -= dt * (1 + walk + scared * 2)
	if self.air < 0 then
		self.air = 3.2
		if self.breath and self.clear < 0.5 then
			self.breath:Emit(4)
		end
	end

	-- the hat has its own mind
	if self.who.hat then
		local fly = if self.hop < 0.85 then sin(self.hop / 0.85 * pi) * 0.8 else 0
		local tip = 0.05 * walk * sin(ph * 2 + 0.8)
		r.turn("hat", head * C(0, (Doll.brim[self.who.hat] + fly) * s, 0.02 * s) * A(tip + fly * 0.3, 0, fly * 0.2))
	end

	if self.lantern.lit then
		local hand = (r.base * carry * C(0, -1.84 * s, -0.12 * s)).Position
		self.lantern:place(C(hand - V(0, 1.38, 0)) * A(-0.06, yaw, 0))
	end
end

function Folk.look(self: Person, yaw: number?, pitch: number?)
	self.wish = if yaw then Vector2.new(clamp(yaw, -1.25, 1.25), pitch or 0) else nil
end

function Folk.wave(self: Person, on: boolean)
	self.waving = on
end

function Folk.light(self: Person, on: boolean)
	self.lantern:on(on)
	self.want = if on then 1 else 0
	if not on then
		self.lantern:place(C(0, -500, 0))
	end
end

function Folk.jump(self: Person)
	self.hop = 0
end

function Folk.fade(self: Person, alpha: number)
	self.clear = 1 - alpha
	for _, d in self.rig.model:GetDescendants() do
		if d:IsA("BasePart") and d.Name ~= "Core" then
			d.Transparency = 1 - alpha
		end
	end
end

function Folk.destroy(self: Person)
	self.rig.model:Destroy()
	self.lantern:destroy()
end

return Folk
