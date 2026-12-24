--!strict
-- A smooth ride for the camera through points with times. It takes over with the place and the speed the camera has, and
-- hands over to a moving target (the camera behind you) without a jump. Never a roll.
--   local r = Rail.new({ { t, position, looks at, field of view? }, ... }, from: CFrame, speed, fov)
--   r:step(dt, target?) -> CFrame, fov      r.done     r:hurry()  a key was pressed: the same way, much faster
local Rail = {}
local PIECE = 0.05 -- seconds
Rail.__index = Rail
export type Key = { any }
type P = { t: number, p: Vector3, f: Vector3, v: number, vp: Vector3, vf: Vector3, vv: number }
export type Rail = typeof(setmetatable(
	{} :: {
		keys: { P },
		t: number,
		rate: number,
		want: number,
		push: number,
		caps: { number },
		done: boolean,
		long: number,
		blend: number,
		first: Vector2, -- where the camera looked when the ride took over: yaw, pitch
		ease: number,
		round: number, -- how far it has turned since: never jumps from one way round to the other
	},
	Rail
))

local function look(c: CFrame): Vector2
	local l = c.LookVector
	return Vector2.new(math.atan2(-l.X, -l.Z), math.asin(math.clamp(l.Y, -1, 1)))
end
local function near(a: number): number -- the short way round
	return (a + math.pi) % (2 * math.pi) - math.pi
end
local function smooth(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * u * (u * (u * 6 - 15) + 10)
end
-- from one look to another without ever tilting the head
local function between(a: Vector2, b: Vector2, w: number): Vector2
	return Vector2.new(a.X + near(b.X - a.X) * w, a.Y + (b.Y - a.Y) * w)
end

function Rail.new(keys: { Key }, from: CFrame, speed: Vector3, fov: number, blend: number?): Rail
	local list: { P } = {}
	local far = math.clamp(((keys[1][3] :: Vector3) - from.Position).Magnitude, 4, 40)
	table.insert(list, {
		t = 0,
		p = from.Position,
		f = from.Position + from.LookVector * far,
		v = fov,
		vp = speed,
		vf = speed,
		vv = 0,
	})
	for _, k in keys do
		table.insert(
			list,
			{ t = k[1], p = k[2], f = k[3], v = k[4] or fov, vp = Vector3.zero, vf = Vector3.zero, vv = 0 }
		)
	end
	for i = 2, #list - 1 do
		local a, b, c = list[i - 1], list[i], list[i + 1]
		local h0, h1 = b.t - a.t, c.t - b.t
		local k0, k1 = h1 / (h0 + h1), h0 / (h0 + h1)
		b.vp = (b.p - a.p) / h0 * k0 + (c.p - b.p) / h1 * k1
		b.vf = (b.f - a.f) / h0 * k0 + (c.f - b.f) / h1 * k1
		b.vv = (b.v - a.v) / h0 * k0 + (c.v - b.v) / h1 * k1
	end
	local self: Rail = setmetatable({
		keys = list,
		t = 0,
		rate = 1,
		want = 1,
		push = 0,
		caps = {},
		done = false,
		long = list[#list].t,
		blend = blend or 0,
		first = look(from),
		ease = 1,
		round = 0,
	}, Rail)
	-- turning round takes its time: the first look goes over into the look of the ride, 150 degrees a second or less
	do
		local p, f = self:at(math.min(1, self.long))
		local a = look(CFrame.lookAt(p, f)) - self.first
		self.ease = math.clamp(math.abs(near(a.X)) * 1.9 / 150 * 57.3, 0.7, math.max(0.7, self.long - 0.2))
	end
	-- how fast each piece of the way may be flown in a hurry: at most 280 degrees a second, and no sharp corners
	for i = 0, math.ceil(self.long / PIECE) do
		local t = math.min(i * PIECE, self.long - 2 * PIECE)
		local p0, f0 = self:at(t)
		local p1, f1 = self:at(t + PIECE)
		local p2, f2 = self:at(t + 2 * PIECE)
		local a0, a1, a2 = (f0 - p0).Unit, (f1 - p1).Unit, (f2 - p2).Unit
		local turn = math.max(math.acos(math.clamp(a0:Dot(a1), -1, 1)), math.acos(math.clamp(a1:Dot(a2), -1, 1)))
		local v0, v1 = (p1 - p0) / PIECE, (p2 - p1) / PIECE
		local bend = (v1 - v0).Magnitude / PIECE / math.max(v1.Magnitude, 20)
		self.caps[i + 1] = math.max(1, math.min(280 / math.max(math.deg(turn) / PIECE, 1), 12 / math.max(bend, 0.1)))
	end
	return self
end

function Rail.hurry(self: Rail)
	self.want = 3.2
end

function Rail.at(self: Rail, t: number): (Vector3, Vector3, number)
	local k = self.keys
	local i = 1
	while i < #k - 1 and t > k[i + 1].t do
		i += 1
	end
	local a, b = k[i], k[i + 1]
	local w = b.t - a.t
	local u = math.clamp((t - a.t) / w, 0, 1)
	local u2, u3 = u * u, u * u * u
	local h0, h1, h2, h3 = 2 * u3 - 3 * u2 + 1, (u3 - 2 * u2 + u) * w, 3 * u2 - 2 * u3, (u3 - u2) * w
	return a.p * h0 + a.vp * h1 + b.p * h2 + b.vp * h3,
		a.f * h0 + a.vf * h1 + b.f * h2 + b.vf * h3,
		a.v * h0 + a.vv * h1 + b.v * h2 + b.vv * h3
end

function Rail.step(self: Rail, dt: number, target: CFrame?, fov: number?): (CFrame, number)
	-- faster when a key was pressed, and slower again before a bend
	local want = self.want
	if want > 1 then
		local i = math.floor(self.t / PIECE)
		for k = i, i + math.ceil(0.32 * self.rate / PIECE) do
			want = math.min(want, self.caps[k + 1] or want)
		end
	end
	self.push += ((want - self.rate) * 30 - self.push * 11) * dt
	self.rate += self.push * dt
	self.t += dt * self.rate
	local p, f, v = self:at(math.min(self.t, self.long))
	local see = look(CFrame.lookAt(p, f))
	if self.t < self.ease then
		self.round += near(see.X - self.first.X - self.round)
		local w = smooth(self.t / self.ease)
		see = Vector2.new(self.first.X + self.round * w, self.first.Y + (see.Y - self.first.Y) * w)
	end
	if target and self.blend > 0 then
		local w = smooth((self.t - (self.long - self.blend)) / self.blend)
		p = p:Lerp(target.Position, w)
		see = between(see, look(target), w)
		v += ((fov or v) - v) * w
	end
	local at = CFrame.new(p) * CFrame.Angles(0, see.X, 0) * CFrame.Angles(see.Y, 0, 0)
	self.done = self.t >= self.long
	return at, v
end

return Rail
