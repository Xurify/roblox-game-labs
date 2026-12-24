--!strict
-- A smooth ride for the camera through points with times. It takes over with the place and the speed the camera has, and
-- hands over to a moving target (the camera behind you) without a jump. Never a roll.
--   local r = Rail.new({ { t, position, looks at, field of view? }, ... }, from: CFrame, speed, fov)
--   r:step(dt, target?) -> CFrame, fov      r.done     r:hurry()  a key was pressed: the same way, much faster
local Rail = {}
Rail.__index = Rail
export type Key = { any }
type P = { t: number, p: Vector3, f: Vector3, v: number, vp: Vector3, vf: Vector3, vv: number }
export type Rail = typeof(setmetatable(
	{} :: {
		keys: { P },
		t: number,
		rate: number,
		want: number,
		done: boolean,
		long: number,
		blend: number,
		last: number,
	},
	Rail
))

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
	return setmetatable({
		keys = list,
		t = 0,
		rate = 1,
		want = 1,
		done = false,
		long = list[#list].t,
		blend = blend or 0,
		last = 0,
	}, Rail)
end

function Rail.hurry(self: Rail)
	self.want = 3.6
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
	self.rate += (self.want - self.rate) * (1 - math.exp(-3.5 * dt))
	self.t += dt * self.rate
	local p, f, v = self:at(math.min(self.t, self.long))
	local at = CFrame.lookAt(p, f)
	if target and self.blend > 0 then
		local u = math.clamp((self.t - (self.long - self.blend)) / self.blend, 0, 1)
		local w = u * u * u * (u * (u * 6 - 15) + 10)
		at = CFrame.new(p:Lerp(target.Position, w)) * at.Rotation:Lerp(target.Rotation, w)
		v += ((fov or v) - v) * w
	end
	self.done = self.t >= self.long
	return at, v
end

return Rail
