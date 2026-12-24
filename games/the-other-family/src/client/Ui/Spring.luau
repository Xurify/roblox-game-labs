--!strict
--[[ Numbers that move like things do. Any of them can be sent somewhere else at any moment, without a jump.

  local s = Spring.new(0, function(v) frame.Position = ... end)
  s:to(1, 0.25, 0.12)   there in about 0.25 s, 12 % past it and back      s:set(0)   at once      s:kick(3)  push ]]
local RunService = game:GetService("RunService")

local Watch = require(script.Parent.Parent.Watch)

local Spring = {}
Spring.__index = Spring

export type Spring = typeof(setmetatable(
	{} :: { v: number, speed: number, goal: number, k: number, c: number, apply: (number) -> () },
	Spring
))
local awake: { [Spring]: boolean } = {}

function Spring.new(v: number, apply: (number) -> ()): Spring
	local s = setmetatable({ v = v, speed = 0, goal = v, k = 300, c = 34, apply = apply }, Spring) :: Spring
	apply(v)
	return s
end

function Spring.to(self: Spring, goal: number, time: number?, over: number?)
	local o = math.clamp(over or 0, 0, 0.6)
	-- damping from the overshoot, stiffness from the time to get there
	local z = if o < 0.001 then 1 else -math.log(o) / math.sqrt(math.pi ^ 2 + math.log(o) ^ 2)
	local w = (if o < 0.001 then 4.7 else 2.6) / math.max(time or 0.25, 0.02)
	self.k, self.c = w * w, 2 * z * w
	self.goal = goal
	awake[self] = true
end
function Spring.set(self: Spring, v: number)
	self.v, self.goal, self.speed = v, v, 0
	awake[self] = nil
	self.apply(v)
end
function Spring.kick(self: Spring, speed: number)
	self.speed += speed
	awake[self] = true
end

RunService.PreRender:Connect(function(dt)
	for s in awake do
		local left = math.min(dt * Watch.slow, 0.1)
		while left > 0 do
			local step = math.min(left, 1 / 240)
			left -= step
			s.speed += ((s.goal - s.v) * s.k - s.speed * s.c) * step
			s.v += s.speed * step
		end
		if math.abs(s.goal - s.v) < 0.0005 and math.abs(s.speed) < 0.005 then
			s.v, s.speed = s.goal, 0
			awake[s] = nil
		end
		s.apply(s.v)
	end
end)

return Spring
