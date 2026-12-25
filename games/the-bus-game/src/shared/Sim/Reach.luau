--!strict
--[[ Reach: whether a line from `from` to `to` is clear of the bus walls, floor, roof and closed door.
Pure Luau (no Roblox globals), shared by the client (Hands) and the server (Sim/Trip) so nobody can grab
through a wall, floor, roof or closed door, and a button shown on screen matches the server check. ]]
local Reach = {}

local EPS = 1e-5
local FLOOR_TOL = -0.25
-- Feet this far below the floor still stand on it: legs give way for a moment after a jump, and the server hears of it late.
-- The ground is at -1.5, and nobody fits between it and the floor.
local SUNK = -1
local TOP_TOL = 0.25
local DOOR_TOP = 9.0

local function insideCabin(bus: any, point: any): boolean
	local halfWidth = bus.WIDTH / 2
	local halfLength = bus.LENGTH / 2
	local ceiling = bus.HEIGHT - TOP_TOL
	return math.abs(point.X) < halfWidth
		and math.abs(point.Z) < halfLength
		and point.Y >= FLOOR_TOL
		and point.Y < ceiling
end
Reach.inside = insideCabin

-- Lifts a server-side feet position to chest height without ever lifting a point underneath the floor into the cabin.
local function reachOrigin(bus: any, feet: any): any
	local halfWidth = bus.WIDTH / 2
	local halfLength = bus.LENGTH / 2
	if math.abs(feet.X) < halfWidth and math.abs(feet.Z) < halfLength and feet.Y < SUNK then
		return feet
	end
	return feet + vector.create(0, 2.6, 0)
end

-- Lifts an outside ground-level target (like CARD_SPOTS at y = -1.5) to waist height without lifting points under the bus.
local function reachTarget(bus: any, target: any): any
	local halfWidth = bus.WIDTH / 2
	local halfLength = bus.LENGTH / 2
	if target.Y < FLOOR_TOL and not (math.abs(target.X) < halfWidth and math.abs(target.Z) < halfLength) then
		return target + vector.create(0, 1.5, 0)
	end
	return target
end

-- Tests whether the segment `from -> to` avoids all solid bus walls, floor, roof, and closed door.
function Reach.clear(bus: any, from: any, to: any, doorOpen: boolean, wideDoor: boolean?): boolean
	local halfWidth = bus.WIDTH / 2
	local halfLength = bus.LENGTH / 2
	local ceiling = bus.HEIGHT - TOP_TOL
	local fromInside = insideCabin(bus, from)
	local toInside = insideCabin(bus, to)

	if fromInside and toInside then
		return true
	end

	if fromInside ~= toInside then
		if not doorOpen then
			return false
		end
		local inner = if fromInside then from else to
		local outer = if fromInside then to else from
		local delta = outer - inner
		local bestT = math.huge
		local exitFace = ""

		local function testPlane(origin: number, dir: number, plane: number, face: string)
			if math.abs(dir) < EPS then
				return
			end
			local t = (plane - origin) / dir
			if t > 0 and t <= 1 and t < bestT then
				bestT = t
				exitFace = face
			end
		end

		testPlane(inner.X, delta.X, halfWidth, "right")
		testPlane(inner.X, delta.X, -halfWidth, "left")
		testPlane(inner.Z, delta.Z, halfLength, "back")
		testPlane(inner.Z, delta.Z, -halfLength, "front")
		testPlane(inner.Y, delta.Y, FLOOR_TOL, "floor")
		testPlane(inner.Y, delta.Y, ceiling, "roof")

		if exitFace ~= "right" then
			return false
		end
		local hitY = inner.Y + delta.Y * bestT
		local hitZ = inner.Z + delta.Z * bestT
		local doorHalf = (if wideDoor then bus.DOOR_WIDE else bus.DOOR_WIDTH) / 2
		local doorZ = bus.DOOR.Position.Z
		return math.abs(hitZ - doorZ) <= doorHalf and hitY >= FLOOR_TOL and hitY <= DOOR_TOP
	end

	-- Both endpoints are outside the lower cabin: reject if the segment cuts through the solid bus hull.
	local floorBottom = bus.GROUND + 0.05
	local delta = to - from
	local tMin, tMax = 0, 1
	local function clip(origin: number, dir: number, lo: number, hi: number): boolean
		if math.abs(dir) < EPS then
			return origin >= lo and origin <= hi
		end
		local t0 = (lo - origin) / dir
		local t1 = (hi - origin) / dir
		if t0 > t1 then
			t0, t1 = t1, t0
		end
		if t0 > tMin then
			tMin = t0
		end
		if t1 < tMax then
			tMax = t1
		end
		return tMin <= tMax
	end
	if
		clip(from.X, delta.X, -halfWidth, halfWidth)
		and clip(from.Y, delta.Y, floorBottom, ceiling)
		and clip(from.Z, delta.Z, -halfLength, halfLength)
	then
		return false
	end
	return true
end

-- Server helper: accepts feet position `feet` and target point `target`.
function Reach.canReach(bus: any, feet: any, target: any, doorOpen: boolean, wideDoor: boolean?): boolean
	-- If the feet themselves are strictly under the floor inside the bus footprint, never allow reaching inside.
	local halfWidth = bus.WIDTH / 2
	local halfLength = bus.LENGTH / 2
	if math.abs(feet.X) < halfWidth and math.abs(feet.Z) < halfLength and feet.Y < SUNK then
		return Reach.clear(bus, feet, target, doorOpen, wideDoor)
	end
	local origin = reachOrigin(bus, feet)
	local aim = reachTarget(bus, target)
	return Reach.clear(bus, origin, aim, doorOpen, wideDoor)
end

return Reach
