--!strict
-- Stand-in for src/client/Water: a blue plane that comes up beside the bus.
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Make = require(script.Parent.Make)
local Water = {}
Water.__index = Water
function Water.new(kit: any, _bus: any, _road: any): any
	local self: any = setmetatable({}, Water)
	self.plane = Make.part(
		kit.parent,
		Vector3.new(1400, 1, 1400),
		CFrame.new(0, -14, 0),
		"3E7F9A",
		{ Transparency = 1, Reflectance = 0.15 }
	)
	self.y, self.from, self.to, self.t, self.long = -14, -14, -14, 1, 1
	return self
end
function Water.set(self: any, water: string, seconds: number)
	self.from, self.to = self.y, if water == "dry" then -14 else (BusPlan.WATER_Y :: any)[water]
	self.t, self.long = 0, math.max(seconds, 0.01)
end
function Water.flood(_: any, _: number) end
function Water.leak(_: any, _: number, _: boolean) end
function Water.waves(_: any, _: number) end
function Water.step(self: any, dt: number)
	self.t += dt
	self.y = self.from + (self.to - self.from) * math.clamp(self.t / self.long, 0, 1)
	self.plane.CFrame = CFrame.new(0, self.y - 0.5, 0)
	self.plane.Transparency = if self.y < -13 then 1 else 0.25
end
return Water
