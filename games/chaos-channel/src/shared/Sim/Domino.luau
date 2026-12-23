--!strict
-- A countdown run: nine cards in a curve from the rim to the middle, with a painted wall standing at the end of it.
-- Local plan: +z points at the middle of the set, x across. Knock over the 9 and the rest goes by itself.
local Domino = {}

export type Spot = { x: number, z: number, yaw: number, n: number } -- n = 0 is the wall at the end
export type Plan = { count: number, gap: number, start: number, across: number, lean: number, turn: number }

Domino.Plan = { count = 9, gap = 6, start = 104, across = 9, lean = 22, turn = -6 } :: Plan

-- `around` turns the whole run about the middle of the set (degrees).
function Domino.run(plan: Plan, around: number): { Spot }
	local out: { Spot } = {}
	local x, z, lean = plan.across, -plan.start, plan.lean
	local a = math.rad(around)
	for k = 0, plan.count do
		table.insert(out, {
			x = x * math.cos(a) + z * math.sin(a),
			z = z * math.cos(a) - x * math.sin(a),
			yaw = lean + around,
			n = plan.count - k,
		})
		local h = math.rad(lean + plan.turn / 2)
		local step = if k == plan.count - 1 then plan.gap + 1 else plan.gap
		x += math.sin(h) * step
		z += math.cos(h) * step
		lean += plan.turn
	end
	return out
end

-- How far (px, pz) is from a flat piece of set standing at a spot.
function Domino.distance(s: Spot, half: number, px: number, pz: number): number
	local a = math.rad(s.yaw)
	local ax, az = math.cos(a), -math.sin(a) -- along the piece
	local dx, dz = px - s.x, pz - s.z
	local u = math.clamp(dx * ax + dz * az, -half, half)
	return math.sqrt((dx - ax * u) ^ 2 + (dz - az * u) ^ 2)
end

return Domino
