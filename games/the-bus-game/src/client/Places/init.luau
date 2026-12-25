--!strict
--[[ Places: where the bus stops. Every place is built where it stands when the bus is there; the glue rolls it in and out by
moving `place.model` (PivotTo). docs/contract.md, part 4.
  Places.load(list: { Stop })            carves the shapes of these stops, slowly; a place is carved once and kept
  Places.new(kit, stop, plan) -> place   (yields only when its shapes are not there yet)
    place.model  place:arrived()  place:greet(kids)  place:twins(on)  place:leaving()  place:step(dt)  place:destroy()
    place.family   the figure at the door (or the teacher, Albert Doyle), for kit.say
    place.inside   where a kid is out of sight after the door
  Places.workshop(kit) -> shop           see Workshop.luau ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Town = require(ReplicatedStorage.Shared.Town)
local TripTypes = require(ReplicatedStorage.Shared.TripTypes)
local Craft = require(script.Kit.Craft)
local Live = require(script.Kit.Live)
local Solid = require(script.Parent.Solid)
local Walls = require(ReplicatedStorage.Shared.Sim.Walls)

local Places = {}
Places.PLAN = 2
Places.FRAME = Live.FRAME

type Stop = TripTypes.Stop
type Kit = TripTypes.Kit

-- which carver makes which stop. A home that has no house of its own yet gets the one of the hares in its own colour
local SPOTS: { [string]: ModuleScript } = {}
for _, m in script.Spots:GetChildren() do
	if m:IsA("ModuleScript") then
		SPOTS[m.Name] = m
	end
end
local HOMES: { [string]: string } = {
	fam_01 = "Hares",
	fam_02 = "Hedgehogs",
	fam_03 = "Street",
	fam_04 = "Street",
	fam_05 = "Street",
	fam_06 = "Street",
	fam_07 = "Street",
	fam_08 = "Street",
	fam_09 = "Ducks",
	fam_10 = "Street",
	fam_11 = "Street",
	fam_12 = "Street",
	fam_13 = "Street",
	fam_14 = "Street",
	fam_15 = "Street",
	fam_16 = "Street",
	fam_17 = "Street",
	lantern = "LanternHouse",
}
local KINDS: { [string]: string } =
	{ school = "School", shelter = "Shelter", rescue = "Rescue", lantern = "LanternHouse", wreck = "Wreck" }

local function which(stop: Stop): (string, string)
	if stop.kind == "home" then
		local home = stop.home or "fam_01"
		if home == "fam_16" and stop.level ~= "dive" then
			return "Dock", home -- on land the Kyutis have a dock, their house is down there
		end
		return HOMES[home] or "Hares", home
	end
	if (stop :: any).nine then
		return "Nine", "nine" -- where the second bus has broken down (Sim/Course)
	end
	return KINDS[stop.kind] or "Shelter", if stop.kind == "lantern" then "lantern" else stop.kind
end

export type Shapes = {
	parts: { MeshPart },
	pieces: { [string]: MeshPart },
	spot: any,
	triangles: number,
	count: string,
	posts: { Vector3 },
	panes: { { any } },
	seconds: number,
	solid: { { number } },
}
local shapes: { [string]: Shapes } = {}
local busy: { [string]: boolean } = {}

local function carve(stop: Stop): Shapes?
	local name, id = which(stop)
	local key = if name == "Dock" then "dock" else id
	while busy[key] do
		task.wait()
	end
	if shapes[key] or not SPOTS[name] then
		return shapes[key]
	end
	busy[key] = true
	local since = os.clock()
	local ok, err = pcall(function()
		local spot = (require :: any)(SPOTS[name])
		local home = Town.HOMES[id]
		local colour = Color3.fromHex(if home then home.colour else "E9B44C")
		local mark = if home then home.mark else "lantern"
		local s = Craft.set()
		spot.carve(s, colour, mark)
		local g = Walls.new({ -62, spot.back or -26, 62, 15 })
		s:solid(g, 0, Solid.KNEE, Solid.HEAD)
		Solid.free(g, Live.FRAME)
		-- the family stands in the door, nobody walks past them into the house
		if type(spot.shut) == "function" then
			(spot.shut :: any)(g)
		elseif name ~= "Shelter" then
			g:block(-4, -2.5, 4, -1)
		end
		local boxes: { { number } } = g:boxes()
		local made = s:build(id)
		local pieces: { [string]: MeshPart } = {}
		if spot.pieces then
			local list = (spot.pieces :: any)(colour, mark) :: { [string]: () -> MeshPart? }
			for piece, make in list do
				local p = make()
				if p then
					pieces[piece] = p
				end
			end
		end
		shapes[key] = {
			parts = made.parts,
			pieces = pieces,
			spot = spot,
			triangles = made.triangles,
			count = made.count,
			posts = made.posts,
			panes = s.panes,
			seconds = os.clock() - since,
			solid = if spot.steps then table.move(spot.steps, 1, #spot.steps, #boxes + 1, boxes) else boxes,
		}
	end)
	busy[key] = nil
	if not ok then
		warn("[Places] " .. id .. ": " .. tostring(err))
	end
	return shapes[key]
end

-- the list comes with the plan of a trip; without one there is nothing to make yet
function Places.load(list: { Stop }?)
	for _, stop in list or {} do
		if stop.kind ~= "workshop" then
			carve(stop)
		end
	end
end
Places.shapes = shapes -- for measuring

function Places.new(kit: Kit, stop: Stop, plan: TripTypes.Plan?): any
	local s = carve(stop)
	local _, id = which(stop)
	local model = Instance.new("Model")
	model.Name = "Place_" .. id
	model.WorldPivot = CFrame.identity
	local live = Live.new(kit, model, stop, plan, Town.HOMES[id], id)
	if s then
		for _, t in s.parts do
			local p = t:Clone()
			p.CFrame = Live.FRAME * t.CFrame
			p.Parent = model
		end
		live.pieces = s.pieces
		if stop.kind == "home" or stop.kind == "lantern" then
			live:evening(s.panes)
		end
		for _, at in s.posts do
			live:light(at, 18, 0.6)
		end
		local ok, err = pcall(s.spot.live, live)
		if not ok then
			warn("[Places] " .. id .. ": " .. tostring(err))
		end
	end
	live:gather()
	if not (s and s.spot.flat) then
		live:ledge((BusPlan.SINK :: { [string]: number })[stop.level])
	end
	model.Parent = kit.parent
	if s and (stop.level == "dry" or stop.level == "air") then
		Solid.add(model, Live.FRAME, s.solid)
	end
	return live
end

function Places.workshop(kit: Kit): any
	return (require :: any)(script:WaitForChild("Workshop", 5)).new(kit)
end

return Places
