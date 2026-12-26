--!strict
-- Authoritative episode state machine: Intermission -> Live -> Results.
-- Manages contestants (humans + bots), rookie bracket (Co-Star + Stagehand), loot chests,
-- combat (melee, bow with soft lock-on, traps, medkits, Show Heat ramp), shrinking zone,
-- Show Director (human or bot AI) with all 5 telegraphed events, and audience voting.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local BotBrain = require(ReplicatedStorage.Shared.Sim.BotBrain)
local Director = require(ReplicatedStorage.Shared.Sim.Director)
local DirectorAI = require(ReplicatedStorage.Shared.Sim.DirectorAI)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Record = require(ReplicatedStorage.Shared.Sim.Record)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local Trailer = require(ReplicatedStorage.Shared.Sim.Trailer)
local Votes = require(ReplicatedStorage.Shared.Sim.Votes)
local Zone = require(ReplicatedStorage.Shared.Sim.Zone)

local Arrival = require(script.Parent.Arrival)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Meta = require(script.Parent.Meta)
local Net = require(script.Parent.Net)
local Rig = require(script.Parent.Rig)
local Timber = require(script.Parent.Timber)
local World = require(script.Parent.World)

local Match = {}

export type Phase = "intermission" | "live" | "results"

type Contestant = {
	id: number,
	player: Player?,
	model: Model,
	name: string,
	faction: number,
	alive: boolean,
	hp: number,
	maxHp: number,
	wood: number,
	scrap: number,
	medkits: number,
	traps: number,
	hasBow: boolean,
	sharpAxe: boolean,
	role: string, -- "human" | "bot" | "costar" | "stagehand"
	allyId: number?,
	rookie: boolean,
	aggression: number,
	kills: number,
	chests: number,
	survivedAt: number,
	placement: number,
	lastAttack: number,
	lastBow: number,
	lastDamaged: number,
	lastEncounter: number,
	rootedUntil: number,
	nextWall: number, -- when a bot may drop scenery again
	giantUntil: number,
	outfit: string,
	mutation: string?,
	lastAttackerId: number?,
	wanderSeed: number,
	firstElimAwarded: boolean,
	zoneBurn: number,
	prize: boolean,
	exit: Exit?,
}

-- How a contestant left the show, written down at the moment it happened.
type Exit = {
	by: string?,
	outfit: string?,
	mutation: string?,
	how: string,
	left: number?, -- health the attacker had left
	outside: number?, -- studs outside the ring
	at: number,
}

type Chest = {
	id: number,
	part: Part,
	pos: Vector3,
	active: boolean,
	respawnAt: number,
}

type Trap = {
	id: number,
	ownerId: number,
	faction: number,
	pos: Vector3,
	part: Part,
	armedAt: number,
}

type Projectile = {
	ownerId: number,
	faction: number,
	pos: Vector3,
	vel: Vector3,
	damage: number,
	life: number,
	part: Part,
}

type SupplyDrop = {
	pos: Vector3,
	crate: Part,
	pillar: Part,
	active: boolean,
}

local DIRECTOR_CFG: any = Config.Director
local BRAIN_CFG = BotBrain.makeCfg(Config)
local DEFAULT_GRAVITY = 196.2

local phase: Phase = "intermission"
local phaseStartedAt = 0
local phaseEndsAt = Config.Match.FirstIntermissionSeconds
local episodeCount = 0
local seated = false -- somebody has seen the title: the first show waits for that
local forcedArenaId: string? = nil
local forcedDirector: Player? = nil
local currentArena: World.Arena = nil :: any
local matchFolder: Folder? = nil
local rng = Random.new()
local simRng = Rng.new(rng:NextInteger(1, 2 ^ 30))

local contestants: { [number]: Contestant } = {}
local byPlayer: { [Player]: Contestant } = {}
local chests: { Chest } = {}
local traps: { Trap } = {}
local projectiles: { Projectile } = {}
local activeSupply: SupplyDrop? = nil
local nextId = 1
local elimOrder: { number } = {}

local directorPlayer: Player? = nil
local directorState: Director.State = Director.new(DIRECTOR_CFG)
local directorName = Config.Director.BotName
local directorTheme = "Default"

local zoneMultiplier = 1
local zoneRush = 0 -- extra seconds on the set's clock: with few people left it closes in faster
local zoneTargetMultiplier = 1
local zoneRadius = Config.Match.ArenaRadius
local lowGravityUntil = 0
local suddenDeathTelegraphUntil = 0

local ballot: Votes.Ballot? = nil
local nextBallotAt = 0
local lastHumanAt = 0 -- last moment a human was on air (contestant or director)
local encounterWindow: { number } = {}
local lastBotThink = 0
local lastBroadcast = 0
local lastResults: { [string]: any }? = nil
local primeMatch = false
local matchHumans = 0
local extraBots = 0
-- A very first episode opens quietly: a small cast and no disasters until the newcomer has won a bonk.
local opening = { calm = false, total = Config.Match.Contestants }

-- Next time on...: tonight's card, the three on offer and who pressed Roll it!
local loop = {
	card = nil :: Trailer.Card?,
	cards = {} :: { Trailer.Card },
	votes = nil :: Votes.Ballot?,
	pick = nil :: Trailer.Card?,
	rolled = {} :: { [string]: boolean },
	need = 0,
	ruleRead = false,
	rivalsRead = false,
	opened = false,
	moonUp = false,
	nextGiant = 0,
}

-- ------------------------------------------------------------------ helpers
local function nowSec(): number
	return os.clock()
end

local function matchTime(): number
	return math.max(0, nowSec() - phaseStartedAt)
end

local function modelRoot(model: Model?): BasePart?
	if not model then
		return nil
	end
	return (model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart) :: BasePart?
end

local function modelHumanoid(model: Model?): Humanoid?
	if not model then
		return nil
	end
	return model:FindFirstChildOfClass("Humanoid")
end

local function cPos(c: Contestant): Vector3?
	local root = modelRoot(c.model)
	return if root then root.Position else nil
end

local function flatDist(a: Vector3, b: Vector3): number
	local dx, dz = a.X - b.X, a.Z - b.Z
	return math.sqrt(dx * dx + dz * dz)
end

local function aliveList(): { Contestant }
	local out = {}
	for _, c in contestants do
		if c.alive then
			table.insert(out, c)
		end
	end
	return out
end

local function aliveFactions(): number
	local seen: { [number]: boolean } = {}
	local count = 0
	for _, c in contestants do
		if c.alive and not seen[c.faction] then
			seen[c.faction] = true
			count += 1
		end
	end
	return count
end

local function clearFolder()
	if matchFolder then
		matchFolder:Destroy()
		matchFolder = nil
	end
	local f = Instance.new("Folder")
	f.Name = "MatchRuntime"
	f.Parent = Workspace
	matchFolder = f
end

-- The Marsh joins the schedule once anybody in the room has been around for a few days.
local function openArenas(): { string }
	for _, pl in Players:GetPlayers() do
		local p = Data.get(pl)
		if p and Meta.accountDay(p) >= Config.Days.MarshUnlockDay then
			return { "Backlot", "Marsh" }
		end
	end
	return { "Backlot" }
end

local function ensureArena(): World.Arena
	local id = forcedArenaId or (if loop.card then loop.card.arena else "Backlot")
	return World.arenas[id] or World.arenas.Backlot
end

local function twist(): string
	return if loop.card then loop.card.twist else ""
end

local function zoneClock(): number
	return matchTime() * (if twist() == "Rush" then Config.Trailer.Twists.Rush.clock else 1) + zoneRush
end

-- Every human who wants to play has a say in when the next show rolls.
local function room(): { string }
	local ids = {}
	for _, pl in Arrival.list() do
		if not pl:GetAttribute("SitOut") then
			table.insert(ids, tostring(pl.UserId))
		end
	end
	return ids
end

local function dealNext()
	loop.cards = Trailer.deal(
		openArenas(),
		Config.Director.EventOrder,
		Config.Trailer.TwistOrder,
		Config.Trailer.Twists :: any,
		loop.card,
		simRng,
		Config.Trailer.Cards
	)
	local ids = {}
	for _, c in loop.cards do
		table.insert(ids, c.id)
	end
	loop.votes = Votes.open(ids, #ids, nowSec(), math.huge, simRng)
	loop.pick = nil
	loop.rolled = {}
end

-- The vote closes, the winning card is next.
local function lockNext()
	local v = loop.votes
	if loop.pick or not v or #loop.cards == 0 then
		return
	end
	local id = Votes.winner(v, simRng)
	for _, c in loop.cards do
		if c.id == id then
			loop.pick = c
		end
	end
end

local function teleportToHub(player: Player)
	local char = player.Character
	local spawn = World.spawn
	if not char or not spawn then
		return
	end
	local jitter = Vector3.new(rng:NextNumber(-4, 4), 4, rng:NextNumber(-4, 4))
	char:PivotTo(spawn.CFrame + jitter)
	local hum = modelHumanoid(char)
	if hum then
		hum.MaxHealth = Config.Combat.MaxHealth
		hum.Health = Config.Combat.MaxHealth
		hum.WalkSpeed = Config.Combat.WalkSpeed
	end
end

local function sendInventory(c: Contestant)
	if not c.player then
		return
	end
	Net.send(c.player, "hud", {
		hp = math.ceil(c.hp),
		maxHp = c.maxHp,
		wood = c.wood,
		scrap = c.scrap,
		medkits = c.medkits,
		traps = c.traps,
		hasBow = c.hasBow,
		sharpAxe = c.sharpAxe,
		kills = c.kills,
		alive = c.alive,
		giant = nowSec() < c.giantUntil,
		rooted = nowSec() < c.rootedUntil,
	})
end

local PROP_NAME = {
	Bow = "Plunger launcher",
	SharpAxe = "Golden mallet",
	Trap = "Banana peel",
	Medkit = "TV dinner",
} :: { [string]: string }

local function announceMatch(text: string, color: string?)
	Net.broadcast("announce", { text = text, color = color or "info" })
end

-- The client paints the big set and the stage lights; it only needs to know which theme is on.
local function applyThemeLights(themeId: string)
	Workspace:SetAttribute("ShowTheme", themeId)
end

local function resetWorldEffects()
	Workspace.Gravity = DEFAULT_GRAVITY
	lowGravityUntil = 0
	suddenDeathTelegraphUntil = 0
	if currentArena then
		World.setZone(currentArena, currentArena.radius, false)
		currentArena.zone:SetAttribute("Danger", nil)
	end
	applyThemeLights("Default")
end

-- ------------------------------------------------------------------ chests
local function spawnChest(id: number, at: Vector3?): Chest
	local pos = if at then World.ground(at) else World.randomPoint(currentArena, math.max(30, zoneRadius - 12), rng, 14)
	local part = Instance.new("Part")
	part.Name = "LootChest"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Size = Vector3.new(3.2, 2.2, 2.2)
	part.Color = Color3.fromRGB(242, 177, 52)
	part.Material = Enum.Material.SmoothPlastic
	part.CFrame = CFrame.new(pos + Vector3.new(0, 1.3, 0))
	part.Parent = matchFolder
	return { id = id, part = part, pos = pos, active = true, respawnAt = 0 }
end

local function openChest(c: Contestant, ch: Chest)
	ch.active = false
	ch.respawnAt = nowSec()
		+ (if twist() == "Refill" then Config.Trailer.Twists.Refill.seconds else Config.Match.ChestRespawnSeconds)
	ch.part:SetAttribute("Open", true)
	local got = {}
	local wood0, scrap0, med0 = c.wood, c.scrap, c.medkits
	if rng:NextNumber() < Config.Loot.Wood.chance then
		local n = rng:NextInteger(Config.Loot.Wood.min, Config.Loot.Wood.max)
		c.wood += n
		table.insert(got, `+{n} Planks`)
	end
	if rng:NextNumber() < Config.Loot.Scrap.chance then
		local n = rng:NextInteger(Config.Loot.Scrap.min, Config.Loot.Scrap.max)
		c.scrap += n
		table.insert(got, `+{n} Tape`)
	end
	if rng:NextNumber() < Config.Loot.Medkit.chance then
		c.medkits += 1
		table.insert(got, "+1 TV Dinner")
	end
	c.chests += 1
	if c.player then
		Meta.weeklyAdd(c.player, "Chests", 1)
		local msg = if #got > 0 then table.concat(got, "  ") else "+1 Planks"
		if #got == 0 then
			c.wood += 1
		end
		Net.send(c.player, "lootPop", {
			text = msg,
			pos = ch.pos + Vector3.new(0, 3, 0),
			wood = c.wood - wood0,
			scrap = c.scrap - scrap0,
			dinner = c.medkits - med0,
		})
		sendInventory(c)
	end
end

-- ------------------------------------------------------------------ combat & elimination
local function setGiant(c: Contestant, active: boolean)
	local hum = modelHumanoid(c.model)
	if active then
		c.giantUntil = nowSec() + Config.Director.Events.GiantSize.duration
		c.maxHp = Config.Combat.MaxHealth + Config.Combat.GiantBonusHealth
		c.hp = math.min(c.maxHp, c.hp + Config.Combat.GiantBonusHealth)
		if hum then
			hum.MaxHealth = c.maxHp
			hum.Health = c.hp
			hum.WalkSpeed = Config.Combat.WalkSpeed * Config.Combat.GiantSpeedMult
		end
		pcall(function()
			c.model:ScaleTo(1.55)
		end)
	else
		c.giantUntil = 0
		c.maxHp = if c.role == "stagehand" then Config.Combat.StagehandHealth else Config.Combat.MaxHealth
		c.hp = math.min(c.maxHp, c.hp)
		if hum then
			hum.MaxHealth = c.maxHp
			hum.Health = c.hp
			hum.WalkSpeed = Config.Combat.WalkSpeed
		end
		pcall(function()
			c.model:ScaleTo(1)
		end)
	end
	sendInventory(c)
end

local function eliminate(victim: Contestant, killer: Contestant?, cause: string)
	if not victim.alive then
		return
	end
	victim.alive = false
	victim.hp = 0
	victim.survivedAt = matchTime()
	table.insert(elimOrder, victim.id)
	if victim.giantUntil > 0 then
		pcall(function()
			victim.model:ScaleTo(1)
		end)
	end
	if killer and killer.id ~= victim.id then
		killer.kills += 1
		if killer.player and not killer.firstElimAwarded and killer.rookie then
			killer.firstElimAwarded = true
			Meta.toast(killer.player, `First knockout! +{Config.Rewards.FirstEliminationBonus} coins`, "gold")
		end
		sendInventory(killer)
	end
	local bot = killer ~= nil and killer.role == "bot"
	if victim.player then
		local at = cPos(victim)
		local far = if at then flatDist(at, currentArena.center) - zoneRadius else 0
		victim.exit = {
			by = if killer then killer.name else nil,
			outfit = if killer then killer.outfit else nil,
			mutation = if killer then killer.mutation else nil,
			how = cause,
			left = if killer then math.max(0, math.ceil(killer.hp)) else nil,
			outside = if far > 0 then math.ceil(far) else nil,
			at = math.floor(victim.survivedAt),
		}
		local p = Data.get(victim.player)
		if p and killer and bot then
			Record.lostTo(p, killer.name, killer.outfit)
		end
	elseif killer and killer.player and victim.role == "bot" then
		local p = Data.get(killer.player)
		local g = if p then Record.beat(p, victim.name) else nil
		if g then
			Meta.toast(killer.player, `You got {victim.name} back! You {g.you}, {victim.name} {g.them}`, "gold")
		end
	end
	local who = if killer then killer.name else cause
	Net.broadcast("knockout", {
		model = victim.model,
		by = if killer and killer.id ~= victim.id then killer.model else nil,
		name = victim.name,
		who = who,
	})
	announceMatch(`{victim.name} was bonked off air by {who}`, "elim")
	if victim.player then
		victim.player:SetAttribute("Eliminated", true)
		victim.player:SetAttribute("InMatch", false)
		Meta.toast(victim.player, "You're in the audience now. Pick the next episode!", "info")
		sendInventory(victim)
		task.defer(function()
			if victim.player and victim.player.Parent == Players then
				teleportToHub(victim.player)
			end
		end)
	else
		local hum = modelHumanoid(victim.model)
		if hum then
			hum.Health = 0
		end
		Debris:AddItem(victim.model, 1.5)
	end
	-- Keep the match snappy: check end condition right away.
	if phase == "live" and aliveFactions() <= 1 then
		Match.finish("last_standing")
	end
end

local function damageContestant(victim: Contestant, rawAmount: number, attacker: Contestant?, cause: string)
	if not victim.alive or phase ~= "live" then
		return
	end
	local amount = rawAmount
	if attacker then
		if attacker.faction == victim.faction then
			return
		end
		if
			victim.role == "stagehand"
			and attacker.id ~= victim.allyId
			and matchTime() < Config.Combat.StagehandReserved
		then
			return -- the first bonk belongs to the newcomer
		end
		local heat = Zone.heat(Config.Combat.Heat, matchTime())
		if victim.role == "stagehand" then
			amount *= Config.Combat.StagehandDamageMult
		elseif nowSec() - lastHumanAt > 3 then
			amount *= math.max(heat, 1) * Config.Combat.NoHumansDamageMult
		elseif attacker.player and not victim.player then
			amount *= math.max(heat, Config.Combat.StarHeat)
		else
			amount *= heat
		end
		if nowSec() < attacker.giantUntil then
			amount *= Config.Combat.GiantDamageMult
		end
		if attacker.role == "stagehand" then
			amount *= Config.Combat.StagehandBonkMult
		end
		victim.lastEncounter = nowSec()
		attacker.lastEncounter = nowSec()
		victim.lastAttackerId = attacker.id
		table.insert(encounterWindow, nowSec())
	end
	if victim.rookie then
		amount *= Config.Combat.RookieDamageTakenMult
	end
	amount = math.max(1, math.floor(amount + 0.5))
	local floor = if victim.rookie and matchTime() < Config.Combat.RookieFloorSeconds
		then Config.Combat.RookieFloorHealth
		else 0
	victim.hp = math.max(math.min(floor, victim.hp), victim.hp - amount)
	victim.lastDamaged = nowSec()
	local hum = modelHumanoid(victim.model)
	if hum then
		hum.Health = math.max(1, victim.hp)
	end
	local vp = cPos(victim)
	if attacker and attacker.player then
		Net.send(attacker.player, "hit", { amount = amount, pos = vp, target = victim.name, confirm = true })
	end
	if victim.player then
		Net.send(victim.player, "hit", { amount = amount, pos = vp, taken = true })
	end
	sendInventory(victim)
	if victim.hp <= 0 then
		eliminate(victim, attacker, cause)
	end
end

local function performMelee(c: Contestant, dirOverride: Vector3?)
	local t = nowSec()
	local weapon = if c.sharpAxe then Config.Combat.SharpAxe else Config.Combat.Axe
	if t - c.lastAttack < weapon.cooldown then
		return
	end
	c.lastAttack = t
	local root = modelRoot(c.model)
	if not root then
		return
	end
	local origin = root.Position
	local forward = if dirOverride then Vector3.new(dirOverride.X, 0, dirOverride.Z) else root.CFrame.LookVector
	forward = if forward.Magnitude > 0.05 then Vector3.new(forward.X, 0, forward.Z).Unit else Vector3.new(0, 0, -1)
	local best: Contestant? = nil
	local bestDist = weapon.range + 1.5
	for _, other in contestants do
		if other.id == c.id or not other.alive or other.faction == c.faction then
			continue
		end
		local op = cPos(other)
		if not op then
			continue
		end
		local delta = op - origin
		local flat = Vector3.new(delta.X, 0, delta.Z)
		local d = flat.Magnitude
		if d <= bestDist and (d < 3.2 or flat.Unit:Dot(forward) >= Config.Combat.MeleeConeDot) then
			best, bestDist = other, d
		end
	end
	if not best and c.player then
		-- a swing at close quarters always finds somebody, whichever way the camera points
		bestDist = weapon.range * 0.85
		for _, other in contestants do
			local op = if other.id ~= c.id and other.alive and other.faction ~= c.faction then cPos(other) else nil
			if op then
				local d = Vector3.new(op.X - origin.X, 0, op.Z - origin.Z).Magnitude
				if d <= bestDist then
					best, bestDist = other, d
				end
			end
		end
	end
	Net.broadcast("swing", { model = c.model, sharp = c.sharpAxe })
	-- a wall in the way goes over on whoever is behind it; with nobody near, a player can still drop one
	if c.player or (best and c.role == "bot" and t > c.nextWall) then
		local wall, side = Timber.find(origin, forward, if best then cPos(best) else nil)
		if wall then
			c.nextWall = t + Config.Timber.BotCooldown
			Timber.push(wall, side, c)
			return
		end
		if best and c.player then
			-- the same swing carries through to a countdown card behind them
			local card, way = Timber.find(origin, forward, nil, true)
			if card then
				Timber.push(card, way, c)
			end
		end
	end
	if best then
		damageContestant(best, weapon.damage, c, if c.sharpAxe then "a golden mallet" else "a foam mallet")
	end
end

-- Everybody still under a wall when it lands.
local function wallLands(d: Timber.Drop)
	local hit: { Contestant } = {}
	local by = d.by :: Contestant
	for _, c in contestants do
		local p = if c.alive and c.faction ~= by.faction and not d.chain.struck[c.id] then cPos(c) else nil
		if p and p.Y < currentArena.center.Y + 9 and Timber.under(d, p) then
			d.chain.struck[c.id] = true
			table.insert(hit, c)
		end
	end
	if #hit > 0 and by.player and by.alive then
		Net.send(by.player, "timber", { hits = #hit })
	end
	for _, c in hit do
		if not c.player then
			c.rootedUntil = math.max(c.rootedUntil, nowSec() + Config.Timber.StunSeconds)
		end
		if d.wall.card then
			damageContestant(c, Config.Timber.Card.Damage, by, "a countdown card")
		else
			damageContestant(c, Config.Timber.Damage, by, "a falling set wall")
		end
	end
end

-- A whole countdown run has gone over, wall and all.
local function runEnds(chain: Timber.Chain)
	local by = chain.by :: Contestant
	if chain.count >= 6 and by.player then
		Net.send(by.player, "timber", { run = chain.count, hits = 0 })
	end
end

local function fireBow(c: Contestant, dirOverride: Vector3?)
	if not c.hasBow then
		return
	end
	local t = nowSec()
	if t - c.lastBow < Config.Combat.Bow.cooldown then
		return
	end
	c.lastBow = t
	local root = modelRoot(c.model)
	if not root then
		return
	end
	local origin = root.Position + Vector3.new(0, 1.5, 0)
	local dir = if dirOverride and dirOverride.Magnitude > 0.05 then dirOverride.Unit else root.CFrame.LookVector
	-- Soft lock-on: bend arrow up to SoftLockDegrees toward nearest enemy in front.
	local maxAngle = math.rad(Config.Combat.SoftLockDegrees)
	local bestDir = dir
	local bestAngle = maxAngle
	for _, other in contestants do
		if other.id == c.id or not other.alive or other.faction == c.faction then
			continue
		end
		local op = cPos(other)
		if not op then
			continue
		end
		local toTarget = (op + Vector3.new(0, 1.2, 0)) - origin
		if toTarget.Magnitude <= Config.Combat.Bow.range then
			local unit = toTarget.Unit
			local ang = math.acos(math.clamp(unit:Dot(dir), -1, 1))
			if ang < bestAngle then
				bestAngle, bestDir = ang, unit
			end
		end
	end
	local arrow = Instance.new("Part")
	arrow.Name = "Arrow"
	arrow.Anchored = true
	arrow.CanCollide = false
	arrow.CanQuery = false
	arrow.Size = Vector3.new(0.25, 0.25, 2.4)
	arrow.Color = Color3.fromRGB(255, 235, 130)
	arrow.Material = Enum.Material.Neon
	arrow.CFrame = CFrame.lookAt(origin, origin + bestDir)
	arrow.Parent = matchFolder
	table.insert(projectiles, {
		ownerId = c.id,
		faction = c.faction,
		pos = origin,
		vel = bestDir * Config.Combat.Bow.speed,
		damage = Config.Combat.Bow.damage,
		life = 1.6,
		part = arrow,
	})
end

local function craftRecipe(c: Contestant, recipeId: string): boolean
	local r = (Config.Recipes :: any)[recipeId]
	if not r then
		return false
	end
	if recipeId == "Bow" and c.hasBow then
		return false
	end
	if recipeId == "SharpAxe" and c.sharpAxe then
		return false
	end
	if c.wood < r.wood or c.scrap < r.scrap then
		if c.player then
			Meta.toast(
				c.player,
				`Needs {if r.wood > 0 then r.wood .. " planks" else ""}{if r.wood > 0 and r.scrap > 0
					then " and "
					else ""}{if r.scrap > 0 then r.scrap .. " tape" else ""}`,
				"bad"
			)
		end
		return false
	end
	c.wood -= r.wood
	c.scrap -= r.scrap
	if recipeId == "Bow" then
		c.hasBow = true
		Rig.gear(c.model, c.hasBow, c.sharpAxe)
	elseif recipeId == "SharpAxe" then
		c.sharpAxe = true
		Rig.gear(c.model, c.hasBow, c.sharpAxe)
	elseif recipeId == "Medkit" then
		c.medkits += 1
	elseif recipeId == "Trap" then
		c.traps += 1
	end
	if c.player then
		Meta.toast(c.player, `{PROP_NAME[recipeId] or recipeId} ready!`, "good")
		sendInventory(c)
	end
	return true
end

local function useMedkit(c: Contestant): boolean
	if c.medkits <= 0 or c.hp >= c.maxHp then
		return false
	end
	c.medkits -= 1
	c.hp = math.min(c.maxHp, c.hp + Config.Combat.Medkit.heal)
	local hum = modelHumanoid(c.model)
	if hum then
		hum.Health = c.hp
	end
	if c.player then
		Meta.toast(c.player, `Delicious. +{Config.Combat.Medkit.heal} health`, "good")
		sendInventory(c)
	end
	return true
end

local function placeTrap(c: Contestant): boolean
	if c.traps <= 0 then
		return false
	end
	local owned = 0
	for _, tr in traps do
		if tr.ownerId == c.id then
			owned += 1
		end
	end
	if owned >= Config.Combat.Trap.maxPlaced then
		return false
	end
	local p = cPos(c)
	if not p then
		return false
	end
	c.traps -= 1
	local ground = World.ground(p)
	local disc = Instance.new("Part")
	disc.Name = "BearTrap"
	disc.Anchored = true
	disc.CanCollide = false
	disc.CanQuery = false
	disc.Shape = Enum.PartType.Cylinder
	disc.Size = Vector3.new(0.4, 4, 4)
	disc.Color = Color3.fromRGB(255, 80, 60)
	disc.Material = Enum.Material.Neon
	disc.CFrame = CFrame.new(ground + Vector3.new(0, 0.2, 0)) * CFrame.Angles(0, 0, math.rad(90))
	disc.Parent = matchFolder
	table.insert(traps, {
		id = nextId,
		ownerId = c.id,
		faction = c.faction,
		pos = ground,
		part = disc,
		armedAt = nowSec() + Config.Combat.Trap.armSeconds,
	})
	nextId += 1
	sendInventory(c)
	return true
end

-- ------------------------------------------------------------------ Director events
local function clearSupply()
	if activeSupply then
		activeSupply.crate:Destroy()
		activeSupply.pillar:Destroy()
		activeSupply = nil
	end
end

function Match.fireEvent(eventId: string, free: boolean?, sourceLabel: string?): boolean
	if phase ~= "live" then
		return false
	end
	local def = (Config.Director.Events :: any)[eventId]
	if not def then
		return false
	end
	local t = nowSec()
	if not free then
		local ok, why = Director.canFire(DIRECTOR_CFG, directorState, eventId, t)
		if not ok then
			if directorPlayer then
				Meta.toast(directorPlayer, `Not yet: {why}`, "bad")
			end
			return false
		end
	end
	Director.fire(DIRECTOR_CFG, directorState, eventId, t, free)
	local label = sourceLabel or directorName
	announceMatch(`{label}: {def.name}!`, "director")
	Net.broadcast("directorEvent", {
		id = eventId,
		name = def.name,
		by = label,
		duration = def.duration,
		free = free == true,
	})

	local function pullCastTogether(anchorOverride: Vector3?, strength: number?)
		local alive = aliveList()
		if #alive < 2 then
			return
		end
		local anchor = anchorOverride
		if not anchor then
			local sum = Vector3.zero
			local count = 0
			for _, contestant in alive do
				local pos = cPos(contestant)
				if pos then
					sum += pos
					count += 1
				end
			end
			anchor = if count > 0 then sum / count else currentArena.center
		end
		local mult = strength or 1
		local speed = Config.Zone.DisasterPullSpeed * mult
		local lift = Config.Zone.DisasterPullLift * mult
		local minGap = Config.Zone.DisasterPullMinGap
		for _, contestant in alive do
			local root = contestant.model.PrimaryPart
			if root then
				local vx, vy, vz = Zone.convergeImpulse(
					root.Position.X,
					root.Position.Z,
					(anchor :: Vector3).X,
					(anchor :: Vector3).Z,
					minGap,
					speed,
					lift
				)
				if vx ~= 0 or vz ~= 0 then
					if contestant.player then
						Net.send(contestant.player, "impulse", { vx = vx, vy = vy, vz = vz })
					else
						root.AssemblyLinearVelocity = Vector3.new(vx, vy, vz)
					end
				end
			end
		end
	end

	if eventId == "SupplyDrop" then
		clearSupply()
		local pos = World.randomPoint(currentArena, math.max(20, zoneRadius * 0.65), rng, 8)
		-- A newcomer's first parachute lands close enough to race for.
		if matchTime() < 100 then
			for _, c in contestants do
				local cp = if c.alive and c.rookie then cPos(c) else nil
				if cp then
					local inward = currentArena.center - cp
					inward = Vector3.new(inward.X, 0, inward.Z)
					local dir = if inward.Magnitude > 1 then inward.Unit else Vector3.xAxis
					pos = World.ground(cp + dir * 34)
					break
				end
			end
		end
		local pillar = Instance.new("Part")
		pillar.Name = "SupplyPillar"
		pillar.Anchored = true
		pillar.CanCollide = false
		pillar.CanQuery = false
		pillar.Shape = Enum.PartType.Cylinder
		pillar.Size = Vector3.new(120, 6, 6)
		pillar.Color = Color3.fromRGB(90, 240, 255)
		pillar.Material = Enum.Material.Neon
		pillar.Transparency = 0.55
		pillar.CFrame = CFrame.new(pos + Vector3.new(0, 60, 0)) * CFrame.Angles(0, 0, math.rad(90))
		pillar.Parent = matchFolder

		local crate = Instance.new("Part")
		crate.Name = "SupplyCrate"
		crate.Anchored = true
		crate.CanCollide = false
		crate.Size = Vector3.new(5, 4, 5)
		crate.Color = Color3.fromRGB(90, 240, 255)
		crate.Material = Enum.Material.Neon
		crate.CFrame = CFrame.new(pos + Vector3.new(0, 2.2, 0))
		crate.Parent = matchFolder
		activeSupply = { pos = pos, crate = crate, pillar = pillar, active = true }
	elseif eventId == "LowGravity" then
		Workspace.Gravity = Config.Director.LowGravity
		lowGravityUntil = t + def.duration
		pullCastTogether(nil, 0.85)
	elseif eventId == "GiantSize" then
		local alive = aliveList()
		local count = math.min(3, math.max(1, math.ceil(#alive * 0.3)))
		for i, c in alive do
			if c.rookie then
				table.remove(alive, i)
				setGiant(c, true)
				count -= 1
				break
			end
		end
		for _ = 1, count do
			if #alive == 0 then
				break
			end
			local idx = rng:NextInteger(1, #alive)
			local pick = table.remove(alive, idx) :: Contestant
			setGiant(pick, true)
		end
	elseif eventId == "MeteorShower" then
		local alive = aliveList()
		local mc = Config.Director.Meteor
		for i = 1, mc.count do
			task.delay((i - 1) * 0.65, function()
				if phase ~= "live" or not matchFolder then
					return
				end
				local anchor = currentArena.center
				if #alive > 0 then
					local pick = alive[rng:NextInteger(1, #alive)]
					local pp = cPos(pick)
					if pp then
						anchor = pp
					end
				end
				local target = World.ground(
					anchor
						+ Vector3.new(rng:NextNumber(-mc.spread, mc.spread), 0, rng:NextNumber(-mc.spread, mc.spread))
				)
				-- Telegraph ring (1.5 s before impact)
				local ring = Instance.new("Part")
				ring.Name = "MeteorTelegraph"
				ring.Anchored = true
				ring.CanCollide = false
				ring.CanQuery = false
				ring.Shape = Enum.PartType.Cylinder
				ring.Size = Vector3.new(0.3, mc.radius * 2, mc.radius * 2)
				ring.Color = Color3.fromRGB(255, 65, 35)
				ring.Material = Enum.Material.Neon
				ring.Transparency = 0.35
				ring.CFrame = CFrame.new(target + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.rad(90))
				ring.Parent = matchFolder
				Debris:AddItem(ring, mc.telegraph + 0.3)

				task.delay(mc.telegraph, function()
					if phase ~= "live" or not matchFolder then
						return
					end
					local blast = Instance.new("Part")
					blast.Name = "MeteorBlast"
					blast.Anchored = true
					blast.CanCollide = false
					blast.CanQuery = false
					blast.Shape = Enum.PartType.Ball
					blast.Size = Vector3.new(mc.radius * 2, mc.radius * 2, mc.radius * 2)
					blast.Color = Color3.fromRGB(255, 130, 30)
					blast.Material = Enum.Material.Neon
					blast.Transparency = 0.25
					blast.CFrame = CFrame.new(target + Vector3.new(0, 1.5, 0))
					blast.Parent = matchFolder
					Debris:AddItem(blast, 0.45)
					for _, c in contestants do
						if c.alive then
							local p = cPos(c)
							if p and flatDist(p, target) <= mc.radius then
								damageContestant(c, mc.damage, nil, "the meteor shower")
							end
						end
					end
					if i == 1 then
						pullCastTogether(target, 0.75)
					end
				end)
			end)
		end
	elseif eventId == "SuddenDeath" then
		-- Telegraph: pulse zone wall red for 3 s, then squeeze target radius.
		suddenDeathTelegraphUntil = t + 3
		currentArena.zone:SetAttribute("Danger", true)
		zoneTargetMultiplier = math.max(0.25, zoneTargetMultiplier * Config.Zone.SuddenDeathFactor)
		pullCastTogether(currentArena.center, 1.0)
	end
	return true
end

-- ------------------------------------------------------------------ spawning
local function makeContestant(
	name: string,
	player: Player?,
	model: Model,
	faction: number,
	role: string,
	outfit: string,
	mutation: string?,
	rookie: boolean,
	allyId: number?
): Contestant
	local id = nextId
	nextId += 1
	local maxHp = if role == "stagehand" then Config.Combat.StagehandHealth else Config.Combat.MaxHealth
	local hum = modelHumanoid(model)
	if hum then
		hum.MaxHealth = maxHp
		hum.Health = maxHp
		hum.WalkSpeed = Config.Combat.WalkSpeed
	end
	Rig.dress(model, outfit, mutation)
	local armed = twist() == "Launchers" and role ~= "stagehand"
	Rig.gear(model, armed, false)
	model:SetAttribute("ContestantId", id)
	local t = nowSec()
	local c: Contestant = {
		id = id,
		player = player,
		model = model,
		name = name,
		faction = faction,
		alive = true,
		hp = maxHp,
		maxHp = maxHp,
		wood = 0,
		scrap = 0,
		medkits = 0,
		traps = if twist() == "Peels" and role ~= "stagehand" then Config.Trailer.Twists.Peels.count else 0,
		hasBow = armed,
		sharpAxe = false,
		role = role,
		allyId = allyId,
		rookie = rookie,
		aggression = 0.25 + rng:NextNumber() * 0.65,
		kills = 0,
		chests = 0,
		survivedAt = 0,
		placement = 0,
		lastAttack = 0,
		lastBow = 0,
		lastDamaged = -100,
		lastEncounter = t,
		rootedUntil = 0,
		nextWall = t + 12,
		giantUntil = 0,
		outfit = outfit,
		mutation = mutation,
		lastAttackerId = nil,
		wanderSeed = rng:NextNumber() * math.pi * 2,
		firstElimAwarded = false,
		zoneBurn = 0,
		prize = false,
		exit = nil,
	}
	contestants[id] = c
	if player then
		byPlayer[player] = c
	end
	return c
end

local function spawnRingCF(slotIndex: number, total: number): CFrame
	local ang = (slotIndex / math.max(total, 1)) * math.pi * 2
	local raw = currentArena.center
		+ Vector3.new(math.cos(ang) * Config.Match.SpawnRingRadius, 0, math.sin(ang) * Config.Match.SpawnRingRadius)
	local ground = World.ground(raw)
	return CFrame.lookAt(ground + Vector3.new(0, 4, 0), currentArena.center + Vector3.new(0, 4, 0))
end

-- Humans get a mark with a view: walk round the ring until nothing blocks the way ahead or the camera behind.
local function humanSpawnCF(slotIndex: number, total: number): CFrame
	local step = math.pi * 2 / math.max(total, 1)
	-- open on the big painted sun, then fan out from there
	slotIndex = -math.pi / 2 / step + (slotIndex - 1) * 0.6 / step
	local base = spawnRingCF(slotIndex, total)
	local best, bestScore = base, -1
	-- the countdown cards are the view, not something in its way
	local params = RaycastParams.new()
	params.FilterDescendantsInstances = Timber.cards()
	for k = 0, 24 do
		local cf = if k == 0 then base else spawnRingCF(slotIndex + (if k % 2 == 0 then k else -k) * 0.09, total)
		-- seen from where the lens will sit, since a flat beside the camera fills the frame as surely as one ahead
		local lens = cf.Position - cf.LookVector * 17 + Vector3.new(0, 5, 0)
		local score = -0.03 * k -- the sun side wins a tie
		for _, a in { 0, 0.2, -0.2, 0.4, -0.4, 0.62, -0.62 } do
			local dir = (cf.Rotation * CFrame.Angles(0, a, 0)).LookVector
			local reach = if math.abs(a) > 0.5 then 34 else 62
			local hit = Workspace:Raycast(lens, dir * reach - Vector3.new(0, 4, 0), params)
			score += if hit then hit.Distance / reach else 1
		end
		if Workspace:Raycast(cf.Position, lens - cf.Position) then
			score -= 3
		end
		if score > bestScore then
			best, bestScore = cf, score
		end
		if score >= 6.9 then
			break
		end
	end
	return best
end

local function randomBotOutfit(): string
	return Config.CratePool[rng:NextInteger(1, #Config.CratePool)]
end

-- ------------------------------------------------------------------ lifecycle
function Match.start()
	clearFolder()
	Timber.reset()
	contestants = {}
	byPlayer = {}
	chests = {}
	traps = {}
	projectiles = {}
	activeSupply = nil
	elimOrder = {}
	ballot = nil
	encounterWindow = {}
	zoneMultiplier = 1
	zoneRush = 0
	zoneTargetMultiplier = 1
	zoneRadius = Config.Match.ArenaRadius
	lowGravityUntil = 0
	suddenDeathTelegraphUntil = 0
	episodeCount += 1

	-- The show opens exactly as the trailer promised.
	lockNext()
	loop.card = loop.pick
	currentArena = ensureArena()
	forcedArenaId = nil
	local tonight = loop.card
	if tonight and tonight.arena ~= currentArena.id then
		loop.card = Trailer.card(currentArena.id, tonight.opener, tonight.twist)
	end
	loop.ruleRead, loop.rivalsRead, loop.opened, loop.moonUp = false, false, false, false
	loop.nextGiant = Config.Trailer.Twists.Giants.every
	dealNext()
	World.setZone(currentArena, zoneRadius, true)

	-- Pick Show Director (human from queue or forced by Tester, else bot Director).
	directorPlayer = nil
	if forcedDirector and forcedDirector.Parent == Players then
		directorPlayer = forcedDirector
		forcedDirector = nil
	else
		directorPlayer = Meta.popDirector()
	end
	local perks: { [string]: boolean } = {}
	if directorPlayer then
		local p = Data.get(directorPlayer)
		directorName = directorPlayer.DisplayName
		directorTheme = if p then p.equippedTheme else "Default"
		if p then
			for _, id in p.equippedPerks do
				perks[id] = true
			end
		end
		directorPlayer:SetAttribute("IsDirector", true)
		directorPlayer:SetAttribute("InMatch", true)
		directorPlayer:SetAttribute("Eliminated", false)
	else
		directorName = Config.Director.BotName
		directorTheme = "Default"
	end
	applyThemeLights(directorTheme)
	directorState = Director.new(DIRECTOR_CFG, perks)
	directorState.lastEventAt = nowSec() - DIRECTOR_CFG.GlobalCooldown + 10

	-- Gather human contestants.
	local roster: { Player } = {}
	for _, pl in Players:GetPlayers() do
		pl:SetAttribute("Eliminated", false)
		if pl ~= directorPlayer and not pl:GetAttribute("SitOut") and pl.Character and Arrival.here(pl) then
			table.insert(roster, pl)
		end
	end
	matchHumans = #roster
	primeMatch = Meta.isPrimeTime()

	local solo = if #roster == 1 then Data.get(roster[1]) else nil
	opening.calm = solo ~= nil and solo.matches == 0
	opening.total = (if opening.calm then Config.Match.FirstContestants else Config.Match.Contestants) + extraBots
	local targetTotal = math.max(opening.total, #roster)
	local factionCounter = 1
	local rookies: { Contestant } = {}
	for i, pl in roster do
		local p = Data.get(pl)
		local isRookie = p ~= nil and p.matches < Config.Match.RookieMatches
		local outfit, mutation = "Contestant", nil
		if p and p.equipped then
			local it = Profile.findItem(p, p.equipped)
			if it then
				outfit, mutation = it.outfit, it.mutation
			end
		end
		local char = pl.Character :: Model
		char:PivotTo(humanSpawnCF(i, targetTotal))
		local c = makeContestant(pl.DisplayName, pl, char, factionCounter, "human", outfit, mutation, isRookie, nil)
		pl:SetAttribute("InMatch", true)
		pl:SetAttribute("IsDirector", false)
		factionCounter += 1
		if isRookie then
			table.insert(rookies, c)
		end
		sendInventory(c)
	end

	-- Fill empty slots with bots (and attach Co-Star + Stagehand for each rookie).
	local slot = #roster
	local names = Config.Bots.Names
	-- Rivals are booked first, in the costume they won in. Same strength as anybody else.
	local booked: { { name: string, outfit: string } } = {}
	local taken: { [string]: boolean } = {}
	for _, pl in roster do
		local p = Data.get(pl)
		local g = if p then p.grudges[p.rival] else nil
		if p and g and not taken[p.rival] and table.find(names :: any, p.rival) then
			taken[p.rival] = true
			table.insert(booked, { name = p.rival, outfit = g.outfit })
		end
	end
	-- The score each player has with this cast member, for the name tag.
	local function score(model: Model, name: string)
		for _, pl in roster do
			local p = Data.get(pl)
			local g = if p then p.grudges[name] else nil
			if g then
				model:SetAttribute("Grudge" .. pl.UserId, `YOU {g.you}, THEM {g.them}`)
			end
		end
	end
	local cursor = episodeCount
	local function nextName(): string
		for _ = 1, #names do
			cursor += 1
			local n = names[(cursor % #names) + 1]
			if not taken[n] then
				taken[n] = true
				return n
			end
		end
		return names[(cursor % #names) + 1]
	end
	for _, rookie in rookies do
		if slot < targetTotal then
			slot += 1
			local rp = cPos(rookie) or currentArena.center
			local near = World.ground(rp + Vector3.new(rng:NextNumber(-10, 10), 0, rng:NextNumber(-10, 10)))
			local model = Rig.bot("Co-Star " .. nextName(), CFrame.new(near + Vector3.new(0, 4, 0)), slot)
			Rig.parentToWorld(model, matchFolder)
			makeContestant(model.Name, nil, model, rookie.faction, "costar", "Showrunner", nil, false, rookie.id)
		end
		if slot < targetTotal then
			slot += 1
			local rp = cPos(rookie) or currentArena.center
			local dirToCenter = (currentArena.center - rp)
			dirToCenter = if dirToCenter.Magnitude > 1 then dirToCenter.Unit else Vector3.new(0, 0, -1)
			local near = World.ground(rp + dirToCenter * 22)
			local model = Rig.bot("Stagehand", CFrame.new(near + Vector3.new(0, 4, 0)), slot)
			Rig.parentToWorld(model, matchFolder)
			makeContestant(model.Name, nil, model, factionCounter, "stagehand", "Stagehand", nil, false, rookie.id)
			factionCounter += 1
		end
	end
	-- Nobody opens the show inside a player's reach: a mark near a human moves along the ring.
	local marks: { Vector3 } = {}
	for _, c in contestants do
		local at = if c.player then cPos(c) else nil
		if at then
			table.insert(marks, at)
		end
	end
	local function openMark(i: number): CFrame
		local cf = spawnRingCF(i, targetTotal)
		for k = 1, 12 do
			local near = false
			for _, at in marks do
				near = near or (at - cf.Position).Magnitude < 34
			end
			if not near then
				break
			end
			cf = spawnRingCF(i + k * 0.35, targetTotal)
		end
		table.insert(marks, cf.Position)
		return cf
	end
	while slot < targetTotal do
		slot += 1
		local rival = table.remove(booked, 1)
		local bName = if rival then rival.name else nextName()
		local model = Rig.bot(bName, openMark(slot), slot * 17 + episodeCount)
		score(model, bName)
		Rig.parentToWorld(model, matchFolder)
		local outfit = if rival then rival.outfit else randomBotOutfit()
		makeContestant(bName, nil, model, factionCounter, "bot", outfit, nil, false, nil)
		factionCounter += 1
	end

	-- Spawn loot chests.
	for i = 1, Config.Match.ChestCount do
		-- each newcomer finds their first trunk in plain sight, ahead and to the right
		local rookie = rookies[i]
		local root = if rookie then modelRoot(rookie.model) else nil
		local at = if root then (root.CFrame * CFrame.new(11, 0, -30)).Position else nil
		table.insert(chests, spawnChest(i, at))
	end

	phase = "live"
	phaseStartedAt = nowSec()
	phaseEndsAt = phaseStartedAt + Config.Match.MaxSeconds
	nextBallotAt = phaseStartedAt + Config.Votes.Interval
	lastHumanAt = phaseStartedAt
	lastResults = nil
	announceMatch(
		`Episode {episodeCount} LIVE at {currentArena.name}! Director: {directorName}{if primeMatch
			then " (PRIME TIME 2X)"
			else ""}`,
		if primeMatch then "prime" else "gold"
	)
end

function Match.finish(reason: string)
	if phase ~= "live" then
		return
	end
	phase = "results"
	phaseStartedAt = nowSec()
	phaseEndsAt = phaseStartedAt + Config.Match.ResultsSeconds
	ballot = nil

	-- Rank survivors by remaining HP (Final Bell).
	local alive: { Contestant } = aliveList()
	table.sort(alive, function(a: Contestant, b: Contestant)
		return a.hp > b.hp
	end)
	local ranked: { Contestant } = {}
	for _, c in alive do
		table.insert(ranked, c)
	end
	for i = #elimOrder, 1, -1 do
		local c = contestants[elimOrder[i]]
		if c then
			table.insert(ranked, c)
		end
	end
	for i, c in ranked do
		c.placement = i
	end

	local podium: { { name: string, kills: number, outfit: string, mutation: string? } } = {}
	for i = 1, math.min(3, #ranked) do
		table.insert(podium, {
			name = ranked[i].name,
			kills = ranked[i].kills,
			outfit = ranked[i].outfit,
			mutation = ranked[i].mutation,
		})
	end

	local otherHumans = math.max(0, matchHumans - 1)
	local coPlayBonus = math.min(Config.Rewards.CoPlayCap, otherHumans * Config.Rewards.CoPlayPerHuman)
	local episodeSeconds = 0
	for _, c in ranked do
		local t = if c.alive then Config.Match.MaxSeconds else c.survivedAt
		if t > episodeSeconds then
			episodeSeconds = t
		end
	end
	episodeSeconds = math.max(60, episodeSeconds)

	for _, c in contestants do
		if c.player and c.player.Parent == Players then
			local pay = Meta.payEpisode(c.player, {
				role = "contestant",
				placement = c.placement,
				kills = c.kills,
				survivedSeconds = if c.alive then episodeSeconds else c.survivedAt,
				episodeSeconds = episodeSeconds,
				primeTime = primeMatch,
				otherHumans = otherHumans,
				firstEverElimination = c.firstElimAwarded,
			})
			local p = Data.get(c.player)
			local exit = c.exit
			local marks, rival = nil, nil
			if p then
				marks = Record.finish(p, c.placement, c.kills)
				local g = p.grudges[p.rival]
				rival = if g then { name = p.rival, you = g.you, them = g.them, outfit = g.outfit } else nil
				p.lastShow = {
					at = Clock.now(),
					place = c.placement,
					kills = c.kills,
					by = if exit then exit.by or "" else "",
					how = if exit then exit.how else "",
					moment = Record.moment(c.placement, c.kills, c.prize, c.chests),
					arena = currentArena.id,
				}
			end
			Net.send(c.player, "results", {
				exit = exit,
				marks = marks,
				rival = rival,
				reason = reason,
				arena = currentArena.name,
				role = "contestant",
				placement = c.placement,
				kills = c.kills,
				podium = podium,
				primeTime = primeMatch,
				coPlayBonus = coPlayBonus,
				payout = pay,
			})
			c.player:SetAttribute("InMatch", false)
			c.player:SetAttribute("Eliminated", false)
			teleportToHub(c.player)
			Data.save(c.player)
		end
	end

	if directorPlayer and directorPlayer.Parent == Players then
		local pay = Meta.payEpisode(directorPlayer, {
			role = "director",
			directorEvents = directorState.eventsFired,
			episodeSeconds = episodeSeconds,
			primeTime = primeMatch,
			otherHumans = math.max(0, matchHumans),
		})
		Net.send(directorPlayer, "results", {
			reason = reason,
			arena = currentArena.name,
			role = "director",
			eventsFired = directorState.eventsFired,
			podium = podium,
			primeTime = primeMatch,
			coPlayBonus = coPlayBonus,
			payout = pay,
		})
		directorPlayer:SetAttribute("IsDirector", false)
		directorPlayer:SetAttribute("InMatch", false)
		teleportToHub(directorPlayer)
		Data.save(directorPlayer)
	end
	directorPlayer = nil

	lastResults = { podium = podium, reason = reason }
	resetWorldEffects()
	clearFolder()
	contestants = {}
	byPlayer = {}
	chests = {}
	traps = {}
	projectiles = {}
	activeSupply = nil
end

-- ------------------------------------------------------------------ step
local function stepBots(dt: number)
	local t = nowSec()
	local mt = matchTime()
	local chestPts: { BotBrain.Point } = {}
	for _, ch in chests do
		if ch.active then
			table.insert(chestPts, { x = ch.pos.X - currentArena.center.X, z = ch.pos.Z - currentArena.center.Z })
		end
	end
	local supplyPt: BotBrain.Point? = nil
	if activeSupply and activeSupply.active then
		supplyPt = {
			x = activeSupply.pos.X - currentArena.center.X,
			z = activeSupply.pos.Z - currentArena.center.Z,
		}
	end
	local shouldThink = (t - lastBotThink) >= (1 / Config.Bots.ThinkHz)
	if shouldThink then
		lastBotThink = t
	end
	if not shouldThink then
		return
	end
	for _, c in contestants do
		if not c.alive or c.player then
			continue
		end
		if t < c.rootedUntil then
			local hum = modelHumanoid(c.model)
			if hum then
				hum:Move(Vector3.zero)
			end
			continue
		end
		local pos = cPos(c)
		if not pos then
			continue
		end
		local others: { BotBrain.Other } = {}
		for _, o in contestants do
			if o.id ~= c.id and o.alive then
				local op = cPos(o)
				if op then
					table.insert(others, {
						id = o.id,
						x = op.X - currentArena.center.X,
						z = op.Z - currentArena.center.Z,
						hp = o.hp,
						faction = o.faction,
						soft = o.role == "stagehand",
					})
				end
			end
		end
		local me: BotBrain.Me = {
			id = c.id,
			x = pos.X - currentArena.center.X,
			z = pos.Z - currentArena.center.Z,
			hp = c.hp,
			maxHp = c.maxHp,
			faction = c.faction,
			aggression = c.aggression,
			sinceEncounter = t - c.lastEncounter,
			sinceDamaged = t - c.lastDamaged,
			wood = c.wood,
			scrap = c.scrap,
			medkits = c.medkits,
			traps = c.traps,
			hasBow = c.hasBow,
			sharpAxe = c.sharpAxe,
			role = c.role,
			allyId = c.allyId,
			rookie = c.rookie,
		}
		local world: BotBrain.World = {
			t = mt,
			cx = 0,
			cz = 0,
			zoneRadius = zoneRadius,
			others = others,
			chests = chestPts,
			supply = supplyPt,
			wanderSeed = c.wanderSeed,
		}
		-- the quick ones get out from under a falling wall
		local out = if c.aggression > 0.45 then Timber.escape(pos) else nil
		local runner = modelHumanoid(c.model)
		if out and runner then
			runner:MoveTo(out)
			continue
		end
		local intent = BotBrain.decide(BRAIN_CFG, me, world)
		if intent.craft then
			craftRecipe(c, intent.craft)
		end
		if intent.medkit then
			useMedkit(c)
		end
		if intent.trap then
			placeTrap(c)
		end
		local hum = modelHumanoid(c.model)
		if hum and intent.moveX and intent.moveZ then
			hum:MoveTo(currentArena.center + Vector3.new(intent.moveX, 0, intent.moveZ))
		end
		if intent.attack and intent.targetId then
			local target = contestants[intent.targetId]
			local tp = if target then cPos(target) else nil
			if tp then
				Rig.face(c.model, tp)
				local dir = (tp - pos)
				if intent.attack == "melee" then
					performMelee(c, dir)
				elseif intent.attack == "bow" then
					fireBow(c, dir)
				end
			end
		end
	end
	local _ = dt
end

local function stepProjectiles(dt: number)
	local grav = Vector3.new(0, -Config.Combat.Bow.gravity, 0)
	for i = #projectiles, 1, -1 do
		local pr = projectiles[i]
		pr.life -= dt
		pr.vel += grav * dt
		local nextPos = pr.pos + pr.vel * dt
		local hit: Contestant? = nil
		for _, c in contestants do
			if c.alive and c.id ~= pr.ownerId and c.faction ~= pr.faction then
				local cp = cPos(c)
				if cp and (cp + Vector3.new(0, 1.2, 0) - nextPos).Magnitude <= 3.1 then
					hit = c
					break
				end
			end
		end
		if hit then
			damageContestant(hit, pr.damage, contestants[pr.ownerId], "a plunger")
			pr.part:Destroy()
			table.remove(projectiles, i)
		elseif pr.life <= 0 then
			pr.part:Destroy()
			table.remove(projectiles, i)
		else
			pr.pos = nextPos
			pr.part.CFrame = CFrame.lookAt(nextPos, nextPos + pr.vel)
		end
	end
end

local function stepBroadcast()
	local t = nowSec()
	if t - lastBroadcast < 0.25 then
		return
	end
	lastBroadcast = t
	local alive = aliveList()
	local state = {
		phase = phase,
		timeLeft = math.max(0, math.ceil(phaseEndsAt - t)),
		matchSeconds = if phase == "live" then math.floor(matchTime()) else 0,
		alive = #alive,
		total = opening.total,
		arena = if currentArena then currentArena.name else "Sunset Backlot",
		arenaCenter = if currentArena then currentArena.center else Vector3.zero,
		zoneRadius = math.floor(zoneRadius),
		directorName = directorName,
		directorIsHuman = directorPlayer ~= nil,
		primeTime = Meta.isPrimeTime(),
		episode = episodeCount,
		lowGravity = t < lowGravityUntil,
	}
	if ballot then
		local counts = Votes.counts(ballot)
		state.ballot = {
			options = ballot.options,
			counts = counts,
			timeLeft = math.max(0, math.ceil(ballot.closesAt - t)),
		}
	end
	if #loop.cards > 0 and loop.votes then
		local _, n = Trailer.allRolled(loop.rolled, room())
		state.next = {
			cards = loop.cards,
			counts = Votes.counts(loop.votes),
			rolled = n,
			need = #room(),
			pick = if loop.pick and phase ~= "live" then loop.pick.id else nil,
		}
	end
	if phase == "live" and loop.card then
		state.twist = loop.card.twist
	end
	Net.broadcast("match", state)
	if directorPlayer and directorPlayer.Parent == Players then
		local events = {}
		for _, id in Config.Director.EventOrder do
			local def = (Config.Director.Events :: any)[id]
			table.insert(events, {
				id = id,
				name = def.name,
				cost = Director.cost(DIRECTOR_CFG, directorState, id),
				readyIn = math.max(0, math.ceil(Director.secondsUntilReady(DIRECTOR_CFG, directorState, id, t))),
			})
		end
		Net.send(directorPlayer, "director", {
			energy = math.floor(directorState.energy),
			maxEnergy = DIRECTOR_CFG.MaxEnergy,
			eventsFired = directorState.eventsFired,
			globalCd = math.max(0, math.ceil(DIRECTOR_CFG.GlobalCooldown - (t - directorState.lastEventAt))),
			events = events,
		})
	end
end

-- The promised opening: the host reads the house rule, says hello to a returning rival, then
-- the opening disaster goes off. The rule itself runs for the whole show.
local function stepCard(mt: number)
	local card = loop.card
	local T = Config.Trailer
	if card then
		local rule = (T.Twists :: any)[card.twist]
		if not loop.ruleRead and mt >= T.RuleAt then
			loop.ruleRead = true
			announceMatch(`House rule: {rule.line}`, "prime")
		end
		if not loop.opened and mt >= T.OpenerAt and not opening.calm then
			loop.opened = true
			Match.fireEvent(card.opener, true, "TONIGHT'S OPENER")
		end
		if card.twist == "Moon" and mt >= rule.from then
			if not loop.moonUp then
				loop.moonUp = true
				announceMatch("Moon shoes on! Low gravity until the end", "director")
			end
			Workspace.Gravity = Config.Director.LowGravity
			lowGravityUntil = math.huge
		elseif card.twist == "Giants" and mt >= loop.nextGiant then
			loop.nextGiant += rule.every
			local pool: { Contestant } = {}
			for _, c in aliveList() do
				if c.role ~= "stagehand" and c.giantUntil == 0 then
					table.insert(pool, c)
				end
			end
			if #pool > 0 then
				local c = pool[rng:NextInteger(1, #pool)]
				setGiant(c, true)
				announceMatch(`{c.name} is tonight's giant!`, "director")
			end
		end
	end
	if not loop.rivalsRead and mt >= T.RuleAt + 1.2 then
		loop.rivalsRead = true
		for pl in byPlayer do
			local p = Data.get(pl)
			local g = if p then p.grudges[p.rival] else nil
			if p and g then
				Meta.toast(pl, `{p.rival} is back! You {g.you}, {p.rival} {g.them}`, "gold")
			end
		end
	end
end

function Match.step(dt: number)
	local t = nowSec()
	if phase ~= "live" and not loop.pick and #loop.cards > 0 then
		local all = Trailer.allRolled(loop.rolled, room())
		if all then
			lockNext()
			phase = "intermission"
			phaseStartedAt = t
			phaseEndsAt = t + Config.Trailer.RollSeconds
		elseif phase == "intermission" and phaseEndsAt - t <= Config.Trailer.LockSeconds then
			lockNext()
		end
	end
	if phase == "intermission" then
		-- Everybody is still behind an ad: the show waits, and the first one also leaves them its title.
		if #Players:GetPlayers() > 0 and #Arrival.list() == 0 then
			phaseEndsAt = math.max(phaseEndsAt, t + (if episodeCount == 0 then Config.Match.TitleSeconds else 1))
		end
		if episodeCount == 0 and not seated and t - phaseStartedAt < Config.Match.HoldForTitleSeconds then
			phaseEndsAt = math.max(phaseEndsAt, t + 1)
		end
		if t >= phaseEndsAt then
			Match.start()
		end
	elseif phase == "results" then
		if t >= phaseEndsAt then
			phase = "intermission"
			phaseStartedAt = t
			phaseEndsAt = t + Config.Match.IntermissionSeconds
		end
	elseif phase == "live" then
		local mt = matchTime()
		if mt >= Config.Match.MaxSeconds then
			Match.finish("final_bell")
			stepBroadcast()
			return
		end
		-- Nobody watching a show without them: wrap up soon after the last human is out.
		local humanOnAir = directorPlayer ~= nil
		for _, c in contestants do
			if c.alive and c.player then
				humanOnAir = true
				break
			end
		end
		if humanOnAir then
			lastHumanAt = t
		elseif t - lastHumanAt >= Config.Match.WrapUpSeconds then
			Match.finish("wrap_up")
			stepBroadcast()
			return
		end
		stepCard(mt)
		-- Director energy & bot Director AI
		Director.tick(DIRECTOR_CFG, directorState, dt)
		if lowGravityUntil > 0 and t >= lowGravityUntil then
			Workspace.Gravity = DEFAULT_GRAVITY
			lowGravityUntil = 0
		end
		if suddenDeathTelegraphUntil > 0 and t >= suddenDeathTelegraphUntil then
			suddenDeathTelegraphUntil = 0
		end
		-- Zone shrink
		zoneMultiplier = Zone.approach(zoneMultiplier, zoneTargetMultiplier, dt, 4)
		zoneRush += Zone.rushDelta(Config.Zone, matchTime(), #aliveList(), dt)
		local nextZoneRadius = Zone.radius(Config.Zone, zoneClock(), zoneMultiplier)
		if math.abs(nextZoneRadius - zoneRadius) > 0.05 then
			World.setZone(currentArena, nextZoneRadius, true)
		end
		zoneRadius = nextZoneRadius

		-- Cache alive positions once per frame to avoid repeated PrimaryPart lookups.
		local alive = aliveList()
		local posOf: { [number]: Vector3 } = {}
		for _, c in alive do
			local cp = cPos(c)
			if cp then
				posOf[c.id] = cp
			end
		end

		-- Chests respawn & instant contact loot
		for _, ch in chests do
			if not ch.active and t >= ch.respawnAt then
				ch.active = true
				ch.part:SetAttribute("Open", false)
			end
			if ch.active then
				for _, c in alive do
					local cp = posOf[c.id]
					if cp and flatDist(cp, ch.pos) <= Config.Match.ChestPickupRange then
						openChest(c, ch)
						break
					end
				end
			end
		end

		-- Supply drop pickup
		if activeSupply and activeSupply.active then
			for _, c in alive do
				local cp = posOf[c.id]
				if cp and flatDist(cp, activeSupply.pos) <= 7 then
					c.prize = true
					c.hasBow = true
					c.sharpAxe = true
					c.medkits += 1
					c.wood += 2
					c.scrap += 2
					c.hp = math.min(c.maxHp, c.hp + 25)
					Rig.gear(c.model, true, true)
					if c.player then
						Meta.toast(c.player, "Jackpot! Launcher, golden mallet and a dinner", "gold")
						sendInventory(c)
					end
					announceMatch(`{c.name} grabbed the parachute prize!`, "gold")
					clearSupply()
					break
				end
			end
		end

		-- Traps
		for i = #traps, 1, -1 do
			local tr = traps[i]
			if t >= tr.armedAt then
				local sprung = false
				for _, c in alive do
					if c.faction ~= tr.faction then
						local cp = posOf[c.id]
						if cp and flatDist(cp, tr.pos) <= Config.Combat.Trap.triggerRange then
							c.rootedUntil = t + Config.Combat.Trap.rootSeconds
							damageContestant(c, Config.Combat.Trap.damage, contestants[tr.ownerId], "a banana peel")
							sprung = true
							break
						end
					end
				end
				if sprung then
					tr.part:Destroy()
					table.remove(traps, i)
				end
			end
		end

		-- Zone damage, out-of-combat regen, giant expiry, encounter tracking
		local zoneDps = Zone.damagePerSecond(Config.Zone, zoneClock())
		local coldest = 0
		for _, c in alive do
			if c.giantUntil > 0 and t >= c.giantUntil then
				setGiant(c, false)
			end
			local cp = posOf[c.id]
			if cp then
				if cp.Y < -120 then
					eliminate(c, nil, "a long fall")
					continue
				end
				if flatDist(cp, currentArena.center) > zoneRadius then
					-- Whole hits once a second: per-frame crumbs would each round up to 1 HP.
					c.zoneBurn += dt
					if c.zoneBurn >= 1 then
						c.zoneBurn -= 1
						damageContestant(c, zoneDps, nil, "the ring")
					end
				elseif t - c.lastDamaged >= Config.Combat.RegenDelay and c.hp < c.maxHp then
					c.hp = math.min(c.maxHp, c.hp + Config.Combat.RegenPerSecond * dt)
					local hum = modelHumanoid(c.model)
					if hum then
						hum.Health = c.hp
					end
				end
				for _, o in alive do
					if o.id > c.id and o.faction ~= c.faction then
						local op = posOf[o.id]
						if op and flatDist(cp, op) <= Config.Match.EncounterRange then
							c.lastEncounter = t
							o.lastEncounter = t
						end
					end
				end
			end
			coldest = math.max(coldest, t - c.lastEncounter)
		end

		-- Keep encounter window to last 10 s
		for i = #encounterWindow, 1, -1 do
			if t - encounterWindow[i] > 10 then
				table.remove(encounterWindow, i)
			end
		end

		if opening.calm then
			local won = false
			for _, c in contestants do
				won = won or (c.player ~= nil and c.kills > 0)
			end
			if won or mt >= Config.Match.FirstCalmSeconds then
				opening.calm = false
				directorState.lastEventAt = t - DIRECTOR_CFG.GlobalCooldown + 8
			end
			nextBallotAt = math.max(nextBallotAt, t + 20)
		end

		-- Bot Director
		if not directorPlayer and not opening.calm then
			local pick = DirectorAI.choose(Director, DIRECTOR_CFG, directorState, {
				now = t,
				alive = #alive,
				coldestSeconds = coldest,
				recentEncounters = #encounterWindow,
				zoneRadius = zoneRadius,
				matchSeconds = mt,
			}, simRng)
			if pick then
				Match.fireEvent(pick, false, directorName)
			end
		end

		-- Audience vote ballots
		if not ballot and t >= nextBallotAt and #alive >= 2 then
			ballot = Votes.open(Config.Director.EventOrder, Config.Votes.Options, t, Config.Votes.Duration, simRng)
			announceMatch("The audience is voting on the next disaster", "prime")
		elseif ballot and t >= ballot.closesAt then
			local winner = Votes.winner(ballot, simRng)
			ballot = nil
			nextBallotAt = t + Config.Votes.Interval
			Match.fireEvent(winner, true, "AUDIENCE PICK")
		end

		stepBots(dt)
		Timber.step(wallLands, runEnds)
		stepProjectiles(dt)
	end
	stepBroadcast()
end

-- ------------------------------------------------------------------ intents
Net.on("attack", "Combat", function(player, payload)
	local c = byPlayer[player]
	if not c or not c.alive or phase ~= "live" then
		return
	end
	performMelee(c, Net.unit(payload.dir))
end)

Net.on("bow", "Combat", function(player, payload)
	local c = byPlayer[player]
	if not c or not c.alive or phase ~= "live" then
		return
	end
	fireBow(c, Net.unit(payload.dir))
end)

Net.on("craft", "Combat", function(player, payload)
	local c = byPlayer[player]
	local id = Net.str(payload.id, 16)
	if not c or not c.alive or not id or phase ~= "live" then
		return
	end
	craftRecipe(c, id)
end)

Net.on("medkit", "Combat", function(player, _payload)
	local c = byPlayer[player]
	if not c or not c.alive or phase ~= "live" then
		return
	end
	useMedkit(c)
end)

Net.on("trap", "Combat", function(player, _payload)
	local c = byPlayer[player]
	if not c or not c.alive or phase ~= "live" then
		return
	end
	placeTrap(c)
end)

Net.on("directorFire", "Director", function(player, payload)
	if player ~= directorPlayer or phase ~= "live" then
		return
	end
	local id = Net.str(payload.id, 20)
	if id then
		Match.fireEvent(id, false, player.DisplayName)
	end
end)

Net.on("vote", "Meta", function(player, payload)
	if not ballot then
		return
	end
	local c = byPlayer[player]
	if c and c.alive then
		return Meta.toast(player, "Only the audience (eliminated) can vote", "info")
	end
	local opt = Net.str(payload.id, 20)
	if opt and Votes.cast(ballot, tostring(player.UserId), opt, nowSec()) then
		Meta.toast(player, `Voted for {(Config.Director.Events :: any)[opt].name}`, "good")
	end
end)

Net.on("pickNext", "Meta", function(player, payload)
	local c = byPlayer[player]
	local v = loop.votes
	if not v or loop.pick or player == directorPlayer or (phase == "live" and c and c.alive) then
		return
	end
	local id = Net.str(payload.id, 60)
	if id then
		Votes.cast(v, tostring(player.UserId), id, nowSec())
	end
end)

-- The set is built on this client and the title is up. A slow computer must not miss it.
Net.on("onSet", "Meta", function(_player, _payload)
	if not seated and episodeCount == 0 and phase == "intermission" then
		seated = true
		phaseEndsAt = math.max(phaseEndsAt, nowSec() + Config.Match.TitleSeconds)
	end
end)

-- GO ON AIR: alone, the first show starts at once; with company the others get a few seconds.
Net.on("goOnAir", "Meta", function(_player, _payload)
	if episodeCount == 0 and phase == "intermission" then
		seated = true
		phaseEndsAt = math.min(phaseEndsAt, nowSec() + (if #Players:GetPlayers() > 1 then 5 else 0.8))
	end
end)

Net.on("rollIt", "Meta", function(player, _payload)
	if phase ~= "live" and not loop.pick and not player:GetAttribute("SitOut") then
		loop.rolled[tostring(player.UserId)] = true
	end
end)

function Match.onLeave(player: Player)
	local c = byPlayer[player]
	if c and c.alive and phase == "live" then
		eliminate(c, nil, "Disconnected")
	end
	byPlayer[player] = nil
	if player == directorPlayer then
		directorPlayer = nil
		directorName = Config.Director.BotName
	end
	if player == forcedDirector then
		forcedDirector = nil
	end
end

-- ------------------------------------------------------------------ Tester hooks
function Match.forceStart()
	if phase == "live" then
		Match.finish("tester")
	end
	phase = "intermission"
	phaseEndsAt = nowSec()
	Match.start()
end

function Match.forceEnd()
	if phase == "live" then
		Match.finish("tester")
	end
end

function Match.setForcedArena(id: string?)
	forcedArenaId = id
end

function Match.setForcedDirector(player: Player?)
	forcedDirector = player
end

function Match.adjustExtraBots(delta: number)
	extraBots = math.clamp(extraBots + delta, -6, 6)
	if phase == "live" and delta > 0 then
		for _ = 1, delta do
			local slot = nextId
			local bName = Config.Bots.Names[(slot % #Config.Bots.Names) + 1]
			local model = Rig.bot(bName, spawnRingCF(slot, 10), slot)
			Rig.parentToWorld(model, matchFolder)
			makeContestant(bName, nil, model, slot + 100, "bot", randomBotOutfit(), nil, false, nil)
		end
	elseif phase == "live" and delta < 0 then
		local removed = 0
		for _, c in contestants do
			if removed >= -delta then
				break
			end
			if c.alive and not c.player then
				eliminate(c, nil, "Studio Cleanup")
				removed += 1
			end
		end
	end
end

function Match.getPhase(): Phase
	return phase
end

function Match.getLastResults(): { [string]: any }?
	return lastResults
end

function Match.init()
	Timber.init()
	phase = "intermission"
	phaseStartedAt = nowSec()
	phaseEndsAt = phaseStartedAt + Config.Match.FirstIntermissionSeconds
	currentArena = World.arenas.Backlot
end

return Match
