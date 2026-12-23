--!strict
-- A child in a jumper, made of a few round shapes, at any size. You, your friends and the people of the town.
--   local f = Figure.new(parent, 1)       which colours
--   f:pose(feet: CFrame, h, dt, s)        s = { speed = body heights a second, air, climb, hold, tool, stun, ride }
--   f:clear(0..1)   f:destroy()
local Look = require(script.Parent.Look)

local Figure = {}
Figure.__index = Figure
local rgb, v3, cf, ang = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material

export type State = {
	speed: number,
	air: boolean?,
	climb: boolean?,
	hold: boolean?,
	tool: boolean?,
	wave: boolean?,
}
local WEAR = {
	{ rgb(214, 74, 66), rgb(66, 84, 132), rgb(92, 56, 40), rgb(250, 212, 180), rgb(248, 214, 110) },
	{ rgb(72, 150, 140), rgb(110, 74, 96), rgb(226, 176, 92), rgb(238, 190, 150), rgb(240, 120, 100) },
	{ rgb(230, 162, 62), rgb(70, 96, 88), rgb(52, 42, 44), rgb(176, 120, 84), rgb(120, 170, 220) },
	{ rgb(132, 104, 186), rgb(84, 80, 100), rgb(170, 78, 48), rgb(250, 220, 196), rgb(200, 226, 140) },
}
-- name, shape, size, resting place, colour index (6 = ink)
local PARTS = {
	{ "head", "egg", v3(0.3, 0.29, 0.28), v3(0, 0.84, 0), 4 },
	{ "hair", "egg", v3(0.33, 0.24, 0.31), v3(0, 0.91, 0.025), 3 },
	{ "eyeL", "egg", v3(0.03, 0.045, 0.02), v3(-0.06, 0.835, -0.132), 6 },
	{ "eyeR", "egg", v3(0.03, 0.045, 0.02), v3(0.06, 0.835, -0.132), 6 },
	{ "scarf", "egg", v3(0.22, 0.09, 0.22), v3(0, 0.695, 0), 5 },
	{ "body", "egg", v3(0.3, 0.42, 0.25), v3(0, 0.51, 0), 1 },
	{ "armL", "egg", v3(0.095, 0.3, 0.095), v3(-0.15, 0.65, 0), 1 },
	{ "armR", "egg", v3(0.095, 0.3, 0.095), v3(0.15, 0.65, 0), 1 },
	{ "handL", "ball", v3(0.085, 0.085, 0.085), v3(-0.15, 0.65, 0), 4 },
	{ "handR", "ball", v3(0.085, 0.085, 0.085), v3(0.15, 0.65, 0), 4 },
	{ "legL", "egg", v3(0.12, 0.34, 0.12), v3(-0.07, 0.34, 0), 2 },
	{ "legR", "egg", v3(0.12, 0.34, 0.12), v3(0.07, 0.34, 0), 2 },
	{ "footL", "egg", v3(0.12, 0.09, 0.19), v3(-0.07, 0.34, 0), 3 },
	{ "footR", "egg", v3(0.12, 0.09, 0.19), v3(0.07, 0.34, 0), 3 },
}

export type Figure = typeof(setmetatable(
	{} :: {
		model: Model,
		parts: { Part },
		frames: { CFrame },
		size: number,
		phase: number,
		go: number,
		air: number,
		hold: number,
		tool: number,
		climb: number,
		clearNow: number,
	},
	Figure
))

function Figure.new(parent: Instance, look: number): Figure
	local model = Look.model(parent, "Figure")
	local w = WEAR[(look - 1) % #WEAR + 1]
	local parts, frames = {}, {}
	for i, p in PARTS do
		local c = if p[5] == 6 then rgb(40, 32, 40) else w[p[5] :: number]
		parts[i] = Look.part(
			model,
			p[2] :: string,
			p[3] :: Vector3,
			cf(),
			c,
			if p[5] == 1 or p[5] == 5 then M.Fabric else M.SmoothPlastic
		)
		parts[i].Name = p[1] :: string
		frames[i] = cf()
	end
	return setmetatable({
		model = model,
		parts = parts,
		frames = frames,
		size = 0,
		phase = 0,
		go = 0,
		air = 0,
		hold = 0,
		tool = 0,
		climb = 0,
		clearNow = 0,
	}, Figure)
end

local function near(a: number, b: number, k: number): number
	return a + (b - a) * k
end

function Figure.pose(self: Figure, feet: CFrame, h: number, dt: number, s: State)
	if math.abs(h / math.max(self.size, 0.001) - 1) > 0.004 then
		self.size = h
		for i, p in PARTS do
			self.parts[i].Size = (p[3] :: Vector3) * h
		end
	end
	local k = 1 - math.exp(-14 * dt)
	self.go = near(self.go, math.min(1, s.speed / 1.4), k)
	self.air = near(self.air, if s.air then 1 else 0, k)
	self.hold = near(self.hold, if s.hold then 1 else 0, k)
	self.tool = near(self.tool, if s.tool then 1 else 0, k)
	self.climb = near(self.climb, if s.climb then 1 else 0, k)
	self.phase += dt * math.clamp(s.speed, 0, 7) * 3.1 + (if s.climb then dt * 9 else 0)
	local swing = math.sin(self.phase) * self.go * (1 - self.air)
	local bob = math.abs(math.cos(self.phase)) * 0.03 * self.go * (1 - self.air)
	local lean = -0.14 * self.go * (1 - self.climb)
	local mid = cf(0, bob, 0) * cf(0, 0.4, 0) * ang(lean, 0, 0) * cf(0, -0.4, 0)
	local breath = math.sin(os.clock() * 2) * 0.006
	local legL, legR = swing * 0.85 + self.air * 0.5, -swing * 0.85 - self.air * 0.35
	local up = self.climb
	local armL = -swing * 0.8 - self.air * 1.6
	local armR = swing * 0.8 - self.air * 1.6
	armL = near(armL, -1.25, math.max(self.hold, 0))
	armR = near(armR, -1.25, math.max(self.hold * (1 - self.tool * 0.6), self.tool))
	armL = near(armL, -2.6 + math.sin(self.phase) * 0.5, up)
	armR = near(armR, -2.6 - math.sin(self.phase) * 0.5, up)
	if s.wave then
		armR = -2.7 + math.sin(os.clock() * 11) * 0.35
	end
	for i, p in PARTS do
		local at = p[4] :: Vector3
		local n = p[1] :: string
		local c: CFrame
		if n == "legL" or n == "legR" or n == "footL" or n == "footR" then
			local a = if n == "legL" or n == "footL" then legL else legR
			c = cf(at) * ang(-a, 0, 0) * (if n:sub(1, 3) == "leg" then cf(0, -0.15, 0) else cf(0, -0.3, -0.025))
			c = cf(0, bob * 0.4, 0) * c
		elseif n == "armL" or n == "armR" or n == "handL" or n == "handR" then
			local left = n == "armL" or n == "handL"
			local a = if left then armL else armR
			local spread = (if left then -1 else 1) * (0.14 - 0.3 * self.hold)
			c = mid * cf(at) * ang(-a, 0, spread) * (if n:sub(1, 3) == "arm" then cf(0, -0.13, 0) else cf(0, -0.28, 0))
		else
			c = mid * cf(at + v3(0, if n == "body" then breath else breath * 1.5, 0))
		end
		self.frames[i] = feet * cf(c.Position * h) * c.Rotation
	end
	workspace:BulkMoveTo(self.parts :: any, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
end

-- where the thing in the hands stands
-- u = 1: on the back, because both hands climb
function Figure.hands(feet: CFrame, h: number, u: number?): CFrame
	local k = u or 0
	return feet * cf(0, h * (0.4 - 0.04 * k), h * (-0.3 + 0.56 * k))
end
function Figure.tool(feet: CFrame, h: number): CFrame
	return feet * cf(h * 0.24, h * 0.5, -h * 0.2) * ang(0.9, 0, 0)
end

function Figure.clear(self: Figure, x: number)
	if math.abs(x - self.clearNow) > 0.02 or (x == 0 and self.clearNow ~= 0) then
		self.clearNow = x
		for _, p in self.parts do
			p.LocalTransparencyModifier = x
		end
	end
end
function Figure.destroy(self: Figure)
	self.model:Destroy()
end

return Figure
