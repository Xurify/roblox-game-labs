--!strict
--[[ Two lights in the mist. One goes on and off, as lighthouses do. The other one shines all the time, and it is no lighthouse.
  right: the real one greets, three short ones and a bell. The other one opens its eyes and swims away, caught.
  wrong: something scrapes along the floor of the bus. ]]
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Pieces = require(script.Parent.Pieces)
local Surface = require(script.Parent.Parent.Kit.Surface)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin = math.sin
local WARM, COLD = Color3.fromRGB(255, 214, 140), Color3.fromRGB(246, 236, 214)
local LAMP, OFF = 17.4, 17

function It.new(kit: any, d: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box = kit, box
	self.dist, self.side = d.dist or Fx.dist(kit) + 600, d.side or 1
	self.t, self.clock, self.mode, self.away = 0, 0, "wait", 0
	if kit.road and kit.road.halt then
		pcall(kit.road.halt, kit.road, self.dist, "both")
	end
	return self
end
function It.sign(self: any)
	self.kit.sound("danger_light", v3(self.side * 14, 12, -90))
	self.good, self.bad = Pieces.glow(self.box, WARM), Pieces.glow(self.box, COLD)
	task.spawn(function()
		Pieces.load({ "Tower", "Asleep", "Awake" })
		if self.gone then
			return
		end
		self.tower, self.fake = Pieces.put("Tower", self.box), Pieces.put("Tower", self.box)
		self.asleep, self.awake = Pieces.put("Asleep", self.box), Pieces.put("Awake", self.box)
		if self.fake then
			-- nearly the same colours
			self.fake.part.Color = Color3.fromRGB(206, 198, 226)
		end
		self.bulbs = {}
		for i = 1, 2 do
			local b = Fx.shape("drop", v3(1.9, 2.3, 1.9), cf(0, -400, 0), WARM, self.box)
			Surface.put(b, "glow")
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = WARM, 40, 2
			l.Parent = b
			self.bulbs[i] = { b, l }
		end
	end)
end
function It.here(_: any) end
function It.right(self: any)
	self.mode, self.t = "greet", 0
	self.kit.sound("danger_light_right", v3(self.side * 14, 12, -8))
end
function It.wrong(self: any)
	self.mode, self.t = "scrape", 0
	self.kit.sound("danger_light_scrape", v3(0, -2, -6))
	local inside = self.kit.bus and self.kit.bus.inside
	if inside and inside.hop then
		inside:hop(1.6)
	end
end
function It.step(self: any, dt: number): boolean?
	self.t += dt
	self.clock += dt
	local t, mode, side = self.t, self.mode :: string, self.side :: number
	local frame = Fx.frame(self.kit, self.dist)
	local on = if self.clock % 1.8 < 0.8 then 1 else 0
	if mode == "greet" and t < 1.8 then
		on = if t % 0.5 < 0.25 then 1 else 0
	end
	self.k = (self.k or 0) + (on - (self.k or 0)) * math.min(1, dt * 16)
	local good = frame * cf(side * OFF, -1.8, -8)
	local bad = frame * cf(-side * OFF, -1.8, -8)
	if mode ~= "wait" then
		-- it has been seen: a little hop, then away with its whole body
		self.away += dt * 16 * Fx.ease((t - 0.5) / 1.5)
		bad = bad
			* cf(-side * self.away, 1.4 * sin(math.clamp(t / 0.5, 0, 1) * math.pi) + self.away * 0.1, self.away * 0.4)
			* ang(0, 0, side * (0.3 * Fx.ease((t - 0.4) / 0.6) + 0.12 * sin(t * 7)))
	end
	Pieces.move(self.tower, good)
	Pieces.move(self.fake, bad)
	local face = bad * cf(0, 13, 2.2)
	Pieces.move(self.asleep, if mode == "wait" then face * cf(0, 0, 0.1) else cf(0, -400, 0))
	Pieces.move(self.awake, if mode == "wait" then cf(0, -400, 0) else face)
	local a, b = good * v3(0, LAMP, 0), bad * v3(0, LAMP, 0)
	-- from nearby the lamps themselves are enough
	local function wide(at: Vector3): number
		return 24 + math.clamp((-at.Z - 60) / 20, 0, 9)
	end
	self.good(a, wide(a), self.k)
	self.bad(b, wide(b), 0.94)
	if self.bulbs then
		self.bulbs[1][1].CFrame, self.bulbs[2][1].CFrame = cf(a), cf(b)
		self.bulbs[1][1].Color = Color3.fromRGB(120, 92, 70):Lerp(WARM, self.k)
		self.bulbs[1][2].Brightness = 2.4 * self.k
	end
	return mode ~= "wait" and (t > 9 or frame.Position.Z > 130)
end
function It.destroy(self: any)
	self.gone = true
end

return It
