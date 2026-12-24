--!strict
-- Bot controller for PvP opponents, raid allies, roaming hub mechs and test-range dummies.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Defs = require(ReplicatedStorage.Shared.Defs)
local BotBuilds = require(ReplicatedStorage.Shared.Sim.BotBuilds)
local Brain = require(ReplicatedStorage.Shared.Sim.Brain)
local Matchmaking = require(ReplicatedStorage.Shared.Sim.Matchmaking)

local Club = require(script.Parent.Club)
local Config = require(ReplicatedStorage.Shared.Config)
local Mechs = require(script.Parent.Mechs)
local World = require(script.Parent.World)

export type BotRole = string -- "hub" | "match" | "raid" | "climb" | "dummy"

export type BotAgent = {
	mech: Mechs.Mech,
	role: BotRole,
	mem: Brain.Memory,
	diff: Matchmaking.Difficulty,
	home: Vector3,
	arenaRadius: number,
	nextThink: number,
	maxRange: number,
	limb: Model?, -- the torn-off arm it is walking over to
	limbUntil: number,
	limbCheck: number,
	robs: number?, -- the machine whose arm it is after
	robsUntil: number, -- os.clock; after this any limb will do
	prey: number?, -- whose arm it is holding: that machine gets it back, at speed
}

type DummySlot = {
	spot: CFrame,
	kind: string,
	mech: Mechs.Mech?,
	respawnAt: number,
}

local Bots = {}

local agents: { [number]: BotAgent } = {}
local dummies: { DummySlot } = {}

local rngObj = Random.new()
local function rng(): number
	return rngObj:NextNumber()
end

local function bestWeaponRange(m: Mechs.Mech): number
	local best = 140
	for _, k in m.graph.stats.weapons do
		local n = m.graph.nodes[k]
		if n then
			local d = Defs.get(n.id)
			if d and d.range and d.range > best then
				best = d.range
			end
		end
	end
	return best
end

function Bots.attach(
	m: Mechs.Mech,
	role: BotRole,
	diff: Matchmaking.Difficulty,
	home: Vector3,
	arenaRadius: number,
	now: number
): BotAgent
	local agent: BotAgent = {
		mech = m,
		role = role,
		mem = Brain.newMemory(rng),
		diff = diff,
		home = home,
		arenaRadius = arenaRadius,
		nextThink = now + rng() * 0.25,
		maxRange = bestWeaponRange(m),
		limb = nil,
		limbUntil = 0,
		limbCheck = now + 3,
		robs = nil,
		robsUntil = 0,
		prey = nil,
	}
	agents[m.id] = agent
	return agent
end

-- Machines in a held zone stand and wait.
local held: { [string]: boolean } = {}
function Bots.hold(zone: string, on: boolean)
	held[zone] = if on then true else nil
	for _, a in agents do
		if on and a.mech.zone == zone then
			Mechs.setInput(a.mech, 0, 0, nil, false, false)
		end
	end
end

function Bots.removeInZone(zone: string)
	held[zone] = nil
	for id, a in agents do
		if a.mech.zone == zone then
			agents[id] = nil
			if a.mech.alive then
				Mechs.remove(a.mech)
			end
		end
	end
end

function Bots.spawnHubBots(count: number, now: number)
	for _ = 1, count do
		local bp = BotBuilds.forTier(85 + math.floor(rng() * 140), 5, rng, Defs.cpuOf)
		local ang = rng() * math.pi * 2
		local rad = 35 + rng() * 55
		local pos = World.HubCenter + Vector3.new(math.cos(ang) * rad, 0, math.sin(ang) * rad)
		local cf = CFrame.lookAt(pos, World.HubCenter)
		local m = Mechs.spawn({
			blocks = bp.blocks,
			name = bp.name,
			pilot = BotBuilds.pilotName(rng),
			team = 0,
			zone = "hub",
			owner = nil,
			isBot = true,
			cf = cf,
			now = now,
		})
		if m then
			local diff: Matchmaking.Difficulty = {
				accuracy = 0.5,
				reaction = 1,
				damageMult = 0,
				preferRange = 60,
				aggression = 0.4,
			}
			Bots.attach(m, "hub", diff, World.HubCenter, 95, now)
		end
	end
end

function Bots.clearHubBots()
	for id, a in agents do
		if a.role == "hub" then
			agents[id] = nil
			if a.mech.alive then
				Mechs.remove(a.mech)
			end
		end
	end
end

-- A test dummy with two wide arms connected via single frame joints so players can
-- shoot one joint on the Test Range and watch the whole arm shear off!
local function shearDummyBlocks(): { Mechs.Block }
	local blocks: { Mechs.Block } = {}
	for x = -1, 1 do
		for y = 0, 2 do
			for z = -1, 1 do
				local id = if x == 0 and y == 1 and z == 0 then "cockpit" else "plate"
				table.insert(blocks, { x = x, y = y, z = z, id = id })
			end
		end
	end
	for _, side in { -1, 1 } do
		-- Single neck/shoulder joint (easy to cut!)
		table.insert(blocks, { x = side * 2, y = 1, z = 0, id = "frame", paint = "hazard" })
		for dx = 3, 4 do
			for y = 0, 2 do
				table.insert(blocks, {
					x = side * dx,
					y = y,
					z = 0,
					id = if y == 2 and dx == 4 then "blaster" else "plate",
					paint = "rust",
				})
			end
		end
	end
	return blocks
end

local function spawnDummySlot(slot: DummySlot, now: number)
	local blocks = if slot.kind == "shear"
		then shearDummyBlocks()
		else BotBuilds.forTier(110, 3, rng, Defs.cpuOf).blocks
	local m = Mechs.spawn({
		blocks = blocks,
		name = if slot.kind == "shear" then "Joint Dummy" else "Target Dummy",
		pilot = if slot.kind == "shear" then "SHOOT YELLOW JOINT" else "TARGET DUMMY",
		team = 3,
		zone = "hub",
		owner = nil,
		isBot = true,
		isDummy = true,
		cf = slot.spot,
		now = now,
	})
	slot.mech = m
	slot.respawnAt = 0
end

function Bots.initDummies(now: number)
	for _, slot in dummies do
		if slot.mech and slot.mech.alive then
			Mechs.remove(slot.mech)
		end
	end
	table.clear(dummies)
	for i, spot in World.DummySpots do
		local slot: DummySlot = {
			spot = spot,
			kind = if i <= 2 then "shear" else "standard",
			mech = nil,
			respawnAt = 0,
		}
		spawnDummySlot(slot, now)
		table.insert(dummies, slot)
	end
end

function Bots.countActive(): number
	local n = 0
	for _, a in agents do
		if a.mech.alive then
			n += 1
		end
	end
	return n
end

-- The one that shot the arm off goes and gets it.
function Bots.rob(m: Mechs.Mech, victim: Mechs.Mech)
	local a = agents[m.id]
	if a then
		a.robs = victim.id
		a.robsUntil = os.clock() + 14
	end
end

-- Nothing solid between a thrower and its mark.
local function sees(m: Mechs.Mech, v: Mechs.Mech): boolean
	local hit = workspace:Raycast(m.root.Position, v.root.Position - m.root.Position, m.rayParams)
	return hit == nil or Mechs.fromPart(hit.Instance) ~= nil
end

-- Limbs change how a bot moves: it walks to one, picks it up, then comes at you with it.
local function arm(a: BotAgent, intent: Brain.Intent, now: number)
	local m = a.mech
	local pos = m.root.Position
	if Club.holding(m) then
		local prey = if a.prey then Mechs.byId[a.prey] else nil
		local foe = if prey
				and prey.alive
				and (prey.root.Position - pos).Magnitude < Config.Club.HurlMax
			then prey
			else Mechs.nearestEnemy(m, 160)
		if foe then
			local d = foe.root.Position - pos
			local flat = Vector3.new(d.X, 0, d.Z)
			flat = if flat.Magnitude > 0.1 then flat else Vector3.xAxis
			local far = flat.Magnitude > 11
			intent.moveX = if far then flat.Unit.X else 0
			intent.moveZ = if far then flat.Unit.Z else 0
			intent.aim = { x = foe.root.Position.X, y = foe.root.Position.Y, z = foe.root.Position.Z }
			intent.fire = intent.fire or flat.Magnitude < Config.Club.Range
			-- With your own arm in hand it steps back to make room for the throw.
			if foe == prey and flat.Magnitude < 32 and Club.heldFor(m, now) < 3 then
				intent.moveX, intent.moveZ = -flat.Unit.X, -flat.Unit.Z
				intent.fire = false
			end
			if Brain.throwsLimb(flat.Magnitude, Club.heldFor(m, now), foe == prey, rng()) and sees(m, foe) then
				intent.moveX, intent.moveZ = 0, 0
				Club.hurl(m, now, foe)
			end
		end
		return
	end
	if a.robs and os.clock() > a.robsUntil then
		a.robs = nil
	end
	local limb = a.limb
	local taken = limb and (limb:GetAttribute("HeldBy") ~= nil or limb:GetAttribute("Flying") ~= nil)
	if limb and (limb.Parent == nil or taken or now > a.limbUntil) then
		limb = nil
		a.limb = nil
	end
	if limb == nil and now >= a.limbCheck then
		a.limbCheck = now + 1
		local found = Club.loose(m, 140, a.robs)
		if found then
			local d = (found:GetPivot().Position - pos).Magnitude
			-- "Loose" is stamped with os.clock, not the shared clock that `now` comes from.
			local since = os.clock() - ((found:GetAttribute("Loose") :: number?) or os.clock())
			if Brain.wantsLimb(d, since, #m.graph.stats.weapons, a.robs ~= nil, rng()) then
				a.limb = found
				a.limbUntil = now + 9
				limb = found
			end
		end
	end
	if limb then
		local d = limb:GetPivot().Position - pos
		local flat = Vector3.new(d.X, 0, d.Z)
		if flat.Magnitude < Config.Club.BotReach then
			a.limb = nil
			a.robs = nil
			a.prey = limb:GetAttribute("Of") :: number?
			Club.grab(m, now, limb)
		else
			intent.moveX, intent.moveZ = flat.Unit.X, flat.Unit.Z
			intent.boost = intent.boost or flat.Magnitude > 45
		end
	end
end

function Bots.step(now: number)
	for _, slot in dummies do
		local dm = slot.mech
		if dm == nil or not dm.alive then
			if slot.respawnAt == 0 then
				slot.respawnAt = now + 3
			elseif now >= slot.respawnAt then
				spawnDummySlot(slot, now)
			end
		end
	end

	for id, a in agents do
		local m = a.mech
		if not m.alive then
			agents[id] = nil
		elseif held[m.zone] then
			continue
		elseif now >= a.nextThink then
			a.nextThink = now + 0.16
			local targets: { Brain.Target } = {}
			if a.role ~= "hub" then
				for _, other in Mechs.byId do
					if other ~= m and other.alive and other.zone == m.zone and Mechs.canDamage(m, other) then
						local p = other.root.Position
						table.insert(targets, {
							id = other.id,
							pos = { x = p.X, y = p.Y, z = p.Z },
							health = Mechs.health(other),
						})
					end
				end
			end
			local pos = m.root.Position
			local intent = Brain.decide(
				{
					now = now,
					pos = { x = pos.X, y = pos.Y, z = pos.Z },
					health = Mechs.health(m),
					weapons = #m.graph.stats.weapons,
					weaponsAtStart = math.max(1, m.initialWeapons),
					propulsion = m.graph.stats.propulsion,
					range = a.maxRange,
					targets = targets,
					home = { x = a.home.X, y = a.home.Y, z = a.home.Z },
					arenaRadius = a.arenaRadius,
				},
				a.mem,
				{
					reaction = a.diff.reaction,
					preferRange = a.diff.preferRange,
					aggression = a.diff.aggression,
					brave = a.diff.brave,
				},
				rng
			)

			if a.role == "match" then
				arm(a, intent, now)
			end
			local aimVec: Vector3? = nil
			if intent.aim then
				local targetPos = Vector3.new(intent.aim.x, intent.aim.y, intent.aim.z)
				local d = (targetPos - pos).Magnitude
				local err = Brain.aimError(a.diff.accuracy, d, rng)
				aimVec = targetPos + Vector3.new(err.x, err.y, err.z)
				local prey = if a.diff.lag and a.mem.targetId then Mechs.byId[a.mem.targetId] else nil
				if prey and aimVec then
					local v = prey.root.AssemblyLinearVelocity
					aimVec -= Vector3.new(v.X, 0, v.Z) * (a.diff.lag or 0)
				end
			end
			Mechs.setInput(m, intent.moveX, intent.moveZ, aimVec, intent.fire, intent.boost)
		end
	end
end

return Bots
