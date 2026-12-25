--!strict
-- Stand-in for src/client/Places: a piece of ground, a wall with a door in the colour of the home, a lamp. And the workshop.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Town = require(ReplicatedStorage.Shared.Town)
local Make = require(script.Parent.Make)

local Places = {}
Places.__index = Places
local cf, v3 = CFrame.new, Vector3.new
local WALLS = {
	school = "C98A5A",
	shelter = "6E8F86",
	lantern = "8A6A8E",
	home = "D9C49A",
	rescue = "6E8F86",
	workshop = "9A7B5C",
}

function Places.new(kit: any, stop: any, _plan: any): any
	local self: any = setmetatable({}, Places)
	local m = Instance.new("Model")
	m.Name = stop.place
	self.model, self.kit, self.stop = m, kit, stop
	local G = BusPlan.GROUND
	local grass = { Material = Enum.Material.Grass }
	Make.part(m, v3(60, 0.3, 90), cf(43, G - 0.05, -20), "7FA05E", grass)
	Make.part(m, v3(16, 0.34, 9), cf(20, G - 0.03, -16), "CDB88E", { Material = Enum.Material.Cobblestone })
	local home = stop.home or (stop.kind == "lantern" and "lantern") or nil
	local colour = if home then Town.HOMES[home].colour else "B4473F"
	if stop.kind == "rescue" then
		-- a tree, and somebody small below it
		local at = BusPlan.CARD_SPOTS[2]
		Make.post(m, 12, 1.6, cf(at.X + 2.6, G + 6, at.Z), "6B4A35")
		Make.ball(m, v3(13, 9, 13), cf(at.X + 3, G + 14, at.Z), "4F7A45", grass)
	elseif stop.kind == "shelter" then
		Make.part(m, v3(0.6, 7, 14), cf(27, G + 3.5, -16), "6E8F86", { Material = Enum.Material.WoodPlanks })
		Make.part(m, v3(8, 0.6, 16), cf(24, G + 7.4, -16) * CFrame.Angles(0, 0, 0.12), "B4473F")
	else
		local x = if stop.kind == "school" then 30 else 0 -- behind the line on its path
		local wide = if stop.kind == "school" then 44 elseif stop.kind == "lantern" then 34 else 20
		for floor = 0, if stop.kind == "home" then 1 else 2 do
			local y = G + floor * BusPlan.STOREY + 6
			Make.part(m, v3(14, 12, wide), cf(x + 35, y, -16), WALLS[stop.kind] or "D9C49A")
			for z = -wide / 2 + 4, wide / 2 - 4, 6 do
				if floor > 0 or math.abs(z) > 3 then
					Make.part(
						m,
						v3(0.3, 3.6, 2.6),
						cf(x + 27.9, y + 0.6, -16 + z),
						"FFD58A",
						{ Material = Enum.Material.Neon }
					)
				end
			end
		end
		local top = G + (if stop.kind == "home" then 2 else 3) * BusPlan.STOREY
		Make.part(m, v3(17, 1.2, wide + 3), cf(x + 35, top + 0.4, -16), colour)
		self.door =
			Make.part(m, v3(0.4, 7, 4), cf(x + 27.8, G + 3.5, -16), colour, { Material = Enum.Material.WoodPlanks })
		Make.ball(m, v3(0.4, 2, 2), cf(x + 27.7, G + 9, -16), colour)
	end
	local lamp = Make.ball(m, v3(1, 1.2, 1), cf(16.5, G + 8, -26), "FFE2A8", { Material = Enum.Material.Neon })
	Make.post(m, 8, 0.4, cf(16.5, G + 4, -26), "2B2430")
	Make.light(lamp, "FFD9A0", 32, 1.4)
	m.WorldPivot = CFrame.identity
	return self
end
function Places.load(_: { any }) end
function Places.arrived(_: any) end
function Places.greet(self: any, _kids: { any }?)
	if self.door then
		self.door.Color = Color3.fromHex("FFE2A8")
	end
end
function Places.twins(_: any, _on: boolean) end
function Places.leaving(_: any) end
function Places.step(_: any, _dt: number) end
function Places.destroy(self: any)
	self.model:Destroy()
end

-- ---------------------------------------------------------------- the workshop: a hall around the bus, parts along the right wall
function Places.workshop(_kit: any): any
	local m = Instance.new("Model")
	m.Name = "Workshop"
	local G = BusPlan.GROUND
	local brick = { Material = Enum.Material.Brick }
	Make.part(m, v3(90, 0.4, 110), cf(6, G - 0.1, 0), "8E8276", { Material = Enum.Material.Concrete })
	Make.part(m, v3(1, 34, 110), cf(-36, G + 17, 0), "9C5B45", brick)
	Make.part(m, v3(1, 34, 110), cf(48, G + 17, 0), "9C5B45", brick)
	Make.part(m, v3(86, 34, 1), cf(6, G + 17, 55), "9C5B45", brick)
	Make.part(m, v3(22, 34, 1), cf(-25, G + 17, -55), "9C5B45", brick)
	Make.part(m, v3(34, 34, 1), cf(31, G + 17, -55), "9C5B45", brick)
	Make.part(m, v3(86, 1, 110), cf(6, G + 34, 0), "5B4636", { Material = Enum.Material.WoodPlanks })
	for _, z in { -36, -10, 16 } do
		local lamp = Make.ball(m, v3(2.4, 1.4, 2.4), cf(24, G + 17, z), "FFE2A8", { Material = Enum.Material.Neon })
		Make.light(lamp, "FFCF8E", 46, 1.3)
	end
	local gate = Make.part(m, v3(28, 26, 0.8), cf(0, G + 13, -55), "B4473F", { Material = Enum.Material.CorrodedMetal })
	m.WorldPivot = CFrame.identity
	local shop: any = { model = m, spots = {} }
	function shop:gate(k: number)
		gate.CFrame = cf(0, G + 13 + 25 * k, -55)
	end
	local shown: { Instance } = {}
	function shop:parts(list: { any })
		for _, x in shown do
			x:Destroy()
		end
		shown = {}
		for i, p in list do
			local z = -26 + (i - 1) * 5.2
			local at = v3(38, G + 3, z)
			shop.spots[p.id] = at
			table.insert(
				shown,
				Make.part(m, v3(4, 0.4, 4), cf(38, G + 1.8, z), "7A4B31", { Material = Enum.Material.WoodPlanks })
			)
			local box =
				Make.part(m, v3(2.4, 2, 2.4), cf(at), if p.own then "6E6458" elseif p.can then "F2B632" else "B98A52")
			table.insert(shown, box)
		end
	end
	function shop:sheet(_: string) end
	function shop:outline(_: string?) end
	function shop:carry(_: string, _: any) end
	function shop:bolt(_: string, _: number) end
	function shop:step(_: number) end
	return shop
end

return Places
