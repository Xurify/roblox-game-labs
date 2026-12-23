--!strict
--[[ Travel: how the road looks while the rules only count seconds. The server says "so many seconds of road are done"; this
turns it into studs with a bus that has weight: it leans into its start, brakes softly, stands for a breath before the door
opens, and rolls out after the cord. It always ends exactly where the rules end, and it never rolls backwards.
Pure numbers, no Roblox globals.

  local t = Travel.new(speed)
  t:leg(from, length, ending, studs?)   a leg from `from` to `length` seconds. It begins at 0 studs
  t:step(seconds, dt, rolling)          seconds = what the rules say now. rolling = false: somebody pulled the cord
  t:hold(seconds, dt)                   instead of step: it stands although the rules go on (the gate is not open yet). The next
                                        step starts softly and makes up what is missing
  t.studs, t.speed                      where the bus is on this leg, and how fast
  t.total                               studs of the whole leg; t.total - t.studs is what is left ]]
local Travel = {}
Travel.__index = Travel

Travel.START = 0.9 -- seconds of road that the heavy start costs
Travel.BRAKE = 5 -- it gets slower over so many seconds of road
Travel.BREATH = 0.9 -- and stands so long before the rules say that it is there
Travel.CORD = 1.25 -- seconds from full speed to standing when somebody pulls the cord

export type Travel = typeof(setmetatable(
	{} :: {
		v: number,
		from: number,
		length: number,
		breath: number,
		total: number,
		studs: number,
		speed: number,
		last: number, -- seconds, the frame before
		slip: number, -- studs it is ahead of the rules since the cord
		slipAt: number, -- where the rules stood then
		slipIn: number,
		cord: number, -- seconds since the cord, or -1
		cordSpeed: number,
		held: boolean,
		pace: number, -- studs a second of the rules while it was held
		gap: number, -- studs it is behind the rules
		gapV: number,
		gapW: number,
	},
	Travel
))

function Travel.new(v: number): Travel
	return setmetatable({
		v = v,
		from = 0,
		length = 1,
		breath = Travel.BREATH,
		total = 0,
		studs = 0,
		speed = 0,
		last = 0,
		slip = 0,
		slipAt = 0,
		slipIn = 1,
		cord = -1,
		cordSpeed = 0,
		held = false,
		pace = 0,
		gap = 0,
		gapV = 0,
		gapW = 1,
	}, Travel) :: Travel
end

-- studs after d seconds of road, without a cord
local function plain(self: Travel, d: number): number
	local on = math.max(0, d - self.from)
	local a = Travel.START
	local done = on - a * (1 - math.exp(-on / a))
	-- the last seconds: a parabola that ends flat, `breath` before the end
	local rest = self.length - d - self.breath
	local brake = Travel.BRAKE
	if rest <= 0 then
		local whole = self.length - self.breath - self.from
		return self.v * (whole - a * (1 - math.exp(-whole / a)) - brake / 2)
	elseif rest < brake then
		-- what the brake takes away: as if it had driven (brake - rest) and lost its square
		local gone = brake - rest
		done -= gone * gone / (2 * brake)
	end
	return self.v * done
end

function Travel.leg(self: Travel, from: number, length: number, ending: string?)
	self.from, self.length = from, length
	self.breath = if ending == "fork" then 0.3 else Travel.BREATH
	self.total = plain(self, length)
	self.studs, self.speed, self.last = 0, 0, from
	self.slip, self.cord = 0, -1
	self.held, self.pace, self.gap, self.gapV = false, 0, 0, 0
end

function Travel.hold(self: Travel, seconds: number, dt: number)
	self.pace = math.max(0, plain(self, seconds) - plain(self, self.last)) / math.max(dt, 1e-4)
	self.held, self.last, self.speed = true, seconds, 0
end

function Travel.step(self: Travel, seconds: number, dt: number, rolling: boolean): number
	dt = math.max(dt, 1e-4)
	local before = self.studs
	if self.held then
		self.held = false
		self.gap, self.gapV = plain(self, seconds) - before, self.pace
		-- never much more than half as fast again, and done before the brake
		local left = math.max(1, self.length - seconds - Travel.BRAKE - self.breath)
		self.gapW = math.max(math.clamp(1.5 * self.v / math.max(self.gap, 1), 0.3, 1.5), 7 / left)
	end
	if not rolling then
		self.gap = 0
		if self.cord < 0 then
			self.cord, self.cordSpeed = 0, self.speed
			self.slipAt = seconds
		end
		-- it rolls out: the speed falls in a soft line to nothing
		local t0 = math.min(self.cord / Travel.CORD, 1)
		self.cord += dt
		local t1 = math.min(self.cord / Travel.CORD, 1)
		local function gone(t: number): number
			return t - t * t * t + t * t * t * t / 2 -- the area under a soft line from 1 to 0
		end
		self.studs = before + self.cordSpeed * Travel.CORD * (gone(t1) - gone(t0))
		self.studs = math.min(self.studs, self.total)
		self.speed = (self.studs - before) / dt
		self.last = seconds
		return self.studs
	end
	if self.cord >= 0 then
		-- it drives on, and swallows what it is ahead: that is its heavy start
		self.cord = -1
		self.slipAt = seconds
		self.slip = before - plain(self, seconds)
		self.slipIn = math.max(self.slip / self.v, 0.05)
	end
	local at = plain(self, seconds)
	if self.slip ~= 0 then
		local k = math.exp(-math.max(0, seconds - self.slipAt) / self.slipIn)
		if k < 1e-3 then
			self.slip = 0
		end
		at += self.slip * k
	end
	if self.gap ~= 0 then
		local w = self.gapW
		local k, e = self.gapV + w * self.gap, math.exp(-w * dt)
		self.gap, self.gapV = (self.gap + k * dt) * e, (self.gapV - k * w * dt) * e
		if self.gap < 0.01 or seconds >= self.length then
			self.gap = 0
		end
		at -= self.gap
	end
	at = math.clamp(at, before, math.max(before, self.total))
	self.studs = at
	self.speed = (at - before) / dt
	self.last = seconds
	return at
end

return Travel
