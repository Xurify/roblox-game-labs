--!strict
-- Player-time model built only from the real config + Sim modules (injected).
-- Used by the pacing spec (first session) and the economy spec (28 days).
-- The model player: smashes dummies, builds the Rocket Hammer, then runs the Wave Pit
-- with 2 bot allies, banking every 5 waves and leaving when a wave takes > LeaveSeconds.

export type Beat = { at: number, kind: "action" | "reward" | "unlock", what: string }
export type Deps = { Blueprint: any, Progression: any, Combat: any, Rolls: any }
export type State = {
	t: number,
	xp: number,
	scrap: number,
	level: number,
	day: number,
	wave: number,
	unbanked: number,
	runs: number,
	kills: number,
	humans: number,
	beats: { Beat }?,
}

local Session = {}
Session.LeaveSeconds = 45

local buildCache: { [number]: any } = {}

local function beat(s: State, kind: "action" | "reward" | "unlock", what: string)
	if s.beats then
		table.insert(s.beats, { at = s.t, kind = kind, what = what })
	end
end

-- Greedy reference build for a level: start from the Rocket Hammer and keep adding the part
-- that raises damage-per-second most while the real validator still accepts it.
function Session.refBuild(level: number, cfg: any, deps: Deps): any
	local cached = buildCache[level]
	if cached and cached.cfg == cfg then
		return cached.stats
	end
	local B, P = deps.Blueprint, deps.Progression
	local budget = P.budget(level, cfg)
	local unlocked = P.unlocked(level, 99, cfg)
	local bp = B.copy(cfg.Presets.rocketHammer)
	local function dps(b: any): number
		local st = B.stats(b, cfg)
		return st.damage / st.cooldown
	end
	local best = dps(bp)
	for _ = 1, cfg.Grid.MaxParts do
		local improved = false
		local socks = B.sockets(bp, cfg)
		local cand, candScore = nil, best
		for _, id in { "hammer", "blade", "rocket", "spring", "handle" } do
			if unlocked[id] then
				for _, s in socks do
					local trial = B.copy(bp)
					table.insert(trial.parts, { p = id, x = s.x, y = s.y })
					if B.validate(trial, budget, cfg, unlocked).ok then
						local d = dps(trial)
						if d > candScore + 0.01 then
							cand, candScore = trial, d
						end
					end
				end
			end
		end
		if cand then
			bp, best, improved = cand, candScore, true
		end
		if not improved then
			break
		end
	end
	local stats = B.stats(bp, cfg)
	buildCache[level] = { cfg = cfg, stats = stats }
	return stats
end

function Session.newState(beats: boolean): State
	return {
		t = 0,
		xp = 0,
		scrap = 0,
		level = 1,
		day = 1,
		wave = 0,
		unbanked = 0,
		runs = 0,
		kills = 0,
		humans = 1,
		beats = if beats then {} else nil,
	}
end

local function gain(s: State, scrap: number, xp: number, cfg: any, deps: Deps, mult: number)
	s.unbanked += math.floor(scrap * mult)
	local before = deps.Progression.info(s.xp, cfg).level
	s.xp += math.floor(xp * mult)
	local after = deps.Progression.info(s.xp, cfg).level
	if after > before then
		s.level = after
		beat(s, "unlock", "level " .. after)
	end
end

local function bank(s: State)
	s.scrap += s.unbanked
	s.unbanked = 0
end

-- Plays the Wave Pit until `untilT`. Returns when time is up (loot banked on exit).
function Session.playWaves(s: State, untilT: number, cfg: any, deps: Deps, feverMult: number?)
	local C = deps.Combat
	local w = cfg.Waves
	local mult = C.coopMult(s.humans, cfg) * (feverMult or 1)
	while s.t < untilT do
		local st = Session.refBuild(s.level, cfg, deps)
		local squadDps = (st.damage / st.cooldown) * (1 + (w.SquadSize - 1) * cfg.Bots.AllyDpsMult)
		if s.wave == 0 then
			s.t += cfg.Onboarding.WalkToPitSeconds
			s.runs += 1
			beat(s, "action", "enter pit")
		end
		s.wave += 1
		local waveStart = s.t
		beat(s, "action", "wave " .. s.wave)
		if C.isBossWave(s.wave, cfg) then
			local hp = C.pitBoss(s.wave, w.SquadSize, cfg)
			-- Telegraph dodges cost ~25% uptime; a beat each 25% of boss HP.
			local dur = hp / (squadDps * 0.75)
			for q = 1, 4 do
				s.t += dur / 4
				beat(s, "action", "boss " .. (q * 25) .. "%")
			end
			local sc, xp = C.pitBossReward(s.wave, cfg)
			gain(s, sc, xp, cfg, deps, mult)
			beat(s, "reward", "boss down")
		else
			for _, kind in C.wave(s.wave, w.SquadSize, cfg) do
				local e = C.enemy(kind, s.wave, cfg)
				s.t += (if kind == "scrapling" then w.SwarmGap else w.SpawnGap) + e.hp / squadDps
				s.kills += 1
				gain(s, e.scrap, e.xp, cfg, deps, mult)
				beat(s, "reward", kind)
			end
		end
		local sc, xp = C.waveClear(s.wave, cfg)
		gain(s, sc, xp, cfg, deps, mult)
		s.t += w.Intermission
		local took = s.t - waveStart
		if s.wave % w.CheckpointEvery == 0 then
			bank(s)
			beat(s, "reward", "checkpoint bank")
		end
		if took > Session.LeaveSeconds then
			bank(s)
			s.wave = 0
		end
	end
	bank(s)
	s.wave = 0
end

-- The first session: dummies → guided Rocket Hammer build → Wave Pit until `minutes`.
function Session.firstSession(minutes: number, cfg: any, deps: Deps): State
	local s = Session.newState(true)
	local o = cfg.Onboarding
	local starter = deps.Blueprint.stats(cfg.Presets.starter, cfg)
	s.t = o.SwingPromptDelay + o.ReactionSeconds
	for i = 1, o.DummyCount do
		local d = deps.Combat.enemy("dummy", 1, cfg)
		local swings = math.ceil(d.hp / starter.damage)
		for _ = 1, swings do
			beat(s, "action", "swing")
			s.t += starter.cooldown
		end
		s.scrap += d.scrap
		gain(s, 0, d.xp, cfg, deps, 1)
		beat(s, "reward", "dummy " .. i)
		s.t += 1.5
	end
	s.t += o.WalkToForgeSeconds
	local steps = #cfg.Presets.rocketHammer.parts
	for i = 1, steps do
		s.t += o.BuildSeconds / steps
		beat(s, "action", "place " .. i)
	end
	beat(s, "unlock", "Rocket Hammer forged")
	Session.playWaves(s, minutes * 60, cfg, deps)
	return s
end

return Session
