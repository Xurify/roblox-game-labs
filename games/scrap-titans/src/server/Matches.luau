--!strict
-- CPU/Power-tier 4v4 PvP matches with instant bot fill and rookie mercy bracket.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Blueprint = require(ReplicatedStorage.Shared.Sim.Blueprint)
local BotBuilds = require(ReplicatedStorage.Shared.Sim.BotBuilds)
local Matchmaking = require(ReplicatedStorage.Shared.Sim.Matchmaking)
local MechGraph = require(ReplicatedStorage.Shared.Sim.MechGraph)

local Bots = require(script.Parent.Bots)
local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Mechs = require(script.Parent.Mechs)
local Net = require(script.Parent.Net)
local Progression = require(script.Parent.Progression)
local Session = require(script.Parent.Session)
local Story = require(script.Parent.Story)
local World = require(script.Parent.World)

type BotSlot = {
	team: number,
	pilot: string,
	bp: BotBuilds.Blueprint,
	diff: Matchmaking.Difficulty,
	mech: Mechs.Mech?,
	respawnAt: number,
}

type HumanSlot = {
	player: Player,
	team: number,
	kills: number,
	deaths: number,
	usedRental: boolean,
	respawnAt: number,
	book: Story.Book,
}

export type Match = {
	id: number,
	zone: string,
	arena: World.Arena,
	tier: number,
	rookie: boolean,
	firstMatch: boolean,
	learning: boolean, -- a first fight waits: nobody moves or shoots until the newcomer opens fire
	bitten: boolean, -- the first fight has already cost the newcomer an arm
	startedAt: number,
	endsAt: number,
	duration: number,
	killTarget: number,
	scores: { [number]: number },
	humans: { [Player]: HumanSlot },
	bots: { BotSlot },
	nextHud: number,
	finished: boolean,
	rival: string?,
}

local Matches = {}

local active: { [number]: Match } = {}
local nextMatchId = 1

local rngObj = Random.new()
local function rng(): number
	return rngObj:NextNumber()
end

local function spawnSpot(arena: World.Arena, team: number): CFrame
	-- The pad with the most room around it, so a squad never drops in on top of itself.
	local list = arena.spawns[team] or arena.spawns[1]
	local best, room = list[1], -1
	for _, cf in list do
		local near = 60 + rng() * 6
		for _, m in Mechs.byId do
			if m.alive then
				near = math.min(near, (m.root.Position - cf.Position).Magnitude)
			end
		end
		if near > room then
			best, room = cf, near
		end
	end
	return best
end

local function spawnBotInMatch(match: Match, slot: BotSlot, now: number, spot: CFrame?)
	local m = Mechs.spawn({
		blocks = slot.bp.blocks,
		name = slot.bp.name,
		pilot = slot.pilot,
		team = slot.team,
		zone = match.zone,
		owner = nil,
		isBot = true,
		cf = spot or spawnSpot(match.arena, slot.team),
		damageMult = slot.diff.damageMult,
		now = now,
	})
	slot.mech = m
	slot.respawnAt = 0
	if m then
		m.tag = { kind = "match", matchId = match.id, botSlot = slot }
		if slot.pilot == match.rival then
			m.model:SetAttribute("Rival", true)
		end
		Bots.attach(m, "match", slot.diff, match.arena.center, match.arena.radius - 16, now)
	end
end

local function countHumans(match: Match, team: number?): number
	local n = 0
	for p, h in match.humans do
		if p.Parent == Players and (team == nil or h.team == team) then
			n += 1
		end
	end
	return n
end

local function pickFreeArena(): World.Arena?
	local used: { [number]: boolean } = {}
	for _, m in active do
		used[m.arena.index] = true
	end
	for _, arena in World.Arenas do
		if not used[arena.index] then
			return arena
		end
	end
	return nil
end

local function getBlueprintCpu(player: Player): number
	local st = Session.get(player)
	if st == nil then
		return 80
	end
	local bp = Session.deployBlueprint(st)
	local cpu = 0
	for _, b in bp.blocks do
		cpu += Defs.cpuOf(b.id)
	end
	return cpu
end

-- With a rival, the fight is a fresh one: same pilot, same machine, same skill, waiting across the road.
function Matches.join(player: Player, now: number?, rival: Story.Foe?): boolean
	local t = now or Clock.now()
	local st = Session.get(player)
	local prof = Data.get(player)
	if st == nil or prof == nil then
		return false
	end
	if st.matchId ~= nil and active[st.matchId] then
		return true
	end

	local bp, usedRental = Session.deployBlueprint(st)
	if #bp.blocks == 0 then
		Net.notify(player, "warn", "Your mech has no parts")
		return false
	end
	local ctx = Progression.blueprintCtx(prof, t, bp)
	local report = Blueprint.validate(bp, ctx)
	if not usedRental and not report.ok then
		Net.notify(player, "warn", `Fix your mech first: {report.reason}`)
		return false
	end

	local cpu = getBlueprintCpu(player)
	local tier = Matchmaking.tier(Config.Tiers, cpu)
	local rookie = Matchmaking.isRookie(prof.matches, Config.Match.RookieMatches)
	local firstMatch = prof.matches == 0

	-- Try to join an open match of matching tier with room on team 1 (or team 2).
	local joined: Match? = nil
	if not firstMatch then
		for _, m in active do
			-- A squadmate's rematch is open to the same rivalry only.
			if rival and m.rival ~= rival.pilot then
				continue
			end
			if not m.finished and m.tier == tier and (t - m.startedAt) <= Config.Match.JoinWindowSeconds then
				if countHumans(m) < Config.Match.TeamSize * 2 then
					joined = m
					break
				end
			end
		end
	end

	if joined then
		local m = joined
		local t1 = countHumans(m, 1)
		local t2 = countHumans(m, 2)
		local team = if t1 <= t2 and t1 < Config.Match.TeamSize then 1 else 2
		-- Replace one bot on that team so team size stays 4v4.
		for i, b in m.bots do
			if b.team == team then
				if b.mech and b.mech.alive then
					Mechs.remove(b.mech)
				end
				table.remove(m.bots, i)
				break
			end
		end
		m.humans[player] = {
			player = player,
			team = team,
			kills = 0,
			deaths = 0,
			usedRental = usedRental,
			respawnAt = 0,
			book = Story.new(),
		}
		st.matchId = m.id
		st.raidId = nil
		st.mode = "match"
		local mech = Session.spawnFor(st, m.zone, team, spawnSpot(m.arena, team))
		if mech then
			mech.tag = { kind = "match", matchId = m.id }
		end
		Session.sendMode(st, { tier = m.tier, team = team })
		Net.notify(player, "good", "You joined a match")
		return true
	end

	local arena = pickFreeArena()
	if arena == nil then
		Net.notify(player, "warn", "No free arena. Try again soon")
		return false
	end

	local id = nextMatchId
	nextMatchId += 1
	local zone = "match_" .. tostring(id)
	local duration = if rookie then Config.Match.RookieSeconds else Config.Match.Seconds
	local killTarget = if rookie then Config.Match.RookieKillTarget else Config.Match.KillTarget

	local match: Match = {
		id = id,
		zone = zone,
		arena = arena,
		tier = tier,
		rookie = rookie,
		firstMatch = firstMatch,
		learning = firstMatch,
		bitten = not firstMatch,
		startedAt = t,
		endsAt = t + duration,
		duration = duration,
		killTarget = killTarget,
		scores = { [1] = 0, [2] = 0 },
		humans = {},
		bots = {},
		nextHud = 0,
		finished = false,
		rival = if rival then rival.pilot else nil,
	}

	match.humans[player] = {
		player = player,
		team = 1,
		kills = 0,
		deaths = 0,
		usedRental = usedRental,
		respawnAt = 0,
		book = Story.new(),
	}

	local botCpu = Matchmaking.botBudget(Config.Tiers, tier, rookie)
	local teamA, teamB = Matchmaking.fill(
		{ { id = player.UserId, cpu = cpu, matches = prof.matches, isBot = false } },
		Config.Match.TeamSize,
		botCpu
	)
	local botRank = math.clamp(tier + 1, 1, 8)
	local function addBotsForTeam(entrants: { Matchmaking.Entrant }, team: number)
		for _, e in entrants do
			if e.isBot then
				local ally = team == 1
				local diff = Matchmaking.difficulty(tier, rookie, firstMatch, ally)
				local slot: BotSlot = {
					team = team,
					pilot = BotBuilds.pilotName(rng),
					bp = BotBuilds.forTier(botCpu, botRank, rng, Defs.cpuOf),
					diff = diff,
					mech = nil,
					respawnAt = 0,
				}
				table.insert(match.bots, slot)
			end
		end
	end
	addBotsForTeam(teamA, 1)
	addBotsForTeam(teamB, 2)

	local rivalSlot: BotSlot? = nil
	if rival then
		for _, slot in match.bots do
			if slot.team == 2 and rivalSlot == nil then
				rivalSlot = slot
				slot.pilot, slot.bp, slot.diff = rival.pilot, rival.bp, rival.diff
			end
		end
	end

	active[id] = match
	Bots.hold(zone, firstMatch)
	st.matchId = id
	st.raidId = nil
	st.mode = "match"
	local mech = Session.spawnFor(st, zone, 1, spawnSpot(arena, 1))
	if mech then
		mech.tag = { kind = "match", matchId = id }
	end
	-- A first fight opens on one machine standing in the road, then the rest drive in one by one.
	local foes = 0
	local function face(slot: BotSlot)
		local from = if mech then mech.root.Position else arena.center
		local pos = arena.center + Vector3.new((from.X - arena.center.X) * 0.4, 4, 26)
		spawnBotInMatch(match, slot, t, CFrame.lookAt(pos, Vector3.new(from.X, 4, from.Z)))
	end
	for _, slot in match.bots do
		if slot == rivalSlot then
			face(slot)
		elseif firstMatch and slot.team == 2 then
			foes += 1
			if foes == 1 then
				face(slot)
			else
				slot.respawnAt = t + foes * 10 - 9
			end
		else
			spawnBotInMatch(match, slot, t)
		end
	end
	Session.sendMode(st, { tier = tier, team = 1, rival = if rival then rival.pilot else nil })
	-- The cockpit coaches a first fight by itself.
	if rival then
		if rival.trophy then
			Net.notify(player, "big", `{rival.pilot} bolted back the {rival.trophy} you tore off!`)
		else
			Net.notify(player, "big", `Rematch against {rival.pilot}`)
		end
	elseif not firstMatch then
		Net.notify(player, "info", `First to {killTarget} kills wins`)
	end
	return true
end

function Matches.leave(player: Player)
	local st = Session.get(player)
	if st == nil or st.matchId == nil then
		return
	end
	local match = active[st.matchId]
	st.matchId = nil
	if match then
		match.humans[player] = nil
		if countHumans(match) == 0 then
			match.finished = true
			Bots.removeInZone(match.zone)
			active[match.id] = nil
		end
	end
end

function Matches.onDeath(victim: Mechs.Mech, killedBy: Mechs.Mech?, now: number)
	local killer = Mechs.credit(victim, killedBy)
	local tag = victim.tag
	if type(tag) ~= "table" or tag.kind ~= "match" then
		return
	end
	local match = active[tag.matchId]
	if match == nil or match.finished then
		return
	end

	local function foeOf(m: Mechs.Mech?): Story.Foe?
		local mt = if m then m.tag else nil
		local slot = if type(mt) == "table" then mt.botSlot :: BotSlot? else nil
		return if slot then { pilot = slot.pilot, bp = slot.bp, diff = slot.diff } else nil
	end

	local scoringTeam = if victim.team == 1 then 2 else 1
	match.scores[scoringTeam] = (match.scores[scoringTeam] or 0) + 1

	if killer and killer.owner then
		local kh = match.humans[killer.owner]
		if kh and killer.team ~= victim.team then
			kh.kills += 1
			Story.wrecked(kh.book, victim, foeOf(victim))
		end
	end

	if victim.owner then
		local vh = match.humans[victim.owner]
		if vh then
			vh.deaths += 1
			Story.life(vh.book, victim)
			Story.wreckedBy(vh.book, foeOf(killedBy or victim.lastAttacker))
			vh.respawnAt = now + Config.Match.RespawnSeconds
			Net.notify(victim.owner, "warn", `Back in {Config.Match.RespawnSeconds} seconds`)
		end
	elseif tag.botSlot then
		local slot = tag.botSlot :: BotSlot
		slot.mech = nil
		slot.respawnAt = now + Config.Match.RespawnSeconds
	end
end

function Matches.onShear(attacker: Mechs.Mech, victim: Mechs.Mech, size: number)
	local st = if attacker.owner then Session.get(attacker.owner) else nil
	local match = if st and st.matchId then active[st.matchId] else nil
	local h = if match and attacker.owner then match.humans[attacker.owner] else nil
	if h and victim.team ~= h.team then
		h.book.limb = math.max(h.book.limb, size)
		-- Record the sheared arm weapon/part so the rival can return in the rematch wearing it.
		local bestId: string? = nil
		local bestPaint: string? = nil
		for key, block in victim.blocks do
			if victim.lostAt[key] then
				local def = Defs.get(block.id)
				if def and def.kind == "weapon" then
					bestId = block.id
					bestPaint = block.paint
					break
				elseif bestId == nil and math.abs(block.x) >= 2 then
					bestId = block.id
					bestPaint = block.paint
				end
			end
		end
		if bestId then
			Story.tornArm(h.book, victim.pilot, bestId, bestPaint)
		end
	end
end

local function finishMatch(match: Match, now: number)
	if match.finished then
		return
	end
	match.finished = true
	local draw = match.scores[1] == match.scores[2]
	local winTeam = if draw then 0 elseif match.scores[1] > match.scores[2] then 1 else 2
	local elapsed = math.max(15, now - match.startedAt)
	local durationScale = math.clamp(elapsed / math.max(1, match.duration), 0.35, 1)

	for player, h in match.humans do
		if player.Parent == Players then
			local st = Session.get(player)
			if st then
				Story.life(h.book, st.mech)
				Session.despawn(st)
				st.matchId = nil
				st.mode = "results"
				local won = h.team == winTeam
				local coopHumans = math.max(0, countHumans(match, h.team) - 1)
				local prof = Data.get(player)
				local before = if prof then prof.matches else 0
				local res = Progression.awardMatch(player, won, h.kills, coopHumans, durationScale, h.usedRental, now)
				Session.sendMode(st)
				if res then
					res.scoreBlue = match.scores[1]
					res.scoreRed = match.scores[2]
					res.myTeam = h.team
					res.tier = match.tier
					res.draw = draw
					Story.finish(player, h.book, res, h.usedRental, before, now)
					Net.sync(player, "results", res)
				end
			end
		end
	end

	Bots.removeInZone(match.zone)
	active[match.id] = nil
end

-- Tester Panel: ends the fight you are in. With no fight on, plays one out in an instant: real hits
-- through the real damage rules on both machines, so the page that follows is a true one.
function Matches.settle(player: Player, won: boolean, now: number)
	local st = Session.get(player)
	if st == nil then
		return
	end
	local match = if st.matchId then active[st.matchId] else nil
	if match == nil then
		if not Matches.join(player, now) then
			return
		end
		match = if st.matchId then active[st.matchId] else nil
	end
	if match == nil then
		return
	end
	local h = match.humans[player]
	local mine = st.mech
	local foe: Mechs.Mech? = nil
	for _, slot in match.bots do
		if slot.team ~= h.team and slot.mech and slot.mech.alive then
			foe = slot.mech
			break
		end
	end
	if mine and foe then
		local function beat(m: Mechs.Mech, by: Mechs.Mech, limb: number, rounds: number)
			for i = 1, rounds do
				for _, b in m.blocks do
					local key = MechGraph.key(b.x, b.y, b.z)
					if b.x * limb >= 1 then
						Mechs.damage(m, key, 26 + rng() * 14, by)
					elseif i % 4 == 0 and b.id ~= "cockpit" then
						Mechs.damage(m, key, 8 + rng() * 10, by)
					end
				end
			end
		end
		local core = MechGraph.key(0, 2, 0)
		beat(mine, foe, -1, 9)
		beat(foe, mine, 1, 7)
		if won then
			Mechs.damage(foe, core, 1e5, mine)
		else
			Mechs.damage(mine, core, 1e5, foe)
		end
	end
	local other = if h.team == 1 then 2 else 1
	match.scores[if won then h.team else other] = match.killTarget
	match.scores[if won then other else h.team] =
		math.min(match.scores[if won then other else h.team], match.killTarget - 1)
	finishMatch(match, now)
end

-- A first fight always teaches loss: about 20 s in, the nearest enemy that can see the newcomer shoots an arm off.
-- The arm lands beside them as a club. It never touches the chest, and it stands down if a limb has already gone.
local function bite(match: Match, me: Mechs.Mech)
	local arms: { [number]: { number } } = { [-1] = {}, [1] = {} }
	local guns = { [-1] = 0, [1] = 0 }
	for key, node in me.graph.nodes do
		local x = MechGraph.unkey(key)
		if math.abs(x) >= 2 then
			local side = math.sign(x)
			if math.abs(x) == 2 then
				table.insert(arms[side], key)
			end
			if node.kind == "weapon" then
				guns[side] += 1
			end
		end
	end
	if next(me.lostAt) ~= nil and (#arms[-1] == 0 or #arms[1] == 0) then
		match.bitten = true
		return
	end
	local foe: Mechs.Mech? = nil
	local reach = 130
	for _, slot in match.bots do
		local b = slot.mech
		if slot.team == 2 and b and b.alive then
			local to = me.root.Position - b.root.Position
			local hit = workspace:Raycast(b.root.Position, to, b.rayParams)
			local seen = if hit then Mechs.fromPart(hit.Instance) else nil
			if to.Magnitude < reach and (hit == nil or seen == me) then
				foe, reach = b, to.Magnitude
			end
		end
	end
	if foe == nil then
		return
	end
	match.bitten = true
	local from: Mechs.Mech = foe
	Bots.rob(from, me)
	local list = arms[if guns[1] < guns[-1] then 1 else -1]
	table.sort(list)
	for i, key in list do
		task.delay((i - 1) * 0.09, function()
			local part = me.parts[key]
			local node = me.graph.nodes[key]
			if me.alive and part and node then
				Mechs.snipe(from, me, key, node.hp + 1)
			end
		end)
	end
end

function Matches.step(now: number)
	local done: { Match } = {}
	for _, match in active do
		if match.finished then
			table.insert(done, match)
		elseif countHumans(match) == 0 then
			match.finished = true
			Bots.removeInZone(match.zone)
			table.insert(done, match)
		elseif now >= match.endsAt or match.scores[1] >= match.killTarget or match.scores[2] >= match.killTarget then
			finishMatch(match, now)
		else
			-- Respawn humans.
			for player, h in match.humans do
				if player.Parent == Players and h.respawnAt > 0 and now >= h.respawnAt then
					h.respawnAt = 0
					local st = Session.get(player)
					if st and st.mode == "match" and st.matchId == match.id then
						local mech = Session.spawnFor(st, match.zone, h.team, spawnSpot(match.arena, h.team))
						if mech then
							mech.tag = { kind = "match", matchId = match.id }
						end
						Session.sendMode(st, { tier = match.tier, team = h.team })
					end
				end
			end
			if match.learning then
				local waited = now - match.startedAt
				local ready = waited > Config.Match.LearnSeconds
				for player in match.humans do
					local st = Session.get(player)
					local m = if st then st.mech else nil
					ready = ready or (m ~= nil and m.input.fire and waited > 1.5)
				end
				match.endsAt = now + match.duration
				if ready then
					match.learning = false
					match.startedAt = now
					Bots.hold(match.zone, false)
					for _, slot in match.bots do
						if slot.respawnAt > 0 then
							slot.respawnAt += waited
						end
					end
				end
			end
			if not match.bitten and now - match.startedAt > 20 then
				for player in match.humans do
					local st = Session.get(player)
					local m = if st then st.mech else nil
					if m and m.alive then
						bite(match, m)
					end
				end
			end
			-- Respawn bots.
			for _, slot in match.bots do
				if slot.respawnAt > 0 and now >= slot.respawnAt and not match.learning then
					spawnBotInMatch(match, slot, now)
				end
			end
			-- Sync match HUD at 4 Hz.
			if now >= match.nextHud then
				match.nextHud = now + 0.25
				local left = math.max(0, math.ceil(match.endsAt - now))
				for player, h in match.humans do
					if player.Parent == Players then
						local st = Session.get(player)
						local m = if st then st.mech else nil
						Net.sync(player, "match", {
							blue = match.scores[1],
							red = match.scores[2],
							target = match.killTarget,
							left = left,
							tier = match.tier,
							team = h.team,
							kills = h.kills,
							respawn = if h.respawnAt > now then math.ceil(h.respawnAt - now) else 0,
							hp = if m and m.alive then math.floor(Mechs.health(m) * 100 + 0.5) else 0,
							blocks = if m and m.alive then m.graph.stats.count else 0,
							maxBlocks = if m then m.graph.initialCount else 0,
							weapons = if m and m.alive then #m.graph.stats.weapons else 0,
							drive = if m and m.alive then m.graph.stats.driveKind else "none",
							boosts = if m and m.alive then m.boostCharges else 0,
							overdrive = if m and m.alive then Mechs.overdriven(m) else false,
						})
					end
				end
			end
		end
	end
	for _, m in done do
		active[m.id] = nil
	end
end

return Matches
