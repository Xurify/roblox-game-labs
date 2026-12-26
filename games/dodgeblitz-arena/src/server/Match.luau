--!strict
-- Round loop: hub intermission -> warmup/3v3/Scramble -> overtime -> results -> hub.
-- Solo players enter a live warmup round within seconds, holding a ball with a bot locked on.

local Arrival = require(script.Parent.Arrival)
local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)
local WorldClock = require(script.Parent.WorldClock)
local Arena = require(script.Parent.Arena)
local Fighters = require(script.Parent.Fighters)
local Balls = require(script.Parent.Balls)
local Bots = require(script.Parent.Bots)
local Meta = require(script.Parent.Meta)
local Rivals = require(script.Parent.Rivals)

type Fighter = Ctx.Fighter

local Config = Ctx.Config
local Round = Ctx.Sim.Round
local R = Config.Round

local Lesson = require(script.Parent.Lesson)

local Match = {
	isReady = {} :: { [Player]: boolean },
	titleWait = 0,
	phase = "intermission" :: "intermission" | "live" | "results",
	timer = 4, -- first round starts fast for H1
	mode = "3v3" :: "3v3" | "scramble",
	arenaId = "yard",
	roundState = nil :: any,
	nextMode = nil :: ("3v3" | "scramble")?,
	nextArena = nil :: string?,
	roundCount = 0,
	forcedWarmup = false,
	rankedMatch = false,
	pressed = {} :: { [Player]: boolean }, -- who has asked for the next round
	skipHub = false,
	intro = 0, -- seconds of walk-out left
}

-- People who can see the game. Somebody behind a pre-roll ad stays in the hub, and a bot plays their seat.
local function realPlayers(): { Player }
	return Arrival.list()
end

local function anyRookie(): boolean
	for _, pl in realPlayers() do
		if Meta.isRookie(pl) then
			return true
		end
	end
	return false
end

local function anySkyway(): boolean
	for _, pl in realPlayers() do
		if Meta.layers(pl).skyway then
			return true
		end
	end
	return false
end

local function anyRanked(): boolean
	for _, pl in realPlayers() do
		local p = Meta.get(pl)
		if p.ranked and Meta.layers(pl).ranked then
			return true
		end
	end
	return false
end

local function pickModeAndArena(): ("3v3" | "scramble", string, boolean)
	local warmup = Match.forcedWarmup or (Match.roundCount == 0 and anyRookie())
	Match.forcedWarmup = false
	if warmup then
		return "3v3", "yard", true
	end
	local mode: "3v3" | "scramble" = Match.nextMode or (if Match.roundCount % 3 == 2 then "scramble" else "3v3")
	Match.nextMode = nil
	local arenaId = Match.nextArena
	Match.nextArena = nil
	if not arenaId then
		arenaId = if anySkyway() and (Match.roundCount % 2 == 1) then "skyway" else "yard"
	end
	return mode, arenaId :: string, false
end

local function toHub(f: Fighter)
	if f.player then
		Fighters.place(f, Arena.hubSpot(Ctx.rand))
	else
		Fighters.place(f, Arena.hubPoint(Ctx.rand), Arena.hubCenter)
	end
end

local function spawnPointFor(f: Fighter): Vector3
	local arena = Ctx.arena or Arena.get("yard")
	if not f.inMatch then
		return Arena.hubPoint(Ctx.rand)
	end
	if Match.mode == "scramble" then
		return arena.spawnsF[Ctx.random:NextInteger(1, #arena.spawnsF)]
	end
	local list = if f.team == "A" then arena.spawnsA else arena.spawnsB
	return list[Ctx.random:NextInteger(1, #list)]
end
Ctx.hooks.spawnPoint = spawnPointFor

local function teamCount(team: string): number
	local n = 0
	for _, f in Ctx.fighters do
		if f.inMatch and f.team == team then
			n += 1
		end
	end
	return n
end

local function assignTeamForJoiner(): string
	if Match.mode == "scramble" then
		return "F_" .. tostring(Ctx.random:NextInteger(100, 999))
	end
	-- People share the coral side until it is full, so newcomers always look at the mural.
	local people: { [string]: number } = { A = 0, B = 0 }
	for _, f in Ctx.fighters do
		if f.inMatch and f.player and people[f.team] then
			people[f.team] += 1
		end
	end
	if people.A < Config.Round.TeamSize then
		return "A"
	end
	return if teamCount("A") <= teamCount("B") then "A" else "B"
end

function Match.isTeamPassive(team: string): boolean
	if not Match.roundState then
		return false
	end
	return Round.enemiesPassive(Match.roundState, team)
end
Ctx.hooks.isTeamPassive = Match.isTeamPassive

local function hudSnapshot(): any
	local scores = {}
	local timeLeft = math.max(0, Match.timer)
	local roundPhase = "live"
	if Match.roundState then
		for k, v in Match.roundState.scores do
			scores[k] = v
		end
		timeLeft = Round.timeLeft(Match.roundState)
		roundPhase = Match.roundState.phase
	end
	local arena = Arena.get(Match.arenaId)
	return {
		phase = Match.phase,
		roundPhase = roundPhase,
		mode = Match.mode,
		arena = arena.name,
		arenaId = Match.arenaId,
		timeLeft = timeLeft,
		scores = scores,
		winner = Match.roundState and Match.roundState.winner or nil,
		target = Match.roundState and Match.roundState.rules.koTarget or nil,
		ranked = Match.rankedMatch,
		intro = if Match.intro > 0 then Match.intro else nil,
		warmup = Match.roundState and Match.roundState.rules.warmup or false,
		event = WorldClock.eventKind() or "",
		remix = WorldClock.remix().name,
	}
end

local function pushHud()
	Net.hudAll("match", hudSnapshot())
end

function Match.onKo(victim: Fighter, by: Fighter?, kind: string, rally: number?)
	if Match.phase ~= "live" or not Match.roundState then
		return
	end
	Rivals.onKo(victim, by, victim.stats.empty)
	local scorerTeam: string? = nil
	if by and by ~= victim then
		by.stats.kos += 1
		if kind ~= "standard" and kind ~= "ringout" then
			by.stats.specialKos += 1
		end
		scorerTeam = by.team
	else
		-- Ring-out / self-KO awards the opposing team in 3v3.
		if Match.mode == "3v3" then
			scorerTeam = if victim.team == "A" then "B" else "A"
		end
	end
	local points = Round.rallyPoints(rally)
	local byHuman = by ~= nil and not by.isBot
	local scorerHasHuman = false
	if scorerTeam then
		for _, fighter in Ctx.fighters do
			if not fighter.isBot and fighter.inMatch and fighter.team == scorerTeam then
				scorerHasHuman = true
				break
			end
		end
		-- Only cap ally bots on a team that has a real player, so rival bot teams can still finish normally.
		local allowFinish = byHuman or not scorerHasHuman
		Round.addKo(Match.roundState, scorerTeam, points, allowFinish)
	end
	Net.hudAll("kill", {
		by = by and by.name or "Arena",
		victim = victim.name,
		kind = kind,
		team = scorerTeam,
		rally = rally or 1,
		points = points,
	})
	if Match.roundState.phase == "over" then
		Match.finishRound()
	end
end
Ctx.hooks.onKo = Match.onKo

function Match.startRound()
	Balls.clear()
	Rivals.reset()
	table.clear(Match.pressed)
	Match.skipHub = false
	Match.intro = 0
	Ctx.frozen = false
	local mode, arenaId, warmup = pickModeAndArena()
	Match.mode = mode
	Match.arenaId = arenaId
	Match.rankedMatch = (not warmup) and anyRanked()
	Match.roundCount += 1
	local arena = Arena.get(arenaId)
	Ctx.arena = arena
	local skill = if warmup or anyRookie() then "rookie" else "regular"
	local wantTotal = if mode == "scramble" then R.ScrambleSize else R.TeamSize * 2
	local players = realPlayers()
	local botCount = math.max(0, wantTotal - #players)
	-- Everyone who has been called out turns up, always on the other side.
	local called: { [Fighter]: boolean } = {}
	local feuds: { [Player]: any } = {}
	for _, pl in players do
		local fd = Rivals.active(pl)
		if fd then
			feuds[pl] = fd
			if string.sub(fd.key, 1, 1) == "b" and botCount > 0 then
				called[Bots.named(fd.name)] = true
			end
		end
	end
	Bots.ensure(botCount, skill)
	Bots.applySkillAll(skill)

	local participants: { Fighter } = {}
	for _, pl in players do
		Match.isReady[pl] = true
		local f = Fighters.byPlayer(pl)
		if f then
			table.insert(participants, f)
			f.team = ""
		end
	end
	for f in called do
		table.insert(participants, f)
	end
	for _, f in Ctx.fighters do
		if f.isBot and not called[f] then
			table.insert(participants, f)
		end
	end
	-- A person who calls out a person gets them across the line, first come first served.
	local side: { [Fighter]: string } = {}
	for _, pl in players do
		local fd, f = feuds[pl], Fighters.byPlayer(pl)
		local rival = if fd then Rivals.fighterOf(fd.key) else nil
		if f and rival and rival.player and not side[rival] and side[f] ~= "B" then
			side[f] = "A"
			side[rival] = "B"
		end
	end
	-- Trim excess bots out of the round.
	while #participants > wantTotal do
		local removed = table.remove(participants)
		if removed then
			removed.inMatch = false
			Fighters.place(removed, Arena.hubPoint(Ctx.rand), Arena.hubCenter)
			Fighters.syncAttributes(removed)
		end
	end

	local teams: { string } = {}
	if mode == "scramble" then
		for i, f in participants do
			local t = "F" .. i
			f.inMatch = true
			Fighters.resetCombat(f)
			Fighters.setTeam(f, t, i)
			table.insert(teams, t)
			Fighters.spawnAt(f, arena.spawnsF[((i - 1) % #arena.spawnsF) + 1], arena.center, Config.Fighter.SpawnShield)
			if f.isBot then
				Meta.applyBotLook(f, i)
			end
		end
	else
		for i, f in participants do
			local t = if f.player then side[f] or "A" elseif called[f] or i % 2 == 0 then "B" else "A"
			if not f.player and not called[f] then
				local aCount, bCount = 0, 0
				for j = 1, i - 1 do
					if participants[j].team == "A" then
						aCount += 1
					else
						bCount += 1
					end
				end
				if aCount >= R.TeamSize then
					t = "B"
				elseif bCount >= R.TeamSize then
					t = "A"
				end
			end
			f.inMatch = true
			Fighters.resetCombat(f)
			Fighters.setTeam(f, t, i)
			local list = if t == "A" then arena.spawnsA else arena.spawnsB
			local idx = (teamCount(t) - 1) % #list + 1
			Fighters.spawnAt(f, list[idx], arena.center, Config.Fighter.SpawnShield)
			if f.isBot then
				Meta.applyBotLook(f, i)
			end
		end
		teams = { "A", "B" }
	end

	local favored = if warmup then "A" else nil
	Match.roundState = Round.new({
		duration = if warmup then R.WarmupDuration else R.Duration,
		koTarget = if warmup then R.WarmupKoTarget elseif mode == "scramble" then R.ScrambleKoTarget else R.KoTarget,
		overtimeMax = R.OvertimeMax,
		warmup = warmup,
		favored = favored,
		hasHumans = #players > 0,
	}, teams)
	Match.phase = "live"
	Balls.spawning = true

	-- Give every real player a ball right away so first action is within seconds (H1).
	for _, pl in players do
		local f = Fighters.byPlayer(pl)
		if f then
			Balls.give(f, "standard")
			if warmup and f.rookie then
				Lesson.begin(f)
			end
		end
	end
	for _, p in arena.pads do
		Balls.spawn("standard", nil, p)
	end
	-- The walk-out: each player with a feud watches their own rival arrive.
	for pl, fd in feuds do
		local f, rival = Fighters.byPlayer(pl), Rivals.fighterOf(fd.key)
		if f and rival and rival.inMatch and rival.team ~= f.team then
			Match.intro = R.Versus
			if rival.isBot then
				-- alone down the middle of their half, towards the line
				local out = Vector3.new(if rival.root.Position.X > arena.center.X then 1 else -1, 0, 0)
				local floor = Vector3.new(arena.center.X, rival.root.Position.Y, arena.center.Z)
				Fighters.spawnAt(rival, floor + out * 36, arena.center, R.Versus + Config.Fighter.SpawnShield)
				rival.humanoid:MoveTo(floor + out * 22)
			end
			Net.hud(pl, "versus", {
				id = rival.id,
				name = fd.name,
				me = fd.me,
				them = fd.them,
				seconds = R.Versus,
				mode = mode,
				target = Match.roundState.koTarget,
			})
		end
	end
	Ctx.frozen = Match.intro > 0
	pushHud()
end

function Match.finishRound()
	if Match.phase ~= "live" then
		return
	end
	Match.phase = "results"
	Lesson.clear()
	Match.timer = R.Results
	Match.intro = 0
	Ctx.frozen = false
	Balls.spawning = false
	local rs = Match.roundState
	local winner = rs and rs.winner or nil
	for _, pl in realPlayers() do
		local f = Fighters.byPlayer(pl)
		if f and f.inMatch then
			local coplay = 0
			for _, o in realPlayers() do
				if o ~= pl then
					local of = Fighters.byPlayer(o)
					if of and of.inMatch and of.team == f.team then
						coplay += 1
					end
				end
			end
			local won = winner ~= nil and winner == f.team
			local loop = Rivals.settle(pl, f, won)
			local summary = Meta.recordRound(pl, {
				won = won,
				kos = f.stats.kos,
				catches = f.stats.catches,
				perfects = f.stats.perfects,
				specialKos = f.stats.specialKos,
				coplay = coplay,
				ranked = Match.rankedMatch,
				rally = f.stats.rally,
			})
			summary.loop = loop
			summary.drawn = winner == nil
			summary.warmup = rs and rs.rules.warmup or false
			summary.kos, summary.catches, summary.perfects = f.stats.kos, f.stats.catches, f.stats.perfects
			summary.team = f.team
			summary.scores = if rs then table.clone(rs.scores) else {}
			summary.next = R.Results
			Net.hud(pl, "results", summary)
		end
	end
	pushHud()
end

-- Ends the round now, for whoever is ahead (or for `team`, with the score to match).
function Match.callIt(team: string?)
	local rs = Match.roundState
	if Match.phase ~= "live" or not rs then
		return
	end
	local best, winner, tied = -1, nil :: string?, false
	for t, n in rs.scores do
		if n > best then
			best, winner, tied = n, t, false
		elseif n == best then
			tied = true
		end
	end
	if team and (winner ~= team or tied) then
		rs.scores[team] = best + 1
		winner, tied = team, false
	end
	rs.phase = "over"
	rs.winner = if tied then nil else winner
	Match.finishRound()
end

-- The poster's button. Once every person here has pressed, the next round starts straight away.
function Match.pressNext(player: Player)
	if Match.phase ~= "results" and Match.phase ~= "intermission" then
		return
	end
	if Match.pressed[player] then
		return
	end
	Match.pressed[player] = true
	Rivals.callOut(player)
	Match.hurry()
end

function Match.hurry()
	local players = realPlayers()
	for _, pl in players do
		if not Match.pressed[pl] then
			return
		end
	end
	if #players > 0 then
		Match.skipHub = true
		Match.timer = math.min(Match.timer, R.NextRound)
	end
end

function Match.left(player: Player)
	Match.pressed[player] = nil
	Rivals.forget(player)
	if next(Match.pressed) then
		Match.hurry()
	end
end

local function returnToHub()
	Balls.clear()
	Ctx.arena = nil
	Match.roundState = nil
	Match.phase = "intermission"
	Match.timer = R.Intermission
	for _, f in Ctx.fighters do
		f.inMatch = false
		Fighters.resetCombat(f)
		Fighters.setTeam(f, "hub", 1)
		toHub(f)
	end
	pushHud()
end

function Match.playerJoined(f: Fighter)
	if Match.phase == "live" and Ctx.arena and f.player and Match.isReady[f.player] then
		local t = assignTeamForJoiner()
		f.inMatch = true
		Fighters.resetCombat(f)
		if teamCount(t) > Config.Round.TeamSize then
			-- a bot steps out to make room
			for _, o in Ctx.fighters do
				if o.isBot and o.inMatch and o.team == t then
					o.inMatch = false
					Fighters.place(o, Arena.hubPoint(Ctx.rand), Arena.hubCenter)
					Fighters.syncAttributes(o)
					break
				end
			end
		end
		Fighters.setTeam(f, t, 1)
		if Match.mode == "scramble" and Match.roundState then
			Match.roundState.scores[t] = 0
		end
		Fighters.spawnAt(f, spawnPointFor(f), Ctx.arena.center, Config.Fighter.SpawnShield)
		Balls.give(f, "standard")
		if Match.roundState and Match.roundState.rules.warmup and f.rookie then
			Lesson.begin(f)
		end
	else
		f.inMatch = false
		Fighters.setTeam(f, "hub", 1)
		toHub(f)
	end
end

-- Puts a fresh character back where it belongs.
function Match.settle(f: Fighter)
	if f.inMatch and Ctx.arena then
		Fighters.spawnAt(f, spawnPointFor(f), Ctx.arena.center, Config.Fighter.SpawnShield)
	elseif not f.inMatch then
		toHub(f)
	end
end

-- The client's title is over: start the first round at once, or drop the player into the live one.
function Match.ready(player: Player)
	if Match.isReady[player] then
		return
	end
	Match.isReady[player] = true
	local f = Fighters.byPlayer(player)
	if Match.phase == "live" and f and not f.inMatch then
		Match.playerJoined(f)
	elseif Match.roundCount == 0 then
		Match.timer = math.min(Match.timer, 0.05)
	end
end

local function waitingForTitles(dt: number): boolean
	if Match.roundCount > 0 then
		return false
	end
	local players = realPlayers()
	if #players == 0 then
		return true
	end
	Match.titleWait += dt
	for _, pl in players do
		if not Match.isReady[pl] then
			return Match.titleWait < 14
		end
	end
	return false
end

function Match.forceStart(mode: string?, arenaId: string?, warmup: boolean?)
	if mode == "3v3" or mode == "scramble" then
		Match.nextMode = mode
	end
	if arenaId == "yard" or arenaId == "skyway" then
		Match.nextArena = arenaId
	end
	if warmup then
		Match.forcedWarmup = true
	end
	Match.startRound()
end

local hudAccum = 0

function Match.step(dt: number)
	if Match.phase == "intermission" then
		if waitingForTitles(dt) then
			return
		end
		Match.timer -= dt
		if Match.timer <= 0 then
			Match.startRound()
		end
	elseif Match.phase == "live" and Match.intro > 0 then
		Match.intro -= dt
		if Match.intro <= 0 then
			Match.intro = 0
			Ctx.frozen = false
			pushHud()
		end
	elseif Match.phase == "live" and Match.roundState then
		local prevPhase = Match.roundState.phase
		Round.step(Match.roundState, dt)
		Lesson.step(dt)
		if prevPhase == "live" and Match.roundState.phase == "overtime" then
			Net.announce("OVERTIME! Next KO wins!", { 255, 190, 60 })
		end
		if Match.roundState.phase == "over" then
			Match.finishRound()
		end
	elseif Match.phase == "results" then
		Match.timer -= dt
		if Match.timer <= 0 and Match.skipHub then
			Match.startRound()
		elseif Match.timer <= 0 then
			returnToHub()
		end
	end
	hudAccum += dt
	if hudAccum >= 0.25 then
		hudAccum = 0
		pushHud()
	end
end

return Match
