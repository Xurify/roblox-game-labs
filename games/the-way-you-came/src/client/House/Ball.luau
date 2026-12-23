--!strict
-- A ball of yarn in somebody's colour. It rolls in from the doorstep and lays their yarn behind it, waits in the hall, and
-- rolls on when you follow.
--   Ball.load()                         carve (yields)
--   local b = Ball.new(parent, yarn, colour)    yarn: Things.Yarn, hidden until the ball has passed
--     b:step(dt, stop)                  rolls on, but not further than `stop` studs of yarn. b.s = where it is
--     b.done                            it has arrived, the whole yarn lies there
--     b:destroy()                       and shows whatever is still hidden
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Make = require(script.Parent.Make)

local Ball = {}
Ball.__index = Ball
local v3, cf = Vector3.new, CFrame.new
local R = 0.95
local ball: MeshPart? = nil

export type Ball = typeof(setmetatable(
	{} :: {
		part: MeshPart?,
		glow: BasePart,
		yarn: any,
		s: number,
		v: number,
		turned: CFrame,
		at: Vector3,
		shown: number,
		wait: number,
		done: boolean,
		size: number,
	},
	Ball
))

function Ball.load()
	if ball then
		return
	end
	local b = Mesh.new()
	local ring = {}
	for i = 0, 10 do
		local a = i / 10 * math.pi
		ring[i + 1] = Vector2.new(math.max(0.0005, math.sin(a) * R * 0.94), -math.cos(a) * R * 0.94)
	end
	b:lathe(ring, 20, nil, Color3.fromRGB(120, 120, 120))
	-- wound this way and that way
	local rng = Random.new(3)
	for i = 1, 15 do
		local turn = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
		local tilt = rng:NextNumber(-0.35, 0.35)
		local path = {}
		for k = 0, 22 do
			local a = k / 22 * math.pi * 2
			local r = math.sqrt(1 - tilt * tilt) * R
			path[k + 1] = turn * v3(math.cos(a) * r, tilt * R, math.sin(a) * r)
		end
		b:tube(path, 0.075, 6, if i % 3 == 0 then Color3.fromRGB(255, 255, 255) else Color3.fromRGB(196, 196, 196))
	end
	ball = b:build({ smooth = 60, material = Enum.Material.Neon, name = "Ball" })
end

function Ball.new(parent: Instance, yarn: any, colour: Color3): Ball
	local into = Instance.new("Folder")
	into.Name = "BallOfYarn"
	local part: MeshPart? = nil
	if ball then
		part = Mesh.place(ball, cf(0, -500, 0), into)
		-- as bright as the yarn on the floor
		local top = math.max(colour.R, colour.G, colour.B, 0.1);
		(part :: MeshPart).Color = Color3.new(colour.R * 0.6 / top, colour.G * 0.6 / top, colour.B * 0.6 / top)
	end
	local glow = Make.part(into, v3(0.1, 0.1, 0.1), cf(0, -500, 0), colour)
	glow.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color = colour
	l.Range = 14
	l.Brightness = 1.7
	l.Parent = glow
	into.Parent = parent
	for _, b in yarn.bits do
		b.part.Transparency = 1
	end
	return setmetatable({
		part = part,
		glow = glow,
		yarn = yarn,
		s = 0,
		v = 0,
		turned = CFrame.Angles(0.4, 0, 0.3),
		at = v3(0, -500, 0),
		shown = 0,
		wait = 0,
		done = false,
		size = 1,
	}, Ball) :: any
end

function Ball.step(self: Ball, dt: number, stop: number, fast: number)
	if self.done then
		return
	end
	local bits = self.yarn.bits
	local n = #bits
	if n < 2 then
		self:destroy()
		return
	end
	local left = stop - self.s
	-- rolls out softly in front of the place it waits at
	local want = math.min(fast, math.max(0, left) * 2.6 + (if left > 0.05 then 0.7 else 0))
	self.v += (want - self.v) * math.min(1, dt * 7)
	if left <= 0.05 then
		self.v, self.wait = 0, self.wait + dt
	else
		self.wait = 0
	end
	self.s += self.v * dt
	-- waiting, it cannot keep quite still
	local rock = if self.v < 0.4 then math.sin(self.wait * 2.3) * 0.16 * math.min(1, self.wait) else 0
	local at_ = math.clamp((self.s + rock) / self.yarn.long, 0, 1) * (n - 1) + 1
	local i = math.clamp(math.floor(at_), 1, n - 1)
	local a, b = bits[i].part.Position, bits[i + 1].part.Position
	local ground = a:Lerp(b, at_ - i)
	-- in the first moment it hops down from the doorstep
	local hop = if self.s < 3 then math.abs(math.sin(self.s / 3 * math.pi)) * 0.5 else 0
	local spot = ground + v3(0, R * self.size + hop, 0)
	local move = (spot - self.at) * v3(1, 0, 1)
	if move.Magnitude > 0.001 and move.Magnitude < 6 then
		local axis = v3(0, 1, 0):Cross(move.Unit)
		self.turned = CFrame.fromAxisAngle(axis, move.Magnitude / R) * self.turned
	end
	self.at = spot
	while self.shown < n and self.shown < at_ - 0.5 do
		self.shown += 1
		bits[self.shown].part.Transparency = bits[self.shown].k
	end
	-- at the end it is all unwound
	local rest = self.yarn.long - self.s
	self.size = math.clamp(0.35 + rest / 40, 0.35, 1)
	if self.part then
		self.part.Size = (ball :: MeshPart).Size * self.size
		self.part.CFrame = cf(spot) * self.turned
	end
	self.glow.CFrame = cf(spot + v3(0, 2.3, 0))
	if self.s >= self.yarn.long - 0.3 then
		self:destroy()
	end
end

function Ball.destroy(self: Ball)
	if self.done then
		return
	end
	self.done = true
	for _, b in self.yarn.bits do
		if b.part.Parent then
			b.part.Transparency = b.k
		end
	end
	local f = self.glow.Parent
	if f then
		f:Destroy()
	end
end

return Ball
