--!strict
-- Game modes: the always-live Battlegrounds (FFA + bank shrines), ranked duels with bot fill,
-- co-op Elemental Boss Raids, the Awakening trial and the hourly weather boss.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Config = require(ReplicatedStorage.Shared.Config)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local BotBrain = require(ReplicatedStorage.Shared.Sim.BotBrain)
local Matchmaking = require(ReplicatedStorage.Shared.Sim.Matchmaking)
local Schedule = require(ReplicatedStorage.Shared.Sim.Schedule)
local Raid = require(ReplicatedStorage.Shared.Sim.Raid)
local Arrival = require(script.Parent.Arrival)
local Clock = require(script.Parent.Clock)
local Net = require(script.Parent.Net)
local PlayerData = require(script.Parent.PlayerData)
local World = require(script.Parent.World)
local Combat = require(script.Parent.Combat)
local Bots = require(script.Parent.Bots)
local Economy = require(script.Parent.Economy)
local OneSpark = require(script.Parent.OneSpark)

type Combatant = Combat.Combatant
type Arena = World.Arena

type BossDef = { name: string, aura: string, health: number, armor: number, island: number, color: { number } }

type Slam = { pos: Vector3, at: number, radius: number }

type Match = {
	id: string,
	kind: string, -- "ranked" | "raid"
	slot: number,
	arena: Arena,
	state: string, -- "live" | "done"
	humans: { Player },
	bots: { Combatant },
	-- ranked
	size: number,
	score: { number },
	ratingOf: { [Player]: number },
	-- raid
	boss: Combatant?,
	bossDef: BossDef?,
	cycle: { string },
	cycleIndex: number,
	nextCycle: number,
	auraGoneAt: number,
	nextSlam: number,
	slams: { Slam },
	trial: boolean,
	startedAt: number,
	endsAt: number,
	doneAt: number,
	result: string?,
}

type Queue = { kind: string, key: string, players: { Player }, formAt: number, size: number, bossIndex: number }

type WeatherFight = {
	boss: Combatant,
	def: Schedule.WeatherBoss,
	slot: number,
	endsAt: number,
	contrib: { [string]: boolean },
	nextAura: number,
	nextSlam: number,
	slams: { Slam },
}

local SimCfg: any = Config
local R = Config.Rewards

local Modes = {}
Modes.matches = {} :: { [string]: Match }
Modes.queues = {} :: { [string]: Queue }
Modes.queuedBy = {} :: { [Player]: string }
Modes.extraBots = 0
Modes.weather = nil :: WeatherFight?
Modes.weatherDone = {} :: { [number]: boolean }
Modes.forceWeatherSlot = nil :: number?

local rng = Random.new()
local matchCounter = 0
local bossCounter = 0
local nextZoneCheck = 0
local nextMatchSync = 0
local ffaBots: { Combatant } = {}
local rookieFor: { [Player]: { Combatant } } = {}
type Lesson = { step: number, untilT: number, told: boolean, rookieAt: number, kills: number }
local lessons: { [Player]: Lesson } = {}
local openedAt = -math.huge -- when a newcomer last finished the calm start
local lastShrineBank: { [Player]: number } = {}

local function battle(): Arena
	return World.arena("battle", 1)
end

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function profileOf(player: Player)
	return PlayerData.get(player)
end

local function islandOf(player: Player): number
	local p = profileOf(player)
	return if p then Progression.islandIndex(SimCfg, p.renown) else 1
end

-- Where rivals stand around the Kettle urns, with their backs to the cove.
local KETTLE_SEATS = { Vector3.new(11.5, 2.6, -4), Vector3.new(12, 2.6, 4.5), Vector3.new(9.5, 2.6, 13) }

-- New players enter at the Haven-side edge of the Battlegrounds, facing a rookie duelist.
-- A first-timer lands a short throw from the green urn, looking straight at it.
function Modes.entryPoint(c: Combatant?): Vector3
	local a = battle()
	local player = if c then c.player else nil
	local p = if player then profileOf(player) else nil
	if p and p.kills == 0 then
		return a.origin + World.Kettle - World.LandingLook * 25 + Vector3.new(0, World.Landing.Y, 0)
	end
	return a.origin + World.Landing + Vector3.new(rng:NextNumber(-3, 3), 0, rng:NextNumber(-2, 2))
end

function Modes.havenPoint(): Vector3
	return Vector3.new(rng:NextNumber(-6, 6), 5, -128 + 14)
end

function Modes.spawnPoint(c: Combatant): Vector3
	local arena = c.arena
	if c.matchId and arena then
		local m = Modes.matches[c.matchId]
		local team = math.clamp(c.team, 1, 2)
		local list = arena.teamSpawns[team]
		if m and m.kind == "raid" then
			list = arena.teamSpawns[1]
		end
		if #list > 0 then
			return list[rng:NextInteger(1, #list)]
		end
	end
	if c.mode == "battle" and arena then
		local best, bestD = arena.spawns[1], -1
		-- Pick the ring spawn farthest from the nearest enemy (spawn safety).
		for _ = 1, 4 do
			local s = arena.spawns[rng:NextInteger(1, #arena.spawns)]
			local nearest = math.huge
			for _, e in Combat.enemiesOf(c) do
				local ep = Combat.pos(e)
				if ep then
					nearest = math.min(nearest, (ep - s).Magnitude)
				end
			end
			if nearest > bestD then
				best, bestD = s, nearest
			end
		end
		return best or Modes.entryPoint()
	end
	if c.kind == "player" then
		return Modes.entryPoint(c)
	end
	return Modes.havenPoint()
end

-- Put a player combatant back into the open world (Battlegrounds edge).
function Modes.toWorld(c: Combatant, now: number)
	c.matchId = nil
	c.team = 0
	c.mode = "battle"
	c.arena = battle()
	c.alive = true
	c.hp = c.maxHp
	c.shieldUntil = now + Config.Combat.SpawnShieldSeconds
	Combat.clearStatus(c)
	local at = Modes.entryPoint(c)
	Combat.teleport(c, at)
	Combat.refresh(c)
	-- The engine may still drop a fresh character on its default spawn after CharacterAdded: put it back.
	local model = c.model
	task.spawn(function()
		local last = at
		for _ = 1, 80 do
			task.wait(0.1)
			local p = Combat.pos(c)
			if c.model ~= model or c.arena ~= battle() or c.matchId then
				return
			end
			-- That spot is the world's origin. Nobody walks or dashes there in one jump; a late spawn does.
			local level = Vector3.new(1, 0, 1)
			if p and (p * level).Magnitude < 12 and ((p - last) * level).Magnitude > 14 then
				Combat.teleport(c, at)
				p = at
			end
			last = p or last
		end
	end)
end

---------------------------------------------------------------------------
-- Battlegrounds (FFA): zones, shrines, bot fill, rookie duelist
---------------------------------------------------------------------------

local function inBattle(pos: Vector3): boolean
	local a = battle()
	local d = pos - a.origin
	-- Falling into the sea still counts as the battle, so nobody banks by jumping.
	local reach = a.half + (if d.Y < -2 then 16 else 1)
	return math.abs(d.X) <= reach and math.abs(d.Z) <= reach and d.Y > -40 and d.Y < 60
end

local function zoneCheck(now: number)
	local a = battle()
	for player, c in Combat.byPlayer do
		if c.matchId then
			continue
		end
		local p = Combat.pos(c)
		if not p then
			continue
		end
		local inside = inBattle(p)
		if inside and c.mode ~= "battle" then
			c.mode = "battle"
			c.arena = a
			Combat.refresh(c)
			Economy.mark(player)
		elseif not inside and c.mode == "battle" then
			Economy.bank(c, "returned to the Haven")
			c.mode = "hub"
			c.arena = nil
			c.aura = nil
			Combat.refresh(c)
			Economy.mark(player)
		end
		if c.unbanked > 0 and c.alive then
			for _, shrine in a.shrines do
				if (shrine.Position - p).Magnitude < 9 and now - (lastShrineBank[player] or 0) > 1 then
					lastShrineBank[player] = now
					Economy.bank(c, "Bank Shrine")
					local l = lessons[player]
					-- A first bank opens the isle instead (lessonTick sees it); one thing at a time.
					if not l or l.step == 5 then
						OneSpark.invite(player)
					end
					Net.fx({ t = "bank", pos = shrine.Position, by = c.id })
				end
			end
		end
	end
end

local function humansInBattle(): { Combatant }
	local out = {}
	for _, c in Combat.byPlayer do
		if c.mode == "battle" and not c.matchId then
			table.insert(out, c)
		end
	end
	return out
end

-- The calm start. Until a newcomer has banked once, the town holds only what the lesson needs: the urns with
-- their three rivals, then one weak duelist at a time. Nobody else lands, and nothing but that duelist can hurt them.
-- 1 burn the urn, 2 freeze and burn, 3 win shards, 4 bank them, 5 the isle opens.
local LESSON_SECONDS = 150
local CALM_SECONDS = 360 -- whoever has not banked by then gets the full isle anyway
local OPEN_SHELTER = 10
local bornAt: { [Player]: number } = {}

local function newcomer(player: Player): boolean
	local p = profileOf(player)
	return p ~= nil and p.bestBank == 0 and p.renown < Config.Islands[2].renown
end

local function learning(player: Player): boolean
	local l = lessons[player]
	if l then
		return l.step < 5
	end
	return newcomer(player)
end

-- Calm while everyone here is still learning (or still loading).
local function isCalm(): boolean
	for _, player in Players:GetPlayers() do
		if profileOf(player) and Arrival.here(player) and not learning(player) then
			return false
		end
	end
	return true
end

local function teach(player: Player, now: number)
	lessons[player] = { step = 1, untilT = now + LESSON_SECONDS, told = false, rookieAt = 0, kills = 0 }
	bornAt[player] = now
	Combat.sheltered[player] = true
	World.kettleKept = now + LESSON_SECONDS
	Net.coach(player, "Burn the green urn", LESSON_SECONDS, { "Fire" }, World.Kettle)
end

-- The first trick is learnt (or its time is up): on to the shards.
local function endLesson(player: Player)
	local l = lessons[player]
	if l and l.step < 3 then
		local p = profileOf(player)
		l.step = 3
		l.told = true
		l.kills = if p then p.kills else 0
		l.untilT = os.clock() + 12
		Net.coach(player, "Now knock them out", 60)
	end
end

local function openIsle(player: Player, banked: boolean)
	local l = lessons[player]
	if not l or l.step >= 5 then
		return
	end
	l.step = 5
	World.kettleKept = 0
	openedAt = os.clock()
	Net.coach(player, if banked then "Banked! Now the rivals are coming" else "", if banked then OPEN_SHELTER else 0)
	task.delay(OPEN_SHELTER, function()
		if lessons[player] == l then
			Combat.sheltered[player] = nil
		end
	end)
end

function Modes.restartLesson(player: Player)
	lessons[player] = nil
	Combat.sheltered[player] = nil
end

function Modes.onUrn(c: Combatant, _chain: number)
	local player = c.player
	local l = if player then lessons[player] else nil
	if player and l and l.step == 1 then
		l.step = 2
		World.kettleKept = 0
		task.delay(3.2, function()
			if l.step == 2 and player.Parent then
				l.untilT = os.clock() + 90
				Net.coach(player, "Freeze a rival, then burn them", 90, { "Frost", "Fire" })
			end
		end)
	end
end
function Modes.onReaction(contributors: { string }, r: { incoming: string })
	for _, id in contributors do
		local c = Combat.all[id]
		local player = if c then c.player else nil
		if player and lessons[player] and r.incoming ~= "" then
			endLesson(player)
		end
	end
end

local function lessonTick(player: Player, l: Lesson, now: number)
	local c = Combat.byPlayer[player]
	if l.step < 5 then
		local p = profileOf(player)
		if p and p.bestBank > 0 then
			openIsle(player, true)
			return
		elseif now - (bornAt[player] or now) > CALM_SECONDS then
			openIsle(player, false)
			return
		end
	end
	local me = profileOf(player)
	if l.step == 3 and me and me.kills > l.kills then
		-- That one counted. Let it land, then show where the shards go.
		l.kills = me.kills
		l.untilT = math.min(l.untilT, now + 1.5)
	end
	if l.step < 3 then
		if now > l.untilT then
			endLesson(player)
		end
	elseif l.step == 3 and now > l.untilT and c and c.root and c.alive and c.arena and c.mode == "battle" then
		if c.unbanked >= 10 then
			-- Loot in the bag is only safe once a shrine has it.
			local best: BasePart? = nil
			local at = c.root.Position
			for _, shrine in c.arena.shrines do
				if not best or (shrine.Position - at).Magnitude < (best.Position - at).Magnitude then
					best = shrine
				end
			end
			if best then
				l.step = 4
				l.untilT = now + 45
				Net.coach(player, "Walk your shards to the light", 45, nil, best.Position)
			end
		elseif not l.told then
			l.told = true
			Net.coach(player, "Knock out the rookie for shards", 60)
		end
	elseif l.step == 4 and c and (c.unbanked <= 0 or now > l.untilT) then
		l.step = 3
		l.told = false
		l.untilT = now
	end
end

-- The spot of this arena that lies nearest to an easy throw from the player.
local function duelSpot(c: Combatant): Vector3?
	local at = Combat.pos(c)
	local best, bestOff = nil :: Vector3?, math.huge
	if at then
		for _, s in battle().spawns do
			local off = math.abs(flat(s - at).Magnitude - 26)
			if off < bestOff then
				best, bestOff = s, off
			end
		end
	end
	return best
end

local seated: { [string]: boolean } = {} -- the two quiet rivals of the urn scene
local nextLanding = 0
local function fillBattle(now: number)
	for player, l in lessons do
		if not player.Parent then
			lessons[player] = nil
			bornAt[player] = nil
			Combat.sheltered[player] = nil
		else
			lessonTick(player, l, now)
		end
	end
	local humans = humansInBattle()
	for _, c in humans do
		local player = c.player
		if player and not lessons[player] and newcomer(player) and Arrival.here(player) then
			teach(player, now)
		end
	end
	local calm = isCalm()
	Bots.calm = calm
	local urnScene = false
	for _, l in lessons do
		urnScene = urnScene or l.step == 1
	end
	for i = #ffaBots, 1, -1 do
		local b = ffaBots[i]
		-- In the calm nobody gets up again: the fallen leave, and so does anyone who is not part of the scene.
		if calm and Combat.all[b.id] then
			if (not b.alive and now >= b.respawnAt - 0.6) or (b.alive and not seated[b.id]) then
				Bots.despawn(b)
			end
		end
		if not Combat.all[b.id] then
			seated[b.id] = nil
			table.remove(ffaBots, i)
		end
	end
	-- A first visit stays readable: fewer rivals at once until the player comes back a second time.
	local firstVisit = #humans > 0
	for _, c in humans do
		local p = if c.player then profileOf(c.player) else nil
		firstVisit = firstVisit and p ~= nil and p.sessions <= 1
	end
	local want = if calm
		then (if urnScene then 2 else 0)
		else (if firstVisit then Config.Bots.FirstVisitRivals else math.max(3, Config.Bots.FillFfaTo - #humans))
			+ Modes.extraBots
	want = math.clamp(want, 0, 14)
	-- Rookie duelists: a pair of contrasting-element rookies per newcomer so reactions happen immediately.
	for player, pair in rookieFor do
		local l = lessons[player]
		if not player.Parent or not Combat.byPlayer[player] then
			for _, rb in pair do
				Bots.despawn(rb)
			end
			rookieFor[player] = nil
		elseif not learning(player) then
			-- Graduation: surviving rookies stay on as ordinary rivals.
			for _, rb in pair do
				if Combat.all[rb.id] then
					rb.brain.focus = nil
					rb.brain.rookie = false
					table.insert(ffaBots, rb)
				end
			end
			rookieFor[player] = nil
		else
			for index = #pair, 1, -1 do
				local rb = pair[index]
				if not Combat.all[rb.id] then
					table.remove(pair, index)
				elseif not rb.alive and now >= rb.respawnAt - 0.6 then
					Bots.despawn(rb)
					table.remove(pair, index)
				end
			end
			if #pair == 0 then
				rookieFor[player] = nil
				if l then
					l.rookieAt = now + 1.5
				end
			end
		end
	end
	for _, c in humans do
		local player = c.player
		local l = if player then lessons[player] else nil
		if player and l and l.step < 5 and not rookieFor[player] and now >= l.rookieAt then
			local scene = l.step == 1
			local pairElements = BotBrain.rookiePair(l.step)
			local basePos: Vector3? = if scene then World.Kettle + KETTLE_SEATS[1] else duelSpot(c)
			local spawned: { Combatant } = {}
			for idx, elems in pairElements do
				local side = if idx == 1 then -1 else 1
				local offset = Vector3.new(side * 6.5, 0, if idx == 2 then 4 else 0)
				local spawnPos = if basePos then basePos + offset else nil
				local rb = Bots.spawn({
					name = "Rookie " .. Bots.nextName(),
					arena = battle(),
					mode = "battle",
					team = 0,
					elements = elems,
					health = Config.Bots.RookieHealth,
					castInterval = Config.Bots.RookieCastInterval + (if idx == 2 then 0.5 else 0),
					aggression = 0.28,
					rookie = true,
					focus = c.id,
					pos = spawnPos,
				}, now)
				rb.damageScale = 0.45
				if scene then
					rb.brain.poseUntil = now + LESSON_SECONDS
					rb.brain.poseAt = World.Kettle
				end
				table.insert(spawned, rb)
			end
			rookieFor[player] = spawned
		end
	end
	local alive = #ffaBots
	if alive < want then
		if not calm and now - openedAt < 40 then
			-- Rivals land one by one after a first bank, not all at once.
			if now < nextLanding then
				return
			end
			nextLanding = now + 5
		end
		local seat = if calm then KETTLE_SEATS[alive + 2] else nil
		local bot = Bots.spawn({
			arena = battle(),
			mode = "battle",
			team = 0,
			level = 1,
			pos = if seat then World.Kettle + seat else nil,
		}, now)
		if seat then
			seated[bot.id] = true
			bot.brain.poseUntil = now + LESSON_SECONDS
			bot.brain.poseAt = World.Kettle
		end
		bot.brain.aggression = 0.55
		table.insert(ffaBots, bot)
	elseif alive > want and not calm then
		local b = table.remove(ffaBots)
		if b then
			Bots.despawn(b)
		end
	end
end

function Modes.removeExtraBots()
	Modes.extraBots = 0
	for _, b in ffaBots do
		Bots.despawn(b)
	end
	table.clear(ffaBots)
end

---------------------------------------------------------------------------
-- Boss bodies and behaviour (shared by raids, the trial and weather bosses)
---------------------------------------------------------------------------

local function makeBoss(
	name: string,
	color: { number },
	elements: { string },
	hp: number,
	armor: number,
	party: number,
	arena: Arena,
	team: number,
	mode: string,
	at: Vector3,
	now: number
): Combatant
	bossCounter += 1
	local raidBoss = Raid.new(hp, armor, party)
	local c = Combat.create(`boss:{bossCounter}`, name, "boss", raidBoss.maxHealth)
	c.boss = raidBoss
	c.arena = arena
	c.team = team
	c.mode = mode
	c.elements = elements
	c.speed = 7
	c.shieldUntil = now + 1
	local scale = 2.6
	local model, root = Bots.body(name, rgb(color), elements[1], elements[2] or elements[1], scale, at)
	Combat.attach(c, model, root, nil)
	model:SetAttribute("Boss", true)
	local brain = Bots.newBrain(3 * scale, team)
	c.brain = brain
	Combat.refresh(c)
	return c
end

local function setBossAura(c: Combatant, aura: string)
	c.aura = aura
	c.auraSource = nil
	c.auraUntil = math.huge
	Combat.refresh(c)
	local p = Combat.pos(c)
	if p then
		Net.fx({ t = "aura", pos = p, aura = aura, id = c.id })
	end
end

local function bossMove(c: Combatant, now: number)
	local b = c.brain
	local p = Combat.pos(c)
	if not b or not p or not c.alive then
		return
	end
	local best, bestD = nil :: Vector3?, math.huge
	for _, e in Combat.enemiesOf(c) do
		local ep = Combat.pos(e)
		if ep then
			local d = (ep - p).Magnitude
			if d < bestD then
				best, bestD = ep, d
			end
		end
	end
	if best and bestD > 14 then
		b.move = flat(best - p).Unit
		b.face = best
	elseif best then
		b.move = Vector3.zero
		b.face = best
	else
		b.move = Vector3.zero
	end
	if now < c.frozenUntil or now < c.stunnedUntil then
		b.move = Vector3.zero
	end
end

-- Telegraphed ground slam: a red ring appears, then hits everything inside it.
local function bossSlams(c: Combatant, slams: { Slam }, nextSlam: number, now: number): number
	for i = #slams, 1, -1 do
		local s = slams[i]
		if now >= s.at then
			table.remove(slams, i)
			if c.alive then
				Net.fx({ t = "slam", pos = s.pos, r = s.radius, id = c.id })
				for _, e in Combat.enemiesOf(c) do
					local ep = Combat.pos(e)
					if ep and flat(ep - s.pos).Magnitude <= s.radius + 1.5 and ep.Y - s.pos.Y < 8 then
						Combat.damage(e, Config.Raid.SlamDamage, c.id, now, nil)
						Combat.impulse(e, flat(ep - s.pos).Unit * 40 + Vector3.new(0, 45, 0))
					end
				end
			end
		end
	end
	if not c.alive or now < nextSlam or now < c.frozenUntil or now < c.stunnedUntil then
		return nextSlam
	end
	local enemies = Combat.enemiesOf(c)
	if #enemies == 0 then
		return now + 1
	end
	local target = enemies[rng:NextInteger(1, #enemies)]
	local tp = Combat.pos(target)
	local arena = c.arena
	if tp and arena then
		local pos = Vector3.new(tp.X, arena.origin.Y + 0.2, tp.Z)
		local slam: Slam = { pos = pos, at = now + Config.Raid.SlamTelegraph, radius = Config.Raid.SlamRadius }
		table.insert(slams, slam)
		table.insert(Bots.dangers, { arena = arena, pos = pos, radius = slam.radius, untilT = slam.at + 0.1 })
		Net.fx({
			t = "telegraph",
			pos = pos,
			r = slam.radius,
			seconds = Config.Raid.SlamTelegraph,
			id = c.id,
		})
	end
	return now + Config.Raid.SlamInterval
end

---------------------------------------------------------------------------
-- Queues and matches
---------------------------------------------------------------------------

local function freeSlot(kind: string): number
	for slot = 1, 6 do
		local used = false
		for _, m in Modes.matches do
			if m.kind == kind and m.slot == slot then
				used = true
			end
		end
		if not used then
			return slot
		end
	end
	return 1
end

function Modes.dequeue(player: Player)
	local key = Modes.queuedBy[player]
	if not key then
		return
	end
	Modes.queuedBy[player] = nil
	local q = Modes.queues[key]
	if q then
		local i = table.find(q.players, player)
		if i then
			table.remove(q.players, i)
		end
		if #q.players == 0 then
			Modes.queues[key] = nil
		end
	end
end

local function enqueue(player: Player, kind: string, key: string, size: number, bossIndex: number)
	Modes.dequeue(player)
	local q = Modes.queues[key]
	if not q then
		q = {
			kind = kind,
			key = key,
			players = {},
			formAt = os.clock()
				+ (if kind == "ranked" then Config.Ranked.FormingSeconds else Config.Raid.FormingSeconds),
			size = size,
			bossIndex = bossIndex,
		}
		Modes.queues[key] = q
	end
	table.insert(q.players, player)
	Modes.queuedBy[player] = key
end

local function joinMatch(m: Match, player: Player, team: number, now: number)
	local c = Combat.byPlayer[player]
	if not c then
		return
	end
	Economy.bank(c, "entering a match")
	c.matchId = m.id
	c.runChain, c.runKos = 0, 0
	c.charge = 0
	c.team = team
	c.mode = m.kind
	c.arena = m.arena
	c.alive = true
	c.hp = c.maxHp
	c.shieldUntil = now + Config.Combat.SpawnShieldSeconds
	Combat.clearStatus(c)
	local at = Modes.spawnPoint(c)
	local ahead = (m.arena.origin - at) * Vector3.zAxis
	Combat.teleport(c, at, if ahead.Magnitude > 1 then ahead.Unit else nil)
	Combat.refresh(c)
	Economy.mark(player)
end

local function newMatch(kind: string): Match
	matchCounter += 1
	local slot = freeSlot(kind)
	local m: Match = {
		id = `{kind}:{matchCounter}`,
		kind = kind,
		slot = slot,
		arena = World.arena(kind, slot),
		state = "live",
		humans = {},
		bots = {},
		size = 1,
		score = { 0, 0 },
		ratingOf = {},
		boss = nil,
		bossDef = nil,
		cycle = {},
		cycleIndex = 1,
		nextCycle = 0,
		auraGoneAt = -1,
		nextSlam = 0,
		slams = {},
		trial = false,
		startedAt = os.clock(),
		endsAt = 0,
		doneAt = 0,
		result = nil,
	}
	Modes.matches[m.id] = m
	return m
end

local function startRanked(q: Queue, now: number)
	local m = newMatch("ranked")
	m.size = q.size
	m.endsAt = now + Config.Ranked.MatchSeconds
	local perTeam = { 0, 0 }
	local ratingSum, rookie, lossStreak = 0, false, 0
	for i, player in q.players do
		if i > q.size * 2 then
			break
		end
		local team = if perTeam[1] <= perTeam[2] then 1 else 2
		perTeam[team] += 1
		table.insert(m.humans, player)
		local p = profileOf(player)
		if p then
			m.ratingOf[player] = p.rating
			ratingSum += p.rating
			rookie = rookie or Matchmaking.isRookie(p.rankedPlayed, Config.Ranked.RookieMatches)
			lossStreak = math.max(lossStreak, p.lossStreak)
		end
		joinMatch(m, player, team, now)
	end
	local avg = if #m.humans > 0 then ratingSum / #m.humans else Config.Ranked.StartRating
	local tier = Matchmaking.botTier(avg, rookie, lossStreak)
	local need = Matchmaking.botsNeeded(q.size, perTeam)
	for team = 1, 2 do
		for _ = 1, need[team] do
			local allyOfHuman = perTeam[team] > 0
			local bot = Bots.spawn({
				arena = m.arena,
				mode = "ranked",
				team = team,
				matchId = m.id,
				health = math.floor(Config.Bots.Health * (if allyOfHuman then 1 else tier.healthScale)),
				castInterval = Config.Bots.CastInterval / (if allyOfHuman then 1 else tier.castScale),
				aggression = tier.aggression,
				pos = m.arena.teamSpawns[team][rng:NextInteger(1, #m.arena.teamSpawns[team])],
			}, now)
			table.insert(m.bots, bot)
		end
	end
	for _, player in m.humans do
		Net.notify(
			player,
			`Ranked {q.size}v{q.size}: first to {Config.Ranked.ScoreToWin} knockouts! ({tier.label} opponents)`,
			"match"
		)
	end
end

local function startRaid(q: Queue, now: number, trial: boolean)
	local m = newMatch("raid")
	m.trial = trial
	m.endsAt = now + Config.Raid.TimeLimit
	for i, player in q.players do
		if i > Config.Raid.PartySize then
			break
		end
		table.insert(m.humans, player)
		joinMatch(m, player, 1, now)
	end
	local def: BossDef
	local cycle: { string }
	if trial then
		local t = Config.Raid.Trial
		def = { name = t.name, aura = "Fire", health = t.health, armor = t.armor, island = 1, color = t.color }
		cycle = { "Fire", "Wet", "Frozen", "Toxic", "Storm", "Stone" }
	else
		def = Config.Raid.Bosses[q.bossIndex]
		cycle = Config.Raid.BossAuraCycles[q.bossIndex]
	end
	m.bossDef = def
	m.cycle = cycle
	-- Bot allies deliberately prime and detonate reactions on the boss.
	local allyPairs = { { "Frost", "Storm" }, { "Fire", "Toxic" }, { "Storm", "Wind" }, { "Stone", "Fire" } }
	for i = #m.humans + 1, Config.Raid.PartySize do
		local bot = Bots.spawn({
			arena = m.arena,
			mode = "raid",
			team = 1,
			matchId = m.id,
			elements = allyPairs[(i - 1) % #allyPairs + 1],
			raidFocus = true,
			aggression = 0.8,
			pos = m.arena.teamSpawns[1][rng:NextInteger(1, #m.arena.teamSpawns[1])],
		}, now)
		bot.damageScale = 1.1
		table.insert(m.bots, bot)
	end
	local boss = makeBoss(
		def.name,
		def.color,
		{ cycle[1], cycle[2] or cycle[1] },
		def.health,
		def.armor,
		Config.Raid.PartySize,
		m.arena,
		99,
		"raid",
		m.arena.origin + Vector3.new(0, 8, 12),
		now
	)
	boss.matchId = m.id
	m.boss = boss
	setBossAura(boss, cycle[1])
	m.nextCycle = now + Config.Raid.AuraCycleSeconds
	m.nextSlam = now + 4
	for _, player in m.humans do
		Net.notify(
			player,
			`{def.name}: its armor only breaks through REACTIONS. Hit its {cycle[1]} aura with the right element!`,
			"match"
		)
	end
end

-- Long enough to read the card and choose; choosing leaves at once.
local function endMatch(m: Match, now: number)
	m.state = "done"
	m.doneAt = now + 20
	for _, player in m.humans do
		local c = Combat.byPlayer[player]
		if c and c.matchId == m.id then
			c.shieldUntil = m.doneAt
		end
	end
end

local function finishRanked(m: Match, winner: number, now: number)
	endMatch(m, now)
	m.result = if winner == 0 then "Draw" else `Team {winner} wins`
	for _, player in m.humans do
		local c = Combat.byPlayer[player]
		local p = profileOf(player)
		if c and p and c.matchId == m.id then
			local myRating = m.ratingOf[player] or p.rating
			-- Opponent rating: humans use theirs, bots mirror the player's rating.
			local oppSum, oppN = 0, 0
			local rival: string? = nil
			for _, other in m.humans do
				local oc = Combat.byPlayer[other]
				if oc and oc.team ~= c.team then
					oppSum += m.ratingOf[other] or myRating
					rival = oc.name
					oppN += 1
				end
			end
			for _, b in m.bots do
				if b.team ~= c.team then
					rival = b.name
					oppSum += myRating
					oppN += 1
				end
			end
			local opp = if oppN > 0 then oppSum / oppN else myRating
			local score = if winner == 0 then 0.5 elseif winner == c.team then 1 else 0
			local shards, renown = 0, 0
			p.rating = Matchmaking.elo(myRating, opp, score, Config.Ranked.K)
			p.rankedPlayed += 1
			if score == 1 then
				p.rankedWins += 1
				p.lossStreak = 0
				shards, renown = Economy.grant(player, { shards = R.RankedWinShards, renown = R.RankedWinRenown })
			else
				if score == 0 then
					p.lossStreak += 1
				end
				shards, renown = Economy.grant(player, { shards = R.RankedLossShards, renown = R.RankedLossRenown })
			end
			local mine = if c.team == 2 then 2 else 1
			Net.Notify:FireClient(player, {
				kind = "result",
				mode = "ranked",
				won = score == 1,
				drawn = score == 0.5,
				mine = m.score[mine],
				theirs = m.score[3 - mine],
				size = m.size,
				rival = if m.size == 1 then rival else nil,
				ratingWas = math.floor(myRating),
				rating = math.floor(p.rating),
				chain = c.runChain,
				kos = c.runKos,
				shards = shards,
				renown = renown,
				again = { kind = "queue_ranked", size = table.find(Config.Ranked.Sizes, m.size) or 1 },
			})
		end
	end
end

local function finishRaid(m: Match, cleared: boolean, now: number)
	endMatch(m, now)
	local def = m.bossDef
	local name = if def then def.name else "the boss"
	m.result = if cleared then `{name} defeated!` else "Time's up"
	if cleared then
		local names = {}
		for _, player in m.humans do
			table.insert(names, player.DisplayName)
		end
		Net.announce(`{table.concat(names, ", ")} defeated {name}!`, if def then def.color else nil)
	end
	for _, player in m.humans do
		local c = Combat.byPlayer[player]
		local p = profileOf(player)
		if c and p and c.matchId == m.id then
			local shards, renown = 0, 0
			if cleared then
				p.raidsCleared += 1
				shards, renown = Economy.grant(player, { shards = R.RaidClearShards, renown = R.RaidClearRenown })
				local rolls = if p.passes.RaidPass then 2 else 1
				for _ = 1, rolls do
					Economy.giveRelic(player, p, Economy.rollRelic(p), "Raid chest")
				end
				if m.trial and not p.awakened then
					p.awakened = true
					Net.notify(
						player,
						"Three elements at once. Equip the new hand in Gauntlets.",
						"unlock",
						{ 255, 240, 160 },
						"The third hand wakes"
					)
					Net.announce(
						`{player.DisplayName} has awakened and casts three elements at once!`,
						{ 255, 240, 160 }
					)
					Economy.applyLoadout(player)
				end
			else
				shards, renown = Economy.grant(player, { shards = Config.Raid.FailShards })
			end
			local boss = m.boss
			local b = if boss then boss.boss else nil
			local index = if def then table.find(Config.Raid.Bosses, def :: any) else nil
			Net.Notify:FireClient(player, {
				kind = "result",
				mode = if m.trial then "trial" else "raid",
				won = cleared,
				name = name,
				left = if b and b.maxHealth > 0 then math.max(0, b.health / b.maxHealth) else 0,
				chain = c.runChain,
				shards = shards,
				renown = renown,
				again = if m.trial
					then (if cleared then nil else { kind = "trial" })
					elseif index then { kind = "queue_raid", boss = index }
					else nil,
			})
		end
	end
end

local function closeMatch(m: Match, now: number)
	for _, player in m.humans do
		local c = Combat.byPlayer[player]
		if c and c.matchId == m.id then
			Modes.toWorld(c, now)
			Economy.mark(player)
		end
		Net.Match:FireClient(player, { kind = "none" })
	end
	for _, b in m.bots do
		Bots.despawn(b)
	end
	local boss = m.boss
	if boss then
		Bots.despawn(boss)
	end
	for _, h in Combat.hazards do
		if h.arena == m.arena then
			h.untilT = 0
		end
	end
	Modes.matches[m.id] = nil
end

function Modes.leave(player: Player, now: number)
	Modes.dequeue(player)
	local c = Combat.byPlayer[player]
	if not c or not c.matchId then
		return
	end
	local m = Modes.matches[c.matchId]
	Modes.toWorld(c, now)
	Net.Match:FireClient(player, { kind = "none" })
	if m then
		local i = table.find(m.humans, player)
		if i then
			table.remove(m.humans, i)
		end
		if #m.humans == 0 and m.state == "live" then
			endMatch(m, now)
			m.doneAt = now
		end
	end
	Economy.mark(player)
end

local function matchTick(m: Match, now: number)
	if m.state == "done" then
		if now >= m.doneAt then
			closeMatch(m, now)
		end
		return
	end
	if m.kind == "ranked" then
		if m.score[1] >= Config.Ranked.ScoreToWin then
			finishRanked(m, 1, now)
		elseif m.score[2] >= Config.Ranked.ScoreToWin then
			finishRanked(m, 2, now)
		elseif now >= m.endsAt then
			finishRanked(m, if m.score[1] > m.score[2] then 1 elseif m.score[2] > m.score[1] then 2 else 0, now)
		end
		return
	end
	local boss = m.boss
	if not boss then
		return
	end
	if not boss.alive then
		finishRaid(m, true, now)
		return
	end
	if now >= m.endsAt then
		finishRaid(m, false, now)
		return
	end
	bossMove(boss, now)
	m.nextSlam = bossSlams(boss, m.slams, m.nextSlam, now)
	-- Aura cycle: the boss shifts element, and re-primes itself shortly after a reaction consumes it.
	if now >= m.nextCycle then
		m.cycleIndex = m.cycleIndex % #m.cycle + 1
		m.nextCycle = now + Config.Raid.AuraCycleSeconds
		setBossAura(boss, m.cycle[m.cycleIndex])
		m.auraGoneAt = -1
	elseif boss.aura == nil then
		if m.auraGoneAt < 0 then
			m.auraGoneAt = now
		elseif now - m.auraGoneAt >= 2.5 then
			setBossAura(boss, m.cycle[m.cycleIndex])
			m.auraGoneAt = -1
		end
	elseif boss.auraUntil < math.huge then
		boss.auraUntil = math.huge -- a reaction left a new aura: keep it until consumed
	end
end

local function formQueues(now: number)
	local clock = os.clock()
	for key, q in Modes.queues do
		for i = #q.players, 1, -1 do
			if not q.players[i].Parent then
				table.remove(q.players, i)
			end
		end
		if #q.players == 0 then
			Modes.queues[key] = nil
		elseif clock >= q.formAt then
			Modes.queues[key] = nil
			for _, player in q.players do
				Modes.queuedBy[player] = nil
			end
			if q.kind == "ranked" then
				startRanked(q, now)
			else
				startRaid(q, now, q.kind == "trial")
			end
		end
	end
end

---------------------------------------------------------------------------
-- Hourly weather boss (in the Battlegrounds, everyone in the arena can join)
---------------------------------------------------------------------------

function Modes.startWeather(index: number?, now: number)
	if Modes.weather then
		return
	end
	local wnow = Clock.now()
	local def, slot = Schedule.weatherBoss(Config.WeatherBosses, Config.WeatherBoss.PeriodSeconds, wnow)
	if index then
		def = Config.WeatherBosses[math.clamp(index, 1, #Config.WeatherBosses)]
	end
	local a = battle()
	local boss = makeBoss(
		def.name,
		def.color,
		{ def.aura, def.aura },
		Config.WeatherBoss.Health,
		Config.WeatherBoss.Armor,
		Config.Raid.PartySize,
		a,
		99,
		"battle",
		a.origin + Vector3.new(0, 8, 0),
		now
	)
	Modes.weather = {
		boss = boss,
		def = def,
		slot = slot,
		endsAt = now + Config.WeatherBoss.Minutes * 60,
		contrib = {},
		nextAura = now + 2,
		nextSlam = now + 5,
		slams = {},
	}
	World.setWeather(def.weather)
	Net.announce(`{def.name} rises over the isles. Everyone shares the reward.`, def.color)
	Net.fx({ t = "weather", weather = def.weather, boss = def.name })
end

local function endWeather(defeated: boolean, _now: number)
	local w = Modes.weather
	if not w then
		return
	end
	Modes.weather = nil
	Modes.weatherDone[w.slot] = true
	World.setWeather(nil)
	Net.fx({ t = "weather", weather = "Clear" })
	if defeated then
		Net.announce(`{w.def.name} was defeated!`, w.def.color)
		for id in w.contrib do
			local c = Combat.all[id]
			local player = if c then c.player else nil
			local p = if player then profileOf(player) else nil
			if player and p then
				p.weatherBosses += 1
				Economy.grant(
					player,
					{ shards = R.WeatherBossShards, renown = R.WeatherBossRenown, relic = Economy.rollRelic(p) },
					"Weather boss down!"
				)
			end
		end
	else
		Net.announce(`{w.def.name} drifted away. It returns next hour.`, w.def.color)
	end
	task.delay(2, function()
		if Combat.all[w.boss.id] then
			Bots.despawn(w.boss)
		end
	end)
end

-- The hourly boss never lands on a first lesson: it waits until someone out there has finished theirs,
-- which the time limit of the calm start guarantees.
local function bossWelcome(): boolean
	for _, c in humansInBattle() do
		local player = c.player
		if player and not Combat.sheltered[player] and not learning(player) then
			return true
		end
	end
	return false
end

local function weatherTick(now: number)
	local wnow = Clock.now()
	local w = Modes.weather
	if not w then
		local _, slot, endsIn = Schedule.weatherBoss(Config.WeatherBosses, Config.WeatherBoss.PeriodSeconds, wnow)
		local elapsed = Config.WeatherBoss.PeriodSeconds - endsIn
		if elapsed < Config.WeatherBoss.Minutes * 60 and not Modes.weatherDone[slot] and bossWelcome() then
			Modes.startWeather(nil, now)
		end
		return
	end
	local boss = w.boss
	for id in boss.damagers do
		if Combat.all[id] and Combat.all[id].player then
			w.contrib[id] = true
		end
	end
	if not boss.alive then
		endWeather(true, now)
		return
	end
	if now >= w.endsAt then
		endWeather(false, now)
		return
	end
	bossMove(boss, now)
	w.nextSlam = bossSlams(boss, w.slams, w.nextSlam, now)
	if boss.aura == nil then
		setBossAura(boss, w.def.aura)
	end
	-- The storm itself primes everyone in the arena with its aura: set-ups for free reactions.
	if now >= w.nextAura then
		w.nextAura = now + 6
		for _, c in Combat.all do
			if c.arena == boss.arena and c.alive and c.kind ~= "boss" and c.aura == nil then
				c.aura = w.def.aura
				c.auraSource = nil
				c.auraUntil = now + 4
				Combat.refresh(c)
			end
		end
	end
end

---------------------------------------------------------------------------
-- Hooks and requests
---------------------------------------------------------------------------

function Modes.onKO(victim: Combatant, killerId: string?, _assists: { string }, _now: number)
	if not victim.matchId or not killerId then
		return
	end
	local m = Modes.matches[victim.matchId]
	local killer = Combat.all[killerId]
	if m and m.kind == "ranked" and m.state == "live" and killer and killer.team ~= victim.team then
		local t = killer.team
		if t == 1 or t == 2 then
			m.score[t] += 1
		end
	end
	local w = Modes.weather
	if w and victim == w.boss and killer and killer.player then
		w.contrib[killerId] = true
	end
end

function Modes.request(player: Player, kind: string, args: { [string]: any }, now: number): boolean
	local p = profileOf(player)
	local c = Combat.byPlayer[player]
	if not p or not c then
		return true
	end
	if kind == "queue_ranked" then
		local sizeIndex = math.clamp(math.floor(tonumber(args.size) or 1), 1, #Config.Ranked.Sizes)
		local size = Config.Ranked.Sizes[sizeIndex]
		local need = Config.Ranked.SizeIsland[sizeIndex]
		local last = if c.matchId then Modes.matches[c.matchId] else nil
		if last and last.kind == "ranked" and last.state == "done" and islandOf(player) >= need then
			if #last.humans == 1 then
				-- "Again" on the result card: straight from this arena into the next one.
				table.clear(last.humans)
				last.doneAt = now
				c.matchId = nil
				startRanked({
					kind = "ranked",
					key = "again",
					players = { player },
					formAt = 0,
					size = size,
					bossIndex = 0,
				}, now)
				return true
			end
			Modes.leave(player, now)
		end
		if c.matchId then
			Net.notify(player, "Finish your current match first.", "warn")
		elseif islandOf(player) < need then
			Net.notify(player, `{size}v{size} unlocks at {Progression.islandName(SimCfg, need)}.`, "warn")
		else
			enqueue(player, "ranked", `ranked{size}`, size, 0)
			Net.notify(player, `Queued for ranked {size}v{size}. Bots fill any empty slot.`, "match")
		end
	elseif kind == "queue_raid" then
		local index = math.clamp(math.floor(tonumber(args.boss) or 1), 1, #Config.Raid.Bosses)
		local def = Config.Raid.Bosses[index]
		if c.matchId then
			Net.notify(player, "Finish your current match first.", "warn")
		elseif islandOf(player) < def.island then
			Net.notify(player, `{def.name} unlocks at {Progression.islandName(SimCfg, def.island)}.`, "warn")
		else
			enqueue(player, "raid", `raid{index}`, Config.Raid.PartySize, index)
			Net.notify(player, `Forming a raid party for {def.name}...`, "match")
		end
	elseif kind == "trial" then
		local open, reason = Progression.awakeningOpen(SimCfg, p, Clock.now())
		if c.matchId then
			Net.notify(player, "Finish your current match first.", "warn")
		elseif not open then
			Net.notify(player, reason, "warn")
		elseif not p.trialPaid and p.shards < Config.Awakening.TrialShards then
			Net.notify(player, `The trial costs {Config.Awakening.TrialShards} shards (paid once).`, "warn")
		else
			if not p.trialPaid then
				p.shards -= Config.Awakening.TrialShards
				p.trialPaid = true
			end
			enqueue(player, "trial", `trial:{player.UserId}`, Config.Raid.PartySize, 0)
			Net.notify(player, "The Catalyst Echo stirs. It shifts through every element...", "match")
			Economy.mark(player)
		end
	elseif kind == "leave_match" then
		Modes.leave(player, now)
	elseif kind == "to_haven" then
		if not c.matchId then
			Combat.teleport(c, Modes.havenPoint())
		end
	elseif kind == "to_spark" then
		if not c.matchId then
			Combat.teleport(c, OneSpark.Door, -Vector3.zAxis)
		end
	elseif kind == "spark_enter" then
		if not c.matchId then
			OneSpark.enter(player)
		end
	elseif kind == "spark_throw" then
		OneSpark.throw(player, c, args, now)
	elseif kind == "to_battle" then
		if not c.matchId then
			Combat.teleport(c, Modes.entryPoint(c))
		end
	else
		return false
	end
	return true
end

-- Extra State fields for the client HUD.
function Modes.extra(player: Player): { [string]: any }
	local w = Modes.weather
	local key = Modes.queuedBy[player]
	return {
		weatherActive = if w then { name = w.def.name, weather = w.def.weather } else nil,
		queued = key,
		extraBots = Modes.extraBots,
		botCount = #ffaBots,
		spark = OneSpark.view(player),
	}
end

local function syncMatches()
	for _, m in Modes.matches do
		local payload: { [string]: any }
		if m.kind == "ranked" then
			payload = {
				kind = "ranked",
				state = m.state,
				score = m.score,
				size = m.size,
				endsIn = math.max(0, m.endsAt - os.clock()),
				toWin = Config.Ranked.ScoreToWin,
				result = m.result,
			}
		else
			local boss = m.boss
			local b = if boss then boss.boss else nil
			payload = {
				kind = "raid",
				state = m.state,
				name = if m.bossDef then m.bossDef.name else "",
				hp = if b then b.health else 0,
				maxHp = if b then b.maxHealth else 1,
				armor = if b then b.armor else 0,
				maxArmor = if b then b.maxArmor else 1,
				exposed = if b then Raid.isExposed(b, os.clock()) else false,
				aura = if boss then boss.aura else nil,
				endsIn = math.max(0, m.endsAt - os.clock()),
				result = m.result,
				trial = m.trial,
			}
		end
		for _, player in m.humans do
			local c = Combat.byPlayer[player]
			if c and c.matchId == m.id then
				payload.myTeam = c.team
				Net.Match:FireClient(player, payload)
			end
		end
	end
	for key, q in Modes.queues do
		for _, player in q.players do
			Net.Match:FireClient(player, {
				kind = "queue",
				what = key,
				formingIn = math.max(0, q.formAt - os.clock()),
			})
		end
	end
	local w = Modes.weather
	if w then
		local b = w.boss.boss
		if b then
			for _, c in Combat.byPlayer do
				local player = c.player
				if player and c.mode == "battle" and not c.matchId then
					Net.Match:FireClient(player, {
						kind = "weather",
						name = w.def.name,
						hp = b.health,
						maxHp = b.maxHealth,
						armor = b.armor,
						maxArmor = b.maxArmor,
						exposed = Raid.isExposed(b, os.clock()),
						aura = w.boss.aura,
						endsIn = math.max(0, w.endsAt - os.clock()),
					})
				end
			end
		end
	end
end

function Modes.tick(now: number)
	if now >= nextZoneCheck then
		nextZoneCheck = now + 0.25
		zoneCheck(now)
		fillBattle(now)
		formQueues(now)
	end
	for _, m in Modes.matches do
		matchTick(m, now)
	end
	weatherTick(now)
	if now >= nextMatchSync then
		nextMatchSync = now + 0.5
		syncMatches()
	end
end

function Modes.forget(player: Player)
	Modes.dequeue(player)
	local pair = rookieFor[player]
	if pair then
		for _, rb in pair do
			Bots.despawn(rb)
		end
		rookieFor[player] = nil
	end
	lastShrineBank[player] = nil
	for _, m in Modes.matches do
		local i = table.find(m.humans, player)
		if i then
			table.remove(m.humans, i)
		end
	end
end

-- Tester helpers
function Modes.forceRaid(player: Player, index: number, now: number)
	local c = Combat.byPlayer[player]
	if c and c.matchId then
		Modes.leave(player, now)
	end
	local i = math.clamp(index, 1, #Config.Raid.Bosses)
	enqueue(player, "raid", `raid{i}`, Config.Raid.PartySize, i)
	local q = Modes.queues[`raid{i}`]
	if q then
		q.formAt = 0
	end
end

function Modes.forceTrial(player: Player, now: number)
	local c = Combat.byPlayer[player]
	if c and c.matchId then
		Modes.leave(player, now)
	end
	enqueue(player, "trial", `trial:{player.UserId}`, Config.Raid.PartySize, 0)
	local q = Modes.queues[`trial:{player.UserId}`]
	if q then
		q.formAt = 0
	end
end

function Modes.forceRanked(player: Player, sizeIndex: number, now: number)
	local c = Combat.byPlayer[player]
	if c and c.matchId then
		Modes.leave(player, now)
	end
	local size = Config.Ranked.Sizes[math.clamp(sizeIndex, 1, #Config.Ranked.Sizes)]
	enqueue(player, "ranked", `ranked{size}`, size, 0)
	local q = Modes.queues[`ranked{size}`]
	if q then
		q.formAt = 0
	end
end

function Modes.endWeather(now: number)
	endWeather(false, now)
end

function Modes.playerCount(): number
	return #Players:GetPlayers()
end

return Modes
