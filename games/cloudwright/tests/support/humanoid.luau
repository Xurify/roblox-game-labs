--!strict
-- A world-space model of a Roblox Humanoid standing on an anchored, CFrame-driven
-- deck: zero floor velocity, world gravity, friction holds it still when grounded.
-- Used by the ship-frame spec to run the exact client pipeline frame by frame:
--   1. ship pose update + kinematic carry (what Client/ShipView does)
--   2. humanoid physics in world space (what the engine does)
--   3. deck collision in ship-local space
local ShipFrame = require("../../src/shared/Sim/ShipFrame")

type Vec = ShipFrame.Vec
type Xform = ShipFrame.Xform

export type Passenger = {
	pos: Vec, -- world position of the feet
	vel: Vec, -- world velocity
	grounded: boolean,
	moveLocal: Vec?, -- desired walk direction in ship-local space (camera follows ship yaw)
	walkSpeed: number,
	deckY: number,
	halfBeam: number,
	halfLength: number,
}

local Humanoid = {}

function Humanoid.new(pose: Xform, localPos: Vec): Passenger
	return {
		pos = ShipFrame.pointToWorld(pose, localPos),
		vel = ShipFrame.vec(0, 0, 0),
		grounded = true,
		moveLocal = nil,
		walkSpeed = 16,
		deckY = localPos.y,
		halfBeam = 7,
		halfLength = 20,
	}
end

function Humanoid.jump(p: Passenger, power: number)
	if p.grounded then
		p.vel = ShipFrame.vec(p.vel.x, power, p.vel.z)
		p.grounded = false
	end
end

-- Engine physics for one frame, in world space.
function Humanoid.physics(p: Passenger, pose: Xform, gravity: number, dt: number)
	if p.grounded then
		local mv = p.moveLocal
		if mv then
			-- The humanoid walks along the world-horizontal projection of the
			-- camera-relative direction (the camera yaws with the ship).
			local w = ShipFrame.vectorToWorld(pose, mv)
			local h = math.sqrt(w.x * w.x + w.z * w.z)
			if h > 1e-6 then
				p.vel = ShipFrame.vec(w.x / h * p.walkSpeed, 0, w.z / h * p.walkSpeed)
			end
		else
			p.vel = ShipFrame.vec(0, 0, 0) -- friction against a zero-velocity floor
		end
	else
		p.vel = ShipFrame.vec(p.vel.x, p.vel.y - gravity * dt, p.vel.z)
	end
	p.pos = ShipFrame.vec(p.pos.x + p.vel.x * dt, p.pos.y + p.vel.y * dt, p.pos.z + p.vel.z * dt)
end

-- Deck contact, resolved in ship-local space against the deck plane.
function Humanoid.collide(p: Passenger, pose: Xform)
	local l = ShipFrame.pointToLocal(pose, p.pos)
	local onDeck = math.abs(l.x) <= p.halfBeam and math.abs(l.z) <= p.halfLength
	-- A grounded humanoid's floor probe holds it on the deck while it walks down
	-- a banked slope (Roblox snaps within roughly hip height).
	local snap = if p.grounded and p.vel.y <= 0.01 then 1.0 else 0
	if onDeck and l.y <= p.deckY + snap then
		l = ShipFrame.vec(l.x, p.deckY, l.z)
		p.pos = ShipFrame.pointToWorld(pose, l)
		local lv = ShipFrame.vectorToLocal(pose, p.vel)
		if lv.y < 0 then
			lv = ShipFrame.vec(lv.x, 0, lv.z)
		end
		p.vel = ShipFrame.vectorToWorld(pose, lv)
		if not p.grounded then
			p.grounded = true
		end
	elseif l.y > p.deckY + 0.05 then
		p.grounded = false
	end
end

-- The client's kinematic carry. `rotateVelocity=false` is the common bug we guard against.
function Humanoid.carry(p: Passenger, oldPose: Xform, newPose: Xform, rotateVelocity: boolean)
	p.pos = ShipFrame.carryPoint(oldPose, newPose, p.pos)
	if rotateVelocity then
		p.vel = ShipFrame.carryVector(oldPose, newPose, p.vel)
	end
end

function Humanoid.localPos(p: Passenger, pose: Xform): Vec
	return ShipFrame.pointToLocal(pose, p.pos)
end

return Humanoid
