--!strict
--[[ Wet prints: somebody nobody can see comes up the aisle, and both feet are left ones. The prints themselves lie in Bus/Inside/Mess.
Wipe the newest one.
  right: it hops back to the door on what is left of the water, and is out.
  wrong: it has found a seat. The cushion sinks, and it gets cold there. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Fx = require(script.Parent.Parent.Trouble.Fx)

local It = {}
It.__index = It
local v3 = Vector3.new
local WATER = { Color3.fromRGB(150, 202, 220), Color3.fromRGB(206, 232, 238) }

function It.new(kit: any, _: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box = kit, box
	self.t, self.mode, self.known, self.at, self.hops = 0, "near", {}, v3(0.8, 0, -13), 0
	return self
end
local function splash(self: any, at: Vector3, n: number)
	Fx.fling(self.box, {
		n = n,
		at = at + v3(0, 0.15, 0),
		spread = v3(0.3, 0, 0.3),
		speed = { 2, 5.5 },
		cone = 0.7,
		size = { 0.09, 0.2 },
		color = WATER,
		life = { 0.4, 0.7 },
		fall = 18,
		floor = 0.03,
		bounce = 0,
		shape = "drop",
	})
end
function It.sign(self: any)
	self.kit.sound("danger_boots", v3(0, 1, -13))
end
function It.here(self: any)
	self.mode, self.t = "here", 0
end
function It.right(self: any)
	self.mode, self.t = "hop", 0
	self.kit.sound("danger_boots_off", self.at)
end
function It.wrong(self: any)
	self.mode, self.t = "sit", 0
	local seat = BusPlan.SEATS[10].at.Position
	self.kit.sound("danger_boots_sit", seat)
	Fx.fling(self.box, {
		n = 14,
		at = seat + v3(0, 1.4, 0),
		spread = v3(1, 0.8, 1),
		speed = { 0.5, 2 },
		cone = 1.4,
		size = { 0.5, 1.1 },
		color = { Color3.fromRGB(206, 226, 240), Color3.fromRGB(236, 244, 250) },
		life = { 1.2, 2.2 },
		grow = 1.7,
		clear = 0.4,
		drag = 1.4,
		shape = "smoke",
	})
end
function It.step(self: any, dt: number): boolean?
	self.t += dt
	local mode = self.mode :: string
	if mode == "here" then
		local s = self.kit.state()
		for _, m in if s and s.mess then s.mess else {} do
			if m.what == "boots" and not self.known[m.id] then
				self.known[m.id], self.at = true, m.at
				splash(self, m.at, 7)
				self.kit.sound("danger_boots_step", m.at)
			end
		end
	elseif mode == "hop" then
		-- to the door, faster and faster
		local n = self.t // 0.24
		if n > self.hops and n <= 8 then
			self.hops = n
			local k = n / 8
			local door = BusPlan.DOOR.Position + v3(-1.4, 0, 0)
			local at = v3(self.at.X, 0, self.at.Z):Lerp(door, k)
			splash(self, at, 8 - n // 2)
			self.kit.sound("danger_boots_step", at)
		end
		return self.t > 2.8
	elseif mode == "sit" then
		return self.t > 3
	end
	return false
end

return It
