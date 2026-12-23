--!strict
--!native
--[[ Path: the line of the road, worked out from seeds, so every player draws the same bends. s = studs along the road since the
landscape began. A path is made of pieces (one per leg); it is straight where the bus stands and winds in between.
  Path.bend(seed, s)      how sharply a leg turns s studs after its start, -1 left to 1 right. The same curve as the rules'
                          Ride.bend(seed, seconds) at 46 studs a second, so what you see is what pulls at the wheel ]]
local Path = {}
Path.__index = Path

Path.SPEED = 46
local STEP = 10
local BACK, FRONT = 900, 2600 -- how far the line goes on before the start and behind the end
local SHARP = 0.0009 -- radians per stud in the sharpest bend

export type Piece = {
	from: number,
	length: number,
	seed: number,
	k: number, -- 0 straight to 1 all its bends: a new piece grows out of the straight road
	fork: number, -- -1 or 1: after its end the road follows the left or the right branch
	stand: boolean, -- a place stands at its end
	calm: number?, -- straight for so long: a tunnel stands there
}
export type Path = typeof(setmetatable({} :: { pieces: { Piece }, at: { CFrame } }, Path))

local function ease(a: number, b: number, x: number): number
	local t = math.clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function Path.bend(seed: number, s: number): number
	local a = (seed % 97) / 97 * 6.28
	local b = (seed % 61) / 61 * 6.28
	local t = s / Path.SPEED
	return math.sin(t / 3.1 + a) * 0.6 + math.sin(t / 7.3 + b) * 0.4
end

-- the direction that these bends add up to
local function wind(seed: number, s: number): number
	local a = (seed % 97) / 97 * 6.28
	local b = (seed % 61) / 61 * 6.28
	local t = s / Path.SPEED
	return (-math.cos(t / 3.1 + a) * 0.6 * 3.1 - math.cos(t / 7.3 + b) * 0.4 * 7.3) * Path.SPEED * SHARP
end

-- Heading of a branch, s studs behind the fork.
function Path.branch(s: number): number
	return 0.8 * ease(0, 64, s)
end

function Path.new(seed: number, length: number): Path
	local self = setmetatable({ pieces = {}, at = {} }, Path)
	self:add(seed, length, 1)
	return self
end

-- The next leg begins where the last one ends. Returns where that is.
function Path.add(self: Path, seed: number, length: number, k: number?): number
	local last = self.pieces[#self.pieces]
	local from = if last then last.from + last.length else 0
	table.insert(self.pieces, { from = from, length = length, seed = seed, k = k or 0, fork = 0, stand = true })
	self:lay()
	return from
end

function Path.turn(self: Path, s: number): number
	local h = 0
	for _, p in self.pieces do
		local on = s - p.from
		if on > 0 then
			if on < p.length then
				local edge = math.min(260, p.length * 0.4)
				local calm = p.calm or 30
				h += wind(p.seed, on) * p.k * ease(calm, calm + edge - 30, on) * ease(30, edge, p.length - on)
			elseif p.fork ~= 0 then
				h += p.fork * Path.branch(on - p.length)
			end
		end
	end
	return h
end

function Path.lay(self: Path)
	local last = self.pieces[#self.pieces]
	local n = (last.from + last.length + BACK + FRONT) // STEP + 2
	local at: { CFrame } = table.create(n, CFrame.identity)
	local zero = BACK // STEP + 1
	for i = 1, zero - 1 do
		at[i] = CFrame.new(0, 0, (zero - i) * STEP)
	end
	local pos = Vector3.zero
	for i = zero + 1, n do
		local h = self:turn((i - zero - 0.5) * STEP)
		pos += Vector3.new(math.sin(h), 0, -math.cos(h)) * STEP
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
