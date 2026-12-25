--!strict
--[[ Yard: what you bump into in the yard of the depot: ground, walls, a few things, and for every bus the same invisible boxes
as for the real one (Body), copied. Built when the first person comes. What you see is made by each player's computer. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DepotPlan = require(ReplicatedStorage.Shared.DepotPlan)

local Yard = {}
local v3, cf = Vector3.new, CFrame.new
local built: Folder? = nil
-- what belongs to the one real bus
local NOT: { [string]: boolean } =
	{ Door = true, Ground = true, Driver = true, Chair = true, Rail = true, RailEnd = true }

function Yard.build(body: Folder): Folder
	local have = built
	if have then
		return have
	end
	local folder = Instance.new("Folder")
	folder.Name = "Yard"
	local function box(at: CFrame, size: Vector3)
		local p = Instance.new("Part")
		p.Name = "Wall"
		p.Anchored, p.Transparency, p.CastShadow = true, 1, false
		p.CanQuery, p.CanTouch = false, false
		p.Size, p.CFrame = size, DepotPlan.ORIGIN * at
		p.Parent = folder
	end
	local G, X, Z0, Z1 = DepotPlan.GROUND, DepotPlan.X, DepotPlan.Z0, DepotPlan.Z1
	local mid, long = (Z0 + Z1) / 2, Z1 - Z0
	box(cf(0, G - 2, mid), v3(X * 2 + 40, 4, long + 40))
	for _, s in { -1, 1 } do
		box(cf(s * (X + 2), G + 20, mid), v3(4, 48, long + 8))
		box(cf(0, G + 20, if s < 0 then Z0 - 2 else Z1 + 2), v3(X * 2 + 8, 48, 4))
	end
	local function thing(at: CFrame, size: Vector3)
		box(DepotPlan.ORIGIN:ToObjectSpace(at) * cf(0, size.Y / 2, 0), size)
	end
	thing(DepotPlan.LOU * cf(0, 0, 5), v3(34, 24, 12))
	thing(DepotPlan.BOARD, v3(15, 13, 1.6))
	for _, at in DepotPlan.BENCHES do
		thing(at, v3(9, 2, 2.6))
	end
	for _, at in DepotPlan.TREES do
		box(cf(at.X, G + 2, at.Z), v3(6, 7, 6))
	end
	for _, at in DepotPlan.LAMPS do
		box(cf(at.X, G + 6, at.Z), v3(1.6, 12, 1.6))
	end
	for _, frame in DepotPlan.BUS do
		for _, p in body:GetChildren() do
			if p:IsA("BasePart") and not NOT[p.Name] then
				local q = p:Clone()
				q.CFrame = frame * p.CFrame
				q.Parent = folder
			end
		end
	end
	folder.Parent = workspace
	built = folder
	return folder
end

return Yard
