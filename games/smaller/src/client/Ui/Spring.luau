--!strict
-- A number that moves by itself to where it should be, with speed, and can be sent elsewhere at any moment.
--   local s = Spring.new(0, 5, 0.6)   turns per second, 1 = no overshoot
--   s.goal = 1    s:step(dt) -> x     s.v += 3  gives it a push
local Spring = {}
Spring.__index = Spring
export type Spring = typeof(setmetatable({} :: { x: number, v: number, goal: number, f: number, z: number }, Spring))

function Spring.new(x: number, turns: number, damp: number): Spring
	return setmetatable({ x = x, v = 0, goal = x, f = turns * 2 * math.pi, z = damp }, Spring)
end
function Spring.step(self: Spring, dt: number): number
	local f, z = self.f, self.z
	local d = self.x - self.goal
	if math.abs(d) < 1e-4 and math.abs(self.v) < 1e-3 then
		self.x, self.v = self.goal, 0
		return self.x
	end
	if z < 0.999 then
		local w = f * math.sqrt(1 - z * z)
		local e = math.exp(-z * f * dt)
		local c, s = math.cos(w * dt), math.sin(w * dt)
		local b = (self.v + z * f * d) / w
		self.x = self.goal + e * (d * c + b * s)
		self.v = e * (self.v * c - (self.v * z * f + d * f * f) / w * s)
	else
		local e = math.exp(-f * dt)
		local b = self.v + f * d
		self.x = self.goal + (d + b * dt) * e
		self.v = (self.v - b * f * dt) * e
	end
	return self.x
end
return Spring
