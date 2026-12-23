--!strict
-- Combat: server-authoritative cannons (soft lock-on + ballistic travel), melee strikes,
-- grapple/breach-pod boarding (with coyote snap), raider & escort AI, bot crewmates,
-- vault guardians, and safe player respawns.
local Ctx = require(script.Parent.Ctx)
local Data = require(script.Parent.Data)
local Ships = require(script.Parent.Ships)
local Figures = require(script.Parent.Figures)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Dunes = require(ReplicatedStorage.Shared.Sim.Dunes)

local Combat = {}

type Projectile = {
	attackerShip: any,
	attackerPlayer: Player?,
	targetShip: any?,
	origin: Vector3,
	aimPos: Vector3,
	eta: number,
	damage: number,
	isEnemy: boolean,
	volley: Volley?,
}
type Volley = { x: number, z: number, y: number, caught: boolean? }

local projectiles: { Projectile } = {}
local lastBoardingAt: { [number]: number } = {}
local combatClock = 0

local function humanCountOn(ship: any): number
	local n = 0
	for _, p in ship.crew do
		if p.Parent then
			n += 1
		end
	end
	return math.max(1, n)
end

local function isEnemyShip(a: any, b: any): boolean
	if not b.alive or b.sinking then
		return false
	end
	if a.id == b.id then
		return false
	end
	return a.team ~= b.team
end

-- Soft lock-on: pick the best enemy ship inside `range`, preferring one near `aimDir`.
function Combat.pickTarget(ship: any, range: number, aimDir: Vector3?): any?
	local pos = ship.deck.Position
	local best: any = nil
	local bestScore = -1e9
	for _, other in Ships.all() do
		-- gunners leave a crawling raider to the captain for a while; the captain's own aim still finds it
		local spared = not aimDir and other.ai and other.ai.spareUntil and combatClock < other.ai.spareUntil
		if isEnemyShip(ship, other) and not spared then
			local delta = other.deck.Position - pos
			local dist = delta.Magnitude
			if dist <= range then
				local score = -dist
				if aimDir and dist > 0.01 then
					local dot = delta.Unit:Dot(aimDir.Unit)
					if dot > 0.35 then
						score += dot * 260
					end
				end
				if score > bestScore then
					best = other
					bestScore = score
				end
			end
		end
	end
	return best
end

-- Fire a broadside: `count` guns ripple bow to stern on the side that faces the aim point.
-- `total` damage is shared by the balls. Without a target the shots just raise sand where you pointed.
function Combat.fireBroadside(
	ship: any,
	target: any?,
	point: Vector3?,
	player: Player?,
	isEnemy: boolean,
	count: number,
	total: number,
	volley: Volley?
)
	if not ship.alive or ship.sinking or (target and (not target.alive or target.sinking)) then
		return
	end
	if ship.ai and ship.ai.damageMul then
		total *= ship.ai.damageMul
	end
	local speed = Ctx.Config.Combat.CannonballSpeed
	for i = 1, count do
		task.delay((i - 1) * Ctx.Config.Combat.RippleSeconds, function()
			if not ship.alive or ship.sinking or not ship.deck.Parent then
				return
			end
			local center = if volley
				then Vector3.new(volley.x, volley.y, volley.z)
				elseif target and target.deck.Parent then target.deck.Position
				else point
			if not center then
				return
			end
			local origin, side = Ships.cannonOrigin(ship, i, center)
			local travel = math.max(0.18, (center - origin).Magnitude / speed)
			local aimPos = center
			if volley then
				-- the patch was marked: the balls go there, wherever you are by now
				aimPos += Vector3.new(math.random() * 12 - 6, 0, math.random() * 12 - 6)
			elseif target then
				-- lead the moving target, and walk the impacts along its hull
				local h, v = target.state.heading, target.state.speed
				local along = Vector3.new(math.sin(h), 0, math.cos(h))
				aimPos += along * (v * travel * 0.9 + (i - (count + 1) / 2) * math.min(7, target.length * 0.5 / count))
				aimPos += Vector3.new(0, math.random() * 3 - 2, 0)
			else
				aimPos += Vector3.new(math.random() * 14 - 7, 0, math.random() * 14 - 7)
			end
			Ctx.fxAll("cannon", {
				from = origin,
				to = aimPos,
				duration = travel,
				enemy = isEnemy,
				shipId = ship.id,
				side = side,
				gun = i,
			})
			table.insert(projectiles, {
				attackerShip = ship,
				attackerPlayer = player,
				targetShip = target,
				origin = origin,
				aimPos = aimPos,
				eta = combatClock + travel,
				damage = total / count,
				isEnemy = isEnemy,
				volley = volley,
			})
		end)
	end
end

-- An enemy volley: mark the sand where the target will be, then fire at the mark.
local function markedVolley(ship: any, target: any, clock: number)
	local c = Ctx.Config.Combat
	local every, mul = Ctx.Gunnery.cycle(ship.stats.reload or 2.8, c.MarkSeconds, c.MarkRest)
	ship.ai.fireAt = clock + every
	local d = (target.deck.Position - ship.deck.Position).Magnitude
	local flight = Ctx.Gunnery.flight(d, c.CannonballSpeed)
	local m = Ctx.Gunnery.mark(target.state, c.MarkSeconds + flight)
	local volley: Volley = { x = m.x, z = m.z, y = Dunes.height(m.x, m.z) }
	Ctx.fxAll("mark", {
		pos = Vector3.new(volley.x, volley.y, volley.z),
		radius = c.MarkRadius,
		duration = c.MarkSeconds + flight,
		shipId = ship.id,
		targetId = target.id,
	})
	task.delay(c.MarkSeconds, function()
		Combat.fireBroadside(ship, target, nil, nil, true, 3, (ship.stats.cannonDamage or 30) * mul, volley)
	end)
end

-- Slipping a volley leaves the raider empty and your guns ready.
local function dodged(ship: any)
	for _, p in ship.crew do
		local s = Data.get(p)
		if s then
			s.cooldowns.fire = -100
		end
		Ctx.Remotes.Fx:FireClient(p, "dodged", { pos = ship.deck.Position })
	end
end

function Combat.fireIntent(player: Player, payload: any)
	local s = Data.get(player)
	if not s then
		return
	end
	local ship = s.aboard
	if not ship or not ship.voyage or ship.sinking then
		return
	end
	local humans = humanCountOn(ship)
	local cdScale = 1 / (1 + math.max(0, humans - 1) * Ctx.Config.Combat.CoplayGunPerHuman)
	local cd = (ship.stats.reload or 2.5) * cdScale
	local last = s.cooldowns.fire or -100
	if combatClock - last < cd - 0.06 then
		return
	end
	local range = ship.stats.cannonRange or 240
	local aimDir: Vector3? = nil
	local reach = range * 0.7
	if typeof(payload) == "table" and typeof(payload.dir) == "Vector3" then
		local flat = Vector3.new(payload.dir.X, 0, payload.dir.Z)
		if flat.Magnitude > 0.01 and flat.Magnitude < 1e6 then
			aimDir = flat.Unit
			if typeof(payload.reach) == "number" and payload.reach == payload.reach then
				reach = math.clamp(payload.reach, 40, range)
			end
		end
	end
	local target = Combat.pickTarget(ship, range, aimDir)
	if target and aimDir then
		local to = target.deck.Position - ship.deck.Position
		if Vector3.new(to.X, 0, to.Z).Unit:Dot(aimDir) < Ctx.Config.Combat.AimCone then
			target = nil
		end
	end
	s.cooldowns.fire = combatClock
	local barrels = math.max(1, ship.stats.barrels or 1)
	local point = ship.deck.Position + (aimDir or ship.deck.CFrame.RightVector) * reach
	point = Vector3.new(point.X, Dunes.height(point.X, point.Z), point.Z)
	Combat.fireBroadside(ship, target, point, player, false, 2 + barrels, (ship.stats.cannonDamage or 30) * barrels)
	Ctx.Remotes.Fx:FireClient(player, "fired", { reload = cd })
	if Ctx.Voyages and target then
		Ctx.Voyages.markBeat(ship.voyage, "action")
	end
end

-- Safe player damage: never loses hangar items; respawns cleanly on own deck or hub.
function Combat.hurtPlayer(player: Player, amount: number)
	local hum = Ctx.humanoid(player)
	if not hum then
		return
	end
	hum:TakeDamage(amount)
	Ctx.Remotes.Fx:FireClient(player, "hurt", { amount = amount })
	if hum.Health <= 0 then
		task.delay(Ctx.Config.Combat.PlayerRespawnSeconds, function()
			if not player.Parent then
				return
			end
			player:LoadCharacterAsync()
			task.delay(0.15, function()
				local s = Data.get(player)
				local root = Ctx.root(player)
				if s and s.aboard and s.aboard.alive and s.aboard.voyage and root and player.Character then
					player.Character:PivotTo(Ships.deckPoint(s.aboard, 0, s.aboard.length / 2 - 10))
					root.AssemblyLinearVelocity = Vector3.zero
				end
			end)
		end)
	end
end

-- Melee cutlass strike: damages nearby raider boarders & vault guardians with hit-stop.
function Combat.strikeIntent(player: Player)
	local s = Data.get(player)
	local root = Ctx.root(player)
	if not s or not root then
		return
	end
	local last = s.cooldowns.strike or -100
	if combatClock - last < Ctx.Config.Combat.StrikeCooldown then
		return
	end
	s.cooldowns.strike = combatClock
	local pos = root.Position
	local forward = root.CFrame.LookVector
	local range = Ctx.Config.Combat.StrikeRange + 4
	local dmg = Ctx.Config.Combat.StrikeDamage + (s.profile.tiers.hull or 1) * 2
	local hitAny = false
	local hitPos: Vector3? = nil
	for _, fig in Figures.all() do
		if fig.alive and (fig.team == "raider" or fig.team == "guardian") then
			local delta = fig.root.Position - pos
			local dist = delta.Magnitude
			if dist <= range then
				local dot = if dist > 0.01 then delta.Unit:Dot(forward) else 1
				if dist < 6 or dot >= Ctx.Config.Combat.StrikeArcDot then
					hitAny = true
					hitPos = fig.root.Position
					local killed = Figures.damage(fig, dmg, player)
					if killed and fig.team == "guardian" and Ctx.Voyages then
						Ctx.Voyages.onGuardianKilled(player, fig)
					end
					break
				end
			end
		end
	end
	if hitAny then
		Ctx.Remotes.Fx:FireClient(player, "hit", { pos = hitPos, hitStop = true })
		local ship = s.aboard
		if ship and ship.voyage and Ctx.Voyages then
			Ctx.Voyages.markBeat(ship.voyage, "action")
		end
	else
		Ctx.Remotes.Fx:FireClient(player, "swing", {})
	end
end

-- Grapple or Breach Pod: server validates range/cooldown/unlock, client zips with coyote snap.
function Combat.boardIntent(player: Player, kind: string)
	local s = Data.get(player)
	local root = Ctx.root(player)
	if not s or not root then
		return
	end
	local ship = s.aboard
	if not ship or not ship.voyage or ship.sinking then
		Ctx.toast(player, "Not in port, captain. Set sail first", "info")
		return
	end
	local isBreach = kind == "breach"
	if isBreach then
		local lvl = Data.level(s)
		if lvl < Ctx.Config.Renown.BreachLevel then
			Ctx.toast(player, string.format("Breach pods open at Renown %d", Ctx.Config.Renown.BreachLevel), "warn")
			return
		end
	end
	local cdKey = if isBreach then "breach" else "grapple"
	local cd = if isBreach then Ctx.Config.ShipStats.breachCooldown else Ctx.Config.ShipStats.harpoonCooldown
	local last = s.cooldowns[cdKey] or -100
	if combatClock - last < cd then
		Ctx.toast(
			player,
			string.format("Still winding the %s: %.0fs", if isBreach then "pod" else "winch", cd - (combatClock - last)),
			"info"
		)
		return
	end
	local range = ship.stats.harpoonRange * (if isBreach then Ctx.Config.ShipStats.breachRangeMul else 1)
	local target = Combat.pickTarget(ship, range + 20, nil)
	if not target then
		Ctx.toast(player, "Too far to swing. Get alongside!", "warn")
		return
	end
	s.cooldowns[cdKey] = combatClock
	-- Authorize client zip flight (coyote boarding snaps to live target deck)
	Ctx.Remotes.Zip:FireClient(player, {
		shipId = target.id,
		kind = kind,
		duration = if isBreach then 0.55 else 0.42,
	})
	local deckDmg = if isBreach
		then (ship.stats.breachDamage or 80)
		else math.floor((ship.stats.cannonDamage or 32) * 1.4)
	Ctx.fxAll("zip", {
		from = root.Position,
		to = target.deck.Position,
		kind = kind,
	})
	task.delay(if isBreach then 0.55 else 0.42, function()
		if target.alive and not target.sinking then
			Ships.damage(target, deckDmg, player, combatClock)
			Ctx.fxAll("boom", {
				pos = target.deck.Position + Vector3.new(0, 4, 0),
				size = if isBreach then 10 else 6,
				color = if isBreach then { 255, 190, 70 } else { 150, 220, 255 },
			})
			if Ctx.Voyages then
				Ctx.Voyages.markBeat(ship.voyage, "action")
			end
		end
	end)
	Ctx.toast(player, if isBreach then "Breach pod away!" else "Hooked! Over you go!", "good")
end

-- A raider on its last legs crawls on; walk over it and it is yours, hold and all.
local function crawl(raider: any, target: any, clock: number)
	local T = Ctx.Config.Combat.Trample
	local ai = raider.ai
	if not ai.lame then
		ai.lame = true
		ai.spareUntil = clock + T.HoldFire
		raider.model:SetAttribute("Lame", true)
	end
	ai.speedMul = T.Crawl / math.max(1, raider.stats.maxSpeed)
	local s, t = raider.state, target.state
	raider.input = Ctx.ShipMotion.autopilot(s, t.x, t.z, 0, 1)
	if Ctx.Gunnery.tramples(t, s.x, s.z, T) then
		ai.trampled = true
		target.hopAt = 0
		Ships.damage(raider, raider.hull + 1, target.owner, clock)
	end
end

-- The wheel, with the crew's help: walking on with a crawling raider near turns the bow onto it.
function Combat.bearDown(ship: any, input: any): any
	local reach = Ctx.Config.Combat.Trample.Haul
	local near, prey = reach, nil
	for _, other in Ships.all() do
		local ai = other.ai
		if ai and ai.lame and other.alive and not other.sinking and ai.targetShip == ship then
			local d = math.sqrt((other.state.x - ship.state.x) ^ 2 + (other.state.z - ship.state.z) ^ 2)
			if d < near then
				near, prey = d, other
			end
		end
	end
	if not prey then
		return input
	end
	return Ctx.ShipMotion.bearDown(ship.state, prey.state.x, prey.state.z, input)
end

-- Telegraph & spawn raider boarders onto a player's deck.
local function launchBoarders(raider: any, target: any)
	local last = lastBoardingAt[target.id] or -100
	if combatClock - last < 22 then
		return
	end
	lastBoardingAt[target.id] = combatClock
	-- Telegraph: 1.5 s red beam + BOARDERS! alert before arrival
	Ctx.fxAll("telegraph", {
		from = raider.deck.Position + Vector3.new(0, 8, 0),
		to = target.deck.Position + Vector3.new(0, 6, 0),
		duration = 1.5,
	})
	for _, p in target.crew do
		Ctx.toast(p, "Boarders on deck! Cut them down!", "bad")
	end
	task.delay(1.5, function()
		if not target.alive or target.sinking or not raider.alive then
			return
		end
		local existing = #Figures.on(target.deck, "raider")
		if existing >= 3 then
			return
		end
		local sector = Ctx.Config.Sectors[target.sector or "shallows"] or Ctx.Config.Sectors.shallows
		local spawnCount = math.min(2, 3 - existing)
		for i = 1, spawnCount do
			local x = (i == 1 and -4 or 4)
			local fig = Figures.spawn(
				target.deck,
				Vector3.new(x, 0, -4),
				"raider",
				"Raider Boarder",
				sector.raider.crewHp,
				sector.raider.crewDamage
			)
			fig.owner = target
			fig.onDeath = function(_f: Figures.Figure, by: Player?)
				if by and target.voyage then
					Data.addXp(by, 8)
					Ctx.toast(by, "Over the side with him! +8 XP", "good")
				end
			end
		end
	end)
end

-- Handle any ship sinking (raider, escort, caravan, or player corsair).
function Combat.bindShip(ship: any)
	ship.onSunk = function(sunkShip: any, by: Player?)
		if sunkShip.team == "corsair" then
			Ships.sink(sunkShip, true)
			if Ctx.Voyages then
				Ctx.Voyages.onPlayerShipSunk(sunkShip)
			end
			return
		end
		Ships.sink(sunkShip, false)
		-- Reward the voyage that engaged it
		local targetVoyage = sunkShip.ai and sunkShip.ai.targetShip and sunkShip.ai.targetShip.voyage
		if not targetVoyage and by then
			local ps = Data.get(by)
			targetVoyage = ps and ps.aboard and ps.aboard.voyage
		end
		if targetVoyage and Ctx.Voyages then
			if sunkShip.kind == "caravan" then
				Ctx.Voyages.onCaravanSunk(targetVoyage, sunkShip, by)
			else
				Ctx.Voyages.onRaiderSunk(targetVoyage, sunkShip, by)
			end
		elseif by and sunkShip.kind == "caravan" and Ctx.Events then
			Ctx.Events.onGlobalCaravanSunk(sunkShip, by)
		end
	end
end

-- Looks only: hull, guns and hit box are the same for all three.
local RAIDER_SHAPES = {
	{ look = "raider", class = "Skiff" },
	{ look = "raider_broad", class = "Barge" },
	{ look = "raider_tall", class = "Three-Master" },
}
local raiderTurn = 1

function Combat.spawnRaider(sectorId: string, pos: Vector3, targetShip: any, scout: boolean?, captain: string?): any
	local sector = Ctx.Config.Sectors[sectorId] or Ctx.Config.Sectors.shallows
	local hp = sector.raider.hp * (if scout then Ctx.Config.Voyage.ScoutHpMul else 1)
	local dmg = sector.raider.damage * (if scout then Ctx.Config.Voyage.ScoutDamageMul else 1)
	local stats = {
		maxSpeed = sector.raider.speed,
		accel = sector.raider.speed / 3,
		turnRate = math.rad(46),
		evasion = 0.05,
		maxHull = hp,
		repairPerSec = 0,
		cannonDamage = dmg,
		reload = sector.raider.reload,
		cannonRange = 250,
		barrels = 1,
		harpoonRange = 60,
		breachRange = 0,
		breachDamage = 0,
		lootMul = 1,
	}
	local heading = math.atan2(targetShip.state.x - pos.X, targetShip.state.z - pos.Z)
	local cf = CFrame.new(pos) * CFrame.Angles(0, heading + math.pi, 0)
	-- scouts are always skiffs; the rest take turns, so a chase shows all three shapes
	local shape = RAIDER_SHAPES[1]
	if not scout then
		raiderTurn = raiderTurn % #RAIDER_SHAPES + 1
		shape = RAIDER_SHAPES[raiderTurn]
	end
	local class = if scout then "Scout" else shape.class
	local name = "Raider " .. class
	if captain then
		-- "Capt. Mire" flies as "Mire's Scout"
		local short = string.match(captain, "^Capt%. (.+)$") or captain
		name = short .. "'s " .. class
	end
	local ship = Ships.spawn("raider", name, cf, stats, "raider")
	ship.model:SetAttribute("Look", shape.look)
	ship.captain = captain
	ship.moving = true
	ship.sector = sectorId
	ship.ai = {
		role = "raider",
		targetShip = targetShip,
		orbitDir = if math.random() < 0.5 then -1 else 1,
		spawnedAt = combatClock,
		fireAt = combatClock + Ctx.Config.Voyage.RaiderApproachSeconds,
		speedMul = 1,
		scout = scout == true,
	}
	Combat.bindShip(ship)
	return ship
end

function Combat.spawnCaravan(sectorId: string, pos: Vector3, targetShip: any?, isGlobal: boolean?): any
	local sector = Ctx.Config.Sectors[sectorId] or Ctx.Config.Sectors.shallows
	local hpMul = if isGlobal then Ctx.Config.Events.CaravanHpMul else Ctx.Config.Voyage.CaravanHpScale * 2.5
	local hp = math.floor(sector.raider.hp * hpMul)
	local stats = {
		maxSpeed = sector.raider.speed * 0.55,
		accel = 10,
		turnRate = math.rad(18),
		evasion = 0,
		maxHull = hp,
		repairPerSec = 0,
		cannonDamage = sector.raider.damage * 1.1,
		reload = 3.2,
		cannonRange = 260,
		barrels = 2,
		harpoonRange = 60,
		breachRange = 0,
		breachDamage = 0,
		lootMul = 1,
	}
	local cf = CFrame.new(pos) * CFrame.Angles(0, math.pi, 0)
	local title = if isGlobal then "CARAVAN CONVOY" else "Hauler Caravan"
	local caravan = Ships.spawn("caravan", title, cf, stats, "raider")
	caravan.moving = true
	caravan.sector = sectorId
	caravan.ai = {
		role = "caravan",
		targetShip = targetShip,
		orbitDir = 1,
		spawnedAt = combatClock,
		fireAt = combatClock + 4,
		expiresAt = combatClock
			+ (if isGlobal then Ctx.Config.Events.CaravanDuration else Ctx.Config.Voyage.CaravanEscapeSeconds),
		isGlobal = isGlobal == true,
	}
	Combat.bindShip(caravan)
	-- Spawn escorts
	local escortCount = if isGlobal then Ctx.Config.Events.CaravanEscorts else Ctx.Config.Voyage.CaravanEscorts
	for i = 1, escortCount do
		local side = if i % 2 == 1 then -1 else 1
		local eStats = {
			maxSpeed = sector.raider.speed * 0.9,
			accel = 14,
			turnRate = math.rad(42),
			evasion = 0.06,
			maxHull = math.floor(sector.raider.hp * 0.85),
			repairPerSec = 0,
			cannonDamage = sector.raider.damage * 0.8,
			reload = sector.raider.reload,
			cannonRange = 240,
			barrels = 1,
			harpoonRange = 60,
			breachRange = 0,
			breachDamage = 0,
			lootMul = 1,
		}
		local ecf = CFrame.new(pos + Vector3.new(side * 55, 0, -20))
		local escort = Ships.spawn("escort", "Caravan Escort", ecf, eStats, "raider")
		escort.captain = if targetShip and targetShip.voyage then targetShip.voyage.captain else nil
		escort.moving = true
		escort.sector = sectorId
		escort.ai = {
			role = "escort",
			guard = caravan,
			targetShip = targetShip,
			orbitDir = side,
			spawnedAt = combatClock,
			fireAt = combatClock + 4,
		}
		Combat.bindShip(escort)
	end
	return caravan
end

function Combat.tick(dt: number, clock: number)
	combatClock = clock
	-- Resolve flying cannonballs
	for i = #projectiles, 1, -1 do
		local proj = projectiles[i]
		if clock >= proj.eta then
			table.remove(projectiles, i)
			local t = proj.targetShip
			local hit = false
			if t and t.alive and not t.sinking and t.deck.Parent then
				local actual = t.deck.Position
				local miss = (Vector3.new(actual.X, 0, actual.Z) - Vector3.new(proj.aimPos.X, 0, proj.aimPos.Z)).Magnitude
				local on = miss <= Ctx.Config.Combat.HitRadius + t.width
				local volley = proj.volley
				if volley then
					-- the first ball decides for the whole volley
					if volley.caught == nil then
						volley.caught = Ctx.Gunnery.caught(volley, actual.X, actual.Z, Ctx.Config.Combat.MarkRadius)
						-- no voyage: it ended with the volley in the air and the ship is already at the dock
						if not volley.caught and t.voyage then
							dodged(t)
						end
					end
					on = volley.caught == true
				end
				if on then
					local evasion = t.stats.evasion or 0
					if not (proj.isEnemy and math.random() < evasion) then
						hit = true
						local rel = t.deck.CFrame:PointToObjectSpace(proj.origin)
						t.lastHitSide = if rel.X < 0 then -1 else 1
						if proj.isEnemy then
							t.lastCause = { kind = "guns", captain = proj.attackerShip.captain }
						end
						Ships.damage(t, proj.damage, proj.attackerPlayer, clock)
						Ctx.fxAll("impact", {
							pos = if volley
								then actual + Vector3.new(math.random() * 8 - 4, 1, math.random() * 16 - 8)
								else proj.aimPos + Vector3.new(0, 2, 0),
							from = proj.origin,
							shipId = t.id,
							damage = math.floor(proj.damage + 0.5),
							mine = proj.attackerPlayer and proj.attackerPlayer.UserId or 0,
							dead = t.sinking ~= nil,
						})
					end
				end
			end
			if not hit then
				local at = proj.aimPos
				Ctx.fxAll(
					"sand",
					{ pos = Vector3.new(at.X, Dunes.height(at.X, at.Z), at.Z), size = if proj.volley then 11 else 6 }
				)
			end
		end
	end

	-- Enemy ship AI, bot crewmates, and vault guardians
	for _, ship in Ships.all() do
		if not ship.alive or ship.sinking then
			continue
		end
		local ai = ship.ai
		if ai then
			if ai.expiresAt and clock >= ai.expiresAt then
				Ships.remove(ship)
				continue
			end
			if ai.role == "caravan" then
				local center = if ship.sector then Ctx.World.sectorCenter(ship.sector) else Vector3.new(4200, 0, 0)
				ship.input = Ctx.ShipMotion.orbit(ship.state, center.X, center.Z, 420, 1)
			elseif ai.role == "escort" then
				local guard = ai.guard
				if guard and guard.alive then
					ship.input = Ctx.ShipMotion.orbit(ship.state, guard.state.x, guard.state.z, 90, ai.orbitDir)
					if ai.targetShip and ai.targetShip.alive and not ai.targetShip.sinking then
						local d = (ai.targetShip.deck.Position - ship.deck.Position).Magnitude
						if d <= 250 and clock >= ai.fireAt then
							markedVolley(ship, ai.targetShip, clock)
						end
					end
				else
					ship.ai.role = "raider"
				end
			elseif ai.role == "raider" then
				local target = ai.targetShip
				if not target or not target.alive or not target.voyage or target.sinking then
					ship.input = { throttle = 0.25, steer = 0.3 }
				elseif ai.hold then
					-- standing on your wreck until you come close or open fire
					ship.input = { throttle = 0, steer = 0 }
					local d = (target.deck.Position - ship.deck.Position).Magnitude
					if d < 260 or ship.hull < ship.maxHull then
						ai.hold = nil
						ai.spawnedAt = clock
						ai.fireAt = clock + Ctx.Config.Voyage.RaiderApproachSeconds
						if ai.rival and Ctx.Voyages then
							Ctx.Voyages.met(target.voyage, ai.rival)
						end
					end
				else
					local d = (target.deck.Position - ship.deck.Position).Magnitude
					local ts = target.state
					local top = math.max(1, ship.stats.maxSpeed)
					local lame = Ctx.Gunnery.lame(ship.hull / ship.maxHull, Ctx.Config.Combat.LegSteps)
					if lame then
						crawl(ship, target, clock)
						if ship.sinking then
							continue
						end
					elseif ts.speed > 10 then
						-- a running fight: pull alongside, run parallel, trade broadsides
						local fx, fz = math.sin(ts.heading), math.cos(ts.heading)
						local rx, rz = ship.state.x - ts.x, ship.state.z - ts.z
						local across = rx * fz - rz * fx
						if not ai.flank or (math.abs(across) > 60 and across * ai.flank < 0) then
							ai.flank = if across >= 0 then 1 else -1
						end
						local ahead = 14 + math.sin(clock * 0.45 + ship.id) * 22
						local px = ts.x + fz * ai.flank * 74 + fx * ahead
						local pz = ts.z - fx * ai.flank * 74 + fz * ahead
						local behind = (px - ship.state.x) * fx + (pz - ship.state.z) * fz
						ai.speedMul = math.clamp((ts.speed + math.clamp(behind * 0.5, -14, 26)) / top, 0.4, 2.1)
						-- steer for a point ahead of the slot so the hulls end up parallel
						ship.input = Ctx.ShipMotion.autopilot(ship.state, px + fx * 70, pz + fz * 70, 6, 1)
					elseif d > 130 then
						ai.speedMul = 1.3
						ship.input = Ctx.ShipMotion.autopilot(ship.state, ts.x, ts.z, 90, 1)
					else
						ai.speedMul = 1
						ship.input = Ctx.ShipMotion.orbit(ship.state, ts.x, ts.z, 80, ai.orbitDir)
					end
					if d <= 185 and clock >= ai.fireAt then
						markedVolley(ship, target, clock)
					end
					if
						not ai.scout
						and not lame
						and d <= Ctx.Config.Voyage.BoardRange + 40
						and clock - ai.spawnedAt > 12
					then
						launchBoarders(ship, target)
					end
				end
			end
		elseif ship.team == "corsair" and ship.voyage then
			-- Bot crewmates fight boarders, fire cannons passively, and repair out of combat
			local boarders = Figures.on(ship.deck, "raider")
			for _, bot in ship.bots do
				if not bot.alive then
					continue
				end
				bot.cd = (bot.cd or 0) - dt
				if #boarders > 0 then
					local foe = boarders[1]
					bot.goal = foe.pos
					if (bot.pos - foe.pos).Magnitude < 6 and bot.cd <= 0 then
						bot.cd = 1.0
						Figures.damage(foe, bot.damage, ship.owner)
					end
				else
					bot.goal = bot.busy and bot.busy.station or nil
					if bot.cd <= 0 then
						local foeShip = Combat.pickTarget(ship, ship.stats.cannonRange or 240, nil)
						if foeShip then
							bot.cd = (ship.stats.reload or 2.6) / Ctx.Config.Combat.BotGunnerRateMul
							Combat.fireBroadside(
								ship,
								foeShip,
								nil,
								ship.owner,
								false,
								1,
								ship.stats.cannonDamage or 30
							)
						end
					end
				end
			end
			-- Gentle hull repairs out of combat
			if clock - ship.lastHitAt >= Ctx.Config.Voyage.RepairDelay then
				Ships.repair(ship, (ship.stats.repairPerSec or 5) * dt)
			end
		end
	end

	-- Raider boarders & vault guardians attack nearby players/crew
	for _, fig in Figures.all() do
		if not fig.alive then
			continue
		end
		fig.cd = (fig.cd or 0) - dt
		if fig.team == "raider" and fig.owner then
			local ship = fig.owner
			local targetPlayer: Player? = nil
			local bestPos: Vector3? = nil
			local bestD = 40
			for _, p in ship.crew do
				local root = Ctx.root(p)
				if root and Ctx.humanoid(p) then
					local rel = ship.deck.CFrame:PointToObjectSpace(root.Position)
					local d = (rel - fig.pos).Magnitude
					if d < bestD then
						bestD = d
						bestPos = rel
						targetPlayer = p
					end
				end
			end
			if bestPos then
				fig.goal = Vector3.new(bestPos.X, 0, bestPos.Z)
				if bestD < 5.5 and fig.cd <= 0 and targetPlayer then
					fig.cd = 1.4
					Combat.hurtPlayer(targetPlayer, fig.damage)
				end
			elseif #ship.bots > 0 then
				fig.goal = ship.bots[1].pos
				if (ship.bots[1].pos - fig.pos).Magnitude < 6 and fig.cd <= 0 then
					fig.cd = 1.5
					Figures.damage(ship.bots[1], fig.damage * 0.4, nil)
				end
			end
		elseif fig.team == "guardian" then
			local bestPlayer: Player? = nil
			local bestPos: Vector3? = nil
			local bestD = 80
			for _, p in Ctx.players() do
				local root = Ctx.root(p)
				if root and Ctx.humanoid(p) and math.abs(root.Position.Y - fig.base.Position.Y) < 25 then
					local rel = fig.base.CFrame:PointToObjectSpace(root.Position)
					local d = (Vector3.new(rel.X, 0, rel.Z) - fig.pos).Magnitude
					if d < bestD then
						bestD = d
						bestPos = rel
						bestPlayer = p
					end
				end
			end
			if bestPos then
				fig.goal = Vector3.new(bestPos.X, 0, bestPos.Z)
				if bestD < 7 and fig.cd <= 0 and bestPlayer then
					fig.cd = 1.35
					Combat.hurtPlayer(bestPlayer, fig.damage)
				end
			end
		end
	end
end

return Combat
