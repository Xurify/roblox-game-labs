--!strict
-- Authoritative server simulation for Doppel Agents:
-- owns the heist state machine, NPC crowd, rival spy bots, turrets, gadgets,
-- suspicion, economy/meta actions, trading (including a solo Bot Fence) and Tester Panel.

local CollectionService = game:GetService("CollectionService")
local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local StarterPlayer = game:GetService("StarterPlayer")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Remotes = require(Shared.Remotes)
local Rig = require(Shared.Rig)

local Crowd = require(Shared.Sim.Crowd)
local Dossier = require(Shared.Sim.Dossier)
local Economy = require(Shared.Sim.Economy)
local Events = require(Shared.Sim.Events)
local Heist = require(Shared.Sim.Heist)
local Looks = require(Shared.Sim.Looks)
local Maps = require(Shared.Sim.Maps)
local Photo = require(Shared.Sim.Photo)
local Progression = require(Shared.Sim.Progression)
local Rng = require(Shared.Sim.Rng)
local SpyBrain = require(Shared.Sim.SpyBrain)
local Suspicion = require(Shared.Sim.Suspicion)
local Turret = require(Shared.Sim.Turret)
local Trade = require(Shared.Sim.Trade)

local Arrival = require(script.Parent.Arrival)
local Store = require(script.Parent.Store)
local WorldBuilder = require(script.Parent.WorldBuilder)

local economyCatalog: { Economy.CatalogItem } = {}
for _, item in Looks.Catalog do
	table.insert(economyCatalog, { id = item.id, name = item.name, tier = item.tier, price = item.price })
end

type MapHandles = WorldBuilder.MapHandles
type Look = Looks.Look
type Role = Looks.Role

type NpcEntity = {
	agent: Crowd.Agent,
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	look: Look,
	lastSerial: number,
	chasing: boolean?,
}

type SpyEntity = {
	id: string,
	name: string,
	player: Player?,
	bot: boolean,
	model: Model?,
	humanoid: Humanoid?,
	root: BasePart?,
	agent: Crowd.Agent?,
	look: Look,
	mutationId: string?,
	arrived: boolean?, -- still in the outfit they came in
	disguised: boolean,
	suspicion: Suspicion.State,
	health: number,
	sprinting: boolean,
	autopilot: boolean,
	autopilotAgent: Crowd.Agent?,
	lastSerial: number,
	cooldowns: { [string]: number },
	aggro: number,
	thinkTimer: number,
	lastActionTime: number,
	lastLoudTime: number,
	agentId: string,
	lastPosition: Vector3?,
	lastMoveTime: number,
	droppedNotice: number,
	night: { looks: number, pages: number, vanishes: number }, -- what this spy did tonight
	chase: any?, -- a guard on this spy's tail (Director)
	chaseReadyAt: number?,
	changed: boolean?, -- copied a look since the last chase tick
	lessonAt: number?, -- first heist: when the slow guard shows up
	desk: number?, -- the desk on this spy's orders
	lastDesk: number?, -- the one searched before it
	caughtUntil: number?, -- he moved in the photograph: hands up, and anybody can take his mask
	maskBy: string?, -- who is taking it, while the takedown goes through
	safeUntil: number?, -- nobody can hurt a spy who has just come back
	lastShot: number?, -- the last loud shot, which turns the turrets
	watch: Dossier.Night?, -- who stood beside them, and how long they fooled a rival (humans only)
	downedBy: string?, -- the last rival to knock them out tonight
	ready: boolean?, -- pressed the button on the morning paper
	cachedZone: Maps.Zone?,
	cachedWatchers: number?,
	senseAt: number?,
}

type DecoyEntity = {
	ownerId: string,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	expiresAt: number,
}

type TripwireEntity = {
	ownerId: string,
	part: Part,
	position: Vector3,
	expiresAt: number,
}

local Director = require(script.Parent.Director)

local GameService = {}

local worldRoot: Folder
local mapStorage: Folder
local crowdFolder: Folder
local fxFolder: Folder
local mapHandlesById: { [string]: MapHandles } = {}
local navById: { [string]: Maps.Nav } = {}
local safehouseSpawn = Vector3.new(0, 2, -234)

local activeMapId = "glasshouse"
local activeHandles: MapHandles
local activeNav: Maps.Nav
local activeCrowd: Crowd.Crowd
local activeHeist: Heist.Heist
local intermissionLeft = 0
local inIntermission = false
local bonusVaultCracked = false
local forcedGalaUntil: number? = nil
local packageDropPosition: Vector3? = nil
local packageDropPart: Part? = nil
local roundIndex = 0
local lastCarrierPing = 0
local photo = Photo.new(Config.Photo)

local random = Rng.new(math.floor(os.clock() * 1000) + os.time())
local function rand(): number
	return random:float()
end

local npcs: { NpcEntity } = {}
local spies: { [string]: SpyEntity } = {}
local decoys: { DecoyEntity } = {}
local tripwires: { TripwireEntity } = {}
local activeTrades: { [number]: Trade.Session } = {}
local rateLimits: { [number]: { [string]: number } } = {}
local fenceWardrobe: Trade.Wardrobe = {
	outfits = {
		{ uid = "f1", base = "slate", mutation = "velvet" },
		{ uid = "f2", base = "plum", mutation = "gilded" },
		{ uid = "f3", base = "aurora", mutation = nil },
		{ uid = "f4", base = "frost", mutation = "static" },
	},
	equipped = "f1",
	nextUid = 5,
}
local FENCE_USER_ID = -1

-- Remotes
local remoteAction: RemoteEvent
local remoteSprint: RemoteEvent
local remoteAutopilot: RemoteEvent
local remoteGadget: RemoteEvent
local remoteFireLoud: RemoteEvent
local remoteMeta: RemoteEvent
local remoteTrade: RemoteEvent
local remoteTester: RemoteEvent
local remoteState: RemoteEvent
local remoteEvent: RemoteEvent
local remoteProfile: RemoteEvent
local remoteTradeState: RemoteEvent
local remotePing: RemoteEvent
local remoteResults: RemoteEvent

local guestList: { string } = {} -- tonight's rivals, in the order they arrive
local heistAt = 0
local watchTimer = 0
local filesRead: { [number]: boolean } = {} -- who has been told their rival is here tonight
local telegrams: { [number]: { id: number, name: string, you: number, them: number } } = {}
local telegramId = 0

local function spyIdForPlayer(player: Player): string
	return "p_" .. tostring(player.UserId)
end

local function isRateLimited(userId: number, key: string, minInterval: number): boolean
	local bucket = rateLimits[userId]
	if not bucket then
		bucket = {}
		rateLimits[userId] = bucket
	end
	local nowClock = os.clock()
	local last = bucket[key] or 0
	if nowClock - last < minInterval then
		return true
	end
	bucket[key] = nowClock
	return false
end

local function agentDef(agentId: string)
	for _, entry in Config.Agents do
		if entry.id == agentId then
			return entry
		end
	end
	return Config.Agents[1]
end

local function mutationName(mutationId: string?): string?
	local def = Economy.mutationDef(Config.Mutation, mutationId)
	return if def then def.name else nil
end

local function outfitLook(profile: Economy.Profile): (Look, string?)
	local equipped = Economy.findOutfit(profile, profile.equipped)
	if not equipped then
		return Looks.copy(Looks.Catalog[1].look), nil
	end
	local item = Looks.catalogItem(equipped.base)
	local baseLook = if item then Looks.copy(item.look) else Looks.copy(Looks.Catalog[1].look)
	return baseLook, equipped.mutation
end

-- You arrive at the party in the outfit you equipped, rare weave and all, until you steal your first look.
-- An agent who never picked one comes as some guest.
local function arrivalLook(profile: Economy.Profile): (Look, string?)
	local equipped = Economy.findOutfit(profile, profile.equipped)
	if not equipped or (equipped.base == Looks.Catalog[1].id and not equipped.mutation) then
		return Looks.random("guest", rand), nil
	end
	return outfitLook(profile)
end

local function broadcastEvent(kind: string, message: string, color: Color3?)
	remoteEvent:FireAllClients({
		kind = kind,
		text = message,
		color = if color then { color.R, color.G, color.B } else nil,
	})
end

local function sendEvent(player: Player, kind: string, message: string, color: Color3?)
	remoteEvent:FireClient(player, {
		kind = kind,
		text = message,
		color = if color then { color.R, color.G, color.B } else nil,
	})
end

local function broadcastPing(targetModel: Model?, position: Vector3?, kind: string, duration: number)
	remotePing:FireAllClients({
		model = targetModel,
		pos = if position then { position.X, position.Y, position.Z } else nil,
		kind = kind,
		duration = duration,
	})
end

local function isGalaNow(): boolean
	return Events.isGala(Store.globalNow(), Config.Events, forcedGalaUntil)
end

local function serializeProfile(player: Player)
	local profile = Store.get(player)
	local currentTime = Store.now(player)
	local merchantIdx = Events.merchantIndex(currentTime, Config.Economy.MerchantRotateSeconds)
	local offers = Economy.merchantStock(merchantIdx, economyCatalog, Config.Economy, Config.Mutation, Rng.hash)
	local week = Events.weekIndex(currentTime, Config.Events)
	local contract = Events.contract(week, Rng.hash)
	local contractProgress = Economy.weeklyProgress(profile, week, contract.stat)
	local nextUnlock = Progression.nextUnlock(profile, Config.Progression)
	local progress = Progression.progress(profile, Config.Progression)
	local accountDay = Events.accountDay(currentTime, profile.firstJoin)
	local layerUnlocked = Events.layerUnlocked(currentTime, profile.firstJoin, Config.Events)

	return {
		cred = profile.cred,
		xp = profile.xp,
		rank = profile.rank,
		renown = profile.renown,
		title = Progression.title(profile.rank),
		xpNeed = Progression.xpToNext(profile.rank, Config.Progression),
		progress = progress,
		nextUnlock = nextUnlock,
		heists = profile.heists,
		wins = profile.wins,
		outfits = profile.outfits,
		equipped = profile.equipped,
		rack = profile.rack,
		rackSlots = profile.rackSlots,
		agent = profile.agent,
		skins = profile.skins,
		skin = profile.skin,
		pity = profile.pity,
		pityMax = Config.Mutation.PityCopies,
		accountDay = accountDay,
		layerUnlocked = layerUnlocked,
		now = currentTime,
		gala = isGalaNow(),
		galaIn = Events.galaIn(currentTime, Config.Events),
		galaLeft = Events.galaLeft(currentTime, Config.Events, forcedGalaUntil),
		merchant = {
			index = merchantIdx,
			left = Events.merchantLeft(currentTime, Config.Economy.MerchantRotateSeconds),
			offers = offers,
			bought = if profile.merchant.index == merchantIdx then profile.merchant.bought else {},
		},
		weekly = {
			week = week,
			left = Events.weekLeft(currentTime, Config.Events),
			name = contract.name,
			stat = contract.stat,
			target = contract.target,
			progress = contractProgress,
			cred = contract.cred,
			claimed = profile.weekly.claimed,
		},
		purchases = profile.purchases,
		telegram = telegrams[player.UserId],
		isStudio = RunService:IsStudio(),
	}
end

local function pushProfile(player: Player)
	remoteProfile:FireClient(player, serializeProfile(player))
end

local function grantRankUnlocks(player: Player, profile: Economy.Profile)
	while profile.rankSeen < profile.rank do
		profile.rankSeen += 1
		local unlock = Progression.unlockAt(profile.rankSeen, Config.Progression)
		if unlock.kind == "outfit" and not Economy.ownsBase(profile, unlock.id) then
			Economy.addOutfit(profile, unlock.id, nil)
		elseif unlock.kind == "skin" and not table.find(profile.skins, unlock.id) then
			table.insert(profile.skins, unlock.id)
		elseif unlock.kind == "rackslot" and profile.rackSlots < Config.Economy.MaxRackSlots then
			profile.rackSlots += 1
		end
		sendEvent(
			player,
			"rankup",
			string.format("RANK %d|%s", profile.rankSeen, unlock.name),
			Color3.fromRGB(255, 210, 75)
		)
	end
end

local function awardProfileXp(player: Player, amount: number)
	if amount <= 0 then
		return
	end
	local profile = Store.get(player)
	local ups, stars = Progression.addXp(profile, amount, Config.Progression)
	if #ups > 0 then
		grantRankUnlocks(player, profile)
	end
	if stars > 0 then
		Economy.grant(profile, stars * 500)
		sendEvent(
			player,
			"renown",
			string.format("RENOWN STAR +%d (+%d Cred)", stars, stars * 500),
			Color3.fromRGB(255, 220, 95)
		)
	end
end

local function getSpyPosition(spy: SpyEntity): Vector3?
	if spy.root and spy.root.Parent then
		return spy.root.Position
	end
	return nil
end

local function clearTemporaryEntities()
	for _, npc in npcs do
		if npc.model.Parent then
			npc.model:Destroy()
		end
	end
	table.clear(npcs)

	for _, decoy in decoys do
		if decoy.model.Parent then
			decoy.model:Destroy()
		end
	end
	table.clear(decoys)

	for _, wire in tripwires do
		if wire.part.Parent then
			wire.part:Destroy()
		end
	end
	table.clear(tripwires)

	if packageDropPart and packageDropPart.Parent then
		packageDropPart:Destroy()
	end
	packageDropPart = nil
	packageDropPosition = nil

	for id, spy in spies do
		if spy.bot then
			if spy.model and spy.model.Parent then
				spy.model:Destroy()
			end
			spies[id] = nil
		else
			spy.chase = nil
			spy.changed = nil
			if spy.autopilotAgent then
				Crowd.remove(activeCrowd, spy.autopilotAgent)
				spy.autopilotAgent = nil
			end
			spy.autopilot = false
			spy.suspicion = Suspicion.new()
			spy.health = Config.Combat.MaxHealth
			spy.sprinting = false
			spy.disguised = true
		end
	end
end

local function pickRoleForIndex(index: number): Role
	local mix = Config.Crowd.RoleMix
	local r = ((index * 0.6180339887) % 1)
	if r < mix.guest then
		return "guest"
	elseif r < mix.guest + mix.staff then
		return "staff"
	elseif r < mix.guest + mix.staff + mix.security then
		return "security"
	else
		return "vip"
	end
end

local function pickRoomForRole(mapDef: Maps.MapDef, role: Role): string
	local candidates: { string } = {}
	for _, room in mapDef.rooms do
		if Crowd.zoneAllowed(role, room.zone) then
			table.insert(candidates, room.id)
		end
	end
	return candidates[random:int(1, #candidates)]
end

local function spawnNpc(role: Role, roomId: string?): NpcEntity
	local targetRoom = roomId or pickRoomForRole(activeHandles.def, role)
	local agent = Crowd.add(activeCrowd, role, targetRoom, { kind = "npc" })
	local look = Looks.random(role, rand)
	local model = Rig.build("NPC_" .. agent.id, look)
	model:SetAttribute("EntityKind", "npc")
	model:SetAttribute("AgentId", agent.id)
	local root = model.PrimaryPart :: BasePart
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	root.CFrame = CFrame.new(agent.x, agent.y + 3, agent.z)
	model.Parent = crowdFolder
	local entity: NpcEntity = {
		agent = agent,
		model = model,
		humanoid = humanoid,
		root = root,
		look = look,
		lastSerial = -1,
	}
	table.insert(npcs, entity)
	return entity
end

-- A regular always comes as themselves: same hat, same coat, any face.
local function regularLook(name: string): Look
	local look = Looks.random("guest", rand)
	local regular = Dossier.agent(name)
	if regular then
		look.top = Looks.RoleTops.guest[regular.top]
		look.hat = regular.hat
	end
	return look
end

local function spawnBotSpy(slotIndex: number)
	local id = "bot_" .. slotIndex
	local taken: { [string]: boolean } = {}
	for _, spy in spies do
		taken[spy.name] = true
	end
	local name = guestList[(slotIndex - 1) % #guestList + 1]
	for _, wanted in guestList do
		if not taken[wanted] then
			name = wanted
			break
		end
	end
	local spawnRooms = activeHandles.def.spawnRooms
	local roomId = spawnRooms[random:int(1, #spawnRooms)]
	local look = regularLook(name)
	local agent = Crowd.add(activeCrowd, "guest", roomId, { kind = "spy" })
	local model = Rig.build("Bot_" .. name, look)
	model:SetAttribute("EntityKind", "spy")
	model:SetAttribute("SpyId", id)
	local root = model.PrimaryPart :: BasePart
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	root.CFrame = CFrame.new(agent.x, agent.y + 3, agent.z)
	model.Parent = crowdFolder

	local spy: SpyEntity = {
		id = id,
		name = name,
		player = nil,
		bot = true,
		model = model,
		humanoid = humanoid,
		root = root,
		agent = agent,
		look = look,
		mutationId = nil,
		disguised = true,
		suspicion = Suspicion.new(),
		health = Config.Combat.MaxHealth,
		sprinting = false,
		autopilot = false,
		autopilotAgent = nil,
		lastSerial = -1,
		cooldowns = {},
		aggro = if rand() < Config.Bots.AggroChance then 0.72 else 0.35,
		thinkTimer = rand() * Config.Bots.ThinkSeconds,
		lastActionTime = 0,
		lastLoudTime = 0,
		agentId = "quill",
		lastPosition = root.Position,
		lastMoveTime = os.clock(),
		droppedNotice = 0,
		night = { looks = 0, pages = 0, vanishes = 0 },
	}
	spies[id] = spy
	Heist.join(activeHeist, id, name, {
		bot = true,
		crew = slotIndex + 100,
		rookie = false,
		firstIntel = false,
	})
end

local function humanCount(): number
	local count = 0
	for _, spy in spies do
		if not spy.bot then
			count += 1
		end
	end
	return count
end

local function refillBots()
	local targetTotal = Config.Heist.SpiesPerHeist
	local current = 0
	for _ in spies do
		current += 1
	end
	local slot = 1
	while current < targetTotal and slot <= 20 do
		if not spies["bot_" .. slot] then
			spawnBotSpy(slot)
			current += 1
		end
		slot += 1
	end
end

local function placeSpyAtSpawn(spy: SpyEntity)
	local spawnRooms = activeHandles.def.spawnRooms
	-- Humans always arrive in the grand hall, facing the staircase. Bots arrive anywhere.
	local roomId = if spy.bot then spawnRooms[random:int(1, #spawnRooms)] else activeHandles.def.hall.room
	local room = Maps.room(activeHandles.def, roomId)
	if not room then
		return
	end
	local wx, wy, wz = Maps.toWorld(
		activeHandles.def,
		room,
		if spy.bot then random:range(-6, 6) else random:range(-1.5, 1.5),
		if spy.bot then random:range(-6, 6) else random:range(6, 8)
	)
	local pos = Vector3.new(wx, wy + 3, wz)
	if spy.root then
		spy.root.CFrame = CFrame.new(pos)
	end
	if spy.humanoid then
		spy.humanoid.WalkSpeed = Config.Movement.WalkSpeed
		spy.humanoid.Health = Config.Combat.MaxHealth
	end
	if spy.autopilotAgent then
		Crowd.remove(activeCrowd, spy.autopilotAgent)
		spy.autopilotAgent = nil
		spy.autopilot = false
	end
	-- Keep at least one NPC close to a human spawn for an immediate <6s first copy!
	if not spy.bot then
		local near: NpcEntity? = nil
		for _, npc in npcs do
			-- In front and to one side, never hidden behind the player's own back.
			local d = npc.root.Position - pos
			if d.Z < -3 and d.Z > -10 and math.abs(d.X) > 2.5 and math.abs(d.X) < 7 and math.abs(d.Y) < 4 then
				near = npc
				break
			end
		end
		local guest: NpcEntity = near or spawnNpc("guest", roomId)
		if not near then
			guest.root.CFrame = CFrame.new(pos + Vector3.new(4.5, 0, -6))
			Crowd.sync(guest.agent, pos.X + 4.5, wy, pos.Z - 6)
		end
		-- They stand still and face you, so the first look is easy to read. Then they go back to the party.
		local model = guest.agent
		if model.state ~= "stun" then
			local at = guest.root.Position
			guest.root.CFrame = CFrame.lookAt(at, Vector3.new(pos.X, at.Y, pos.Z))
			Crowd.sync(model, at.X, at.Y - 3, at.Z)
			Crowd.hold(activeCrowd, model)
			local crowd = activeCrowd
			task.delay(30, function()
				if model.state == "hold" and activeCrowd == crowd then
					Crowd.resume(crowd, model)
				end
			end)
		end
	end
end

local function revealSpy(spy: SpyEntity, reason: string)
	if spy.disguised then
		spy.disguised = false
		if spy.model then
			if spy.player then
				local trueLook, mutId = outfitLook(Store.get(spy.player))
				Rig.applyLook(spy.model, trueLook, mutId)
			else
				Rig.applyLook(spy.model, spy.look, spy.mutationId)
			end
		end
	end
	local pos = getSpyPosition(spy)
	broadcastPing(spy.model, pos, "exposed", Config.Suspicion.ExposeSeconds)
	if spy.player then
		sendEvent(spy.player, "exposed", reason, Color3.fromRGB(255, 75, 75))
	end
end

-- The nearest rival who has been caught out: ringed in the photograph, or exposed.
local function caughtRival(spy: SpyEntity, pos: Vector3, reach: number): SpyEntity?
	local now = os.clock()
	local best, bestD = nil :: SpyEntity?, reach
	for _, other in spies do
		local at = getSpyPosition(other)
		if at and math.abs(at.Y - pos.Y) < 6 then
			local caught = now < (other.caughtUntil or 0) or other.suspicion.exposed > 0
			local d = (at - pos).Magnitude
			if d <= bestD and Heist.canUnmask(activeHeist, other.id, spy.id, caught, now < (other.safeUntil or 0)) then
				best, bestD = other, d
			end
		end
	end
	return best
end

local function directorContext(): Director.Context
	return {
		caught = function(spy: any, pos: Vector3)
			local rival = caughtRival(spy, pos, Config.Photo.Reach)
			local at = if rival then getSpyPosition(rival) else nil
			return if rival and at then { name = rival.name, pos = at } else nil
		end,
		def = activeHandles.def,
		handles = activeHandles,
		heist = activeHeist,
		crowd = activeCrowd,
		npcs = npcs,
		spies = spies,
		dropPosition = packageDropPosition,
		intermission = inIntermission,
		world = worldRoot,
	}
end

local function restoreDisguise(spy: SpyEntity)
	spy.disguised = true
	if spy.model then
		Rig.applyLook(spy.model, spy.look, spy.mutationId)
	end
end

local function startHeist(mapId: string?)
	clearTemporaryEntities()
	roundIndex += 1
	inIntermission = false
	bonusVaultCracked = false
	lastCarrierPing = 0
	photo = Photo.new(Config.Photo)

	if mapId and (mapId == "glasshouse" or mapId == "observatory") then
		activeMapId = mapId
	end
	for id, handles in mapHandlesById do
		local wantParent: Instance = if id == activeMapId then worldRoot else mapStorage
		if handles.model.Parent ~= wantParent then
			handles.model.Parent = wantParent
		end
	end
	activeHandles = mapHandlesById[activeMapId]
	activeNav = navById[activeMapId]

	local crowdTun = Crowd.tuning(Config.Movement, Config.Crowd)
	activeCrowd = Crowd.new(activeNav, rand, crowdTun, false)

	local gala = isGalaNow()
	activeHeist = Heist.new(activeMapId, gala, Config.Pacing.IntroSeconds, rand, Config.Heist)

	-- Spawn dense crowd (64 normally, 88 during Gala Night!).
	local npcCount = if gala then Config.Crowd.GalaNpcs else Config.Crowd.BaseNpcs
	for i = 1, npcCount do
		spawnNpc(pickRoleForIndex(i), nil)
	end

	-- Every open file is on tonight's guest list, before anybody else.
	local wanted: { string } = {}
	for _, player in Arrival.list() do
		table.insert(wanted, Store.get(player).dossier.open)
	end
	guestList = Dossier.guestList(wanted, rand)
	heistAt = os.clock()
	filesRead = {}

	-- Re-join connected human players straight into the heist.
	for _, player in Arrival.list() do
		local profile = Store.get(player)
		local id = spyIdForPlayer(player)
		local spy = spies[id]
		local look, weave = arrivalLook(profile)
		if spy then
			spy.look = look
			spy.mutationId = weave
			spy.arrived = true
			spy.disguised = true
			spy.suspicion = Suspicion.new()
			spy.health = Config.Combat.MaxHealth
			spy.sprinting = false
			spy.autopilot = false
			spy.agentId = profile.agent
			spy.cooldowns = {}
			spy.night = { looks = 0, pages = 0, vanishes = 0 }
			spy.watch = Dossier.night()
			spy.downedBy = nil
			spy.ready = nil
			if spy.model then
				Rig.applyLook(spy.model, look, weave)
			end
			placeSpyAtSpawn(spy)
		end
		Heist.join(activeHeist, id, player.DisplayName, {
			bot = false,
			crew = 1,
			rookie = profile.heists < Config.Bots.RookieHeists,
			firstIntel = profile.heists == 0 and profile.stats.intel == 0,
		})
	end

	refillBots()

	-- Reset turret states.
	for _, turret in activeHandles.turrets do
		turret.state = "idle"
		turret.timer = 0
		turret.targetId = nil
		turret.laser.Transparency = 1
	end

	-- Reset vault doors visually.
	activeHandles.vault.door:SetAttribute("Open", false)
	activeHandles.vault.door.CanCollide = true
	activeHandles.vault.packagePart.Transparency = 0
	activeHandles.bonusVault.door:SetAttribute("Open", false)
	activeHandles.bonusVault.door:SetAttribute("Locked", not gala)
	activeHandles.bonusVault.packagePart.Transparency = if gala then 0 else 1

	local label = if gala then "Gala night at " .. activeHandles.def.name else "Tonight: " .. activeHandles.def.name
	broadcastEvent("phase", label, if gala then Color3.fromRGB(255, 208, 78) else Color3.fromRGB(120, 220, 190))
end

local function handleCopyLook(spy: SpyEntity): boolean
	local pos = getSpyPosition(spy)
	if not pos then
		return false
	end
	local def = agentDef(spy.agentId)
	local range = def.copyRange
	local bestLook: Look? = nil
	local bestDist = range + 0.01

	for _, npc in npcs do
		local d = (npc.root.Position - pos).Magnitude
		if d < bestDist and math.abs(npc.root.Position.Y - pos.Y) < 5 then
			bestDist = d
			bestLook = npc.look
		end
	end
	for _, other in spies do
		if other.id ~= spy.id and other.root and other.root.Parent then
			local d = (other.root.Position - pos).Magnitude
			if d < bestDist and math.abs(other.root.Position.Y - pos.Y) < 5 then
				bestDist = d
				bestLook = other.look
			end
		end
	end

	if not bestLook then
		return false
	end

	spy.look = Looks.copy(bestLook)
	spy.mutationId = nil
	spy.arrived = false
	spy.disguised = true
	spy.changed = true
	if spy.suspicion.exposed > 0 and not spy.chase then
		spy.suspicion.exposed = 0
		spy.suspicion.heat = Config.Suspicion.AfterExposeValue
	end
	if spy.model then
		Rig.applyLook(spy.model, spy.look, nil)
	end
	local events = Heist.copy(activeHeist, spy.id, Config.Rewards)
	for _, ev in events do
		if ev.kind == "xp" and spy.player and ev.value then
			awardProfileXp(spy.player, ev.value)
		end
	end

	if spy.player then
		local profile = Store.get(spy.player)
		profile.stats.copies += 1
		spy.night.looks += 1
		local mutId = Economy.rollMutation(profile, rand, activeHeist.gala, Config.Mutation)
		if mutId then
			local baseChoices = { "slate", "citrus", "teal", "beret", "mint", "plum", "frost", "ember" }
			local baseId = baseChoices[random:int(1, #baseChoices)]
			Economy.addOutfit(profile, baseId, mutId)
			local mutLabel = mutationName(mutId) or mutId
			local item = Looks.catalogItem(baseId)
			broadcastEvent(
				"mutation",
				string.format(
					"★ %s pulled a %s %s!",
					spy.player.DisplayName,
					mutLabel,
					if item then item.name else baseId
				),
				Rig.mutationColor(mutId) or Color3.fromRGB(255, 200, 75)
			)
		else
			sendEvent(
				spy.player,
				"copy",
				(Director.RoleNames :: any)[spy.look.role] or "GUEST",
				Color3.fromRGB(115, 225, 195)
			)
		end
		pushProfile(spy.player)
	end
	return true
end

local vaultOpenedAt, packageDroppedAt = 0, 0

local function createPackageDrop(pos: Vector3)
	packageDroppedAt = os.clock()
	packageDropPosition = pos
	if packageDropPart and packageDropPart.Parent then
		packageDropPart:Destroy()
	end
	local drop = Instance.new("Part")
	drop.Name = "DroppedPackage"
	drop.Anchored = true
	drop.CanCollide = false
	drop.Size = Vector3.new(2, 1.3, 1.3)
	drop.Color = Color3.fromRGB(224, 160, 48)
	drop.Material = Enum.Material.SmoothPlastic
	drop.CFrame = CFrame.new(pos + Vector3.new(0, 1.1, 0))
	CollectionService:AddTag(drop, "DA_Dropped")
	drop.Parent = fxFolder
	packageDropPart = drop
end

local function clearPackageDrop()
	packageDropPosition = nil
	if packageDropPart and packageDropPart.Parent then
		packageDropPart:Destroy()
	end
	packageDropPart = nil
end

local function processHeistEvents(events: { Heist.Event })
	for _, ev in events do
		if ev.kind == "vaultOpen" then
			vaultOpenedAt = os.clock()
			activeHandles.vault.door:SetAttribute("Open", true)
			activeHandles.vault.door.CanCollide = false
			broadcastEvent("vault", "The vault is open", Color3.fromRGB(255, 205, 80))
		elseif ev.kind == "blackout" then
			for _, light in activeHandles.lights do
				light.Brightness = ((light:GetAttribute("Base") :: number?) or 1) * 0.12
			end
			broadcastEvent("blackout", "Lights out. Nobody can see you", Color3.fromRGB(120, 150, 255))
		elseif ev.kind == "lightsOn" then
			for _, light in activeHandles.lights do
				light.Brightness = (light:GetAttribute("Base") :: number?) or 1
			end
			broadcastEvent("lights", "The lights are back", Color3.fromRGB(220, 225, 235))
		elseif ev.kind == "toast" then
			Crowd.setToast(activeCrowd, activeHandles.def.rooms[2].id)
			broadcastEvent("toast", "A toast! Everyone to the grand hall", Color3.fromRGB(240, 195, 95))
		elseif ev.kind == "toastEnd" then
			Crowd.setToast(activeCrowd, nil)
		elseif ev.kind == "intel" and ev.spy then
			local spy = spies[ev.spy]
			if spy and spy.player then
				local profile = Store.get(spy.player)
				profile.stats.intel += 1
				spy.night.pages += 1
				pushProfile(spy.player)
				sendEvent(spy.player, "intel", "INTEL SECURED", nil)
				if profile.heists == 0 and spy.lessonAt == nil then
					spy.lessonAt = os.clock() + 1.6
				end
			end
		elseif ev.kind == "xp" and ev.spy and ev.value then
			local spy = spies[ev.spy]
			if spy and spy.player then
				awardProfileXp(spy.player, ev.value)
				pushProfile(spy.player)
			end
		elseif ev.kind == "firstWin" and ev.spy then
			local spy = spies[ev.spy]
			if spy and spy.player then
				sendEvent(spy.player, "firstwin", "INTEL SECURED", Color3.fromRGB(255, 220, 75))
				pushProfile(spy.player)
			end
		elseif ev.kind == "cracked" and ev.spy then
			local spy = spies[ev.spy]
			activeHandles.vault.packagePart.Transparency = 1
			for _, player in Players:GetPlayers() do
				local mine = spy ~= nil and spy.player == player
				sendEvent(
					player,
					"vault",
					if mine
						then "You have the case. Get out!"
						else (if spy then spy.name else "A spy") .. " has the case. Stop them!",
					if mine then Color3.fromRGB(255, 220, 75) else Color3.fromRGB(255, 130, 80)
				)
			end
			if spy and spy.player then
				local profile = Store.get(spy.player)
				profile.stats.cracks += 1
				pushProfile(spy.player)
			end
			if spy then
				broadcastPing(spy.model, getSpyPosition(spy), "carrier", Config.Heist.CarrierPingEvery)
			end
		elseif ev.kind == "extracted" and ev.spy then
			local spy = spies[ev.spy]
			broadcastEvent(
				"extract",
				(if spy then spy.name else "A spy") .. " slipped out with the case",
				Color3.fromRGB(90, 240, 155)
			)
			if spy and spy.player then
				local profile = Store.get(spy.player)
				profile.stats.extracts += 1
				profile.wins += 1
				pushProfile(spy.player)
			end
		elseif ev.kind == "packageDropped" and ev.spy then
			local spy = spies[ev.spy]
			local pos = if spy then getSpyPosition(spy) else nil
			if pos then
				createPackageDrop(pos)
			end
			broadcastEvent("package", "The case is on the floor", Color3.fromRGB(255, 200, 70))
		elseif ev.kind == "pickup" and ev.spy then
			clearPackageDrop()
			local spy = spies[ev.spy]
			broadcastEvent(
				"package",
				(if spy then spy.name else "A spy") .. " grabbed the case!",
				Color3.fromRGB(255, 180, 65)
			)
		elseif ev.kind == "packageReset" then
			clearPackageDrop()
			activeHandles.vault.packagePart.Transparency = 0
			broadcastEvent("package", "Too slow. The case is back in the vault", Color3.fromRGB(255, 120, 120))
		elseif ev.kind == "down" and ev.spy then
			local victim = spies[ev.spy]
			local attacker = if ev.other then spies[ev.other] else nil
			if attacker and attacker.player then
				local profile = Store.get(attacker.player)
				profile.stats.takedowns += 1
				pushProfile(attacker.player)
			end
			if victim and attacker and attacker.bot then
				victim.downedBy = attacker.name
			end
			if victim and victim.player then
				local how = if victim.maskBy then victim.maskBy .. " took your mask and half your pages" else ""
				sendEvent(victim.player, "down", how, Color3.fromRGB(255, 90, 90))
			end
		elseif ev.kind == "respawn" and ev.spy then
			local spy = spies[ev.spy]
			if spy then
				spy.health = Config.Combat.MaxHealth
				spy.suspicion = Suspicion.new()
				spy.safeUntil = os.clock() + Config.Combat.RespawnSafeSeconds
				spy.caughtUntil = 0
				restoreDisguise(spy)
				placeSpyAtSpawn(spy)
			end
		elseif ev.kind == "timeout" then
			broadcastEvent("phase", "The party is over", Color3.fromRGB(220, 220, 235))
		end
	end
end

-- Once a second: who is standing next to each player, and do they suspect anything?
local function watchNeighbours(dt: number)
	for _, spy in spies do
		local pos = getSpyPosition(spy)
		local hs = activeHeist.spies[spy.id]
		if spy.player and pos and hs then
			local watch = spy.watch or Dossier.night()
			spy.watch = watch
			local seen: { Dossier.Seen } = {}
			for _, npc in npcs do
				local d = (npc.root.Position - pos).Magnitude
				if d <= Dossier.Reach then
					table.insert(seen, { id = "g" .. npc.agent.id, look = Looks.encode(npc.look), dist = d })
				end
			end
			for _, other in spies do
				local ohs = activeHeist.spies[other.id]
				if other.bot and other.disguised and other.root and ohs and not ohs.downed then
					local d = (other.root.Position - pos).Magnitude
					if d <= Dossier.Reach then
						table.insert(
							seen,
							{ id = other.id, name = other.name, look = Looks.encode(other.look), dist = d }
						)
					end
				end
			end
			local hidden = spy.disguised and spy.suspicion.exposed <= 0 and spy.chase == nil and not hs.downed
			Dossier.tick(watch, seen, hidden, dt)
		end
	end
end

-- A few seconds in, remind each player what they know about the rival whose file is open.
local function readFiles()
	for _, player in Players:GetPlayers() do
		local book = Store.get(player).dossier
		local file = book.files[book.open]
		if file and not filesRead[player.UserId] then
			filesRead[player.UserId] = true
			for _, spy in spies do
				if spy.bot and spy.name == book.open then
					local lines = Dossier.habits(book.open, activeMapId, function(id)
						local room = Maps.room(activeHandles.def, id)
						return if room then room.name else id
					end)
					local line = lines[book.nights % file.known + 1]
					sendEvent(
						player,
						"file",
						(if telegrams[player.UserId] then "Remember " .. book.open else book.open .. " is here tonight")
							.. "|"
							.. line,
						nil
					)
				end
			end
		end
	end
end

local function finishHeistAndEnterIntermission()
	if inIntermission then
		return
	end
	local winner = if activeHeist.winner then spies[activeHeist.winner] else nil
	local leader, most = nil :: string?, -1
	for _, spy in spies do
		local hs = activeHeist.spies[spy.id]
		if spy.bot and hs and hs.intel > most then
			leader, most = spy.name, hs.intel
		end
	end
	local payouts = Heist.payout(activeHeist, Config.Rewards)
	for _, payout in payouts do
		local spy = spies[payout.id]
		if spy and spy.player then
			local player = spy.player
			local profile = Store.get(player)
			Economy.grant(profile, payout.cred)
			awardProfileXp(player, payout.xp)
			profile.heists += 1
			if activeHeist.gala then
				profile.stats.galaHeists += 1
			end
			local drive = nil
			if rand() < Config.Economy.DriveChance then
				drive = Economy.addDrive(profile, Store.now(player), rand, Config.Economy)
			end
			local watch = spy.watch or Dossier.night()
			local people = {}
			for _, near in Dossier.unmask(watch, 3) do
				table.insert(people, {
					look = near.look,
					who = Looks.describe(Looks.decode(near.look) or spy.look),
					name = near.name,
					seconds = math.floor(near.seconds),
				})
			end
			local report = Dossier.close(profile.dossier, watch, {
				won = payout.won,
				thief = if winner and winner.bot then winner.name else nil,
				downedBy = spy.downedBy,
				leader = leader,
			})
			local rival = nil
			if report.name then
				local fileLook = regularLook(report.name)
				for _, other in spies do
					if other.bot and other.name == report.name then
						fileLook = other.look
					end
				end
				local lines = Dossier.habits(report.name, activeMapId, function(id)
					local room = Maps.room(activeHandles.def, id)
					return if room then room.name else id
				end)
				rival = {
					name = report.name,
					look = Looks.encode(fileLook),
					you = report.you,
					them = report.them,
					habits = lines,
					known = report.known,
					how = report.how,
				}
			end
			spy.ready = nil
			Store.save(player)
			remoteResults:FireClient(player, {
				unmask = people,
				cover = report.cover,
				best = report.best,
				first = report.first,
				newBest = report.newBest,
				mark = report.mark,
				rival = rival,
				cred = payout.cred,
				xp = payout.xp,
				won = payout.won,
				lines = payout.lines,
				night = spy.night,
				winner = if winner then winner.name else "None",
				drive = drive,
				rank = profile.rank,
				progress = Progression.progress(profile, Config.Progression),
				nextUnlock = Progression.nextUnlock(profile, Config.Progression),
			})
			pushProfile(player)
			-- The curtain falls over the hall first (1.1 s on the client); only then the walk to the safehouse.
			local seat = CFrame.new(safehouseSpawn + Vector3.new(random:range(-5, 5), 0, random:range(-3, 3)))
			task.delay(1.8, function()
				if inIntermission and spy.root and spy.root.Parent then
					spy.root.CFrame = seat
				end
			end)
		end
	end
	inIntermission = true
	intermissionLeft = Config.Heist.IntermissionSeconds
	clearTemporaryEntities()
end

local function damageSpy(victim: SpyEntity, amount: number, attackerId: string?)
	local heistSpy = activeHeist.spies[victim.id]
	if not heistSpy or heistSpy.downed or not Heist.active(activeHeist) then
		return
	end
	if os.clock() < (victim.safeUntil or 0) then
		return -- just back on their feet
	end
	victim.health -= amount
	if victim.humanoid then
		victim.humanoid.Health = math.max(1, victim.health)
	end
	if victim.health <= 0 then
		victim.health = 0
		local events = Heist.down(activeHeist, victim.id, attackerId, Config.Heist, Config.Rewards)
		processHeistEvents(events)
	end
end

local function softLockFairTarget(
	origin: Vector3,
	lookVector: Vector3,
	range: number,
	ignoreId: string
): (SpyEntity?, NpcEntity?)
	local halfConeCos = math.cos(math.rad(Config.Combat.SoftLockConeDeg / 2))
	local flatLook = Vector3.new(lookVector.X, 0, lookVector.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	local bestSpy: SpyEntity? = nil
	local bestNpc: NpcEntity? = nil
	local bestScore = math.huge
	for _, other in spies do
		if other.id ~= ignoreId and other.root and other.root.Parent then
			local hs = activeHeist.spies[other.id]
			if hs and not hs.downed then
				local delta = other.root.Position - origin
				local dist = delta.Magnitude
				if dist <= range and math.abs(delta.Y) < 6 then
					local flat = Vector3.new(delta.X, 0, delta.Z)
					local dot = if flat.Magnitude > 0.01 then flat.Unit:Dot(flatLook) else 1
					if dot >= halfConeCos or dist < 4 then
						local score = dist * (1.2 - dot * 0.4)
						if score < bestScore then
							bestScore = score
							bestSpy = other
							bestNpc = nil
						end
					end
				end
			end
		end
	end
	for _, npc in npcs do
		local delta = npc.root.Position - origin
		local dist = delta.Magnitude
		if dist <= range and math.abs(delta.Y) < 6 then
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local dot = if flat.Magnitude > 0.01 then flat.Unit:Dot(flatLook) else 1
			if dot >= halfConeCos or dist < 4 then
				local score = dist * (1.2 - dot * 0.4)
				if score < bestScore then
					bestScore = score
					bestSpy = nil
					bestNpc = npc
				end
			end
		end
	end
	return bestSpy, bestNpc
end

local function softLockTarget(
	origin: Vector3,
	lookVector: Vector3,
	range: number,
	ignoreId: string,
	allowNpc: boolean
): (SpyEntity?, NpcEntity?)
	local halfConeCos = math.cos(math.rad(Config.Combat.SoftLockConeDeg / 2))
	local flatLook = Vector3.new(lookVector.X, 0, lookVector.Z)
	if flatLook.Magnitude < 0.01 then
		flatLook = Vector3.new(0, 0, -1)
	else
		flatLook = flatLook.Unit
	end

	local bestSpy: SpyEntity? = nil
	local bestSpyScore = math.huge
	for _, other in spies do
		if other.id ~= ignoreId and other.root and other.root.Parent then
			local hs = activeHeist.spies[other.id]
			if hs and not hs.downed then
				local delta = other.root.Position - origin
				local dist = delta.Magnitude
				if dist <= range and math.abs(delta.Y) < 6 then
					local flat = Vector3.new(delta.X, 0, delta.Z)
					local dot = if flat.Magnitude > 0.01 then flat.Unit:Dot(flatLook) else 1
					if dot >= halfConeCos or dist < 5 then
						local score = dist * (1.2 - dot * 0.4)
						if score < bestSpyScore then
							bestSpyScore = score
							bestSpy = other
						end
					end
				end
			end
		end
	end
	if bestSpy then
		return bestSpy, nil
	end
	if not allowNpc then
		return nil, nil
	end
	local bestNpc: NpcEntity? = nil
	local bestNpcScore = math.huge
	for _, npc in npcs do
		local delta = npc.root.Position - origin
		local dist = delta.Magnitude
		if dist <= range and math.abs(delta.Y) < 6 then
			local flat = Vector3.new(delta.X, 0, delta.Z)
			local dot = if flat.Magnitude > 0.01 then flat.Unit:Dot(flatLook) else 1
			if dot >= halfConeCos then
				local score = dist * (1.2 - dot * 0.4)
				if score < bestNpcScore then
					bestNpcScore = score
					bestNpc = npc
				end
			end
		end
	end
	return nil, bestNpc
end

local function spawnDecoy(spy: SpyEntity)
	local pos = getSpyPosition(spy)
	if not pos or not spy.root then
		return
	end
	local model = Rig.build("Decoy_" .. spy.id, spy.look)
	local root = model.PrimaryPart :: BasePart
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	root.CFrame = spy.root.CFrame * CFrame.new(0, 0, -2.5)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("BasePart") then
			descendant.Transparency = 0.25
		end
	end
	model.Parent = fxFolder
	humanoid:MoveTo(root.Position + spy.root.CFrame.LookVector * 18)
	table.insert(decoys, {
		ownerId = spy.id,
		model = model,
		root = root,
		humanoid = humanoid,
		expiresAt = os.clock() + Config.Gadgets.decoy.seconds,
	})
end

local function useGadget(spy: SpyEntity, gadgetId: string)
	if not Heist.active(activeHeist) then
		return
	end
	local hs = activeHeist.spies[spy.id]
	if not hs or hs.downed then
		return
	end
	if gadgetId == "accuse" then
		local nowClock = os.clock()
		if (spy.cooldowns.accuse or 0) > nowClock then
			return
		end
		local pos = getSpyPosition(spy)
		if not pos or not spy.root then
			return
		end
		spy.cooldowns.accuse = nowClock + Config.Suspicion.AccuseCooldown
		local targetSpy, targetNpc =
			softLockFairTarget(pos, spy.root.CFrame.LookVector, Config.Suspicion.AccuseRange, spy.id)
		if targetSpy and targetSpy.root then
			local res = Suspicion.accuse(true, targetSpy.suspicion.exposed > 0, Config.Suspicion)
			if res.hit then
				targetSpy.suspicion.exposed = res.exposeSeconds
				revealSpy(targetSpy, "Unmasked by " .. spy.name)
				broadcastPing(targetSpy.model, targetSpy.root.Position, "accuse", 3)
				Suspicion.cool(spy.suspicion, res.cool)
				if spy.player then
					local profile = Store.get(spy.player)
					profile.cred += res.cred
					profile.xp += res.xp
					sendEvent(
						spy.player,
						"gadget",
						string.format("Unmasked %s! +%d cred", targetSpy.name, res.cred),
						Color3.fromRGB(100, 235, 185)
					)
				end
			elseif spy.player then
				sendEvent(spy.player, "gadget", targetSpy.name .. " is already exposed", Color3.fromRGB(220, 195, 110))
			end
		elseif targetNpc then
			local res = Suspicion.accuse(false, false, Config.Suspicion)
			if Suspicion.bump(spy.suspicion, res.heatPenalty, Config.Suspicion) == "exposed" then
				revealSpy(spy, "False accusation drew every eye")
			end
			if spy.player then
				sendEvent(spy.player, "warn", "Wrong suspect! Guards are watching you", Color3.fromRGB(255, 155, 70))
			end
		elseif spy.player then
			sendEvent(spy.player, "gadget", "Point at a suspect to accuse (Q)", Color3.fromRGB(190, 195, 205))
		end
		return
	end
	local def = (Config.Gadgets :: any)[gadgetId]
	if not def then
		return
	end
	if spy.player then
		local profile = Store.get(spy.player)
		if not Progression.gadgetUnlocked(profile.rank, def.unlockRank) then
			sendEvent(
				spy.player,
				"locked",
				string.format("%s unlocks at Rank %d", def.name, def.unlockRank),
				Color3.fromRGB(220, 175, 90)
			)
			return
		end
	end
	local nowClock = os.clock()
	if (spy.cooldowns[gadgetId] or 0) > nowClock then
		return
	end
	local pos = getSpyPosition(spy)
	if not pos or not spy.root then
		return
	end
	spy.cooldowns[gadgetId] = nowClock + def.cooldown

	if gadgetId == "tranq" then
		local targetSpy, targetNpc = softLockTarget(pos, spy.root.CFrame.LookVector, def.range, spy.id, true)
		if targetSpy and targetSpy.root then
			local dot = targetSpy.root.CFrame.LookVector:Dot(spy.root.CFrame.LookVector)
			local damage = if dot > 0.35 then def.backstab else def.damage
			damageSpy(targetSpy, damage, spy.id)
			broadcastPing(targetSpy.model, targetSpy.root.Position, "tranq", 1.5)
			if spy.player then
				sendEvent(
					spy.player,
					"gadget",
					if dot > 0.35 then "Out cold" else "Dart hit",
					Color3.fromRGB(100, 225, 255)
				)
			end
		elseif targetNpc then
			Crowd.stun(targetNpc.agent, Config.Crowd.StunSeconds)
			if Suspicion.bump(spy.suspicion, Config.Suspicion.TranqNpc, Config.Suspicion) == "exposed" then
				revealSpy(spy, "You put a guest to sleep")
			end
			if spy.player then
				sendEvent(spy.player, "warn", "Wrong target. People are looking", Color3.fromRGB(255, 165, 70))
			end
		else
			if spy.player then
				sendEvent(spy.player, "gadget", "The dart missed", Color3.fromRGB(190, 195, 205))
			end
		end
	elseif gadgetId == "decoy" then
		spawnDecoy(spy)
		Suspicion.cool(spy.suspicion, def.heatDrop)
		if spy.player then
			sendEvent(spy.player, "gadget", "Your double draws their eyes", Color3.fromRGB(120, 230, 255))
		end
	elseif gadgetId == "tripwire" then
		local wire = Instance.new("Part")
		wire.Name = "Tripwire_" .. spy.id
		wire.Anchored = true
		wire.CanCollide = false
		wire.Size = Vector3.new(5.5, 0.14, 0.14)
		wire.Color = Color3.fromRGB(196, 48, 58)
		wire.Material = Enum.Material.Fabric
		wire.CFrame = spy.root.CFrame * CFrame.new(0, -2.5, -2.5)
		wire.Parent = fxFolder
		table.insert(tripwires, {
			ownerId = spy.id,
			part = wire,
			position = wire.Position,
			expiresAt = nowClock + def.seconds,
		})
		if spy.player then
			sendEvent(spy.player, "gadget", "Tripwire set", Color3.fromRGB(255, 160, 95))
		end
	elseif gadgetId == "emp" then
		local jammed = 0
		for _, turret in activeHandles.turrets do
			if (turret.position - pos).Magnitude <= def.range + 10 then
				turret.state = "jammed"
				turret.timer = def.jam
				turret.laser.Transparency = 1
				jammed += 1
			end
		end
		for i = #decoys, 1, -1 do
			local decoy = decoys[i]
			if decoy.ownerId ~= spy.id and (decoy.root.Position - pos).Magnitude <= def.range then
				decoy.model:Destroy()
				table.remove(decoys, i)
			end
		end
		if spy.player then
			sendEvent(spy.player, "gadget", string.format("%d cameras blinded", jammed), Color3.fromRGB(115, 200, 255))
		end
	end

	if Suspicion.bump(spy.suspicion, Config.Suspicion.GadgetUse, Config.Suspicion) == "exposed" then
		revealSpy(spy, "Somebody saw the gadget")
	end
end

local function fireLoudPistol(spy: SpyEntity)
	if not Heist.active(activeHeist) then
		return
	end
	local hs = activeHeist.spies[spy.id]
	if not hs or hs.downed then
		return
	end
	local nowClock = os.clock()
	if nowClock - spy.lastLoudTime < Config.Combat.LoudCooldown then
		return
	end
	local pos = getSpyPosition(spy)
	if not pos or not spy.root then
		return
	end
	spy.lastLoudTime = nowClock

	-- Loud play consequence: instant heat, panic NPCs, wake turrets, ping silhouette!
	Suspicion.bump(spy.suspicion, Config.Suspicion.LoudShot, Config.Suspicion)
	Crowd.alarm(activeCrowd, pos.X, pos.Y - 3, pos.Z, 26)
	revealSpy(spy, "Everyone heard that shot")

	spy.safeUntil = 0 -- no shooting from under the protection
	spy.lastShot = os.clock() -- the turrets turn towards it on their next tick

	local targetSpy = softLockTarget(pos, spy.root.CFrame.LookVector, Config.Combat.LoudRange, spy.id, false)
	if targetSpy then
		damageSpy(targetSpy, Config.Combat.LoudDamage, spy.id)
		if spy.player then
			sendEvent(spy.player, "hit", "Hit. The cameras are awake", Color3.fromRGB(255, 130, 80))
		end
	end
end

local function unmask(spy: SpyEntity, rival: SpyEntity)
	local mine = activeHeist.spies[spy.id]
	local before = if mine then mine.pendingCred else 0
	local events = Heist.down(activeHeist, rival.id, spy.id, Config.Heist, Config.Rewards)
	if #events == 0 then
		return
	end
	local cred = if mine then mine.pendingCred - before else 0
	local pages = 0
	for _, ev in events do
		if ev.kind == "down" then
			pages = ev.value or 0
		end
	end
	rival.caughtUntil = 0
	rival.health = 0
	rival.maskBy = spy.name
	processHeistEvents(events)
	rival.maskBy = nil
	if rival.agent then
		Crowd.stun(rival.agent, Config.Heist.RespawnSeconds)
	end
	remotePing:FireAllClients({
		model = rival.model,
		kind = "mask",
		by = if spy.player then spy.player.UserId else 0,
	})
	if spy.player then
		sendEvent(spy.player, "masktaken", rival.name .. "|" .. pages .. "|" .. cred, nil)
	end
	for _, other in spies do
		if other.player and other ~= spy and other ~= rival then
			sendEvent(other.player, "maskseen", spy.name .. " unmasked " .. rival.name, nil)
		end
	end
end

local function handleContextAction(spy: SpyEntity)
	if inIntermission then
		return
	end
	local hs = activeHeist.spies[spy.id]
	if not hs or hs.downed then
		return
	end
	local pos = getSpyPosition(spy)
	if not pos then
		return
	end
	local reach = Config.InteractRange

	-- 1. Extract
	if hs.package then
		for index, extract in activeHandles.extracts do
			if (extract.position - pos).Magnitude <= reach + 2 and math.abs(extract.position.Y - pos.Y) < 6 then
				local ok = Heist.begin(activeHeist, spy.id, "extract", index, Config.Heist, 1)
				if ok then
					return
				end
			end
		end
	end

	-- 2. Take the mask off a rival who has been caught out
	local rival = caughtRival(spy, pos, reach)
	if rival then
		unmask(spy, rival)
		return
	end

	-- 3. Pickup dropped package
	if activeHeist.packageState == "dropped" and packageDropPosition then
		if (packageDropPosition - pos).Magnitude <= reach then
			processHeistEvents(Heist.pickup(activeHeist, spy.id, Config.Heist))
			return
		end
	end

	-- 4. Crack main vault
	if activeHeist.vaultOpen and activeHeist.packageState == "vault" then
		local vp = activeHandles.vault.position
		if (vp - pos).Magnitude <= reach + 2 and math.abs(vp.Y - pos.Y) < 6 then
			local ok, reason = Heist.begin(
				activeHeist,
				spy.id,
				"crack",
				0,
				Config.Heist,
				if hs.rookie then 1 else Config.Bots.RookieCrackMultiplier
			)
			if ok then
				return
			elseif reason == "intel" and spy.player then
				sendEvent(
					spy.player,
					"hint",
					string.format("Need %d Intel to crack the vault!", Config.Heist.CrackIntelRequired),
					Color3.fromRGB(255, 200, 90)
				)
				return
			end
		end
	end

	-- 4. Gala Bonus Vault
	if activeHeist.gala and not bonusVaultCracked then
		local bp = activeHandles.bonusVault.position
		if (bp - pos).Magnitude <= reach + 2 and math.abs(bp.Y - pos.Y) < 6 then
			bonusVaultCracked = true
			activeHandles.bonusVault.door:SetAttribute("Open", true)
			activeHandles.bonusVault.packagePart.Transparency = 1
			if spy.player then
				local profile = Store.get(spy.player)
				Economy.grant(profile, 300)
				awardProfileXp(spy.player, 110)
				local savedPity = profile.pity
				profile.pity = Config.Mutation.PityCopies
				local mutId = Economy.rollMutation(profile, rand, true, Config.Mutation)
				profile.pity = savedPity
				if mutId then
					Economy.addOutfit(profile, "opera", mutId)
					broadcastEvent(
						"mutation",
						string.format(
							"★ %s cracked the GALA BONUS VAULT and pulled %s Opera Black!",
							spy.player.DisplayName,
							mutationName(mutId) or mutId
						),
						Rig.mutationColor(mutId) or Color3.fromRGB(255, 190, 95)
					)
				end
				pushProfile(spy.player)
			end
			return
		end
	end

	-- 5. Hack ready terminal
	for _, term in activeHandles.terminals do
		if (activeHeist.terminals[term.index] or 0) <= 0 then
			if (term.position - pos).Magnitude <= reach and math.abs(term.position.Y - pos.Y) < 5 then
				local ok = Heist.begin(activeHeist, spy.id, "hack", term.index, Config.Heist, 1)
				if ok then
					return
				end
			end
		end
	end

	-- 6. Copy look from nearest NPC or spy
	if handleCopyLook(spy) then
		return
	end
end

local function updateBotBrain(spy: SpyEntity, dt: number)
	if not spy.bot or not spy.agent or not spy.root or not Heist.active(activeHeist) then
		return
	end
	local hs = activeHeist.spies[spy.id]
	if not hs or hs.downed or hs.channel then
		return
	end
	spy.thinkTimer -= dt
	if spy.thinkTimer > 0 then
		return
	end
	spy.thinkTimer = Config.Bots.ThinkSeconds

	local pos = spy.root.Position
	local room = Maps.roomAt(activeHandles.def, pos.X, pos.Y - 3, pos.Z)
	local roomId = if room then room.id else activeHandles.def.spawnRooms[1]

	-- Rivals leave alone the desk a new agent has been sent to.
	local kept: { [number]: boolean } = {}
	for _, other in spies do
		local ohs = activeHeist.spies[other.id]
		if other.player and ohs and ohs.rookie and other.desk then
			kept[other.desk] = true
		end
	end
	local terminals: { SpyBrain.Terminal } = {}
	for _, term in activeHandles.terminals do
		table.insert(terminals, {
			x = term.position.X,
			y = term.position.Y,
			z = term.position.Z,
			room = term.room,
			index = term.index,
			ready = (activeHeist.terminals[term.index] or 0) <= 0 and not kept[term.index],
		})
	end

	local extracts: { SpyBrain.Point } = {}
	for _, extract in activeHandles.extracts do
		table.insert(
			extracts,
			{ x = extract.position.X, y = extract.position.Y, z = extract.position.Z, room = extract.room }
		)
	end

	local others: { SpyBrain.Other } = {}
	for _, other in spies do
		if other.id ~= spy.id and other.root and other.root.Parent then
			local ohs = activeHeist.spies[other.id]
			if ohs and not ohs.downed then
				local op = other.root.Position
				local oroom = Maps.roomAt(activeHandles.def, op.X, op.Y - 3, op.Z)
				table.insert(others, {
					x = op.X,
					y = op.Y,
					z = op.Z,
					room = if oroom then oroom.id else roomId,
					id = other.id,
					exposed = other.suspicion.exposed > 0,
					rookie = ohs.rookie,
					carrier = ohs.package,
					dist = (op - pos).Magnitude,
				})
			end
		end
	end

	local nowClock = os.clock()
	-- While somebody here is still learning, rivals hang back from the vault and the loose case.
	local beginner = false
	for _, other in activeHeist.spies do
		beginner = beginner or (other.rookie and not other.bot)
	end
	local free = SpyBrain.patience(beginner, nowClock - vaultOpenedAt, nowClock - packageDroppedAt, Config.Bots)
	local manner = Dossier.agent(spy.name)
	local view: SpyBrain.View = {
		phase = activeHeist.phase,
		me = {
			x = pos.X,
			y = pos.Y,
			z = pos.Z,
			room = roomId,
			intel = hs.intel,
			heat = spy.suspicion.heat,
			package = hs.package,
			tranqReady = (spy.cooldowns.tranq or 0) <= nowClock,
			decoyReady = (spy.cooldowns.decoy or 0) <= nowClock,
			empReady = (spy.cooldowns.emp or 0) <= nowClock,
		},
		terminals = terminals,
		vault = {
			x = activeHandles.vault.position.X,
			y = activeHandles.vault.position.Y,
			z = activeHandles.vault.position.Z,
			room = activeHandles.vault.room,
		},
		vaultOpen = activeHeist.vaultOpen and free.vault,
		packageDropped = if packageDropPosition and free.case
			then { x = packageDropPosition.X, y = packageDropPosition.Y, z = packageDropPosition.Z, room = roomId }
			else nil,
		extracts = extracts,
		others = others,
		turretsNear = #activeHandles.turrets > 0,
		crackIntel = Config.Heist.CrackIntelRequired,
		interactRange = Config.InteractRange,
		tranqRange = Config.Gadgets.tranq.range,
		aggro = spy.aggro,
		haunt = if manner then manner.haunts[activeMapId] else nil,
		nerve = if manner then manner.nerve else nil,
	}

	local intent = SpyBrain.decide(view, rand, activeHeist.extractLeft)
	if intent.kind == "goto" and intent.target then
		local speed = if intent.urgent then Config.Movement.SprintSpeed else nil
		Crowd.goTo(activeCrowd, spy.agent, intent.target.room, intent.target.x, intent.target.y, intent.target.z, speed)
	elseif intent.kind == "hack" and intent.index then
		Crowd.hold(activeCrowd, spy.agent)
		Heist.begin(activeHeist, spy.id, "hack", intent.index, Config.Heist, 1)
	elseif intent.kind == "crack" then
		Crowd.hold(activeCrowd, spy.agent)
		local rookieMul = if humanCount() > 0 then Config.Bots.RookieCrackMultiplier else 1
		Heist.begin(activeHeist, spy.id, "crack", 0, Config.Heist, rookieMul)
	elseif intent.kind == "extract" then
		Crowd.hold(activeCrowd, spy.agent)
		Heist.begin(activeHeist, spy.id, "extract", 1, Config.Heist, 1)
	elseif intent.kind == "pickup" then
		processHeistEvents(Heist.pickup(activeHeist, spy.id, Config.Heist))
	elseif intent.kind == "tranq" then
		useGadget(spy, "tranq")
	elseif intent.kind == "decoy" then
		useGadget(spy, "decoy")
	elseif intent.kind == "emp" then
		useGadget(spy, "emp")
	elseif intent.kind == "still" then
		Crowd.hold(activeCrowd, spy.agent)
	elseif intent.kind == "blend" and spy.agent.state == "hold" then
		Crowd.resume(activeCrowd, spy.agent)
	end
end

local turretRay = RaycastParams.new()
turretRay.FilterType = Enum.RaycastFilterType.Exclude
turretRay.RespectCanCollide = true

local function turretSight(turret: WorldBuilder.TurretHandle, spy: SpyEntity): Turret.Sight?
	local pos = getSpyPosition(spy)
	local hs = activeHeist.spies[spy.id]
	if not pos or not hs then
		return nil
	end
	local way = pos - turret.position
	local dist = way.Magnitude
	local clear = false
	if dist <= Config.Combat.TurretRange then
		local hit = workspace:Raycast(turret.position, way, turretRay)
		clear = hit == nil or (hit.Position - turret.position).Magnitude > dist - 2.5
	end
	return {
		revealed = spy.suspicion.exposed > 0
			or (not spy.disguised and os.clock() - (spy.lastShot or -99) < Config.Combat.TurretActiveSeconds),
		downed = hs.downed,
		safe = os.clock() < (spy.safeUntil or 0),
		clear = clear,
		dist = dist,
		drop = way.Y,
		aimed = turret.aimed or 0,
	}
end

local turretFilterAt = 0
local turretFilterCount = -1

local function hideTurretLaser(laser: BasePart)
	if laser.Transparency ~= 1 then
		laser.Transparency = 1
	end
end

local function updateTurrets(dt: number)
	-- Nobody shoots in the dark, at a photograph, or once the night is decided.
	local blackout = activeHeist.blackoutLeft > 0 or photo.phase == "open" or not Heist.active(activeHeist)
	local anyTarget = false
	if not blackout then
		for _, spy in spies do
			if not spy.disguised or spy.suspicion.exposed > 0 then
				anyTarget = true
				break
			end
		end
	end
	local anyActive = false
	for _, turret in activeHandles.turrets do
		if turret.state ~= "idle" then
			anyActive = true
			break
		end
	end
	if not anyTarget and not anyActive then
		for _, turret in activeHandles.turrets do
			hideTurretLaser(turret.laser)
		end
		return
	end
	local now = os.clock()
	local totalCount = #npcs + #activeHandles.turrets
	if now - turretFilterAt >= 0.5 or totalCount ~= turretFilterCount then
		turretFilterAt = now
		turretFilterCount = totalCount
		local people: { Instance } = {}
		for _, spy in spies do
			if spy.model then
				table.insert(people, spy.model)
			end
		end
		for _, npc in npcs do
			table.insert(people, npc.model)
		end
		for _, turret in activeHandles.turrets do
			table.insert(people, turret.head)
			table.insert(people, turret.laser)
		end
		turretRay.FilterDescendantsInstances = people
	end
	for _, turret in activeHandles.turrets do
		if turret.state == "jammed" then
			turret.timer -= dt
			hideTurretLaser(turret.laser)
			if turret.timer <= 0 then
				turret.state = "idle"
			end
		elseif blackout then
			turret.state = "idle"
			turret.targetId = nil
			turret.aimed = 0
			hideTurretLaser(turret.laser)
		elseif turret.state == "idle" then
			hideTurretLaser(turret.laser)
			if anyTarget then
				for _, spy in spies do
					if not spy.disguised or spy.suspicion.exposed > 0 then
						local sight = turretSight(turret, spy)
						if sight and Turret.sees(sight, Config.Combat) then
							turret.state = "spinup"
							turret.timer = Config.Combat.TurretSpinUp
							turret.targetId = spy.id
							turret.aimed = 0
							if spy.player then
								sendEvent(spy.player, "aimed", "")
							end
							break
						end
					end
				end
			end
		elseif turret.state == "spinup" or turret.state == "fire" then
			local target = if turret.targetId then spies[turret.targetId] else nil
			local targetPos = if target then getSpyPosition(target) else nil
			local sight = if target then turretSight(turret, target) else nil
			local order = if sight then Turret.step(sight, Config.Combat) else "lose"
			if not target or not targetPos or order ~= "aim" then
				turret.state = if order == "rest" then "jammed" else "idle"
				turret.timer = Config.Combat.TurretRestSeconds
				turret.targetId = nil
				hideTurretLaser(turret.laser)
			else
				turret.aimed = (turret.aimed or 0) + dt
				turret.head.CFrame = CFrame.lookAt(turret.position, targetPos)
				local mid = (turret.position + targetPos) / 2
				local dist = (targetPos - turret.position).Magnitude
				turret.laser.Size = Vector3.new(
					if turret.state == "fire" then 0.28 else 0.14,
					if turret.state == "fire" then 0.28 else 0.14,
					dist
				)
				turret.laser.CFrame = CFrame.lookAt(mid, targetPos)
				turret.laser.Transparency = if turret.state == "fire" then 0.1 else 0.45
				turret.timer -= dt
				if turret.timer <= 0 then
					if turret.state == "spinup" then
						turret.state = "fire"
					else
						if target.player then
							sendEvent(
								target.player,
								"shot",
								string.format("%.1f %.1f", turret.position.X, turret.position.Z)
							)
						end
						damageSpy(target, Config.Combat.TurretDamage, nil)
					end
					turret.timer = Config.Combat.TurretInterval
				end
			end
		end
	end
end

-- Guards who notice a player, once per frame per player.
local function stepGuards(spy: SpyEntity, pos: Vector3, dt: number)
	local player = spy.player
	if not player then
		return
	end
	local ctx = directorContext()
	local profile = Store.get(player)
	local rookie = profile.heists < Config.Bots.RookieHeists
	-- First heist: a slow guard walks in right after the first intel, so everyone learns the vanish.
	if spy.lessonAt and spy.lessonAt > 0 and os.clock() >= spy.lessonAt and not spy.chase then
		spy.lessonAt = -1
		local guard = Director.pickGuard(ctx, pos, 44, true, 18)
		if not guard then
			local room = Maps.roomAt(activeHandles.def, pos.X, pos.Y - 3, pos.Z)
			guard = spawnNpc("security", if room then room.id else activeHandles.def.hall.room)
		end
		if guard then
			Director.startChase(ctx, spy, guard, true, true)
			sendEvent(player, "spotted", "A guard has noticed you", nil)
		end
		return
	end
	local out = Director.stepChase(ctx, spy, pos, dt, rookie)
	if spy.chase then
		spy.suspicion.heat = math.max(spy.suspicion.heat, 62)
	end
	if out == "spotted" then
		sendEvent(player, "spotted", "A guard has noticed you", nil)
	elseif out == "sawchange" then
		sendEvent(player, "warn", "He saw you change. Hide first", nil)
	elseif out == "vanished" then
		spy.suspicion.heat = 0
		Economy.grant(profile, Config.Chase.VanishCred)
		awardProfileXp(player, Config.Chase.VanishXp)
		sendEvent(player, "ghosted", "GHOSTED", nil)
		spy.night.vanishes += 1
		pushProfile(player)
	elseif out == "lost" then
		spy.suspicion.heat = math.min(spy.suspicion.heat, 20)
		sendEvent(player, "lost", "He gave up", nil)
	elseif out == "caught" then
		if Suspicion.bump(spy.suspicion, Config.Suspicion.Max, Config.Suspicion) == "exposed" then
			revealSpy(spy, "The guard caught you")
		end
		if not rookie then
			damageSpy(spy, Config.Chase.CatchDamage, nil)
		end
	end
end

local function driveCrowdAgent(
	agent: Crowd.Agent,
	humanoid: Humanoid,
	root: BasePart,
	lastSerial: number,
	caught: boolean?
): number
	local pos = root.Position
	Crowd.sync(agent, pos.X, pos.Y - 3, pos.Z)
	local rig = root.Parent
	local pose = if agent.state ~= "stun" then nil elseif caught then "caught" else "stun"
	if rig and rig:GetAttribute("Pose") ~= pose then
		rig:SetAttribute("Pose", pose)
	end
	if agent.snap then
		agent.snap = false
		root.CFrame = CFrame.new(agent.wx, agent.wy + 3, agent.wz)
		return agent.serial
	end
	if agent.state == "walk" or agent.state == "flee" then
		humanoid.WalkSpeed = agent.speed
		if agent.serial ~= lastSerial then
			humanoid:MoveTo(Vector3.new(agent.wx, agent.wy, agent.wz))
			return agent.serial
		end
	elseif agent.state == "pause" or agent.state == "stun" or agent.state == "hold" then
		humanoid.WalkSpeed = 0
		humanoid:MoveTo(pos)
	end
	return lastSerial
end

-- The photograph --------------------------------------------------------------
local function stopWalking(humanoid: Humanoid?, root: BasePart?)
	if humanoid and root then
		humanoid:MoveTo(root.Position)
	end
end

-- The whole room holds still, except for a rival or two near a player who did not hear the photographer.
local function freezeRoom()
	for _, npc in npcs do
		stopWalking(npc.humanoid, npc.root)
		npc.lastSerial = -1
	end
	local near: { { spy: SpyEntity, dist: number } } = {}
	for _, spy in spies do
		if spy.bot or spy.autopilot then
			stopWalking(spy.humanoid, spy.root)
			spy.lastSerial = -1
		end
		local hs = activeHeist.spies[spy.id]
		if
			spy.bot
			and spy.root
			and spy.humanoid
			and hs
			and not hs.downed
			and not (spy.agent and spy.agent.state == "stun")
		then
			local best = math.huge
			for _, other in spies do
				local at = if other.player then getSpyPosition(other) else nil
				if at and math.abs(at.Y - spy.root.Position.Y) < 8 then
					best = math.min(best, (at - spy.root.Position).Magnitude)
				end
			end
			if best <= Config.Photo.Reach then
				table.insert(near, { spy = spy, dist = best })
			end
		end
	end
	table.sort(near, function(a: { spy: SpyEntity, dist: number }, b: { spy: SpyEntity, dist: number })
		return a.dist < b.dist
	end)
	for i = 1, math.min(Config.Photo.Walkers, #near) do
		local spy = near[i].spy
		local root, humanoid = spy.root, spy.humanoid
		if root and humanoid then
			-- He goes where there is room to go.
			local params = RaycastParams.new()
			params.FilterType = Enum.RaycastFilterType.Exclude
			params.FilterDescendantsInstances = { spy.model :: any }
			local look = root.CFrame.LookVector
			local best, bestLen = look, -1
			for turn = 0, 7 do
				local a = turn * math.pi / 4
				local way = CFrame.Angles(0, if turn % 2 == 0 then a / 2 else -(a + math.pi / 4) / 2, 0) * look
				local hit = workspace:Raycast(root.Position, way * 12, params)
				local len = if hit then hit.Distance else 12
				if len > bestLen + 2 then
					best, bestLen = way, len
				end
			end
			humanoid.WalkSpeed = 8
			humanoid:MoveTo(root.Position + best * math.max(4, bestLen - 2))
		end
	end
end

local function develop()
	local rivals = 0
	for _, spy in spies do
		local hs = activeHeist.spies[spy.id]
		local up = hs ~= nil and not hs.downed
		if up and Photo.blurred(photo, spy.id, Config.Photo) then
			spy.caughtUntil = os.clock() + Config.Photo.HoldRival
		end
		if up and spy.bot and Photo.blurred(photo, spy.id, Config.Photo) then
			rivals += 1
			broadcastPing(spy.model, getSpyPosition(spy), "moved", Config.Photo.HoldRival)
			if spy.agent then
				Crowd.stun(spy.agent, Config.Photo.HoldRival)
			end
		end
		spy.lastSerial = -1
	end
	for _, spy in spies do
		local player = spy.player
		local hs = activeHeist.spies[spy.id]
		if player then
			-- The shutter opened for everybody, so everybody gets a flash.
			if not hs or hs.downed or spy.autopilot then
				sendEvent(player, "flash", "none|" .. rivals, nil)
			elseif Photo.blurred(photo, spy.id, Config.Photo) then
				local rookie = Store.get(player).heists < Config.Bots.RookieHeists
				sendEvent(player, "flash", "moved|" .. rivals, nil)
				broadcastPing(spy.model, getSpyPosition(spy), "moved", Config.Photo.HoldRival)
				local heat = if rookie then Config.Photo.RookieHeat else Config.Photo.Heat
				if Suspicion.bump(spy.suspicion, heat, Config.Suspicion) == "exposed" then
					revealSpy(spy, "You moved in the picture")
				end
			else
				Economy.grant(Store.get(player), Config.Photo.Cred)
				sendEvent(player, "flash", "still|" .. rivals, nil)
				pushProfile(player)
			end
		end
	end
end

local function stepPhoto(dt: number)
	if not Heist.active(activeHeist) then
		photo.phase = "idle"
		return
	end
	local busy = activeHeist.blackoutLeft > 0
	for _, spy in spies do
		local hs = activeHeist.spies[spy.id]
		if hs and spy.player and (spy.chase or spy.suspicion.exposed > 0 or hs.downed) then
			busy = true
		end
		local at = if photo.phase == "open" then getSpyPosition(spy) else nil
		if hs and (hs.downed or os.clock() < (spy.safeUntil or 0)) then
			photo.from[spy.id] = nil -- the trip from the floor back to the spawn is not moving
		elseif at then
			Photo.watch(photo, spy.id, at.X, at.Z, Config.Photo)
		end
	end
	local event = Photo.step(photo, activeHeist.clock, dt, busy, Config.Photo)
	if event == "pose" then
		broadcastEvent("pose", tostring(Config.Photo.Pose), nil)
	elseif event == "open" then
		broadcastEvent("shutter", tostring(Config.Photo.Shutter), nil)
		freezeRoom()
	elseif event == "flash" then
		develop()
	end
end

local function closestPromptLabel(spy: SpyEntity): (string, string, Vector3?)
	local pos = getSpyPosition(spy)
	if not pos or inIntermission then
		return "", "", nil
	end
	local hs = activeHeist.spies[spy.id]
	if not hs then
		return "", "", nil
	end
	if hs.package then
		for _, extract in activeHandles.extracts do
			if
				(extract.position - pos).Magnitude <= Config.InteractRange + 2
				and math.abs(extract.position.Y - pos.Y) < 6
			then
				return "SLIP OUT", "Carry the case to the car", extract.position
			end
		end
	end
	local rival = caughtRival(spy, pos, Config.InteractRange)
	if rival then
		return "TAKE THE MASK", rival.name, getSpyPosition(rival)
	end
	if activeHeist.packageState == "dropped" and packageDropPosition then
		if (packageDropPosition - pos).Magnitude <= Config.InteractRange then
			return "GRAB THE CASE", "", packageDropPosition
		end
	end
	if activeHeist.vaultOpen and activeHeist.packageState == "vault" then
		if (activeHandles.vault.position - pos).Magnitude <= Config.InteractRange + 2 then
			if hs.intel >= Config.Heist.CrackIntelRequired then
				return "CRACK THE VAULT", "", activeHandles.vault.position
			end
			return "", "Bring 2 intel", activeHandles.vault.position
		end
	end
	if activeHeist.gala and not bonusVaultCracked then
		if (activeHandles.bonusVault.position - pos).Magnitude <= Config.InteractRange + 2 then
			return "OPEN THE GALA SAFE", "", activeHandles.bonusVault.position
		end
	end
	for _, term in activeHandles.terminals do
		if (activeHeist.terminals[term.index] or 0) <= 0 then
			if (term.position - pos).Magnitude <= Config.InteractRange and math.abs(term.position.Y - pos.Y) < 5 then
				return "LIFT THE INTEL", tostring(term.yield), term.position
			end
		end
	end
	local def = agentDef(spy.agentId)
	local bestAt, bestRole, bestD = nil, "guest", def.copyRange + 0.01
	for _, npc in npcs do
		local d = (npc.root.Position - pos).Magnitude
		if d < bestD and math.abs(npc.root.Position.Y - pos.Y) < 5 then
			bestAt, bestRole, bestD = npc.root.Position, npc.look.role, d
		end
	end
	if bestAt then
		return "STEAL THIS LOOK", (Director.RoleNames :: any)[bestRole] or "GUEST", bestAt
	end
	return "", "", nil
end

local function broadcastSnapshots()
	-- Visual terminal & extract updates.
	for _, term in activeHandles.terminals do
		local ready = (activeHeist.terminals[term.index] or 0) <= 0
		if term.screen:GetAttribute("Ready") ~= ready then
			term.screen:SetAttribute("Ready", ready)
			term.screen.Color = if ready then Color3.fromRGB(255, 186, 84) else Color3.fromRGB(74, 60, 58)
		end
	end
	local extractActive = activeHeist.phase == "extract"
	for _, extract in activeHandles.extracts do
		if extract.pad:GetAttribute("Active") ~= extractActive then
			extract.pad:SetAttribute("Active", extractActive)
		end
	end

	for _, player in Players:GetPlayers() do
		local spy = spies[spyIdForPlayer(player)]
		if spy then
			local hs = activeHeist.spies[spy.id]
			local pos = getSpyPosition(spy)
			local room = if pos then Maps.roomAt(activeHandles.def, pos.X, pos.Y - 3, pos.Z) else nil
			local zone = if room then room.zone else "public"
			local trespassing = not Crowd.zoneAllowed(spy.look.role, zone)
			local promptLabel, promptHint, promptPos = closestPromptLabel(spy)
			local goal = Director.goal(directorContext(), spy, pos)
			if pos and goal.pos then
				local to = Vector3.new(goal.pos[1], goal.pos[2], goal.pos[3])
				goal.via = Director.via(directorContext(), pos, to)
				goal.path = Director.stairway(directorContext(), pos, to)
			end
			local chase = spy.chase
			local nowClock = os.clock()
			local cooldowns: { [string]: number } = {}
			for _, gId in Config.GadgetOrder do
				cooldowns[gId] = math.max(0, (spy.cooldowns[gId] or 0) - nowClock)
			end
			remoteState:FireClient(player, {
				phase = if inIntermission then "intermission" else activeHeist.phase,
				phaseLeft = if inIntermission
					then intermissionLeft
					else (if activeHeist.phase == "extract"
						then activeHeist.extractLeft
						else math.max(0, Config.Heist.DurationSeconds - activeHeist.clock)),
				mapId = activeMapId,
				mapName = activeHandles.def.name,
				gala = activeHeist.gala or isGalaNow(),
				banked = activeHeist.banked,
				vaultThreshold = Config.Heist.VaultIntelThreshold,
				vaultOpen = activeHeist.vaultOpen,
				packageState = activeHeist.packageState,
				carrier = if activeHeist.carrier and spies[activeHeist.carrier]
					then spies[activeHeist.carrier].name
					else nil,
				intel = if hs then hs.intel else 0,
				carrying = if hs then hs.package else false,
				downed = if hs then hs.downed else false,
				channel = if hs then hs.channel else nil,
				channelLeft = if hs then hs.channelLeft else 0,
				heat = spy.suspicion.heat,
				exposed = spy.suspicion.exposed,
				health = spy.health,
				safe = math.max(0, (spy.safeUntil or 0) - nowClock),
				role = spy.look.role,
				zone = zone,
				roomName = if room then room.name else "Safehouse",
				trespassing = trespassing,
				sprinting = spy.sprinting,
				autopilot = spy.autopilot,
				prompt = promptLabel,
				promptHint = promptHint,
				cooldowns = cooldowns,
				spiesAlive = #activeHeist.order,
				npcCount = #npcs,
				blackout = activeHeist.blackoutLeft > 0,
				goal = goal,
				promptPos = if promptPos then { promptPos.X, promptPos.Y, promptPos.Z } else nil,
				chase = if chase
					then {
						stage = chase.state.stage,
						seen = chase.seen,
						hidden = chase.hidden,
						guard = chase.guard.model,
					}
					else nil,
				copies = if hs then hs.score.copies else 0,
			})
		end
	end
end

local function pushTradeState(player: Player)
	local session = activeTrades[player.UserId]
	if not session then
		remoteTradeState:FireClient(player, { active = false })
		return
	end
	local me, other = Trade.side(session, player.UserId)
	if not me or not other then
		remoteTradeState:FireClient(player, { active = false })
		return
	end
	local otherOutfits: { Economy.Outfit } = {}
	local otherName = "Bot Fence"
	if other.user == FENCE_USER_ID then
		otherOutfits = fenceWardrobe.outfits
	else
		local otherPlayer = Players:GetPlayerByUserId(other.user)
		if otherPlayer then
			otherName = otherPlayer.DisplayName
			otherOutfits = Store.get(otherPlayer).outfits
		end
	end
	remoteTradeState:FireClient(player, {
		active = true,
		partnerName = otherName,
		myOffer = me.offer,
		otherOffer = other.offer,
		myLocked = me.locked,
		otherLocked = other.locked,
		myConfirmed = me.confirmed,
		otherConfirmed = other.confirmed,
		otherOutfits = otherOutfits,
		done = session.done,
	})
end

local function handleTrade(player: Player, payload: any)
	if type(payload) ~= "table" or isRateLimited(player.UserId, "trade", 0.12) then
		return
	end
	local action = payload.action
	local userId = player.UserId

	if action == "startFence" then
		local session = Trade.new(userId, FENCE_USER_ID)
		-- Bot Fence offers its first outfit right away so solo players can see a fair swap!
		if #fenceWardrobe.outfits > 0 then
			Trade.setOffer(session, FENCE_USER_ID, { fenceWardrobe.outfits[1].uid }, fenceWardrobe)
		end
		activeTrades[userId] = session
		pushTradeState(player)
		return
	elseif action == "startPlayer" then
		local targetId = payload.targetUserId
		if type(targetId) ~= "number" or targetId == userId then
			return
		end
		local otherPlayer = Players:GetPlayerByUserId(targetId)
		if not otherPlayer then
			return
		end
		local session = Trade.new(userId, targetId)
		activeTrades[userId] = session
		activeTrades[targetId] = session
		pushTradeState(player)
		pushTradeState(otherPlayer)
		return
	end

	local session = activeTrades[userId]
	if not session then
		return
	end
	local _, other = Trade.side(session, userId)
	local otherPlayer = if other and other.user ~= FENCE_USER_ID then Players:GetPlayerByUserId(other.user) else nil

	if action == "cancel" then
		activeTrades[userId] = nil
		if other and other.user ~= FENCE_USER_ID then
			activeTrades[other.user] = nil
		end
		pushTradeState(player)
		if otherPlayer then
			pushTradeState(otherPlayer)
		end
		return
	elseif action == "setOffer" and type(payload.uids) == "table" then
		local profile = Store.get(player)
		local wardrobe: Trade.Wardrobe =
			{ outfits = profile.outfits, equipped = profile.equipped, nextUid = profile.nextUid }
		local ok, err = Trade.setOffer(session, userId, payload.uids, wardrobe)
		if not ok and err then
			sendEvent(player, "warn", "Offer rejected: " .. err, Color3.fromRGB(255, 160, 80))
		end
	elseif action == "lock" then
		Trade.lock(session, userId)
		if other and other.user == FENCE_USER_ID then
			Trade.lock(session, FENCE_USER_ID)
		end
	elseif action == "confirm" then
		Trade.confirm(session, userId)
		if other and other.user == FENCE_USER_ID then
			Trade.confirm(session, FENCE_USER_ID)
		end
		if Trade.ready(session) then
			local profileA = Store.get(player)
			local wardA: Trade.Wardrobe =
				{ outfits = profileA.outfits, equipped = profileA.equipped, nextUid = profileA.nextUid }
			local wardB: Trade.Wardrobe
			if other and other.user == FENCE_USER_ID then
				wardB = fenceWardrobe
			elseif otherPlayer then
				local profileB = Store.get(otherPlayer)
				wardB = { outfits = profileB.outfits, equipped = profileB.equipped, nextUid = profileB.nextUid }
			else
				return
			end
			local swapped = Trade.execute(session, wardA, wardB)
			if swapped then
				profileA.equipped = wardA.equipped
				profileA.nextUid = wardA.nextUid
				Store.save(player)
				pushProfile(player)
				sendEvent(player, "trade", "Trade complete!", Color3.fromRGB(90, 240, 155))
				if otherPlayer then
					local profileB = Store.get(otherPlayer)
					profileB.equipped = wardB.equipped
					profileB.nextUid = wardB.nextUid
					Store.save(otherPlayer)
					pushProfile(otherPlayer)
					sendEvent(otherPlayer, "trade", "Trade complete!", Color3.fromRGB(90, 240, 155))
					activeTrades[otherPlayer.UserId] = nil
				end
				activeTrades[userId] = nil
			end
		end
	end

	pushTradeState(player)
	if otherPlayer then
		pushTradeState(otherPlayer)
	end
end

local function handleMeta(player: Player, payload: any)
	if type(payload) ~= "table" or isRateLimited(player.UserId, "meta", 0.1) then
		return
	end
	local profile = Store.get(player)
	local currentTime = Store.now(player)
	local action = payload.action

	if action == "ready" then
		-- Once every player has pressed the button the doors open at once.
		local me = spies[spyIdForPlayer(player)]
		if inIntermission and me then
			me.ready = true
			local waiting = 0
			for _, spy in spies do
				if spy.player and not spy.ready then
					waiting += 1
				end
			end
			if waiting == 0 then
				intermissionLeft = math.min(intermissionLeft, Config.Heist.DoorsSeconds)
			end
			for _, spy in spies do
				if spy.player then
					sendEvent(spy.player, "ready", tostring(waiting), nil)
				end
			end
		end
		return
	elseif action == "equip" and type(payload.uid) == "string" then
		Economy.equip(profile, payload.uid)
		local spy = spies[spyIdForPlayer(player)]
		if spy and spy.model and (inIntermission or not spy.disguised or spy.arrived) then
			local look, mutId = outfitLook(profile)
			if spy.arrived then
				spy.look, spy.mutationId = look, mutId
			end
			Rig.applyLook(spy.model, look, mutId)
		end
	elseif action == "buyOffer" and type(payload.offerId) == "string" then
		local merchantIdx = Events.merchantIndex(currentTime, Config.Economy.MerchantRotateSeconds)
		local offers = Economy.merchantStock(merchantIdx, economyCatalog, Config.Economy, Config.Mutation, Rng.hash)
		local ok, reason, outfit = Economy.buyOffer(profile, merchantIdx, offers, payload.offerId)
		if ok and outfit then
			sendEvent(player, "buy", "Purchased outfit!", Color3.fromRGB(255, 215, 85))
		elseif reason then
			sendEvent(player, "warn", "Cannot buy: " .. reason, Color3.fromRGB(255, 160, 80))
		end
	elseif action == "collectDrives" then
		local rewards =
			Economy.collectDrives(profile, currentTime, rand, economyCatalog, Config.Economy, Config.Mutation)
		if #rewards > 0 then
			local totalCred = 0
			for _, reward in rewards do
				totalCred += reward.cred
			end
			sendEvent(
				player,
				"rack",
				string.format("Decrypted %d drive(s): +%d Cred!", #rewards, totalCred),
				Color3.fromRGB(95, 225, 255)
			)
		else
			sendEvent(player, "hint", "No decrypted drives ready yet.", Color3.fromRGB(200, 205, 215))
		end
	elseif action == "buyRackSlot" then
		if Economy.buyRackSlot(profile, Config.Economy) then
			sendEvent(player, "buy", "Expanded Decrypt Rack!", Color3.fromRGB(95, 225, 255))
		else
			sendEvent(player, "warn", "Need more Cred or max slots reached.", Color3.fromRGB(255, 160, 80))
		end
	elseif action == "reroll" and type(payload.uid) == "string" then
		local ok, mutId = Economy.reroll(profile, payload.uid, rand, Config.Economy, Config.Mutation)
		if ok then
			sendEvent(
				player,
				"mutation",
				if mutId then "Rerolled: " .. (mutationName(mutId) or mutId) else "No mutation this roll.",
				Rig.mutationColor(mutId) or Color3.fromRGB(200, 205, 215)
			)
		end
	elseif action == "claimWeekly" then
		local week = Events.weekIndex(currentTime, Config.Events)
		local contract = Events.contract(week, Rng.hash)
		local ok, outfit = Economy.claimWeekly(
			profile,
			week,
			contract.stat,
			contract.target,
			contract.cred,
			rand,
			economyCatalog,
			Config.Mutation
		)
		if ok then
			sendEvent(
				player,
				"weekly",
				string.format(
					"Case File claimed! +%d Cred %s",
					contract.cred,
					if outfit then "+ Mutated Outfit!" else ""
				),
				Color3.fromRGB(255, 215, 85)
			)
		end
	elseif action == "selectAgent" and type(payload.agentId) == "string" then
		local def = agentDef(payload.agentId)
		local unlocked = profile.rank >= def.unlockRank
			and Events.accountDay(currentTime, profile.firstJoin) >= def.unlockDay
		if unlocked then
			profile.agent = def.id
			local spy = spies[spyIdForPlayer(player)]
			if spy then
				spy.agentId = def.id
			end
			sendEvent(player, "agent", "Switched agent to " .. def.name, Color3.fromRGB(130, 220, 255))
		else
			sendEvent(
				player,
				"locked",
				string.format("%s requires Rank %d / Day %d", def.name, def.unlockRank, def.unlockDay),
				Color3.fromRGB(255, 175, 85)
			)
		end
	elseif action == "selectMap" and type(payload.mapId) == "string" then
		local mapDef = Maps.get(payload.mapId)
		if Events.accountDay(currentTime, profile.firstJoin) >= mapDef.unlockDay then
			startHeist(mapDef.id)
		else
			sendEvent(
				player,
				"locked",
				string.format("%s unlocks on Day %d!", mapDef.name, mapDef.unlockDay),
				Color3.fromRGB(255, 175, 85)
			)
		end
	elseif action == "stubPurchase" and type(payload.productId) == "string" then
		for _, product in Config.Monetization.Products do
			if product.id == payload.productId then
				if Economy.grantProduct(profile, product, Config.Economy) then
					sendEvent(player, "shop", "Unlocked (Studio stub): " .. product.name, Color3.fromRGB(255, 215, 85))
				else
					sendEvent(player, "hint", "Already owned: " .. product.name, Color3.fromRGB(200, 205, 215))
				end
				break
			end
		end
	end

	Store.save(player)
	pushProfile(player)
end

-- Somebody walked in: if they have been away and have an open file, their rival has written.
local function telegram(player: Player)
	local note = Dossier.telegram(Store.get(player).dossier, Store.away(player), Config.Heist.TelegramAfter)
	telegramId += 1
	telegrams[player.UserId] = if note
		then { id = telegramId, name = note.name, you = note.you, them = note.them }
		else nil :: any
end

local function handleTester(player: Player, payload: any)
	if not RunService:IsStudio() or type(payload) ~= "table" then
		return
	end
	local action = payload.action
	local profile = Store.get(player)

	if action == "skipTime" and type(payload.seconds) == "number" then
		Store.shiftPlayer(player, payload.seconds)
		Store.shiftGlobal(payload.seconds)
		sendEvent(
			player,
			"tester",
			string.format("Skipped +%d h", math.floor(payload.seconds / 3600)),
			Color3.fromRGB(165, 210, 255)
		)
	elseif action == "grantCred" then
		Economy.grant(profile, payload.amount or 1000)
		sendEvent(player, "tester", "Granted +1000 Cred", Color3.fromRGB(255, 220, 85))
	elseif action == "grantDrive" then
		Economy.addDrive(profile, Store.now(player), rand, Config.Economy)
		sendEvent(player, "tester", "Added encrypted drive to Rack", Color3.fromRGB(95, 225, 255))
	elseif action == "grantOutfit" then
		local saved = profile.pity
		profile.pity = Config.Mutation.PityCopies
		local mutId = Economy.rollMutation(profile, rand, true, Config.Mutation)
		profile.pity = saved
		local outfit = Economy.addOutfit(profile, "opera", mutId)
		broadcastEvent(
			"mutation",
			string.format(
				"★ %s received %s %s (Tester)!",
				player.DisplayName,
				mutationName(outfit.mutation) or "",
				outfit.base
			),
			Rig.mutationColor(outfit.mutation)
		)
	elseif action == "grantXp" then
		awardProfileXp(player, Progression.xpToNext(profile.rank, Config.Progression))
	elseif action == "jumpStage" then
		local stage = payload.stage
		if stage == "rank1" then
			profile.rank = 1
			profile.xp = 0
			profile.rankSeen = 1
		elseif stage == "rank3" then
			profile.rank = 3
			grantRankUnlocks(player, profile)
		elseif stage == "rank5" then
			profile.rank = 5
			grantRankUnlocks(player, profile)
		elseif stage == "day4" then
			profile.firstJoin = Store.now(player) - 4 * 86400
			sendEvent(player, "tester", "Day 4 unlocked: Observatory + Agent Moth!", Color3.fromRGB(140, 220, 255))
		elseif stage == "max" then
			profile.rank = Config.Progression.MaxRank
			grantRankUnlocks(player, profile)
		end
	elseif action == "triggerGala" then
		forcedGalaUntil = Store.globalNow() + 600
		startHeist(activeMapId)
	elseif action == "triggerBlackout" then
		activeHeist.blackoutAt = activeHeist.clock
	elseif action == "triggerToast" then
		Crowd.setToast(activeCrowd, activeHandles.def.rooms[2].id)
		broadcastEvent("toast", "GALA TOAST triggered!", Color3.fromRGB(240, 195, 95))
	elseif action == "triggerPhoto" then
		if photo.phase == "idle" and Heist.active(activeHeist) then
			photo.nextAt = 0
			photo.waited = Config.Photo.Patience
		end
	elseif action == "openVault" then
		activeHeist.banked = Config.Heist.VaultIntelThreshold
	elseif action == "spawnBot" then
		local slot = 1
		while spies["bot_" .. slot] do
			slot += 1
		end
		spawnBotSpy(slot)
	elseif action == "removeBot" then
		for id, spy in spies do
			if spy.bot then
				if spy.model then
					spy.model:Destroy()
				end
				if spy.agent then
					Crowd.remove(activeCrowd, spy.agent)
				end
				Heist.leave(activeHeist, id)
				spies[id] = nil
				break
			end
		end
	elseif action == "switchMap" then
		local nextMap = if activeMapId == "glasshouse" then "observatory" else "glasshouse"
		startHeist(nextMap)
	elseif action == "endHeist" then
		finishHeistAndEnterIntermission()
	elseif action == "unmasking" then
		-- The end of the night with people who really are on the floor, without waiting for them to walk by.
		local spy = spies[spyIdForPlayer(player)]
		if spy and not inIntermission then
			local watch = Dossier.night()
			local count = 0
			for _, other in spies do
				if other.bot and count < 2 then
					count += 1
					for _ = 1, ({ 14, 9 })[count] do
						Dossier.tick(
							watch,
							{ { id = other.id, name = other.name, look = Looks.encode(other.look), dist = 5 } },
							true,
							1
						)
					end
				end
			end
			if npcs[1] then
				for _ = 1, 31 do
					Dossier.tick(watch, { { id = "g", look = Looks.encode(npcs[1].look), dist = 5 } }, true, 1)
				end
			end
			spy.watch = watch
			finishHeistAndEnterIntermission()
		end
	elseif action == "timeAway" then
		if profile.dossier.open == "" then
			profile.dossier = Dossier.book({
				open = "Magpie",
				cover = 24,
				nights = 3,
				files = { Magpie = { you = 1, them = 2, known = 2 } },
			})
		end
		Store.leave(player, 8 * 3600)
		telegram(player)
	elseif action == "rejoin" then
		Store.reload(player)
		sendEvent(
			player,
			"tester",
			"Simulated leave & rejoin (saved, cleared, reloaded).",
			Color3.fromRGB(185, 220, 255)
		)
	elseif action == "resetProfile" then
		Store.reset(player)
		sendEvent(player, "tester", "Profile reset to fresh player.", Color3.fromRGB(255, 140, 140))
	end

	pushProfile(player)
end

local function onCharacterAdded(player: Player, character: Model)
	local id = spyIdForPlayer(player)
	local profile = Store.get(player)
	local look, weave = arrivalLook(profile)
	Rig.applyLook(character, look, weave)
	local root = character:WaitForChild("HumanoidRootPart", 5) :: BasePart?
	local humanoid = character:WaitForChild("Humanoid", 5) :: Humanoid?
	if not root or not humanoid then
		return
	end
	humanoid.WalkSpeed = Config.Movement.WalkSpeed
	humanoid.MaxHealth = Config.Combat.MaxHealth
	humanoid.Health = Config.Combat.MaxHealth

	local spy = spies[id]
	if spy then
		spy.model = character
		spy.root = root
		spy.humanoid = humanoid
		spy.look = look
		spy.mutationId = weave
		spy.arrived = true
		spy.disguised = true
		spy.health = Config.Combat.MaxHealth
		spy.lastPosition = root.Position
	else
		local created: SpyEntity = {
			id = id,
			name = player.DisplayName,
			player = player,
			bot = false,
			model = character,
			humanoid = humanoid,
			root = root,
			agent = nil,
			look = look,
			mutationId = weave,
			arrived = true,
			disguised = true,
			suspicion = Suspicion.new(),
			health = Config.Combat.MaxHealth,
			sprinting = false,
			autopilot = false,
			autopilotAgent = nil,
			lastSerial = -1,
			cooldowns = {},
			aggro = 0,
			thinkTimer = 0,
			lastActionTime = os.clock(),
			lastLoudTime = 0,
			agentId = profile.agent,
			lastPosition = root.Position,
			lastMoveTime = os.clock(),
			droppedNotice = 0,
			night = { looks = 0, pages = 0, vanishes = 0 },
		}
		spy = created
		spies[id] = created
	end

	if not activeHeist.spies[id] then
		Heist.join(activeHeist, id, player.DisplayName, {
			bot = false,
			crew = 1,
			rookie = profile.heists < Config.Bots.RookieHeists,
			firstIntel = profile.heists == 0 and profile.stats.intel == 0,
		})
	end

	if inIntermission then
		root.CFrame = CFrame.new(safehouseSpawn)
	else
		placeSpyAtSpawn(spy)
	end
	-- The engine moves a new character to its own spot just after this event, so place it once more.
	task.delay(0.2, function()
		if spy.root == root and root.Parent and not inIntermission and not spy.autopilot then
			placeSpyAtSpawn(spy)
		end
	end)
	pushProfile(player)
end

-- Somebody walked into a party that already started. If their rival is not here, one of the others leaves
-- and the rival arrives, so the telegram and the open file tell the truth.
local function inviteRival(player: Player)
	local name = Store.get(player).dossier.open
	if name == "" or #guestList == 0 then
		return
	end
	local out: SpyEntity? = nil
	for _, spy in spies do
		if spy.name == name then
			return
		end
		if spy.bot and activeHeist.carrier ~= spy.id then
			out = spy
		end
	end
	table.insert(guestList, 1, name)
	if out then
		spies[out.id] = nil
		if out.agent then
			Crowd.remove(activeCrowd, out.agent)
		end
		if out.model then
			out.model:Destroy()
		end
		processHeistEvents(Heist.leave(activeHeist, out.id))
		refillBots()
	end
end

local function onPlayerAdded(player: Player)
	Store.load(player)
	telegram(player)
	pushProfile(player)
	player.CharacterAdded:Connect(function(character)
		if Arrival.here(player) then
			onCharacterAdded(player, character)
			return
		end
		-- Not looking yet (a pre-roll ad): they wait in the safehouse, out of the party.
		task.delay(0.2, function()
			if character.Parent and not Arrival.here(player) then
				character:PivotTo(CFrame.new(safehouseSpawn))
			end
		end)
	end)
	Arrival.when(player, function()
		inviteRival(player)
		if player.Character then
			onCharacterAdded(player, player.Character)
		end
	end)
end

local function onPlayerRemoving(player: Player)
	local id = spyIdForPlayer(player)
	local spy = spies[id]
	if spy then
		if spy.autopilotAgent then
			Crowd.remove(activeCrowd, spy.autopilotAgent)
		end
		spies[id] = nil
	end
	processHeistEvents(Heist.leave(activeHeist, id))
	activeTrades[player.UserId] = nil
	rateLimits[player.UserId] = nil
	telegrams[player.UserId] = nil
	Store.unload(player)
end

function GameService.init()
	-- Build shared StarterCharacter so players and NPCs are visually identical.
	-- People brush past each other: a crowd must never shove a player off their spot.
	PhysicsService:RegisterCollisionGroup(Rig.CROWD)
	PhysicsService:CollisionGroupSetCollidable(Rig.CROWD, Rig.CROWD, false)
	local starterCharacter = Rig.build("StarterCharacter", Looks.Catalog[1].look)
	starterCharacter.Parent = StarterPlayer

	worldRoot = Instance.new("Folder")
	worldRoot.Name = "World"
	worldRoot.Parent = workspace

	mapStorage = Instance.new("Folder")
	mapStorage.Name = "InactiveMaps"
	mapStorage.Parent = ServerStorage

	crowdFolder = Instance.new("Folder")
	crowdFolder.Name = "Crowd"
	crowdFolder.Parent = workspace

	fxFolder = Instance.new("Folder")
	fxFolder.Name = "FX"
	fxFolder.Parent = workspace

	safehouseSpawn = WorldBuilder.buildSafehouse(worldRoot)

	for _, mapDef in Maps.List do
		mapHandlesById[mapDef.id] = WorldBuilder.buildMap(mapStorage, mapDef)
		navById[mapDef.id] = Maps.buildNav(mapDef)
	end

	remoteAction = Remotes.get(ReplicatedStorage, "Action")
	remoteSprint = Remotes.get(ReplicatedStorage, "Sprint")
	remoteAutopilot = Remotes.get(ReplicatedStorage, "Autopilot")
	remoteGadget = Remotes.get(ReplicatedStorage, "Gadget")
	remoteFireLoud = Remotes.get(ReplicatedStorage, "FireLoud")
	remoteMeta = Remotes.get(ReplicatedStorage, "Meta")
	remoteTrade = Remotes.get(ReplicatedStorage, "Trade")
	remoteTester = Remotes.get(ReplicatedStorage, "Tester")
	remoteState = Remotes.get(ReplicatedStorage, "State")
	remoteEvent = Remotes.get(ReplicatedStorage, "Event")
	remoteProfile = Remotes.get(ReplicatedStorage, "Profile")
	remoteTradeState = Remotes.get(ReplicatedStorage, "TradeState")
	remotePing = Remotes.get(ReplicatedStorage, "Ping")
	remoteResults = Remotes.get(ReplicatedStorage, "Results")

	remoteAction.OnServerEvent:Connect(function(player)
		if isRateLimited(player.UserId, "action", 0.2) then
			return
		end
		local spy = spies[spyIdForPlayer(player)]
		if spy then
			handleContextAction(spy)
		end
	end)

	remoteSprint.OnServerEvent:Connect(function(player, isSprinting)
		local spy = spies[spyIdForPlayer(player)]
		if not spy or type(isSprinting) ~= "boolean" then
			return
		end
		spy.sprinting = isSprinting
		if spy.humanoid then
			spy.humanoid.WalkSpeed = if isSprinting then Config.Movement.SprintSpeed else Config.Movement.WalkSpeed
		end
	end)

	remoteAutopilot.OnServerEvent:Connect(function(player, active)
		local spy = spies[spyIdForPlayer(player)]
		if not spy or type(active) ~= "boolean" or not spy.root or inIntermission then
			return
		end
		if active and not spy.autopilot then
			local pos = spy.root.Position
			local room = Maps.roomAt(activeHandles.def, pos.X, pos.Y - 3, pos.Z)
			local roomId = if room then room.id else activeHandles.def.spawnRooms[1]
			spy.autopilot = true
			spy.autopilotAgent = Crowd.add(activeCrowd, spy.look.role, roomId, {
				kind = "spy",
				leashHome = roomId,
				x = pos.X,
				y = pos.Y - 3,
				z = pos.Z,
			})
			spy.lastSerial = -1
		elseif not active and spy.autopilot then
			spy.autopilot = false
			if spy.autopilotAgent then
				Crowd.remove(activeCrowd, spy.autopilotAgent)
				spy.autopilotAgent = nil
			end
			if spy.humanoid then
				spy.humanoid.WalkSpeed = if spy.sprinting
					then Config.Movement.SprintSpeed
					else Config.Movement.WalkSpeed
			end
		end
	end)

	remoteGadget.OnServerEvent:Connect(function(player, gadgetId)
		if type(gadgetId) ~= "string" or isRateLimited(player.UserId, "gadget", 0.2) then
			return
		end
		local spy = spies[spyIdForPlayer(player)]
		if spy then
			useGadget(spy, gadgetId)
		end
	end)

	remoteFireLoud.OnServerEvent:Connect(function(player)
		if isRateLimited(player.UserId, "loud", Config.Combat.LoudCooldown) then
			return
		end
		local spy = spies[spyIdForPlayer(player)]
		if spy then
			fireLoudPistol(spy)
		end
	end)

	remoteMeta.OnServerEvent:Connect(handleMeta)
	remoteTrade.OnServerEvent:Connect(handleTrade)
	remoteTester.OnServerEvent:Connect(handleTester)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end

	startHeist("glasshouse")

	local crowdAccumulator = 0
	local snapshotAccumulator = 0

	RunService.Heartbeat:Connect(function(dt)
		local clampedDt = math.min(dt, 0.1)
		if #Arrival.list() == 0 then
			return -- the party waits for its first guest
		end

		if inIntermission then
			intermissionLeft -= clampedDt
			if intermissionLeft <= 0 then
				startHeist(activeMapId)
			end
		else
			processHeistEvents(Heist.step(activeHeist, clampedDt, Config.Heist, Config.Rewards))
			if activeHeist.phase == "done" then
				finishHeistAndEnterIntermission()
				return
			end

			watchTimer += clampedDt
			if watchTimer >= 1 then
				watchNeighbours(watchTimer)
				watchTimer = 0
				if os.clock() - heistAt > 7 then
					readFiles()
				end
			end

			-- Periodic ping on the package carrier.
			if activeHeist.phase == "extract" and activeHeist.carrier then
				lastCarrierPing += clampedDt
				if lastCarrierPing >= Config.Heist.CarrierPingEvery then
					lastCarrierPing = 0
					local carrierSpy = spies[activeHeist.carrier]
					if carrierSpy then
						broadcastPing(carrierSpy.model, getSpyPosition(carrierSpy), "carrier", 2.5)
					end
				end
			end

			stepPhoto(clampedDt)
			crowdAccumulator += clampedDt
			if photo.phase == "open" then
				crowdAccumulator = 0 -- everybody holds the pose
			elseif crowdAccumulator >= Config.Crowd.TickSeconds then
				local stepDt = crowdAccumulator
				crowdAccumulator = 0
				Crowd.update(activeCrowd, stepDt)

				for _, npc in npcs do
					npc.lastSerial = driveCrowdAgent(npc.agent, npc.humanoid, npc.root, npc.lastSerial)
				end
				for _, spy in spies do
					if spy.bot and spy.agent and spy.model and spy.humanoid and spy.root then
						local caught = os.clock() < (spy.caughtUntil or 0)
						spy.lastSerial = driveCrowdAgent(spy.agent, spy.humanoid, spy.root, spy.lastSerial, caught)
						updateBotBrain(spy, stepDt)
					elseif spy.autopilot and spy.autopilotAgent and spy.model and spy.humanoid and spy.root then
						spy.lastSerial = driveCrowdAgent(spy.autopilotAgent, spy.humanoid, spy.root, spy.lastSerial)
					end
				end
			end

			-- Update suspicion, decoys, tripwires and turrets.
			local nowClock = os.clock()
			for _, spy in spies do
				local hs = activeHeist.spies[spy.id]
				local pos = getSpyPosition(spy)
				if hs and not hs.downed and pos then
					local speed = 0
					if spy.lastPosition then
						local delta = pos - spy.lastPosition
						speed = Vector3.new(delta.X, 0, delta.Z).Magnitude / math.max(clampedDt, 1e-3)
					end
					spy.lastPosition = pos
					if not spy.senseAt or nowClock - spy.senseAt >= 0.1 then
						spy.senseAt = nowClock
						local room = Maps.roomAt(activeHandles.def, pos.X, pos.Y - 3, pos.Z)
						spy.cachedZone = if room then room.zone else "public"
						spy.cachedWatchers = Crowd.countNear(
							activeCrowd,
							pos.X,
							pos.Y - 3,
							pos.Z,
							Config.Suspicion.WatchRadius,
							"security"
						)
					end
					local zone = spy.cachedZone or "public"
					local watchers = spy.cachedWatchers or 0
					local def = agentDef(spy.agentId)
					local outcome = Suspicion.step(spy.suspicion, {
						sprinting = speed > Config.Suspicion.CalmSpeed,
						trespassing = not Crowd.zoneAllowed(spy.look.role, zone),
						hacking = hs.channel == "hack",
						cracking = hs.channel == "crack",
						carrying = hs.package == true,
						chased = spy.chase ~= nil,
						watchers = watchers,
						sprintMul = def.sprintHeat,
					}, clampedDt, Config.Suspicion)
					local safe = nowClock < (spy.safeUntil or 0)
					if spy.player and photo.phase ~= "open" and not safe and Heist.active(activeHeist) then
						stepGuards(spy, pos, clampedDt)
					end
					if outcome == "exposed" then
						revealSpy(spy, "They saw through the disguise")
					elseif outcome == "cleared" then
						restoreDisguise(spy)
					end
				end
			end

			for i = #decoys, 1, -1 do
				if nowClock >= decoys[i].expiresAt then
					decoys[i].model:Destroy()
					table.remove(decoys, i)
				end
			end

			for i = #tripwires, 1, -1 do
				local wire = tripwires[i]
				if nowClock >= wire.expiresAt then
					wire.part:Destroy()
					table.remove(tripwires, i)
				else
					for _, spy in spies do
						if spy.id ~= wire.ownerId and spy.root then
							if (spy.root.Position - wire.position).Magnitude <= Config.Gadgets.tripwire.radius then
								if spy.agent then
									Crowd.stun(spy.agent, Config.Gadgets.tripwire.stun)
								end
								broadcastPing(spy.model, spy.root.Position, "tripwire", 3)
								wire.part:Destroy()
								table.remove(tripwires, i)
								break
							end
						end
					end
				end
			end

			updateTurrets(clampedDt)
		end

		snapshotAccumulator += clampedDt
		if snapshotAccumulator >= 0.25 then
			snapshotAccumulator = 0
			broadcastSnapshots()
		end
	end)
end

return GameService
