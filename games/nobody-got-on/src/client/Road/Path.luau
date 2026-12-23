--!strict
--!native
--[[ Path: the line of one leg, worked out from a seed, so every player draws the same bends. s = studs along the road.
The road is straight where the bus stands (s = 0 and s = length) and winds in between.
  Path.bend(seed, length, s)   how sharply the road turns at s: -1 left to 1 right. Pure, the rules may use it too ]]
local Path = {}
Path.__index = Path

local STEP = 10
local BACK, FRONT = 800, 1700 -- how far the line goes on before the start and behind the end
local SHARP = 0.17 -- radians: the most the road leaves its main direction

export type Path = typeof(setmetatable({} :: { seed: number, length: number, at: { CFrame }, fork: number }, Path))

local function ease(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function Path.heading(seed: number, length: number, s: number): number
	local p, q = (seed * 0.7351) % 6.283, (seed * 1.913) % 6.283
	local long = 560 + (seed * 37) % 160
	local wave = math.sin(s / long * 2.4 + p) * 0.72 + math.sin(s / long * 5.1 + q) * 0.34
	local calm
	if s < 0 then
		calm = ease(-60, -500, s)
	elseif s > length then
		calm = ease(length + 60, length + 500, s)
	else
		calm = ease(30, 260, s) * ease(length - 30, length - 260, s)
	end
	return wave * SHARP * calm
end

function Path.bend(seed: number, length: number, s: number): number
	local d = Path.heading(seed, length, s + 15) - Path.heading(seed, length, s - 15)
	return math.clamp(d / 30 / 0.00125, -1, 1)
end

-- fork: -1 or 1 = after the end the road follows the left or the right branch
function Path.new(seed: number, length: number, fork: number?): Path
	local self = setmetatable({ seed = seed, length = length, at = {}, fork = fork or 0 }, Path)
	self:lay()
	return self
end

function Path.turn(self: Path, s: number): number
	local h = Path.heading(self.seed, self.length, s)
	if self.fork ~= 0 and s > self.length then
		h = h * 0 + self.fork * Path.branch(s - self.length)
	end
	return h
end

-- Heading of a branch, s studs behind the fork.
function Path.branch(s: number): number
	return 0.62 * ease(16, 150, s)
end

function Path.lay(self: Path)
	local n = (self.length + BACK + FRONT) // STEP + 2
	local at: { CFrame } = table.create(n, CFrame.identity)
	local zero = BACK // STEP + 1
	local pos = Vector3.zero
	at[zero] = CFrame.Angles(0, -self:turn(0), 0)
	for i = zero + 1, n do
		local h = self:turn((i - zero - 0.5) * STEP)
		pos += Vector3.new(math.sin(h), 0, -math.cos(h)) * STEP
		at[i] = CFrame.new(pos) * CFrame.Angles(0, -self:turn((i - zero) * STEP), 0)
	end
	pos = Vector3.zero
	for i = zero - 1, 1, -1 do
		local h = self:turn((i - zero + 0.5) * STEP)
		pos -= Vector3.new(math.sin(h), 0, -math.cos(h)) * STEP
		at[i] = CFrame.new(pos) * CFrame.Angles(0, -self:turn((i - zero) * STEP), 0)
	end
	self.at = at
end

-- Where the road is at s: looks along the road, x to the right, y = 0 is the floor of the bus.
function Path.pose(self: Path, s: number): CFrame
	local k = math.clamp((s + BACK) / STEP + 1, 1, #self.at - 1.001)
	local i = math.floor(k)
	return self.at[i]:Lerp(self.at[i + 1], k - i)
end

return Path
