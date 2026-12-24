--!strict
-- Stand-in for src/client/Trouble: a brown log that gets shorter, or a brown heap that sinks.
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Make = require(script.Parent.Make)
local Trouble = {}
Trouble.__index = Trouble
function Trouble.new(_kit: any, trouble: any): any
	local self: any = setmetatable({}, Trouble)
	local m = Instance.new("Model")
	local at = BusPlan.TROUBLE_AT
	if trouble.id == "tyre" then
		-- a wheel leans beside the bus
		self.log =
			Make.post(m, 1.2, 4, CFrame.new(11.4, BusPlan.GROUND + 2, -6) * CFrame.Angles(0, 0, math.pi / 2), "2B2430")
	elseif trouble.id == "boil" then
		self.log = Make.ball(m, Vector3.new(6, 6, 5), CFrame.new(0, 6, -27), "F4EFE2", { Transparency = 0.5 })
	elseif trouble.id == "lamps" then
		self.log = Make.ball(m, Vector3.new(1.4, 1.4, 1), CFrame.new(5, 2, -25.5), "4A3A30")
	elseif trouble.id == "tree" then
		self.log = Make.post(m, 26, 4, at * CFrame.new(0, 2, 0), "6B4A35", { Material = Enum.Material.Wood })
		Make.ball(m, Vector3.new(12, 9, 10), at * CFrame.new(16, 4, 0), "4F7A45", { Material = Enum.Material.Grass })
	else
		self.log = Make.ball(m, Vector3.new(24, 3, 16), at, "5E4632", { Material = Enum.Material.Mud })
	end
	m.WorldPivot = CFrame.identity
	self.model, self.k, self.size = m, 0, self.log.Size
	return self
end
function Trouble.work(self: any, done: number, _by: { number })
	self.k = done
	self.log.Size = self.size * Vector3.new(1, 1 - done * 0.6, 1 - done * 0.6)
end
function Trouble.done(self: any)
	self.log.Transparency = 1
end
function Trouble.step(_: any, _: number) end
function Trouble.destroy(self: any)
	self.model:Destroy()
end
return Trouble
