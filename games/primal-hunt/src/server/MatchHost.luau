--!strict
-- Live match host wrapping the pure Engine state machine at 0.1 s steps.
-- Players can drop into Hunter (any role) or Monster (any unlocked species); bots fill
-- every remaining slot instantly. Also handles Emberwood Lodge practice dummy hits.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Sim = Shared:WaitForChild("Sim", 10)
local Config = require(Shared:WaitForChild("Config", 10))
local Rng = require(Sim:WaitForChild("Rng", 10))
local Combat = require(Sim:WaitForChild("Combat", 10))
local BotBrain = require(Sim:WaitForChild("BotBrain", 10))
local Engine = require(Sim:WaitForChild("Engine", 10))
local Economy = require(Sim:WaitForChild("Economy", 10))
local Catalog = require(Sim:WaitForChild("Catalog", 10))
local Mutation = require(Sim:WaitForChild("Mutation", 10))
local WorldClock = require(Sim:WaitForChild("WorldClock", 10))

local World = require(script.Parent:WaitForChild("World", 10))
local Store = require(script.Parent:WaitForChild("Store", 10))

local MatchHost = {}

type Member = {
	player: Player,
	side: string, -- "hunter" | "monster"
	actorId: string,
	jetFuel: number,
	lastAction: number,
	lastFire: number,
	marked: boolean,
}

type HostState = {
	world: any,
	pushRemote: RemoteEvent,
	snapshotRemote: RemoteEvent,
	getProfile: (Player) -> any,
	onProfileChanged: (Player) -> (),
	state: any?, -- Engine.State
	phase: string, -- "lodge" | "active" | "results"
	phaseEndsAt: number,
	matchSeq: number,
	chaosForced: boolean,
	members: { [Player]: Member },
	stepAccum: number,
	snapAccum: number,
	activeHotspot: number,
}

local host: HostState? = nil

local function arenaToWorld(h: HostState, x: number, z: number, yOffset: number?): Vector3
	local origin = h.world.arenaOrigin
	local gy = h.world.groundY(x, z)
	return Vector3.new(origin.X + x, origin.Y + gy + (yOffset or 0), origin.Z + z)
end

local function worldToArena(h: HostState, pos: Vector3): { x: number, z: number }
	local origin = h.world.arenaOrigin
	return { x = pos.X - origin.X, z = pos.Z - origin.Z }
end

local function sendPush(h: HostState, target: Player?, payload: any)
	if target then
		h.pushRemote:FireClient(target, payload)
	else
		h.pushRemote:FireAllClients(payload)
	end
end

local function announce(h: HostState, text: string, color: { number }?)
	sendPush(h, nil, { kind = "announce", text = text, color = color or { 1, 0.78, 0.25 } })
end

local function teleportCharacter(player: Player, target: Vector3)
	local char = player.Character
	if char == nil then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		hrp.AssemblyLinearVelocity = Vector3.zero
		hrp.CFrame = CFrame.new(target)
	end
end

-- The client draws every hunter and beast itself, so the server only tunes how the body moves.
local function tuneBody(player: Player, speed: number, jump: number)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = speed
		hum.UseJumpPower = true
		hum.JumpPower = jump
	end
end

local function tuneMember(h: HostState, m: Member)
	if m.side == "hunter" then
		tuneBody(m.player, Config.Hunter.Speed, 46)
	else
		local actor = h.state and Engine.monsterById(h.state, m.actorId)
		if actor then
			tuneBody(m.player, Combat.stageStats(Config, actor.f.role, actor.f.stage).Speed, 52)
		end
	end
end

local function clearActors(h: HostState)
	for _, m in h.members do
		tuneBody(m.player, World.LodgeSpeed, 46)
	end
	table.clear(h.members)
end

local function returnPlayersToLodge(h: HostState)
	for _, player in Players:GetPlayers() do
		teleportCharacter(player, h.world.lodgeSpawn(math.random(-3, 3)))
	end
end

local function assignPlayerToMatch(h: HostState, player: Player, prefOverride: any?)
	local S = h.state
	if S == nil then
		return
	end
	local profile = h.getProfile(player)
	local side = (prefOverride and prefOverride.side) or profile.PreferredSide or "hunter"
	local role = (prefOverride and prefOverride.role) or profile.PreferredRole or "Striker"
	local species = (prefOverride and prefOverride.species) or profile.PreferredSpecies or "Thornmaw"
	if not Economy.speciesUnlocked(Config, profile, species, Store.now()) then
		species = "Thornmaw"
	end

	-- Replace an existing member slot if already assigned
	local existing = h.members[player]
	if existing then
		if existing.side == "hunter" then
			local old = Engine.hunterById(S, existing.actorId)
			if old then
				old.controlled = false
			end
		else
			local old = Engine.monsterById(S, existing.actorId)
			if old then
				old.controlled = false
			end
		end
	end

	if side == "monster" then
		local chosen = nil
		for _, m in S.monsters do
			if not m.controlled then
				chosen = m
				break
			end
		end
		if chosen == nil then
			side = "hunter"
		else
			chosen.controlled = true
			chosen.f.role = species
			local member: Member = {
				player = player,
				side = "monster",
				actorId = chosen.f.id,
				jetFuel = 100,
				lastAction = 0,
				lastFire = 0,
				marked = false,
			}
			h.members[player] = member
			teleportCharacter(player, arenaToWorld(h, chosen.pos.x, chosen.pos.z, 5))
			tuneMember(h, member)
			sendPush(h, player, {
				kind = "joinedMatch",
				side = "monster",
				actorId = chosen.f.id,
				role = species,
				chaos = S.chaos,
				bloodMoon = S.bloodMoon,
			})
			return
		end
	end

	-- Hunter slot: prefer requested role if uncontrolled
	local chosenH = nil
	for _, hunter in S.hunters do
		if not hunter.controlled and hunter.f.role == role then
			chosenH = hunter
			break
		end
	end
	if chosenH == nil then
		for _, hunter in S.hunters do
			if not hunter.controlled then
				chosenH = hunter
				break
			end
		end
	end
	local assignedH = chosenH or Engine.addHunter(S, role)
	assignedH.controlled = true
	local member: Member = {
		player = player,
		side = "hunter",
		actorId = assignedH.f.id,
		jetFuel = Config.Hunter.JetFuel,
		lastAction = 0,
		lastFire = 0,
		marked = false,
	}
	h.members[player] = member
	teleportCharacter(player, arenaToWorld(h, assignedH.pos.x, assignedH.pos.z, 4))
	tuneMember(h, member)
	sendPush(h, player, {
		kind = "joinedMatch",
		side = "hunter",
		actorId = assignedH.f.id,
		role = assignedH.f.role,
		chaos = S.chaos,
		bloodMoon = S.bloodMoon,
	})
end

function MatchHost.startMatch(h: HostState, initiator: Player?, opts: any?)
	clearActors(h)
	h.matchSeq += 1
	local now = Store.now()
	local events = WorldClock.active(Config, now, Store.getForcedEvents())
	local bloodMoon = events.BloodMoon ~= nil
	local stampede = events.Stampede ~= nil
	local isChaos = h.chaosForced or (opts and opts.mode == "chaos") or (h.matchSeq % Config.Match.ChaosEvery == 0)
	h.chaosForced = false

	local rookie = false
	local species = "Thornmaw"
	if initiator then
		local p = h.getProfile(initiator)
		rookie = p.Sessions <= Config.Match.RookieSessions
		if Economy.speciesUnlocked(Config, p, p.PreferredSpecies, now) and (opts and opts.side == "monster") then
			species = p.PreferredSpecies
		elseif h.matchSeq % 2 == 0 then
			species = "Gloomwing"
		end
	end
	local seed = (now % 100000) + h.matchSeq * 97
	local S = Engine.new({ Config = Config, Combat = Combat, BotBrain = BotBrain, Rng = Rng }, {
		seed = seed,
		mode = if isChaos then "chaos" else "standard",
		bloodMoon = bloodMoon,
		species = species,
		species2 = "Gloomwing",
		rookie = rookie,
		live = true,
		extraWildlife = if stampede then Config.Events.StampedeExtraWildlife else 0,
	})

	-- Roll rare mutation on the monster(s) for server spectacle!
	local mutRng = Rng.new(seed * 31 + 7)
	local weekly = Economy.weekly(Config, Rng, now)
	for _, m in S.monsters do
		local roll = Mutation.roll(Config, mutRng.next, 0, bloodMoon, weekly.Featured)
		if roll.mutation then
			m.f.mutation = roll.mutation
			announce(
				h,
				string.format("A %s %s stalks the arena!", roll.mutation, m.f.role),
				Mutation.color(Config, roll.mutation)
			)
		end
	end

	h.state = S
	h.phase = "active"
	h.activeHotspot = S.hotspot

	-- Place players currently in server into the hunt
	for _, player in Players:GetPlayers() do
		local override = if player == initiator then opts else nil
		assignPlayerToMatch(h, player, override)
	end

	local modeLabel = if isChaos then "2v8 CHAOS HUNT" else "4v1 HUNT"
	local moonLabel = if bloodMoon then " • BLOOD MOON" else ""
	announce(h, modeLabel .. moonLabel .. " BEGINS!", if bloodMoon then { 1, 0.35, 0.3 } else { 1, 0.8, 0.3 })
end

local function handleMatchEnd(h: HostState)
	local S = h.state
	if S == nil or h.phase ~= "active" then
		return
	end
	h.phase = "results"
	h.phaseEndsAt = os.clock() + Config.Match.ResultsSeconds
	local now = Store.now()
	local events = WorldClock.active(Config, now, Store.getForcedEvents())
	local bloodMoon = events.BloodMoon ~= nil
	local weekly = Economy.weekly(Config, Rng, now)
	local humanCount = 0
	for _ in h.members do
		humanCount += 1
	end

	for player, m in h.members do
		local profile = h.getProfile(player)
		local actor = if m.side == "monster" then Engine.monsterById(S, m.actorId) else Engine.hunterById(S, m.actorId)
		local won = (m.side == "hunter" and S.winner == "hunters") or (m.side == "monster" and S.winner == "monster")
		local rookie = profile.Sessions <= Config.Match.RookieSessions
		local stats = {
			side = m.side,
			won = won,
			damage = if actor then actor.f.damageDealt else 0,
			revives = if actor then actor.f.revives else 0,
			kills = if actor then actor.f.kills else 0,
			stage = S.stageReached,
			downs = if actor then actor.f.downs else 0,
			firstBlood = S.firstBloodBy == m.actorId,
			marked = m.marked or (actor ~= nil and actor.f.damageDealt > 0),
			humans = math.max(1, humanCount),
			friends = 0,
			rookie = rookie,
		}
		local reward = Economy.matchReward(Config, stats)
		profile.Bones += reward.bones
		profile.Matches += 1
		if won then
			profile.Wins += 1
		end
		local unlocks = Economy.grantXp(Config, Catalog, profile, reward.xp)

		-- Trophy drop + rare mutation roll with pity timer
		local roll = Mutation.roll(Config, function()
			return math.random()
		end, profile.Pity, bloodMoon, weekly.Featured)
		profile.Pity = roll.pity
		local sp = if S.monsters[1] then S.monsters[1].f.role else "Thornmaw"
		local kind = if won then (if m.side == "monster" then "Tag" else "Pelt") else "Tooth"
		local trophy = Economy.addTrophy(profile, kind, sp, roll.mutation, now)
		if roll.mutation then
			announce(
				h,
				string.format("%s earned a %s %s trophy!", player.DisplayName, roll.mutation, sp),
				Mutation.color(Config, roll.mutation)
			)
		end

		-- Weekly contract progress
		Economy.weeklyProgress(Config, Rng, profile, now, "Matches", 1)
		if won then
			Economy.weeklyProgress(Config, Rng, profile, now, "Wins", 1)
		end
		if stats.kills > 0 then
			Economy.weeklyProgress(Config, Rng, profile, now, "Wildlife", stats.kills)
		end
		if stats.revives > 0 then
			Economy.weeklyProgress(Config, Rng, profile, now, "Revives", stats.revives)
		end
		if m.side == "monster" and S.stageReached > 1 then
			Economy.weeklyProgress(Config, Rng, profile, now, "Evolve", S.stageReached - 1)
		end

		Store.save(player, profile)
		h.onProfileChanged(player)

		local nextLabel, nextProgress = Economy.nextUnlock(Config, Catalog, profile)
		sendPush(h, player, {
			kind = "results",
			winner = S.winner,
			reason = S.reason,
			won = won,
			side = m.side,
			duration = math.floor(S.now),
			stageReached = S.stageReached,
			xp = reward.xp,
			bones = reward.bones,
			lines = reward.lines,
			trophy = trophy,
			unlocks = unlocks,
			nextLabel = nextLabel,
			nextProgress = nextProgress,
			secondsLeft = Config.Match.ResultsSeconds,
		})
	end
end

local function processEngineOut(h: HostState, out: { any })
	local S = h.state
	if S == nil then
		return
	end
	for _, ev in out do
		if ev.kind == "evolved" and ev.id then
			for _, m in h.members do
				if m.actorId == ev.id then
					tuneMember(h, m)
				end
			end
		elseif ev.kind == "crystal" and ev.by then
			for p, m in h.members do
				if m.actorId == ev.by then
					Economy.weeklyProgress(Config, Rng, h.getProfile(p), Store.now(), "Crystals", 1)
				end
			end
		elseif ev.kind == "hotspot" and ev.value then
			h.activeHotspot = ev.value
		end
		sendPush(h, nil, { kind = "fx", ev = ev })
	end
	table.clear(out)
end

local function buildSnapshot(h: HostState): any
	local S = h.state
	if S == nil then
		return nil
	end
	local owners: { [string]: Player } = {}
	for player, m in h.members do
		owners[m.actorId] = player
	end
	local hunters = {}
	for _, hunter in S.hunters do
		local owner = owners[hunter.f.id]
		local worn = if owner then h.getProfile(owner).Equipped else nil
		table.insert(hunters, {
			user = if owner then owner.UserId else nil,
			paint = worn and worn.HunterPaint,
			trail = worn and worn.JetTrail,
			target = hunter.input.target,
			id = hunter.f.id,
			role = hunter.f.role,
			x = math.floor(hunter.pos.x * 10) / 10,
			z = math.floor(hunter.pos.z * 10) / 10,
			hp = math.floor(hunter.f.hp),
			maxHp = math.floor(hunter.f.maxHp),
			state = hunter.f.state,
			shield = S.now < hunter.f.reduceUntil,
			firing = hunter.firing,
			dealt = math.floor(hunter.f.damageDealt),
		})
	end
	local monsters = {}
	for _, m in S.monsters do
		local crystalsLive = 0
		for _, chp in m.f.crystals do
			if chp > 0 then
				crystalsLive += 1
			end
		end
		local info = S.intel[m.f.id]
		local owner = owners[m.f.id]
		local worn = if owner then h.getProfile(owner).Equipped else nil
		table.insert(monsters, {
			user = if owner then owner.UserId else nil,
			skin = worn and worn[m.f.role .. "Skin"],
			clawing = m.clawing ~= nil,
			eating = m.eatingUntil > 0,
			slowed = S.now < m.f.slowUntil,
			id = m.f.id,
			species = m.f.role,
			mutation = m.f.mutation,
			stage = m.f.stage,
			evo = math.floor(m.f.evo),
			evoNeed = Combat.evoNeeded(Config, m.f),
			canEvolve = Combat.canEvolve(Config, m.f),
			evolving = m.f.evolvingUntil > 0,
			staggered = S.now < m.f.staggerUntil,
			trapped = S.now < m.f.trappedUntil,
			stealth = S.now < m.f.stealthUntil,
			burrowed = S.now < m.burrowUntil,
			x = math.floor(m.pos.x * 10) / 10,
			z = math.floor(m.pos.z * 10) / 10,
			hp = math.floor(m.f.hp),
			maxHp = math.floor(m.f.maxHp),
			armor = math.floor(m.f.armor),
			maxArmor = math.floor(m.f.maxArmor),
			crystals = crystalsLive,
			intelX = if info then math.floor(info.pos.x) else nil,
			intelZ = if info then math.floor(info.pos.z) else nil,
			seenAgo = if info then math.floor(S.now - info.seenAt) else 999,
		})
	end
	-- Prey: id, x, z and a flag (1 alive, 2 carcass) packed flat to keep the packet small.
	local wild = {}
	for _, w in S.wild do
		if w.alive or w.carcassUntil > S.now then
			table.insert(wild, w.id)
			table.insert(wild, w.kind)
			table.insert(wild, math.floor(w.pos.x * 10) / 10)
			table.insert(wild, math.floor(w.pos.z * 10) / 10)
			table.insert(wild, if w.alive then 1 else 2)
		end
	end
	local memberCds: { [string]: any } = {}
	for player, m in h.members do
		local cds = {}
		local actor = if m.side == "monster" then Engine.monsterById(S, m.actorId) else Engine.hunterById(S, m.actorId)
		if actor then
			for name, readyAt in actor.cds do
				cds[name] = math.max(0, math.floor((readyAt - S.now) * 10) / 10)
			end
		end
		memberCds[tostring(player.UserId)] = {
			side = m.side,
			actorId = m.actorId,
			fuel = math.floor(m.jetFuel),
			cds = cds,
		}
	end
	return {
		phase = h.phase,
		now = math.floor(S.now),
		timeCap = Config.Match.TimeCap,
		hotspot = S.hotspot,
		hotspotPos = Config.Arena.Hotspots[S.hotspot],
		beaconHp = math.floor(S.beaconHp),
		beaconMax = Config.Beacon.Hp,
		chaos = S.chaos,
		bloodMoon = S.bloodMoon,
		hunters = hunters,
		monsters = monsters,
		wild = wild,
		members = memberCds,
	}
end

function MatchHost.init(
	world: any,
	pushRemote: RemoteEvent,
	snapshotRemote: RemoteEvent,
	getProfile: (Player) -> any,
	onProfileChanged: (Player) -> ()
): HostState
	local h: HostState = {
		world = world,
		pushRemote = pushRemote,
		snapshotRemote = snapshotRemote,
		getProfile = getProfile,
		onProfileChanged = onProfileChanged,
		state = nil,
		phase = "lodge",
		phaseEndsAt = 0,
		matchSeq = 0,
		chaosForced = false,
		members = {},
		stepAccum = 0,
		snapAccum = 0,
		activeHotspot = 1,
	}
	host = h
	return h
end

function MatchHost.isPlayerInMatch(player: Player): boolean
	return host ~= nil and host.phase == "active" and host.members[player] ~= nil
end

function MatchHost.leaveMatch(player: Player)
	local h = host
	if h == nil then
		return
	end
	local m = h.members[player]
	if m then
		if h.state then
			if m.side == "hunter" then
				local actor = Engine.hunterById(h.state, m.actorId)
				if actor then
					actor.controlled = false
				end
			else
				local actor = Engine.monsterById(h.state, m.actorId)
				if actor then
					actor.controlled = false
				end
			end
		end
		h.members[player] = nil
	end
	tuneBody(player, World.LodgeSpeed, 46)
	teleportCharacter(player, h.world.lodgeSpawn(math.random(-3, 3)))
	sendPush(h, player, { kind = "returnedToLodge" })
end

function MatchHost.deploy(player: Player, opts: any?)
	local h = host
	if h == nil then
		return
	end
	if h.phase == "active" and h.state ~= nil then
		assignPlayerToMatch(h, player, opts)
	else
		MatchHost.startMatch(h, player, opts)
	end
end

function MatchHost.handleInput(player: Player, msg: any)
	local h = host
	if h == nil then
		return
	end
	local now = os.clock()

	-- Lodge practice dummy target hit (guaranteed action within seconds of spawning!)
	if msg.action == "fire" and not MatchHost.isPlayerInMatch(player) then
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local dist = (hrp.Position - h.world.dummyPart.Position).Magnitude
			if dist <= 75 then
				sendPush(h, player, { kind = "dummyHit", damage = 18 })
			end
		end
		return
	end

	local m = h.members[player]
	local S = h.state
	if h.phase ~= "active" or m == nil or S == nil then
		return
	end
	if now - m.lastAction < 0.04 then
		return
	end
	m.lastAction = now

	if m.side == "hunter" then
		local hunter = Engine.hunterById(S, m.actorId)
		if hunter == nil then
			return
		end
		if msg.action == "fire" then
			if msg.target ~= nil and type(msg.target) == "string" then
				hunter.input.target = msg.target
				hunter.input.aimCrystal = msg.aimCrystal == true
				m.marked = true
			else
				hunter.input.target = nil
				hunter.input.aimCrystal = false
			end
		elseif msg.action == "stopFire" then
			hunter.input.target = nil
			hunter.input.aimCrystal = false
		elseif msg.action == "ability" and type(msg.name) == "string" then
			local roleCfg = (Config.Roles :: any)[hunter.f.role]
			if roleCfg and roleCfg.Abilities[msg.name] then
				hunter.input.ability = msg.name
				if msg.at and type(msg.at) == "table" then
					local ax = tonumber(msg.at.x) or hunter.pos.x
					local az = tonumber(msg.at.z) or hunter.pos.z
					hunter.input.abilityAt = {
						x = math.clamp(ax, -S.bounds, S.bounds),
						z = math.clamp(az, -S.bounds, S.bounds),
					}
				elseif msg.name == "Dome" then
					hunter.input.abilityAt = { x = hunter.pos.x, z = hunter.pos.z }
				end
				if type(msg.target) == "string" then
					hunter.input.abilityTarget = msg.target
				end
			end
		elseif msg.action == "jet" then
			if m.jetFuel >= Config.Hunter.JetCost then
				m.jetFuel -= Config.Hunter.JetCost
				sendPush(h, player, { kind = "jetApproved", power = Config.Hunter.JetPower })
			end
		end
	else
		local monster = Engine.monsterById(S, m.actorId)
		if monster == nil then
			return
		end
		if msg.action == "attack" then
			monster.input.attack = true
		elseif msg.action == "stopAttack" then
			monster.input.attack = false
		elseif msg.action == "eat" then
			monster.input.eat = true
		elseif msg.action == "evolve" then
			monster.input.evolve = true
		elseif msg.action == "stealth" then
			monster.input.stealth = true
		elseif msg.action == "ability" and type(msg.name) == "string" then
			monster.input.ability = msg.name
			if msg.at and type(msg.at) == "table" then
				monster.input.abilityAt = {
					x = math.clamp(tonumber(msg.at.x) or monster.pos.x, -S.bounds, S.bounds),
					z = math.clamp(tonumber(msg.at.z) or monster.pos.z, -S.bounds, S.bounds),
				}
			end
		end
	end
end

-- Studio Tester Panel helpers
function MatchHost.spawnBotHunter(): string
	local h = host
	if h == nil or h.state == nil then
		return "Start a hunt first to add bots"
	end
	local role = Config.RoleOrder[(#h.state.hunters % 4) + 1]
	Engine.addHunter(h.state, role)
	return "Spawned " .. role .. " bot (" .. #h.state.hunters .. " hunters)"
end

function MatchHost.removeBotHunter(): string
	local h = host
	if h == nil or h.state == nil then
		return "No active hunt"
	end
	for i = #h.state.hunters, 1, -1 do
		local hunter = h.state.hunters[i]
		if not hunter.controlled then
			local id = hunter.f.id
			if Engine.removeHunter(h.state, id) then
				return "Removed bot " .. id
			end
		end
	end
	return "No bot hunters left"
end

function MatchHost.forceChaosNext()
	if host then
		host.chaosForced = true
	end
end

function MatchHost.triggerStampede()
	if host and host.state and host.phase == "active" then
		Engine.addWildlife(host.state, Config.Events.StampedeExtraWildlife)
		announce(host, "STAMPEDE! Extra wildlife entered the arena!", { 0.45, 0.95, 0.5 })
	end
end

function MatchHost.setMonsterStage(stage: number): string
	local h = host
	if h == nil or h.state == nil or h.phase ~= "active" then
		return "Start a hunt first"
	end
	local m = h.state.monsters[1]
	if m == nil then
		return "No monster"
	end
	while m.f.stage < stage do
		Combat.finishEvolve(Config, m.f, nil)
	end
	h.state.stageReached = math.max(h.state.stageReached, m.f.stage)
	for _, mem in h.members do
		if mem.actorId == m.f.id then
			tuneMember(h, mem)
		end
	end
	announce(h, string.format("Tester jumped %s to Stage %d", m.f.role, m.f.stage), { 1, 0.75, 0.25 })
	return "Monster now Stage " .. m.f.stage
end

function MatchHost.readyMonsterEvolve(): string
	local h = host
	if h == nil or h.state == nil or h.phase ~= "active" then
		return "Start a hunt first"
	end
	local m = h.state.monsters[1]
	if m == nil then
		return "No monster"
	end
	m.f.evo = Combat.evoNeeded(Config, m.f)
	return "Monster evo ready!"
end

function MatchHost.removePlayer(player: Player)
	local h = host
	if h then
		MatchHost.leaveMatch(player)
	end
end

function MatchHost.step(dt: number)
	local h = host
	if h == nil then
		return
	end
	local now = Store.now()
	local activeEvents = WorldClock.active(Config, now, Store.getForcedEvents())

	if h.phase == "results" then
		if os.clock() >= h.phaseEndsAt then
			clearActors(h)
			h.state = nil
			h.phase = "lodge"
			returnPlayersToLodge(h)
			sendPush(h, nil, { kind = "returnedToLodge" })
		end
		return
	end

	local S = h.state
	if h.phase ~= "active" or S == nil then
		return
	end

	S.bloodMoon = activeEvents.BloodMoon ~= nil

	-- Sync controlled player positions from Roblox characters into Engine
	for player, m in h.members do
		if m.side == "hunter" then
			m.jetFuel = math.min(Config.Hunter.JetFuel, m.jetFuel + Config.Hunter.JetRegen * dt)
		end
		local char = player.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp and hrp:IsA("BasePart") then
			local localPos = worldToArena(h, hrp.Position)
			local actor = if m.side == "monster"
				then Engine.monsterById(S, m.actorId)
				else Engine.hunterById(S, m.actorId)
			if actor then
				actor.pos.x = math.clamp(localPos.x, -S.bounds, S.bounds)
				actor.pos.z = math.clamp(localPos.z, -S.bounds, S.bounds)
			end
		end
	end

	h.stepAccum += dt
	if h.stepAccum >= 0.1 then
		local stepDt = math.min(h.stepAccum, 0.25)
		h.stepAccum = 0
		local done = Engine.step(S, stepDt)
		processEngineOut(h, S.out)
		-- Harpoons, knock-downs and buffs change how fast a player may run right now.
		for player, m in h.members do
			local actor = if m.side == "monster"
				then Engine.monsterById(S, m.actorId)
				else Engine.hunterById(S, m.actorId)
			if actor then
				local held = S.now < actor.f.staggerUntil or actor.f.evolvingUntil > 0
				tuneBody(player, if held then 0 else Combat.speed(Config, actor.f, S.now), 46)
			end
		end

		if done then
			handleMatchEnd(h)
			return
		end
	end

	h.snapAccum += dt
	if h.snapAccum >= 0.12 then
		h.snapAccum = 0
		local snap = buildSnapshot(h)
		if snap then
			h.snapshotRemote:FireAllClients(snap)
		end
	end
end

return MatchHost
