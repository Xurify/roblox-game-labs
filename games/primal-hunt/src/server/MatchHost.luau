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
	rig: Model?,
}

type HostState = {
	world: any,
	pushRemote: RemoteEvent,
	snapshotRemote: UnreliableRemoteEvent,
	getProfile: (Player) -> any,
	onProfileChanged: (Player) -> (),
	state: any?, -- Engine.State
	phase: string, -- "lodge" | "active" | "results"
	phaseEndsAt: number,
	matchSeq: number,
	chaosForced: boolean,
	members: { [Player]: Member },
	rigs: { [string]: Model },
	lastFootprintAt: { [string]: number },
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

local function setCharacterVisible(player: Player, visible: boolean)
	local char = player.Character
	if char == nil then
		return
	end
	for _, desc in char:GetDescendants() do
		if (desc:IsA("BasePart") and desc.Name ~= "HumanoidRootPart") or desc:IsA("Decal") then
			(desc :: any).Transparency = if visible then 0 else 1
		end
	end
end

local function applyHunterVisuals(player: Player, role: string, profile: any)
	local char = player.Character
	if char == nil then
		return
	end
	setCharacterVisible(player, true)
	local roleCfg = (Config.Roles :: any)[role] or Config.Roles.Striker
	local color = World.toColor3(roleCfg.Color)
	local paintId = profile and profile.Equipped and profile.Equipped.HunterPaint
	if paintId and Catalog.ById[paintId] then
		color = World.toColor3(Catalog.ById[paintId].Color)
	end
	local oldPack = char:FindFirstChild("PH_Jetpack")
	if oldPack then
		oldPack:Destroy()
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		local pack = Instance.new("Part")
		pack.Name = "PH_Jetpack"
		pack.Size = Vector3.new(1.5, 1.8, 0.8)
		pack.Color = color
		pack.Material = Enum.Material.Metal
		pack.CanCollide = false
		pack.Massless = true
		pack.CFrame = hrp.CFrame * CFrame.new(0, 0.2, 0.9)
		pack.Parent = char
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hrp
		weld.Part1 = pack
		weld.Parent = pack
	end
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = Config.Hunter.Speed
		hum.UseJumpPower = true
		hum.JumpPower = 52
	end
end

local function attachMonsterRig(h: HostState, m: Member, species: string, stage: number, mutation: string?)
	if m.rig then
		m.rig:Destroy()
		m.rig = nil
	end
	local char = m.player.Character
	if char == nil then
		return
	end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if hrp == nil or not hrp:IsA("BasePart") then
		return
	end
	setCharacterVisible(m.player, false)
	local rig = World.buildMonsterRig(Config, Mutation, species, stage, mutation)
	rig.Name = "PlayerMonsterRig"
	for _, desc in rig:GetDescendants() do
		if desc:IsA("BasePart") then
			desc.Anchored = false
			desc.Massless = true
			desc.CanCollide = false
		end
	end
	rig.Parent = char
	local rigRoot = rig.PrimaryPart
	if rigRoot then
		rig:PivotTo(hrp.CFrame)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = hrp
		weld.Part1 = rigRoot
		weld.Parent = rigRoot
	end
	m.rig = rig
	local hum = char:FindFirstChildOfClass("Humanoid")
	if hum then
		local sStats = Combat.stageStats(Config, species, stage)
		hum.WalkSpeed = sStats.Speed
		hum.UseJumpPower = true
		hum.JumpPower = 62
	end
	local _ = h
end

local function clearActors(h: HostState)
	for _, rig in h.rigs do
		rig:Destroy()
	end
	table.clear(h.rigs)
	for _, m in h.members do
		if m.rig then
			m.rig:Destroy()
			m.rig = nil
		end
		setCharacterVisible(m.player, true)
		local char = m.player.Character
		if char then
			local pack = char:FindFirstChild("PH_Jetpack")
			if pack then
				pack:Destroy()
			end
			local hum = char:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = 16
			end
		end
	end
	table.clear(h.members)
	table.clear(h.lastFootprintAt)
end

local function returnPlayersToLodge(_h: HostState)
	for _, player in Players:GetPlayers() do
		teleportCharacter(player, Vector3.new(math.random(-6, 6), 3.5, 30))
	end
end

local function updateCrystalVisuals(rig: Model?, fighter: any)
	if rig == nil then
		return
	end
	for i = 1, Config.Weakpoints.Count do
		local part = rig:FindFirstChild("Crystal" .. i)
		if part and part:IsA("BasePart") then
			local hp = fighter.crystals[i] or 0
			part.Transparency = if hp > 0 then 0 else 1
		end
	end
end

local function buildActorRig(h: HostState, kind: string, actor: any): Model
	if kind == "hunter" then
		local roleCfg = (Config.Roles :: any)[actor.f.role] or Config.Roles.Striker
		local rig = World.buildHunterRig(actor.f.id, World.toColor3(roleCfg.Color), actor.f.role .. " Bot")
		rig.Parent = h.world.actors
		return rig
	elseif kind == "monster" then
		local rig = World.buildMonsterRig(Config, Mutation, actor.f.role, actor.f.stage, actor.f.mutation)
		rig.Name = actor.f.id
		rig.Parent = h.world.actors
		return rig
	end
	local rig = World.buildWildRig(actor.kind)
	rig.Name = actor.id
	rig.Parent = h.world.actors
	return rig
end

local function syncMonsterRig(h: HostState, monster: any)
	local controlledMember: Member? = nil
	for _, m in h.members do
		if m.actorId == monster.f.id then
			controlledMember = m
			break
		end
	end
	if controlledMember then
		attachMonsterRig(h, controlledMember, monster.f.role, monster.f.stage, monster.f.mutation)
	else
		local old = h.rigs[monster.f.id]
		if old then
			old:Destroy()
		end
		h.rigs[monster.f.id] = buildActorRig(h, "monster", monster)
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
		if existing.rig then
			existing.rig:Destroy()
		end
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
				rig = nil,
			}
			h.members[player] = member
			local botRig = h.rigs[chosen.f.id]
			if botRig then
				botRig:Destroy()
				h.rigs[chosen.f.id] = nil
			end
			teleportCharacter(player, arenaToWorld(h, chosen.pos.x, chosen.pos.z, 5))
			attachMonsterRig(h, member, species, chosen.f.stage, chosen.f.mutation)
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
	local botRig = h.rigs[assignedH.f.id]
	if botRig then
		botRig:Destroy()
		h.rigs[assignedH.f.id] = nil
	end
	h.members[player] = {
		player = player,
		side = "hunter",
		actorId = assignedH.f.id,
		jetFuel = Config.Hunter.JetFuel,
		lastAction = 0,
		lastFire = 0,
		marked = false,
		rig = nil,
	}
	teleportCharacter(player, arenaToWorld(h, assignedH.pos.x, assignedH.pos.z, 4))
	applyHunterVisuals(player, assignedH.f.role, profile)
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
	World.setActiveHotspot(h.world, S.hotspot)
	World.updateBeacon(h.world, S.beaconHp / Config.Beacon.Hp)

	-- Place players currently in server into the hunt
	for _, player in Players:GetPlayers() do
		local override = if player == initiator then opts else nil
		assignPlayerToMatch(h, player, override)
	end

	-- Build bot & wildlife rigs
	for _, hunter in S.hunters do
		if not hunter.controlled then
			h.rigs[hunter.f.id] = buildActorRig(h, "hunter", hunter)
		end
	end
	for _, m in S.monsters do
		if not m.controlled then
			h.rigs[m.f.id] = buildActorRig(h, "monster", m)
		end
	end
	for _, w in S.wild do
		h.rigs[w.id] = buildActorRig(h, "wild", w)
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
		local worldPos = if ev.pos then arenaToWorld(h, ev.pos.x, ev.pos.z, 1) else nil
		if ev.kind == "dome" and worldPos then
			World.spawnDome(h.world.fx, worldPos, ev.value or 40, Config.Roles.Snarer.Abilities.Dome.Duration)
			announce(h, "DOME DEPLOYED!", { 1, 0.65, 0.2 })
		elseif ev.kind == "orbitalCall" and worldPos then
			World.spawnOrbital(h.world.fx, worldPos, Config.Roles.Warden.Abilities.Orbital.Radius, ev.value or 3)
			announce(h, "ORBITAL STRIKE INCOMING!", { 1, 0.35, 0.3 })
		elseif ev.kind == "orbitalHit" and worldPos then
			World.spawnRingBurst(h.world.fx, worldPos, Color3.fromRGB(255, 195, 80), ev.value or 22, 0.65)
		elseif ev.kind == "heal" and worldPos then
			World.spawnRingBurst(h.world.fx, worldPos, Color3.fromRGB(85, 255, 130), ev.value or 30, 0.55)
		elseif ev.kind == "pounce" and worldPos then
			World.spawnRingBurst(h.world.fx, worldPos, Color3.fromRGB(255, 130, 60), 12, 0.45)
		elseif ev.kind == "breath" and worldPos then
			World.spawnRingBurst(h.world.fx, worldPos, Color3.fromRGB(255, 90, 35), ev.value or 24, 0.5)
		elseif ev.kind == "flock" and worldPos then
			World.spawnFlockBurst(h.world.fx, worldPos)
		elseif ev.kind == "trail" and worldPos then
			World.spawnFootprint(h.world.fx, worldPos, Color3.fromRGB(255, 165, 65), Config.Tracking.FootprintLife)
		elseif ev.kind == "evolved" and ev.id then
			local monster = Engine.monsterById(S, ev.id)
			if monster then
				syncMonsterRig(h, monster)
				announce(h, string.format("%s EVOLVED TO STAGE %d!", monster.f.role, monster.f.stage), { 1, 0.4, 0.25 })
			end
		elseif ev.kind == "crystal" and worldPos then
			World.spawnRingBurst(h.world.fx, worldPos, Color3.fromRGB(100, 255, 245), 18, 0.6)
			announce(h, "WEAK-POINT CRYSTAL SHATTERED!", { 0.4, 1, 0.95 })
			if ev.by then
				for p, m in h.members do
					if m.actorId == ev.by then
						Economy.weeklyProgress(Config, Rng, h.getProfile(p), Store.now(), "Crystals", 1)
					end
				end
			end
		elseif ev.kind == "firstBlood" then
			announce(h, "FIRST BLOOD!", { 1, 0.35, 0.35 })
		elseif ev.kind == "hotspot" and ev.value then
			h.activeHotspot = ev.value
			World.setActiveHotspot(h.world, ev.value)
		elseif ev.kind == "wildSpawn" and ev.id then
			local w = Engine.wildById(S, ev.id)
			if w and not h.rigs[w.id] then
				h.rigs[w.id] = buildActorRig(h, "wild", w)
			end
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
	local hunters = {}
	for _, hunter in S.hunters do
		table.insert(hunters, {
			id = hunter.f.id,
			role = hunter.f.role,
			x = math.floor(hunter.pos.x * 10) / 10,
			z = math.floor(hunter.pos.z * 10) / 10,
			hp = math.floor(hunter.f.hp),
			maxHp = math.floor(hunter.f.maxHp),
			state = hunter.f.state,
			shield = S.now < hunter.f.reduceUntil,
			firing = hunter.firing,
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
		table.insert(monsters, {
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
		members = memberCds,
	}
end

function MatchHost.init(
	world: any,
	pushRemote: RemoteEvent,
	snapshotRemote: UnreliableRemoteEvent,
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
		rigs = {},
		lastFootprintAt = {},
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
					h.rigs[actor.f.id] = buildActorRig(h, "hunter", actor)
				end
			else
				local actor = Engine.monsterById(h.state, m.actorId)
				if actor then
					actor.controlled = false
					h.rigs[actor.f.id] = buildActorRig(h, "monster", actor)
				end
			end
		end
		if m.rig then
			m.rig:Destroy()
		end
		h.members[player] = nil
	end
	setCharacterVisible(player, true)
	teleportCharacter(player, Vector3.new(math.random(-6, 6), 3.5, 30))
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
				World.spawnRingBurst(h.world.fx, h.world.dummyPart.Position, Color3.fromRGB(255, 190, 80), 4, 0.25)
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
	local hunter = Engine.addHunter(h.state, role)
	h.rigs[hunter.f.id] = buildActorRig(h, "hunter", hunter)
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
				local rig = h.rigs[id]
				if rig then
					rig:Destroy()
					h.rigs[id] = nil
				end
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
	syncMonsterRig(h, m)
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
	World.setBloodMoon(h.world, activeEvents.BloodMoon ~= nil)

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
		World.updateBeacon(h.world, S.beaconHp / Config.Beacon.Hp)

		-- Update 3D rigs for bots and wildlife
		for _, hunter in S.hunters do
			if not hunter.controlled then
				local rig = h.rigs[hunter.f.id]
				if rig and rig.PrimaryPart then
					rig:PivotTo(CFrame.new(arenaToWorld(h, hunter.pos.x, hunter.pos.z, 2.8)))
				end
			end
		end
		for _, m in S.monsters do
			local rig = if m.controlled then nil else h.rigs[m.f.id]
			if rig and rig.PrimaryPart then
				rig:PivotTo(
					CFrame.new(
						arenaToWorld(h, m.pos.x, m.pos.z, 2.2 * Combat.stageStats(Config, m.f.role, m.f.stage).Scale)
					)
				)
				updateCrystalVisuals(rig, m.f)
			end
			for _, mem in h.members do
				if mem.actorId == m.f.id then
					updateCrystalVisuals(mem.rig, m.f)
				end
			end
			-- Glowing footprints trail
			local lastFp = h.lastFootprintAt[m.f.id] or 0
			if S.now - lastFp >= 0.7 and not Engine.hidden(S, m) then
				h.lastFootprintAt[m.f.id] = S.now
				local fpColor = if m.f.mutation
					then World.toColor3(Mutation.color(Config, m.f.mutation))
					else Color3.fromRGB(255, 165, 65)
				World.spawnFootprint(
					h.world.fx,
					arenaToWorld(h, m.pos.x, m.pos.z, 0.1),
					fpColor,
					Config.Tracking.FootprintLife
				)
			end
		end
		for _, w in S.wild do
			local rig = h.rigs[w.id]
			if rig and rig.PrimaryPart then
				if w.alive then
					rig:PivotTo(CFrame.new(arenaToWorld(h, w.pos.x, w.pos.z, 1.4)))
					for _, part in rig:GetDescendants() do
						if part:IsA("BasePart") then
							part.Transparency = 0
						end
					end
				elseif w.carcassUntil > 0 then
					rig:PivotTo(CFrame.new(arenaToWorld(h, w.pos.x, w.pos.z, 0.6)) * CFrame.Angles(0, 0, math.pi / 2))
					for _, part in rig:GetDescendants() do
						if part:IsA("BasePart") then
							part.Transparency = 0.25
						end
					end
				else
					for _, part in rig:GetDescendants() do
						if part:IsA("BasePart") then
							part.Transparency = 1
						end
					end
				end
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
