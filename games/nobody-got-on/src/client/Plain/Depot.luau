--!strict
--[[ Depot: moves the hall of the road (Road.depot) past the bus. What moves by itself in there (doors, cat, clock hands) has
the attribute Own and is moved by Road/DepotLife, which reads where the hall is from the attribute Z.
  Depot.new(parent, road.depot) -> Depot      Depot.at(depot, z)  z studs behind the bus (negative: still ahead)
  Depot.doors(depot, k)   0 to 1 opens the front doors by hand, nil: they open by themselves when the bus rolls
  Depot.lamps(depot, k)   0 to 1, how bright the hall is ]]
local Depot = {}

export type Depot = { model: Model, parts: { BasePart }, rest: { CFrame }, goals: { CFrame }, z: number }

function Depot.new(parent: Instance, made: (() -> Model)?): Depot
	local ok, built = false, nil :: any
	if made then
		ok, built = pcall(made)
	end
	if not ok or not built then
		warn("depot: " .. tostring(built))
		built = Instance.new("Model")
	end
	local m = built :: Model
	local d: Depot = { model = m, parts = {}, rest = {}, goals = {}, z = 0 }
	for _, p in m:GetDescendants() do
		if p:IsA("BasePart") and not p:GetAttribute("Own") then
			table.insert(d.parts, p)
			table.insert(d.rest, p.CFrame)
		end
	end
	d.goals = table.clone(d.rest)
	m:SetAttribute("Z", 0)
	m.Parent = parent
	return d
end

function Depot.at(d: Depot, z: number)
	if math.abs(z - d.z) < 0.01 then
		return
	end
	d.z = z
	d.model:SetAttribute("Z", z)
	local by = Vector3.new(0, 0, z)
	for i, c in d.rest do
		d.goals[i] = c + by
	end
	workspace:BulkMoveTo(d.parts, d.goals, Enum.BulkMoveMode.FireCFrameChanged)
end

function Depot.doors(d: Depot, k: number?)
	d.model:SetAttribute("Doors", k)
end

function Depot.lamps(d: Depot, k: number)
	d.model:SetAttribute("Lamps", k)
end

return Depot
