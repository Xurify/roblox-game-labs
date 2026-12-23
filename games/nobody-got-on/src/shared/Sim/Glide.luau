--!strict
--[[ Glide: the arithmetic behind every change of picture. Pure numbers, no Roblox globals.

One idea: whatever is shown now has a value AND a speed. When the source of the picture changes (my head, a track, another
head), the difference in value and in speed is kept as a rest, and that rest runs out like a heavy door with a damper. So
nothing ever jumps, anything can be broken off at any time, and at the end the picture is exactly the new source.

  Glide.settle(x, v, w, dt) -> x, v         a rest on its way to 0. Exact for any dt, never swings over by itself
  Glide.rate(seconds) -> w                  the w with which 95 % of a rest is gone after so many seconds
  Glide.track(keys) -> Track                soft line through points in time: { { t, a, b, c ... } }
  Glide.at(track, t, out) -> out            its values at t. Before the first and after the last key it stands still
  Glide.near(a, b) -> b'                    b, moved by whole turns so that it is the shortest way from a
  Glide.ease(a, b, x)                       0 to 1 while x goes from a to b, soft at both ends ]]
local Glide = {}

export type Track = { t: { number }, v: { { number } }, m: { { number } }, n: number }

local exp, floor, clamp, pi = math.exp, math.floor, math.clamp, math.pi

function Glide.settle(x: number, v: number, w: number, dt: number): (number, number)
	local k = v + w * x
	local e = exp(-w * dt)
	return (x + k * dt) * e, (v - k * w * dt) * e
end

-- (1 + wt) e^-wt = 0.05 at wt = 4.744
function Glide.rate(seconds: number): number
	return 4.744 / math.max(seconds, 1e-3)
end

function Glide.ease(a: number, b: number, x: number): number
	local t = clamp((x - a) / (b - a), 0, 1)
	return t * t * (3 - 2 * t)
end

function Glide.near(a: number, b: number): number
	return b + floor((a - b) / (2 * pi) + 0.5) * 2 * pi
end

-- Each key is { time, value, value, ... }. A key with stop = true is a breath: everything stands still there for a moment.
function Glide.track(keys: { any }): Track
	local t: { number }, v: { { number } } = {}, {}
	local wide = #keys[1] - 1
	for i, key in keys do
		t[i] = key[1]
		v[i] = table.move(key, 2, wide + 1, 1, table.create(wide, 0))
	end
	local m: { { number } } = {}
	for i = 1, #keys do
		m[i] = table.create(wide, 0)
		if i > 1 and i < #keys and not keys[i].stop then
			local h0, h1 = t[i] - t[i - 1], t[i + 1] - t[i]
			for k = 1, wide do
				local d0, d1 = (v[i][k] - v[i - 1][k]) / h0, (v[i + 1][k] - v[i][k]) / h1
				-- the slope of the parabola through three points; held back where it would overshoot
				local s = (d0 * h1 + d1 * h0) / (h0 + h1)
				local most = 3 * math.min(math.abs(d0), math.abs(d1))
				if d0 * d1 <= 0 then
					s *= 0.35
				elseif math.abs(s) > most then
					s = math.sign(s) * most
				end
				m[i][k] = s
			end
		end
	end
	return { t = t, v = v, m = m, n = wide }
end

function Glide.at(track: Track, time: number, out: { number }): { number }
	local t, v, m = track.t, track.v, track.m
	local last = #t
	if time <= t[1] then
		return table.move(v[1], 1, track.n, 1, out)
	elseif time >= t[last] then
		return table.move(v[last], 1, track.n, 1, out)
	end
	local i = 1
	while time > t[i + 1] do
		i += 1
	end
	local h = t[i + 1] - t[i]
	local s = (time - t[i]) / h
	local s2, s3 = s * s, s * s * s
	local a, b, c, d = 2 * s3 - 3 * s2 + 1, s3 - 2 * s2 + s, 3 * s2 - 2 * s3, s3 - s2
	local v0, v1, m0, m1 = v[i], v[i + 1], m[i], m[i + 1]
	for k = 1, track.n do
		out[k] = a * v0[k] + b * h * m0[k] + c * v1[k] + d * h * m1[k]
	end
	return out
end

-- ---------------------------------------------------------------- several numbers that follow one source
--[[ A follower shows a source that may change at any time.
  local f = Glide.follow(7, { [4] = true, [6] = true })      turns: which numbers are angles
  f:switch(seconds)                       the source is another one from now on: the difference runs out in so many seconds
  f:show(now, dt) -> shown                once per frame, with the source's values
f.shown and f.speed are what is seen. f.rest is true while a difference is left. ]]
local Follow = {}
Follow.__index = Follow
export type Follow = typeof(setmetatable(
	{} :: {
		n: number,
		turns: { [number]: boolean },
		shown: { number },
		speed: { number },
		x: { number },
		v: { number },
		last: { number }, -- the source in the frame before
		w: number,
		rest: boolean,
		fresh: boolean,
		started: boolean,
	},
	Follow
))

function Glide.follow(n: number, turns: { [number]: boolean }?): Follow
	return setmetatable({
		n = n,
		turns = turns or {},
		shown = table.create(n, 0),
		speed = table.create(n, 0),
		x = table.create(n, 0),
		v = table.create(n, 0),
		last = table.create(n, 0),
		w = 8,
		rest = false,
		fresh = false,
		started = false,
	}, Follow) :: Follow
end

function Follow.switch(self: Follow, seconds: number)
	self.w = Glide.rate(seconds)
	self.fresh = true
end

-- `flow` = how fast the source itself moves, when somebody knows it better than the last two frames
function Follow.show(self: Follow, now: { number }, dt: number, flow: { number }?): { number }
	local shown, speed, x, v, last = self.shown, self.speed, self.x, self.v, self.last
	dt = math.max(dt, 1e-4)
	if not self.started then
		self.started = true
		self.fresh = false
		table.move(now, 1, self.n, 1, shown)
		table.move(now, 1, self.n, 1, last)
		return shown
	end
	if self.fresh then
		self.fresh = false
		self.rest = true
		for k = 1, self.n do
			local to = if self.turns[k] then Glide.near(shown[k], now[k]) else now[k]
			-- where the picture would be now if it had just gone on
			x[k] = shown[k] + speed[k] * dt - to
			v[k] = speed[k] - (if flow then flow[k] else 0)
			last[k] = to
			shown[k] += speed[k] * dt
		end
		return shown
	end
	local left = 0
	for k = 1, self.n do
		local to = if self.turns[k] then Glide.near(last[k], now[k]) else now[k]
		last[k] = to
		if self.rest then
			x[k], v[k] = Glide.settle(x[k], v[k], self.w, dt)
			left = math.max(left, math.abs(x[k]), math.abs(v[k]) * 0.1)
		end
		local next = to + x[k]
		speed[k] = (next - shown[k]) / dt
		shown[k] = next
	end
	if self.rest and left < 1e-3 then
		self.rest = false
		for k = 1, self.n do
			x[k], v[k] = 0, 0
			shown[k] = last[k]
		end
	end
	return shown
end

return Glide
