--!strict
--[[ Depot: where every night starts and ends. A long low house with warm windows, a canopy, and a bench.
  Depot.new(parent) -> Depot      Depot.at(depot, z)  z studs behind the bus (negative: still ahead) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Make = require(script.Parent.Make)

local Depot = {}
local cf, v3 = CFrame.new, Vector3.new

export type Depot = { model: Model, parts: { BasePart }, rest: { CFrame }, goals: { CFrame }, z: number, pose: CFrame }

local function wrap(m: Model, parent: Instance): Depot
	local d: Depot = { model = m, parts = {}, rest = {}, goals = {}, z = 0, pose = cf() }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") then
			table.insert(d.parts, p)
			table.insert(d.rest, p.CFrame)
		end
	end
	d.goals = table.clone(d.rest)
	m.Parent = parent
	return d
end

-- made = the road's own depot, when it has one
function Depot.new(parent: Instance, made: (() -> Model)?): Depot
	if made then
		local ok, m = pcall(made)
		if ok and m then
			return wrap(m, parent)
		end
	end
	local m = Instance.new("Model")
	m.Name = "Depot"
	local G = BusPlan.GROUND
	local wood, cloth = { Material = Enum.Material.WoodPlanks }, { Material = Enum.Material.Fabric }
	local glow = { Material = Enum.Material.Neon }
	Make.part(m, v3(30, 0.3, 84), cf(28, G + 0.05, -14), "7C6A6B", { Material = Enum.Material.Cobblestone })
	-- the house
	local x = 40
	Make.part(m, v3(16, 15, 66), cf(x + 6, G + 7.5, -14), "C96F4F", { Material = Enum.Material.Brick })
	for s = -1, 1, 2 do
		Make.part(
			m,
			v3(12, 1, 70),
			cf(x + 6 + s * 5, G + 17.6, -14) * CFrame.Angles(0, 0, -s * 0.55),
			"3E5A7C",
			{ Material = Enum.Material.Slate }
		)
	end
	for i = 0, 5 do
		local z = -42 + i * 11.2
		Make.part(m, v3(0.5, 6.4, 5), cf(x - 2.1, G + 7, z), "F2E2C0")
		local w = Make.part(m, v3(0.4, 5.4, 4), cf(x - 2.3, G + 7, z), "FFCB75", glow)
		Make.part(m, v3(0.5, 5.4, 0.35), cf(x - 2.4, G + 7, z), "F2E2C0")
		Make.part(m, v3(0.5, 0.35, 4), cf(x - 2.4, G + 7, z), "F2E2C0")
		if i % 2 == 0 then
			local l = Make.light(w, "FFC27A", 26, 1.1)
			l.Name = "Window"
		end
		Make.part(m, v3(1.2, 1, 4.6), cf(x - 2.8, G + 3.2, z), "6B4A35", wood)
		for k = -1, 1 do
			Make.ball(
				m,
				v3(1.1, 1.3, 1.1),
				cf(x - 2.9, G + 4.2, z + k * 1.4),
				({ "D3574A", "E9B44C", "DB6F87" })[k + 2]
			)
		end
	end
	-- the door they go home through
	Make.part(m, v3(0.6, 9, 6), cf(x - 2.2, G + 4.5, -19), "3F6FA8", wood)
	Make.ball(m, v3(0.4, 0.5, 0.5), cf(x - 2.7, G + 4.4, -17), "F2C25B")
	-- the canopy, with scallops and hanging lamps
	for i = 0, 4 do
		local z = -42 + i * 14
		Make.post(m, 11, 0.7, cf(18, G + 5.5, z), "5A3B2B")
		Make.ball(m, v3(1.2, 0.8, 1.2), cf(18, G + 0.4, z), "5A3B2B")
	end
	Make.part(m, v3(22, 0.6, 66), cf(27.4, G + 11.8, -14) * CFrame.Angles(0, 0, 0.1), "4F7A5B", wood)
	for i = 0, 21 do
		Make.ball(
			m,
			v3(0.4, 2.4, 3),
			cf(16.6, G + 10.6, -45.5 + i * 3),
			if i % 2 == 0 then "E9D6B0" else "4F7A5B",
			cloth
		)
	end
	for i = 0, 2 do
		local b = Make.ball(m, v3(1.8, 1.4, 1.8), cf(22, G + 9.4, -36 + i * 22), "FFE2A8", glow)
		Make.light(b, "FFC27A", 30, 1.5)
		Make.post(m, 1.6, 0.12, cf(22, G + 10.8, -36 + i * 22), "2A2438")
	end
	Make.part(m, v3(2.4, 0.5, 10), cf(33, G + 2, -38), "9A6A44", wood)
	Make.part(m, v3(0.5, 2.6, 10), cf(34.4, G + 3.4, -38), "9A6A44", wood)
	for s = -1, 1, 2 do
		Make.part(m, v3(2, 2, 0.6), cf(33.2, G + 1, -38 + s * 4), "5A3B2B")
	end
	Make.ball(m, v3(2.4, 2.4, 3.4), cf(33, G + 1.2, -30), "8A4B32", { Material = Enum.Material.Leather })
	return wrap(m, parent)
end

-- pose = where it stands on the winding road; without it straight ahead or behind
function Depot.at(d: Depot, z: number, pose: CFrame?)
	if math.abs(z - d.z) < 0.01 then
		return
	end
	d.z = z
	d.pose = if z == 0 then cf() else pose or cf(0, 0, z)
	for i, c in d.rest do
		d.goals[i] = d.pose * c
	end
	workspace:BulkMoveTo(d.parts, d.goals, Enum.BulkMoveMode.FireCFrameChanged)
end

return Depot
