--!strict
--!native
--[[ Path: the line of the road, worked out from seeds, so every player draws the same bends and hills. s = studs along the road
since the landscape began. A path is made of pieces (one per leg). It is straight and level where the bus stands, and winds,
climbs and dips in between. Bends and slopes of a leg add up to nothing, so the valley beside it stays where it is.
  Path.bend(seed, s)      how sharply a leg wants to turn s studs after its start, -1 left to 1 right. The same curve as the
                          rules' Ride.bend(seed, seconds) at 46 studs a second
  path:pose(s)            the road at s: looks along it, also uphill. For the road itself and what lies along it
  path:stand(s)           the same place, but upright: houses, trees and lamps
  path:axis(s)            the straight line the road winds about, at height 0: valley and far hills
  path:curve(s)           how sharply it really turns there, 1 = the sharpest bend ]]
local Path = {}
Path.__index = Path

Path.SPEED = 46
local STEP = 10
local BACK, FRONT = 900, 2600 -- how far the line goes on before the start and behind the end
local REACH = 420 -- the axis is the line between two points so far apart

export type Style = {
	sharp: number, -- radians per stud in the sharpest bend
	steep: number, -- studs up per stud in the steepest place
	climb: number?, -- the first piece begins so far below and climbs up
}
Path.GENTLE = { sharp = 0.0009, steep = 0 } :: Style

export type Piece = {
	from: number,
	length: number,
	seed: number,
	k: number, -- 0 straight to 1 all its bends: a new piece grows out of the straight road
	fork: number, -- -1 or 1: after its end the road follows the left or the right branch
	stand: boolean, -- a place stands at its end
	calm: number?, -- straight for so long: a tunnel stands there
	halts: { number }, -- studs after its start where the bus may stand: straight and level there
	soft: number, -- 0 to 1: how far the newest halt has been pressed flat
}
export type Path = typeof(setmetatable(
	{} :: { pieces: { Piece }, at: { CFrame }, up: { CFrame }, line: { CFrame }, turnAt: { number }, style: Style },
	Path
))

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
local function hump(seed: number, s: number): number
	local a = (seed % 89) / 89 * 6.28
	local b = (seed % 53) / 53 * 6.28
	local t = s / Path.SPEED
	return math.sin(t / 1.9 + a) * 0.62 + math.sin(t / 4.1 + b) * 0.38
end

-- Heading of a branch, s studs behind the fork.
function Path.branch(s: number): number
	return 0.8 * ease(0, 64, s)
end

function Path.new(seed: number, length: number, style: Style?, halts: { number }?): Path
	local self: Path =
		setmetatable({ pieces = {}, at = {}, up = {}, line = {}, turnAt = {}, style = style or Path.GENTLE }, Path)
	self:add(seed, length, 1, halts)
	return self
end

-- The next leg begins where the last one ends. Returns where that is.
function Path.add(self: Path, seed: number, length: number, k: number?, halts: { number }?): number
	local last = self.pieces[#self.pieces]
	local from = if last then last.from + last.length else 0
	table.insert(self.pieces, {
		from = from,
		length = length,
		seed = seed,
		k = k or 0,
		fork = 0,
		stand = true,
		halts = halts or {},
		soft = 1,
	})
	self:lay()
	return from
end

-- 1 where it may wind, 0 where it has to be straight and level
local function free(p: Piece, on: number, clear: number, edge: number): number
	edge = math.min(edge, p.length * 0.3)
	local calm = p.calm or math.min(clear, p.length * 0.16)
	local w = ease(calm, calm + edge, on) * ease(math.min(clear, p.length * 0.16), edge + clear, p.length - on)
	for i, h in p.halts do
		local flat = 1 - ease(clear, clear + edge, math.abs(on - h))
		w *= 1 - flat * (if i == #p.halts then p.soft else 1)
	end
	return w
end

function Path.lay(self: Path)
	local last = self.pieces[#self.pieces]
	local n = (last.from + last.length + BACK + FRONT) // STEP + 2
	local at: { CFrame } = table.create(n, CFrame.identity)
	local up: { CFrame } = table.create(n, CFrame.identity)
	local turns: { number } = table.create(n, 0)
	local zero = BACK // STEP + 1
	local style = self.style
	-- how much a leg would turn and climb in all: taken away again evenly, so that it ends as it began
	local tilt: { { number } } = {}
	for i, p in self.pieces do
		local wb, sb, wh, sh = 1e-6, 0, 1e-6, 0
		for on = STEP / 2, p.length, STEP do
			local a, b = free(p, on, 70, 150), free(p, on, 120, 120)
			wb, sb = wb + a, sb + a * Path.bend(p.seed, on)
			wh, sh = wh + b, sh + b * hump(p.seed, on)
		end
		tilt[i] = { sb / wb, sh / wh }
	end
	local climb = style.climb or 0
	local function low(s: number): number
		return -climb * (1 - ease(70, 400, s))
	end
	local pos = Vector3.new(0, low(0), 0)
	for i = 1, zero do
		at[i] = CFrame.new(0, pos.Y, (zero - i) * STEP)
		up[i] = at[i]
	end
	local heading, y = 0, 0
	local index = 1
	for i = zero + 1, n do
		local s = (i - zero - 0.5) * STEP
		while index < #self.pieces and s > self.pieces[index].from + self.pieces[index].length do
			index += 1
		end
		local p = self.pieces[index]
		local on = s - p.from
		local turn, rise = 0, 0
		if on < p.length then
			turn = free(p, on, 70, 150) * (Path.bend(p.seed, on) - tilt[index][1]) * p.k * style.sharp
			rise = free(p, on, 120, 120) * (hump(p.seed, on) - tilt[index][2]) * p.k * style.steep
		elseif p.fork ~= 0 then
			turn = p.fork * (Path.branch(on - p.length + STEP / 2) - Path.branch(on - p.length - STEP / 2)) / STEP
		end
		local h = heading + turn * STEP / 2
		heading += turn * STEP
		y += rise * STEP
		local new = pos + Vector3.new(math.sin(h) * STEP, 0, -math.cos(h) * STEP)
		new = Vector3.new(new.X, y + low(s + STEP / 2), new.Z)
		local slope = math.atan2(new.Y - pos.Y, STEP)
		pos = new
		up[i] = CFrame.new(pos) * CFrame.Angles(0, -heading, 0)
		at[i] = up[i] * CFrame.Angles(slope, 0, 0)
		turns[i] = turn
	end
	-- the slope at a point is the middle of the slopes before and after it
	for i = 2, n - 1 do
		local a, b = up[i - 1].Position.Y, up[i + 1].Position.Y
		at[i] = up[i] * CFrame.Angles(math.atan2(b - a, STEP * 2), 0, 0)
	end
	local line: { CFrame } = table.create(n, CFrame.identity)
	local m = REACH // STEP
	for i = 1, n do
		local a, b = up[math.max(1, i - m)].Position, up[math.min(n, i + m)].Position
		local mid = up[i].Position
		local dir = Vector3.new(b.X - a.X, 0, b.Z - a.Z).Unit
		-- the foot of the road's own place on that line
		local foot = Vector3.new(a.X, 0, a.Z) + dir * dir:Dot(mid - a)
		line[i] = CFrame.lookAt(foot, foot + dir)
	end
	self.at, self.up, self.line, self.turnAt = at, up, line, turns
end

local function read(list: { CFrame }, s: number): CFrame
	local k = math.clamp((s + BACK) / STEP + 1, 1, #list - 1.001)
	local i = math.floor(k)
	return list[i]:Lerp(list[i + 1], k - i)
end

function Path.pose(self: Path, s: number): CFrame
	return read(self.at, s)
end
function Path.stand(self: Path, s: number): CFrame
	return read(self.up, s)
end
function Path.axis(self: Path, s: number): CFrame
	return read(self.line, s)
end
function Path.curve(self: Path, s: number): number
	local i = math.clamp((s + BACK) // STEP + 1, 1, #self.turnAt)
	return self.turnAt[i] / math.max(self.style.sharp, 1e-6)
end

return Path
