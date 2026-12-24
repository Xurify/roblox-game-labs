--!strict
--!native
--[[ Leaves and snow in the air, each a small drawn thing that turns as it falls.

  Fall.load()  local f = Fall.new(parent, at)     at(x, z, h) turns house studs into the world
  f:season(1 or 2)            what falls outside
  f:pour(wave)                0 to 1: leaves from the left and snow from the right blow through the open house
  f:burst(at, kind, wide)     a cloud of them comes off a thing and settles on the floor
  f:step(dt, eye)             eye in house studs ]]
local UserInputService = game:GetService("UserInputService")

local Make = require(script.Parent.Make)
local Shape = require(script.Parent.Shape)

local Fall = {}
Fall.__index = Fall

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi
local COUNT = if UserInputService.TouchEnabled then 60 else 130

type Bit = {
	part: BasePart,
	kind: number, -- 1 leaf, 2 snow
	p: Vector3, -- house studs
	v: number, -- how fast it falls
	a: number,
	spin: number,
	seed: number,
	inside: boolean,
	hidden: boolean,
}
type Puff = { part: BasePart, size: Vector3, p: Vector3, v: Vector3, floor: number, t: number, a: number, spin: number }
export type Fall = typeof(setmetatable(
	{} :: {
		origin: Vector3,
		bits: { Bit },
		puffs: { { Puff } },
		next: { number },
		what: number,
		wave: number,
		t: number,
		parts: { BasePart },
		frames: { CFrame },
	},
	Fall
))

local HUES = {
	Make.hex("D9762B"),
	Make.hex("B8452E"),
	Make.hex("E8AC4C"),
	Make.hex("8E3B48"),
	Make.hex("C98A3A"),
}

-- a maple leaf in five points, bent along its middle
local function leaf(p: Shape.Pens)
	local b = p("fluff")
	local rim = {}
	local spikes = { 0.16, 0.55, 0.3, 0.8, 0.42, 0.95, 0.46, 1.1, 0.46, 0.95, 0.42, 0.8, 0.3, 0.55, 0.16, 0.12 }
	for i, r in spikes do
		local a = -pi / 2 + (i - 0.5) / #spikes * 2 * pi
		table.insert(rim, V(cos(a) * r, 0.22 * math.abs(cos(a) * r) ^ 1.3, sin(a) * r))
	end
	local mid = b:vert(V(0, 0, 0), Color3.new(0.8, 0.72, 0.62))
	local ids = {}
	for _, q in rim do
		table.insert(ids, b:vert(q))
	end
	for i = 1, #ids do
		b:tri(mid, ids[i % #ids + 1], ids[i])
	end
	b:tube({ V(0, 0, -0.1), V(0.04, 0.05, -0.75) }, 0.025, 4, Color3.new(0.6, 0.45, 0.4))
end
local function flake(p: Shape.Pens)
	p("fluff"):blob(V(1, 0.8, 1), 1)
end

function Fall.load()
	Shape.keep("leaf", leaf)
	Shape.keep("flake", flake)
end

function Fall.new(parent: Instance, origin: Vector3): Fall
	local self = setmetatable({
		origin = origin,
		bits = {},
		puffs = { {}, {} },
		next = { 1, 1 },
		what = 1,
		wave = 0,
		t = 0,
		parts = {},
		frames = {},
	}, Fall) :: Fall
	local rng = Random.new(4)
	for kind, name in { "leaf", "flake" } do
		local template = Shape.keep(name, if kind == 1 then leaf else flake)[1]
		if template then
			for i = 1, COUNT do
				local part = template:Clone()
				local s = if kind == 1 then rng:NextNumber(0.24, 0.42) else rng:NextNumber(0.07, 0.17)
				part.Size = template.Size * s
				part.CastShadow = false
				if kind == 1 then
					part.Color = HUES[i % #HUES + 1]
				end
				part.CFrame = C(0, -900, 0)
				part.Parent = parent
				table.insert(self.bits, {
					part = part,
					kind = kind,
					p = V(rng:NextNumber(), rng:NextNumber(), rng:NextNumber()),
					v = if kind == 1 then rng:NextNumber(1.6, 3) else rng:NextNumber(1.8, 3.4),
					a = rng:NextNumber(0, 6),
					spin = rng:NextNumber(-1.6, 1.6),
					seed = rng:NextNumber(0, 60),
					inside = i % 2 == 0,
					hidden = true,
				})
			end
			for i = 1, 44 do
				local part = template:Clone()
				local s = if kind == 1 then rng:NextNumber(0.22, 0.38) else rng:NextNumber(0.08, 0.2)
				part.CastShadow = false
				if kind == 1 then
					part.Color = HUES[i % #HUES + 1]
				end
				part.CFrame = C(0, -900, 0)
				part.Parent = parent
				table.insert(self.puffs[kind], {
					part = part,
					size = template.Size * s,
					p = Vector3.zero,
					v = Vector3.zero,
					floor = 0,
					t = 99,
					a = 0,
					spin = rng:NextNumber(-9, 9),
				})
			end
		end
	end
	return self
end

function Fall.burst(self: Fall, at: Vector3, kind: number, wide: number, floor: number)
	local list = self.puffs[kind]
	for _ = 1, 22 do
		local n = self.next[kind]
		local q = list[n]
		if not q then
			return
		end
		self.next[kind] = n % #list + 1
		local d = V(math.random() - 0.5, math.random() * 0.7 + 0.1, math.random() - 0.5).Unit
		q.p = at + d * wide * (0.5 + math.random() * 0.5)
		q.v = d * (3 + math.random() * 5)
		q.floor = floor + 0.06
		q.t = math.random() * 0.2
		q.part.Size = q.size
	end
end

function Fall.season(self: Fall, season: number)
	self.what = season
	self.wave = 0
end
function Fall.pour(self: Fall, wave: number)
	self.wave = wave
end

-- the box in which it falls: always outside the house, in front of the eye
local function room(eye: Vector3): (Vector3, Vector3)
	if eye.Z > -1.5 then
		return V(eye.X - 26, eye.Y - 9, -24), V(eye.X + 26, eye.Y + 11, -2.2)
	end
	local far = math.max(-eye.Z, 14)
	local wide = 18 + far * 0.62
	return V(eye.X - wide, -1.5, -math.max(far - 16, 10)), V(eye.X + wide, math.max(eye.Y + 12, far * 0.62), -2.2)
end

local AWAY = C(0, -900, 0)
function Fall.step(self: Fall, dt: number, eye: Vector3)
	self.t += dt
	local t, wave = self.t, self.wave
	local lo, hi = room(eye)
	local size = hi - lo
	local parts, frames = self.parts, self.frames
	table.clear(parts)
	table.clear(frames)
	for _, b in self.bits do
		local show = b.kind == self.what or wave > 0.25
		if not show then
			if not b.hidden then
				b.hidden = true
				table.insert(parts, b.part)
				table.insert(frames, AWAY)
			end
			continue
		end
		b.hidden = false
		local n = b.seed
		local q: Vector3
		if wave > 0 and b.inside then
			-- blown through the rooms, from its own side to the middle; it thins out when the wave is over
			local dir = if b.kind == 1 then 1 else -1
			local speed = (15 + 9 * sin(n * 5)) * (0.25 + 1.1 * (1 - wave))
			local along = (b.p.X + dt * speed / 62) % 1
			b.p = V(along, (b.p.Y - dt * b.v * 0.02) % 1, b.p.Z)
			local x = if dir == 1 then -6 + along * 58 else 92 - along * 58
			local gust = sin(along * 9 + n)
			q = V(x, 0.6 + b.p.Y * 34 + gust * 1.6, 1 + b.p.Z * 15 + sin(t * 1.7 + n) * 1.2)
		else
			local wind = if b.kind == 1 then 0.9 else 0.35
			b.p = V(
				b.p.X + dt * (wind + 0.7 * sin(t * 0.9 + n)) / size.X * (if b.kind == 1 then 1.5 else 1),
				b.p.Y - dt * b.v / size.Y,
				b.p.Z + dt * 0.3 * cos(t * 0.6 + n) / size.Z
			)
			local wrapped = V(b.p.X % 1, b.p.Y % 1, b.p.Z % 1)
			b.p = wrapped
			q = lo + wrapped * size
			if wave > 0 then -- each season keeps its own side of the garden
				q = V(if b.kind == 1 then 43 - wrapped.X * 90 else 43 + wrapped.X * 90, q.Y, q.Z)
			end
		end
		b.a += dt * b.spin
		local cf = C(self.origin + q)
		if b.kind == 1 then
			cf *= A(sin(t * 1.9 + n) * 0.9, b.a, cos(t * 1.4 + n * 2) * 0.8)
		end
		table.insert(parts, b.part)
		table.insert(frames, cf)
	end
	for kind, list in self.puffs do
		for _, q in list do
			if q.t < 7 then
				q.t += dt
				local down = q.p.Y <= q.floor
				if not down then
					q.v = (q.v + V(sin(q.t * 5 + q.spin) * 5, -(if kind == 1 then 5.5 else 7), 0) * dt)
						* math.max(0, 1 - dt * 1.8)
					q.p += q.v * dt
					q.a += dt * q.spin
				end
				local cf = C(q.p.X, math.max(q.p.Y, q.floor), q.p.Z)
				if kind == 1 then
					cf *= if down then A(0, q.a, 0) else A(sin(q.a) * 0.9, q.a, cos(q.a * 0.7) * 0.8)
				end
				if q.t > 5.6 then -- they melt away
					q.part.Size = q.size * math.max(0.05, (7 - q.t) / 1.4)
				end
				table.insert(parts, q.part)
				table.insert(frames, if q.t >= 7 then AWAY else cf)
			end
		end
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Fall
