--!strict
--[[ Beside: where a kid walks that somebody has by the paw, and which paw is whose. Only for the eyes: the screens ask it every
frame, the rules know nothing of it (Sim/Paws). Pure, so that the tests can walk round it.
  x and z are what counts; `right` and `look` are flat directions of length 1 ]]
local Beside = {}
Beside.OUT = 1.85 -- studs from whoever leads it to the kid
Beside.AHEAD = 0.35
Beside.CLOSE = 2.2 -- two friends nearer than this have no room for a kid between them

type V = any

local function dot(a: V, b: V): number
	return a.X * b.X + a.Z * b.Z
end

-- which paw of somebody at `foot` has the kid at `at`. was = the one that had it: nobody changes paws over a hand's breadth
function Beside.side(right: V, foot: V, at: V, was: string?): string
	local k = dot(at - foot, right)
	if was and math.abs(k) < 0.5 then
		return was
	end
	return if k >= 0 then "right" else "left"
end
-- where the kid goes: beside whoever leads it, or in the middle when a friend has the other paw.
-- two = this one leads another kid, too: then each keeps its own side
function Beside.spot(foot: V, right: V, look: V, side: string, friend: V?, two: boolean?): V
	if friend and not two then
		local way = friend - foot
		if math.sqrt(dot(way, way)) > Beside.CLOSE then
			return foot + way * 0.5
		end
	end
	return foot + right * (if side == "left" then -Beside.OUT else Beside.OUT) + look * Beside.AHEAD
end
-- up it goes between the two of them. k = 0 to 1; studs above the ground, the legs (1 = straight ahead), how far it leans back
function Beside.swing(k: number): (number, number, number)
	if k <= 0 or k >= 1 then
		return 0, 0, 0
	end
	local up = math.sin(k * math.pi)
	-- the legs trail behind first, then fly ahead
	return up * up * 1.15, math.sin((k - 0.25) * math.pi * 1.33) * up, -0.35 * up * k
end

return Beside
