--!strict
--!native
--[[ Leaves and snow in the air, each a small drawn thing that turns as it falls.

  Fall.load()  local f = Fall.new(parent, at)     at(x, z, h) turns house studs into the world
  f:season(1 or 2)            what falls outside
  f:pour(wave)                0 to 1: leaves from the left and snow from the right blow through the open house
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
export type Fall = typeof(setmetatable(
	{} :: {
		origin: Vector3,
		bits: { Bit },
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
		end
	end
	return self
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
	return V(eye.X - wide, -1.5, -far - 6), V(eye.X + wide, math.max(eye.Y + 12, far * 0.62), -2.2)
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
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Fall
