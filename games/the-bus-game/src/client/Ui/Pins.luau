--!strict
--[[ Pins: what hangs on the walls of the bus because somebody put it there: masking tape with a word of advice, and the
drawings the kids made after a trip.
  Pins.notes(parent, make)       every note once, as soon as its wall is there. make(cframe, id) -> Part
  Pins.drawing(parent, model)    on the next free place; the oldest makes room
Nobody measured the walls: a ray finds the surface, two more look whether it is flat and wide enough. No surface, no paper. ]]
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)

local Pins = {}
local v3 = Vector3.new
type Spot = { id: string, from: Vector3, to: Vector3, wide: number, roll: number }
local TEA, BOX, BLANKETS, LEVER =
	BusPlan.TEA.Position, BusPlan.LOST_BOX.Position, BusPlan.BLANKETS.Position, BusPlan.LEVER.Position
Pins.NOTES = {
	{ id = "cocoa", from = v3(-5.4, 5.4, 16), to = TEA + v3(1, 3.2, 1), wide = 2.6, roll = -2 },
	{ id = "box", from = v3(1, 3, BOX.Z - 1), to = BOX + v3(0, 2, 0), wide = 2.2, roll = 3 },
	{ id = "blankets", from = v3(-3.6, 4.6, -9), to = BLANKETS + v3(1, -1, 0), wide = 2.4, roll = 2 },
	{ id = "lever", from = v3(-1, 4.4, -13), to = LEVER + v3(0.4, -1.6, 0), wide = 2.4, roll = -3 },
	{ id = "lamp", from = v3(-3.4, 6.4, -10), to = v3(-3.4, 6.6, -16), wide = 2.6, roll = 2 },
	{ id = "door", from = v3(4, 7, -11.6), to = v3(9, 7.6, -11.6), wide = 2.4, roll = -2 },
} :: { Spot }
Pins.DRAWINGS = {
	{ id = "a", from = v3(-5.2, 6, -8), to = v3(-5.2, 7.4, -16), wide = 1.5, roll = -4 },
	{ id = "b", from = v3(4, 7.4, 16), to = v3(4, 7.6, 25), wide = 1.5, roll = 5 },
	{ id = "c", from = v3(-4, 7.4, 16), to = v3(-4, 7.8, 25), wide = 1.5, roll = -3 },
	{ id = "d", from = v3(6, 7.6, 16), to = v3(6, 7.8, 25), wide = 1.5, roll = 3 },
} :: { Spot }

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
-- the place on the wall, looking into the room. Nil: no wall there, or a crooked one
function Pins.find(s: Spot): CFrame?
	local way = (s.to - s.from) * 1.3
	local hit = workspace:Raycast(s.from, way, params)
	if not hit or math.abs(hit.Normal.Y) > 0.6 then
		return nil
	end
	local n = hit.Normal
	local side = n:Cross(Vector3.yAxis).Unit
	for _, x in { -0.42, 0.42 } do
		local at = hit.Position + side * x * s.wide
		local there = workspace:Raycast(at + n * 0.6, -n * 1.2, params)
		if not there or math.abs(there.Distance - 0.6) > 0.09 then
			return nil
		end
	end
	return CFrame.lookAlong(hit.Position + n * 0.03, n) * CFrame.Angles(0, 0, math.rad(s.roll))
end

function Pins.notes(make: (CFrame, string) -> ())
	local open = table.clone(Pins.NOTES)
	task.spawn(function()
		for _ = 1, 40 do
			for i = #open, 1, -1 do
				local at = Pins.find(open[i])
				if at then
					make(at, open[i].id)
					table.remove(open, i)
				end
			end
			if #open == 0 then
				return
			end
			task.wait(1)
		end
	end)
end

local up: { [string]: Model } = {}
local turn = 0
function Pins.drawing(parent: Instance, m: Model): boolean
	for _ = 1, #Pins.DRAWINGS do
		turn = turn % #Pins.DRAWINGS + 1
		local s = Pins.DRAWINGS[turn]
		local at = Pins.find(s)
		if at then
			local old = up[s.id]
			if old then
				old:Destroy()
			end
			up[s.id] = m
			m:PivotTo(at)
			m.Parent = parent
			return true
		end
	end
	m:Destroy()
	return false
end

return Pins
