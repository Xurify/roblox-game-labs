--!strict
--[[ Stand-in for src/client/Station: a gas station on the right side of the road, built beside the standing bus. A pump at
BusPlan.PETROL, a bright roof on two posts, a tall sign that is seen from far away, the little house with its door at BusPlan.LOO. ]]
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Make = require(script.Parent.Make)
local cf, v3 = CFrame.new, Vector3.new
local Station = {}
Station.__index = Station
function Station.new(_kit: any): any
	local self: any = setmetatable({}, Station)
	local m = Instance.new("Model")
	m.Name = "Station"
	local G = BusPlan.GROUND
	local P = BusPlan.PETROL
	Make.part(m, v3(20, 0.2, 40), cf(21, G + 0.1, 4), "B8AFA6")
	-- the roof with a warm light under it
	Make.part(m, v3(15, 1, 22), cf(19, G + 15, P.Z), "D6402F")
	Make.part(m, v3(13, 0.2, 20), cf(19, G + 14.4, P.Z), "FFE9B0", { Material = Enum.Material.Neon })
	for _, z in { -8, 8 } do
		Make.post(m, 15, 0.8, cf(24, G + 7.5, P.Z + z), "F4EFE2")
	end
	local lamp = Make.ball(m, v3(1, 1, 1), cf(18, G + 13, P.Z), "FFE9B0", { Transparency = 1 })
	Make.light(lamp, "FFD890", 34, 1.6)
	-- the pump, its glass and the nozzle
	Make.part(m, v3(2.2, 5.4, 2.6), cf(P.X + 1.4, G + 2.7, P.Z), "E2B04A")
	Make.ball(m, v3(2.4, 2.4, 2.4), cf(P.X + 1.4, G + 6.4, P.Z), "FFF6DC", { Material = Enum.Material.Neon })
	self.glass = Make.part(m, v3(0.2, 2, 1.6), cf(P.X + 0.25, G + 3.8, P.Z), "2B2430")
	self.nozzle = Make.part(m, v3(0.5, 0.9, 1.4), cf(P.X, G + 3, P.Z + 1.8), "2B2430")
	self.hose = Make.part(m, v3(0.3, 0.3, 1), cf(0, -60, 0), "2B2430")
	-- the sign on its tall post
	Make.post(m, 26, 0.9, cf(15, G + 13, -12), "F4EFE2")
	Make.part(m, v3(8, 6, 0.8), cf(17, G + 24, -12), "D6402F")
	Make.part(m, v3(7, 5, 1), cf(17, G + 24, -12), "FFE9B0", { Material = Enum.Material.Neon })
	-- the little house
	local L = BusPlan.LOO
	Make.part(m, v3(7, 9, 7), cf(L.X + 4.6, G + 4.5, L.Z), "7C9A4A")
	Make.part(m, v3(8, 0.8, 8), cf(L.X + 4.6, G + 9.2, L.Z), "D6402F")
	self.door = Make.part(m, v3(0.3, 6, 3.4), cf(L.X + 1, G + 3, L.Z), "F4EFE2")
	self.puddle = Make.post(m, 0.1, 7, cf(P.X - 2.4, -60, P.Z), "8C6A9A", { Transparency = 0.35 })
	m.WorldPivot = CFrame.identity
	self.model, self.k = m, 0
	return self
end
-- how full the tank is, 0 to 1, and is the nozzle in the bus?
function Station.fill(self: any, k: number, on: boolean)
	self.k = k
	self.glass.Color = Color3.fromHex("2B2430"):Lerp(Color3.fromHex("7CD67C"), k)
	local P, F = BusPlan.PETROL, BusPlan.FILLER
	if on ~= self.on then
		self.on = on
		local a, b = v3(P.X, BusPlan.GROUND + 3, P.Z + 1), v3(F.X + 0.6, F.Y, F.Z)
		if on then
			self.nozzle.CFrame = cf(b)
			self.hose.Size = v3(0.3, 0.3, (a - b).Magnitude)
			self.hose.CFrame = CFrame.lookAt((a + b) / 2, b)
		else
			self.nozzle.CFrame = cf(P.X, BusPlan.GROUND + 3, P.Z + 1.8)
			self.hose.CFrame = cf(0, -60, 0)
		end
	end
end
-- it has run over
function Station.spill(self: any)
	self.puddle.CFrame = cf(BusPlan.PETROL.X - 2.4, BusPlan.GROUND + 0.25, BusPlan.PETROL.Z)
end
-- the door of the little house: somebody is inside
function Station.loo(self: any, busy: boolean)
	self.door.Color = Color3.fromHex(if busy then "D6402F" else "F4EFE2")
end
function Station.step(_: any, _: number) end
function Station.destroy(self: any)
	self.model:Destroy()
end
return Station
