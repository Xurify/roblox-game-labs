--!strict
--[[ Fit: where a seatbelt goes. In the frame of the body (the hips are 0, -Z is in front) once it is closed, in the frame of
the seat while it lies there. The figure's paws and the strap itself (Bus/Belts) both read it. ]]
local Fit = {}
local v3 = Vector3.new
local sin, cos, rad = math.sin, math.cos, math.rad

export type Belt = { w: number, d: number, z: number, y: number }
-- half as wide and half as deep as the coat is there, with a finger of room
Fit.BELT = {
	hare = { w = 0.64, d = 0.6, z = -0.03, y = 0.25 },
	duckling = { w = 0.68, d = 0.64, z = -0.01, y = 0.25 },
	fox = { w = 0.62, d = 0.6, z = -0.03, y = 0.24 },
	hedgehog = { w = 0.71, d = 0.68, z = -0.04, y = 0.25 },
	cat = { w = 0.63, d = 0.59, z = -0.03, y = 0.25 },
	mouse = { w = 0.56, d = 0.53, z = -0.02, y = 0.23 },
	owl = { w = 0.71, d = 0.68, z = -0.03, y = 0.25 },
	cow = { w = 0.65, d = 0.6, z = -0.03, y = 0.25 },
	frog = { w = 0.66, d = 0.62, z = -0.02, y = 0.24 },
	goldfish = { w = 0.63, d = 0.61, z = -0.03, y = 0.24 },
	pufferfish = { w = 0.63, d = 0.61, z = -0.03, y = 0.24 },
	seahorse = { w = 0.63, d = 0.61, z = -0.03, y = 0.24 },
	shark = { w = 0.63, d = 0.61, z = -0.03, y = 0.24 },
} :: { [string]: Belt }

-- Where a closed belt comes out of the cushion: beside the hip. Kids sit far in front so that their legs hang down, and from the
-- crease at the back it would stand out into the air like a blade
function Fit.ROOT(side: number): Vector3
	return v3(side * 0.74, -0.04, -0.5)
end
-- lying on the cushion, beside whoever sits there
function Fit.flat(side: number, u: number): (Vector3, Vector3)
	return v3(side * (0.8 + 0.17 * sin(u * 2.6)), 0.05 + 0.02 * sin(u * 3), 0.5 - 1.3 * u), v3(0, 1, 0)
end
-- closed: up from the bench, round the side and down over the lap
function Fit.worn(fit: Belt, side: number, u: number): (Vector3, Vector3)
	local a = rad(112 - 104 * u) * side
	local out = v3(sin(a) / fit.w, 0, -cos(a) / fit.d).Unit
	local y = fit.y - 0.17 * (1 - u) ^ 1.5
	return v3(sin(a) * fit.w, y, fit.z - cos(a) * fit.d), out
end
-- where the paws have to be to pull it round
function Fit.paw(fit: Belt, side: number, k: number): Vector3
	local flat = Fit.flat(side, 1) - v3(0, 0.16, 0)
	local on, out = Fit.worn(fit, side, 1)
	return flat:Lerp(on + out * 0.1 + v3(side * 0.12, 0, 0), k) + v3(side * 0.1, 0.1, -0.1) * sin(k * 3.14)
end

-- how high the crown of its cap is over the ground, and how far a paw that pats it keeps from the ball on top
function Fit.top(rig: any): (number, number)
	local k: number = rig.capSize or 1
	return rig.hip + rig.neck.Y + (if rig.cap then rig.cap.Y else 1.1) + 0.42 * k, 0.32 * k
end
-- Seated there is an arm of leather on one side and the cheek of the bench or the paws of a neighbor on the other.
-- How far a tail has to swing back so that it stays on its own cushion. at: its joint, mid and size: the box round it
Fit.ROOM, Fit.BEHIND = 1.08, 1.44 -- to the side, and back to where the stuffing begins
function Fit.tail(at: Vector3, mid: Vector3, size: Vector3): number
	local way = if mid.X >= 0 then -1 else 1
	for i = 0, 24 do
		local a = i / 24 * 1.5
		local far, back = 0, 0
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local p = mid + v3(size.X * x, 0, size.Z * z) / 2
				far = math.max(far, math.abs(at.X + p.X * cos(a) + way * p.Z * sin(a)))
				back = math.max(back, at.Z - way * p.X * sin(a) + p.Z * cos(a))
			end
		end
		if far <= Fit.ROOM or back >= Fit.BEHIND then
			return way * a
		end
	end
	return way * 1.5
end

return Fit
