--!strict
-- Ship-local frame math: the signature tech. Pure rigid transforms with the same
-- conventions as Roblox CFrame (world = R * local + p; fromEulerYXZ matches
-- CFrame.fromEulerAnglesYXZ). Everything aboard a ship lives in ship-local space:
-- the client carries its character by newPose * oldPose^-1 every frame (position
-- AND velocity), so a moving, banking deck behaves like still ground. No Roblox globals.

export type Vec = { x: number, y: number, z: number }
export type Xform = {
	x: number,
	y: number,
	z: number,
	r00: number,
	r01: number,
	r02: number,
	r10: number,
	r11: number,
	r12: number,
	r20: number,
	r21: number,
	r22: number,
}

local Xform = {}
local ShipFrame = Xform

function Xform.vec(x: number, y: number, z: number): Vec
	return { x = x, y = y, z = z }
end

function Xform.identity(): Xform
	return { x = 0, y = 0, z = 0, r00 = 1, r01 = 0, r02 = 0, r10 = 0, r11 = 1, r12 = 0, r20 = 0, r21 = 0, r22 = 1 }
end

function Xform.translation(x: number, y: number, z: number): Xform
	local t = Xform.identity()
	t.x, t.y, t.z = x, y, z
	return t
end

-- Ry(ry) * Rx(rx) * Rz(rz), positioned at (x, y, z).
function Xform.fromEulerYXZ(x: number, y: number, z: number, rx: number, ry: number, rz: number): Xform
	local cx, sx = math.cos(rx), math.sin(rx)
	local cy, sy = math.cos(ry), math.sin(ry)
	local cz, sz = math.cos(rz), math.sin(rz)
	-- Rx * Rz
	local a00, a01, a02 = cz, -sz, 0
	local a10, a11, a12 = cx * sz, cx * cz, -sx
	local a20, a21, a22 = sx * sz, sx * cz, cx
	-- Ry * (Rx * Rz)
	return {
		x = x,
		y = y,
		z = z,
		r00 = cy * a00 + sy * a20,
		r01 = cy * a01 + sy * a21,
		r02 = cy * a02 + sy * a22,
		r10 = a10,
		r11 = a11,
		r12 = a12,
		r20 = -sy * a00 + cy * a20,
		r21 = -sy * a01 + cy * a21,
		r22 = -sy * a02 + cy * a22,
	}
end

function Xform.mul(a: Xform, b: Xform): Xform
	return {
		x = a.r00 * b.x + a.r01 * b.y + a.r02 * b.z + a.x,
		y = a.r10 * b.x + a.r11 * b.y + a.r12 * b.z + a.y,
		z = a.r20 * b.x + a.r21 * b.y + a.r22 * b.z + a.z,
		r00 = a.r00 * b.r00 + a.r01 * b.r10 + a.r02 * b.r20,
		r01 = a.r00 * b.r01 + a.r01 * b.r11 + a.r02 * b.r21,
		r02 = a.r00 * b.r02 + a.r01 * b.r12 + a.r02 * b.r22,
		r10 = a.r10 * b.r00 + a.r11 * b.r10 + a.r12 * b.r20,
		r11 = a.r10 * b.r01 + a.r11 * b.r11 + a.r12 * b.r21,
		r12 = a.r10 * b.r02 + a.r11 * b.r12 + a.r12 * b.r22,
		r20 = a.r20 * b.r00 + a.r21 * b.r10 + a.r22 * b.r20,
		r21 = a.r20 * b.r01 + a.r21 * b.r11 + a.r22 * b.r21,
		r22 = a.r20 * b.r02 + a.r21 * b.r12 + a.r22 * b.r22,
	}
end

function Xform.inverse(a: Xform): Xform
	-- R^T, -R^T p
	return {
		x = -(a.r00 * a.x + a.r10 * a.y + a.r20 * a.z),
		y = -(a.r01 * a.x + a.r11 * a.y + a.r21 * a.z),
		z = -(a.r02 * a.x + a.r12 * a.y + a.r22 * a.z),
		r00 = a.r00,
		r01 = a.r10,
		r02 = a.r20,
		r10 = a.r01,
		r11 = a.r11,
		r12 = a.r21,
		r20 = a.r02,
		r21 = a.r12,
		r22 = a.r22,
	}
end

function Xform.pointToWorld(a: Xform, v: Vec): Vec
	return {
		x = a.r00 * v.x + a.r01 * v.y + a.r02 * v.z + a.x,
		y = a.r10 * v.x + a.r11 * v.y + a.r12 * v.z + a.y,
		z = a.r20 * v.x + a.r21 * v.y + a.r22 * v.z + a.z,
	}
end

function Xform.vectorToWorld(a: Xform, v: Vec): Vec
	return {
		x = a.r00 * v.x + a.r01 * v.y + a.r02 * v.z,
		y = a.r10 * v.x + a.r11 * v.y + a.r12 * v.z,
		z = a.r20 * v.x + a.r21 * v.y + a.r22 * v.z,
	}
end

function Xform.vectorToLocal(a: Xform, v: Vec): Vec
	return {
		x = a.r00 * v.x + a.r10 * v.y + a.r20 * v.z,
		y = a.r01 * v.x + a.r11 * v.y + a.r21 * v.z,
		z = a.r02 * v.x + a.r12 * v.y + a.r22 * v.z,
	}
end

function Xform.pointToLocal(a: Xform, v: Vec): Vec
	return Xform.vectorToLocal(a, { x = v.x - a.x, y = v.y - a.y, z = v.z - a.z })
end

function Xform.position(a: Xform): Vec
	return { x = a.x, y = a.y, z = a.z }
end

function Xform.dist(a: Vec, b: Vec): number
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

-- Returns the 12 numbers in CFrame.new(x, y, z, r00, r01, ...) order.
function Xform.components(a: Xform): (
	number,
	number,
	number,
	number,
	number,
	number,
	number,
	number,
	number,
	number,
	number,
	number
)
	return a.x, a.y, a.z, a.r00, a.r01, a.r02, a.r10, a.r11, a.r12, a.r20, a.r21, a.r22
end

-- Ship pose from a ShipMotion state (structural: x, y, z, yaw, pitch, roll).
export type PoseState = { x: number, y: number, z: number, yaw: number, pitch: number, roll: number }
function ShipFrame.pose(s: PoseState): Xform
	return Xform.fromEulerYXZ(s.x, s.y, s.z, s.pitch, s.yaw, s.roll)
end

-- The frame delta that moved the deck this tick: newPose * oldPose^-1.
function ShipFrame.delta(oldPose: Xform, newPose: Xform): Xform
	return Xform.mul(newPose, Xform.inverse(oldPose))
end

-- Carry a world transform rigidly with the ship.
function ShipFrame.carry(oldPose: Xform, newPose: Xform, world: Xform): Xform
	return Xform.mul(ShipFrame.delta(oldPose, newPose), world)
end

-- Carry a world point / velocity. Rotating velocity is what keeps jumps on target.
function ShipFrame.carryPoint(oldPose: Xform, newPose: Xform, p: Vec): Vec
	return Xform.pointToWorld(newPose, Xform.pointToLocal(oldPose, p))
end

function ShipFrame.carryVector(oldPose: Xform, newPose: Xform, v: Vec): Vec
	return Xform.vectorToWorld(newPose, Xform.vectorToLocal(oldPose, v))
end

export type Bounds = { halfLength: number, halfBeam: number, top: number, bottom: number }

-- Is a ship-local point inside the hull box, grown by `margin`?
function ShipFrame.inBounds(localPos: Vec, b: Bounds, margin: number): boolean
	return math.abs(localPos.x) <= b.halfBeam + margin
		and math.abs(localPos.z) <= b.halfLength + margin
		and localPos.y <= b.top + margin
		and localPos.y >= b.bottom - margin
end

-- Attachment rule shared by the client controller and the specs.
-- Grounded on this ship's deck: attach. Airborne: stay attached while inside the
-- grown hull box, or for `grace` seconds after leaving it (coyote grace).
function ShipFrame.shouldStayAttached(
	groundedOnShip: boolean,
	localPos: Vec,
	b: Bounds,
	secondsOutside: number,
	margin: number,
	grace: number
): boolean
	if groundedOnShip then
		return true
	end
	if ShipFrame.inBounds(localPos, b, margin) then
		return true
	end
	return secondsOutside < grace
end

function ShipFrame.wrapAngle(a: number): number
	return (a + math.pi) % (2 * math.pi) - math.pi
end

return ShipFrame
