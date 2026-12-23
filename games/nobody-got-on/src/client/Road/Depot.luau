--!strict
--[[ Depot: the great old hall at the end of the line, where every night starts and ends. The bus stands inside, its door
opens to the wide side with the stove. DepotHall builds the hall, DepotThings what stands in it, DepotLife lights it and
moves it. Built where it stands when the bus is there.
Attachments in depot.Spots: Spot1 to Spot10 on the floor for the people who got off, Exit where they walk to, Board in the
middle of the timetable, Title where the camera of the title stands (it looks along -Z of the attachment). ]]
local Carve = require(script.Parent.Kit.Carve)
local Hall = require(script.Parent.DepotHall)
local Life = require(script.Parent.DepotLife)
local Things = require(script.Parent.DepotThings)
local Types = require(script.Parent.Types)

local Depot = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local FLOOR = Hall.FLOOR
-- the same numbers as Sim/Shots.TITLE of the transitions
Depot.TITLE = CFrame.lookAt(v3(6.4, 2.3, -40.5), v3(0.9, 5.7, -22))
Depot.TITLE_VIEW = 56

local made: Model? = nil
function Depot.build(): Model
	if made and made.Parent then
		return made
	end
	local model = Instance.new("Model")
	model.Name = "Depot"
	local doors, moving
	Types.all({
		function()
			doors = Hall.build(model, Things.PUDDLES)
		end,
		function()
			moving = Things.build(model)
		end,
	})
	local H, mid, long = Hall.HALF, (Hall.FRONT + Hall.BACK) / 2, Hall.BACK - Hall.FRONT
	local floor = Carve.solid(model, v3(H * 2, 1, long), cf(0, FLOOR - 0.5, mid))
	floor.Name = "Ground"
	for _, s in { -1, 1 } do
		Carve.solid(model, v3(1, 30, long), cf(s * (H - 1), 13, mid))
	end
	local spots = Carve.part(model, Vector3.one, CFrame.identity, Color3.new(1, 1, 1))
	spots.Transparency = 1
	spots.Name = "Spots"
	local function spot(name: string, at: CFrame)
		local a = Instance.new("Attachment")
		a.Name = name
		a.CFrame = at
		a.Parent = spots
	end
	for i = 1, 10 do
		local row = math.floor((i - 1) / 5)
		spot("Spot" .. i, cf(17 + ((i - 1) % 5) * 4.6, FLOOR, -26 + row * 8) * ang(0, math.pi / 2, 0))
	end
	spot("Exit", cf(H - 5, FLOOR, -34))
	spot("Board", Things.BOARD * cf(0, 0, -0.45))
	spot("Title", Depot.TITLE)
	-- x and z of the ground that must be empty. Own: from here to there the depot brings its own floor
	model:SetAttribute("Free", Rect.new(-H - 6, Hall.FRONT - 10, H + 6, Hall.BACK + 10))
	model:SetAttribute("Own", NumberRange.new(Hall.FRONT - 12, Hall.BACK + 12))
	model:SetAttribute("TitleView", Depot.TITLE_VIEW)
	if doors and moving then
		Life.start(model, doors, moving)
	end
	model.Parent = workspace
	made = model
	return model
end

return Depot
