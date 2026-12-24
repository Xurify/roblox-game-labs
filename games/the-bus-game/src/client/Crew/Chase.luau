--!strict
--[[ Chase: the way of somebody who missed the bus. Along its side, round the corner, a jump onto the back step, in through the
round hatch. The bus never moves here: the road runs away under the feet instead.
  Chase.new(from, floats) -> way      from = where the feet are. floats: there is water behind the bus, so they jump off the ledge
  way.long                            seconds
  way.at(t) -> foot, ahead, air       where the feet are, the direction, and whether they are off the ground ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any

local Chase = {}
Chase.PACE = 30 -- studs a second
Chase.JUMP, Chase.IN = 0.5, 0.35 -- seconds in the air, and from the step to the aisle
export type Way = { long: number, at: (number) -> (Vector3, Vector3, boolean) }

function Chase.new(from: Vector3, floats: boolean?): Way
	local G: number, back: Vector3 = BusPlan.GROUND, BusPlan.BACK_LOCK.Position
	local side = if from.X < 0 then -1 else 1
	local start = Vector3.new(from.X, G, from.Z)
	local points = { start }
	local behind = back.Z + 9
	if floats then
		table.insert(points, Vector3.new(12.5, G, back.Z + 2))
	else
		if start.Z < back.Z + 2 then
			table.insert(points, Vector3.new(side * 13.5, G, math.min(start.Z + 6, back.Z)))
			table.insert(points, Vector3.new(side * 12, G, back.Z + 4))
		end
		table.insert(points, Vector3.new(side * 2.5, G, behind))
	end
	local far, marks = 0, { 0 }
	for i = 2, #points do
		far += (points[i] - points[i - 1]).Magnitude
		marks[i] = far
	end
	local run = math.clamp(far / Chase.PACE, 0.5, 2.6)
	local leave, step, inside = points[#points], back + Vector3.new(0, 0.3, 1.2), back - Vector3.new(0, 0, 3)
	return {
		long = run + Chase.JUMP + Chase.IN,
		at = function(t: number): (Vector3, Vector3, boolean)
			if t < run and far > 0.1 then
				local s = math.max(0, t) / run * far
				local i = 2
				while i < #points and marks[i] < s do
					i += 1
				end
				local a, b = points[i - 1], points[i]
				local k = (s - marks[i - 1]) / math.max(marks[i] - marks[i - 1], 0.01)
				local way = b - a
				return a:Lerp(b, k), if way.Magnitude > 0.1 then way.Unit else -Vector3.zAxis, false
			end
			local over = step - leave
			local flat = Vector3.new(over.X, 0, over.Z).Unit
			local k = (t - run) / Chase.JUMP
			if k < 1 then
				k = math.max(k, 0)
				return leave:Lerp(step, k) + Vector3.new(0, math.sin(k * math.pi) * 2.4, 0), flat, true
			end
			k = math.clamp((t - run - Chase.JUMP) / Chase.IN, 0, 1)
			return step:Lerp(inside, k), -Vector3.zAxis, false
		end,
	}
end

return Chase
