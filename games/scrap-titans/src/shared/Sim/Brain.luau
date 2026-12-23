--!strict
-- Bot decisions for match opponents, raid allies and hub drivers. Pure:
-- perception comes in as plain numbers; output is an intent like a player's.

export type Vec = { x: number, y: number, z: number }

export type Target = { id: number, pos: Vec, health: number }

export type Perception = {
	now: number,
	pos: Vec,
	health: number, -- 0..1 of starting blocks
	weapons: number,
	weaponsAtStart: number,
	propulsion: number,
	range: number, -- best weapon range
	targets: { Target },
	home: Vec,
	arenaRadius: number,
}

export type Memory = {
	targetId: number?,
	acquiredAt: number,
	strafeSign: number,
	nextStrafeFlip: number,
	retreating: boolean,
}

export type Params = { reaction: number, preferRange: number, aggression: number, brave: boolean? }

export type Intent = { moveX: number, moveZ: number, aim: Vec?, fire: boolean, boost: boolean, state: string }

local Brain = {}

function Brain.newMemory(rng: () -> number): Memory
	return {
		targetId = nil,
		acquiredAt = 0,
		strafeSign = if rng() < 0.5 then -1 else 1,
		nextStrafeFlip = 0,
		retreating = false,
	}
end

local function dist(a: Vec, b: Vec): number
	local dx, dz = a.x - b.x, a.z - b.z
	return math.sqrt(dx * dx + dz * dz)
end

local function norm(x: number, z: number): (number, number)
	local m = math.sqrt(x * x + z * z)
	if m < 1e-6 then
		return 0, 0
	end
	return x / m, z / m
end

function Brain.decide(p: Perception, mem: Memory, params: Params, rng: () -> number): Intent
	-- Pick the closest target, weighted toward wounded ones; keep it a while (no jitter).
	local best: Target? = nil
	local bestScore = math.huge
	for _, t in p.targets do
		local d = dist(p.pos, t.pos)
		local score = d * (0.6 + 0.4 * t.health) - (if t.id == mem.targetId then 25 else 0)
		if score < bestScore then
			best, bestScore = t, score
		end
	end
	if best and best.id ~= mem.targetId then
		mem.targetId = best.id
		mem.acquiredAt = p.now
	end

	-- Retreat when badly hurt or disarmed; re-engage once the threat is far.
	local disarmed = p.weapons == 0 or p.weapons < p.weaponsAtStart * 0.5
	if (p.health < 0.35 or disarmed) and not params.brave then
		mem.retreating = true
	elseif p.health > 0.6 or params.brave then
		mem.retreating = false
	end

	if p.now >= mem.nextStrafeFlip then
		mem.strafeSign = -mem.strafeSign
		mem.nextStrafeFlip = p.now + 2 + rng() * 3
	end

	-- Leash to the arena.
	local hx, hz = p.home.x - p.pos.x, p.home.z - p.pos.z
	local fromHome = math.sqrt(hx * hx + hz * hz)
	if fromHome > p.arenaRadius then
		local nx, nz = norm(hx, hz)
		return { moveX = nx, moveZ = nz, aim = nil, fire = false, boost = false, state = "return" }
	end

	if best == nil then
		-- Patrol: lazy circle around home.
		local ang = p.now * 0.25 + mem.strafeSign
		local tx = p.home.x + math.cos(ang) * p.arenaRadius * 0.5
		local tz = p.home.z + math.sin(ang) * p.arenaRadius * 0.5
		local nx, nz = norm(tx - p.pos.x, tz - p.pos.z)
		return { moveX = nx, moveZ = nz, aim = nil, fire = false, boost = false, state = "patrol" }
	end

	local t = best :: Target
	local d = dist(p.pos, t.pos)
	local tx, tz = norm(t.pos.x - p.pos.x, t.pos.z - p.pos.z)
	local ready = p.now - mem.acquiredAt >= params.reaction
	local fire = ready and d <= p.range and p.weapons > 0
	local want = math.min(params.preferRange, p.range * 0.8)

	local mx, mz
	local state
	if mem.retreating then
		mx, mz = -tx + -tz * mem.strafeSign * 0.5, -tz + tx * mem.strafeSign * 0.5
		state = "retreat"
	elseif d > want * 1.15 then
		-- Close in, with a slight arc so bots don't line up.
		mx, mz = tx + -tz * mem.strafeSign * 0.35, tz + tx * mem.strafeSign * 0.35
		state = "close"
	elseif d < want * 0.6 then
		mx, mz = -tx + -tz * mem.strafeSign, -tz + tx * mem.strafeSign
		state = "backoff"
	else
		-- Circle-strafe at preferred range; aggression adds a forward bias.
		local fwd = (params.aggression - 0.5) * 0.6
		mx, mz = -tz * mem.strafeSign + tx * fwd, tx * mem.strafeSign + tz * fwd
		state = "strafe"
	end
	mx, mz = norm(mx, mz)
	local boost = (state == "retreat" and rng() < 0.05) or (state == "close" and d > want * 2 and rng() < 0.02)
	return { moveX = mx, moveZ = mz, aim = t.pos, fire = fire, boost = boost, state = state }
end

-- Aim error in studs at distance d for an accuracy in 0..1 (rookie bots miss more).
function Brain.aimError(accuracy: number, d: number, rng: () -> number): Vec
	local spread = (1 - accuracy) * (2 + d * 0.06)
	return {
		x = (rng() * 2 - 1) * spread,
		y = (rng() * 2 - 1) * spread * 0.5,
		z = (rng() * 2 - 1) * spread,
	}
end

-- Should a bot leave its firing spot for a torn-off limb? `loose` is how long it has lain there: whoever lost
-- it always gets the first chance. `eager` is the one that shot it off.
function Brain.wantsLimb(d: number, loose: number, weapons: number, eager: boolean, roll: number): boolean
	if loose < 1.6 then
		return false
	end
	if eager or weapons == 0 then
		return d < 140
	end
	return d < 45 and roll < 0.22
end

-- With a limb in its fist, does a bot throw it now or keep walking in to swing? A grudge (the limb is the
-- target's own arm) is thrown as soon as there is room for the target to see it coming.
function Brain.throwsLimb(d: number, heldFor: number, grudge: boolean, roll: number): boolean
	if d < 24 or d > 105 or heldFor < 0.9 then
		return false
	end
	return grudge or roll < 0.12
end

return Brain
