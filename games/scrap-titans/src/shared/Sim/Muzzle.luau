--!strict
-- Where a gun is drawn and where its barrel ends. The drawing and the server's shots both read this, so a shot
-- leaves the hole you see. Units: half a cell (2 studs at size 1), from the middle of the gun's own block, -Z is ahead.
-- The numbers follow the sculpts in Mech/Foes.luau and Mech/Mecha.luau.
local Muzzle = {}

export type Spot = { x: number, y: number, z: number }

Muzzle.Pull = 0.7 -- arms are drawn this much closer to the body than their colliders
Muzzle.Mount = 0.68 -- guns on your shoulders and back are drawn smaller than the one big arm

local TILT = 0.62 -- how steeply the mortar points up
Muzzle.Holes = {
	blaster = { { x = 0.36, y = 1.1, z = -3.3 }, { x = -0.36, y = 1.1, z = -3.3 } },
	twin = { { x = 0.56, y = 0.05, z = -4.52 }, { x = -0.56, y = 0.05, z = -4.52 } },
	rail = { { x = 0, y = 0, z = -5.8 } },
	railKing = { { x = 0, y = 0, z = -5.62 } },
	arc = { { x = 0, y = 0, z = -4.7 } },
	mortar = { { x = 0, y = 0.1 + 2.75 * math.sin(TILT), z = 0.35 - 2.75 * math.cos(TILT) } },
	handPot = { { x = 0, y = 1.66, z = -2.9 } },
	handFuse = { { x = 0, y = -0.24, z = -1.96 } },
	handStove = { { x = 0, y = -0.1, z = -1.96 } },
	handHawk = { { x = 0, y = -0.4, z = -2.46 } },
	handKing = { { x = 0, y = 1.2, z = -3.3 } },
} :: { [string]: { Spot } }

-- Which sculpt stands for this gun. `ax` is how many cells it sits from the middle.
function Muzzle.sculpt(id: string, big: number?, paint: string?, ax: number): string
	if id == "rail" and big and paint == "gold" then
		return "railKing"
	elseif id == "blaster" and big and (big > 1.2 or ax <= 1) then
		return "twin"
	end
	return id
end

-- A part worn by a machine with a person in it is drawn a little beside its block: closer in, lower, smaller.
-- dx, dy, dz: cells from the cockpit block. Returns the shift and the drawn size.
function Muzzle.worn(
	dx: number,
	dy: number,
	dz: number,
	big: number?,
	gun: boolean,
	arm: boolean,
	crew: boolean
): (number, number, number, number)
	local ax, side = math.abs(dx), if dx < 0 then -1 else 1
	local size = big or 1
	if big and ax <= 1 and dy >= 1 and crew then
		size = big * Muzzle.Mount
		if ax == 0 then
			return 0, 4.86 + 1.36 * size - (3.8 + 1.1 * big), -1.7, size -- down on the roof
		end
		return 1.1 * side, -0.4, if gun then 0 else -0.62 * big, size
	elseif big and ax == 0 and dz == 2 and crew then
		return 0, -0.8, -0.3, size -- the pack hangs low, under the window
	elseif arm and ax >= 3 then
		return -Muzzle.Pull * side, 0, 0, size
	end
	return 0, 0, 0, size
end

-- How far the gun is lifted off its block before it is scaled.
function Muzzle.lift(dx: number, dy: number, big: number?): number
	local ax = math.abs(dx)
	if big and ax <= 1 then
		return 0
	end
	return if dy == 1 then 0.25 elseif ax >= 3 then -0.1 else 0
end

-- The middle of the barrels' ends, from the gun's block.
function Muzzle.tip(
	id: string,
	paint: string?,
	big: number?,
	dx: number,
	dy: number,
	dz: number,
	arm: boolean,
	crew: boolean
): Spot
	local x, y, z, size = Muzzle.worn(dx, dy, dz, big, true, arm, crew)
	local holes = Muzzle.Holes[Muzzle.sculpt(id, big, paint, math.abs(dx))]
	if holes == nil then
		return { x = x, y = y, z = z - 1.8 }
	end
	local hx, hy, hz = 0, 0, 0
	for _, h in holes do
		hx, hy, hz = hx + h.x / #holes, hy + h.y / #holes, hz + h.z / #holes
	end
	y += Muzzle.lift(dx, dy, big) * size
	return { x = x + hx * size, y = y + hy * size, z = z + hz * size }
end

-- An arm swings up and down around the shoulder, which is level with the middle of the body.
function Muzzle.swing(p: Spot, pitch: number): Spot
	local a = math.max(-0.7, math.min(0.9, pitch))
	local c, s = math.cos(a), math.sin(a)
	return { x = p.x, y = p.y * c - p.z * s, z = p.y * s + p.z * c }
end

return Muzzle
