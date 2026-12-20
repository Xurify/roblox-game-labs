--!strict
-- A player's play session as a timeline of beats, built from real MatchSim traces and the
-- real Economy rules. Used by the pacing spec (session 1) and the 28-day economy spec.
-- Deps: { Config, Catalog, Economy, MatchSim, MatchDeps, Rng }.

export type Beat = { at: number, kind: "action" | "reward" | "unlock", label: string? }

export type Outcome = {
	beats: { Beat },
	matches: number,
	xp: number,
	bones: number,
	endProgress: number,
	endRank: number,
	unlocks: { string },
	firstUnlockAt: number?,
}

export type Options = {
	seconds: number, -- planned session length; the player finishes the hunt in progress
	t0: number, -- unix time at session start
	seed: number,
	sample: { any }?, -- precomputed MatchSim results to cycle (fast economy runs)
	friends: number?,
	humans: number?,
}

local Session = {}

local ACTION_KINDS = { shot = true, hit = true, ability = true, track = true }

function Session.matchStats(r: any, rookie: boolean, humans: number, friends: number): any
	local marked = false
	for _, e in r.events do
		if e.kind == "hit" then
			marked = true
			break
		end
	end
	return {
		side = "hunter",
		won = r.winner == "hunters",
		damage = r.playerDamage,
		revives = r.playerRevives,
		kills = r.playerKills,
		stage = r.stageReached,
		downs = 0,
		firstBlood = r.firstBloodByPlayer,
		marked = marked or r.playerDamage > 0,
		humans = humans,
		friends = friends,
		rookie = rookie,
	}
end

function Session.simulate(deps: any, p: any, opts: Options): Outcome
	local cfg = deps.Config
	local Economy = deps.Economy
	local beats: { Beat } = {}
	local unlocks: { string } = {}
	local firstUnlockAt: number? = nil
	local xp0, bones0 = p.Xp, p.Bones
	local function beat(at: number, kind: "action" | "reward" | "unlock", label: string?)
		table.insert(beats, { at = at, kind = kind, label = label })
	end

	local rookie = p.Sessions < cfg.Match.RookieSessions -- login() below makes this session N+1
	local streak = Economy.login(cfg, p, opts.t0)
	if streak > 0 then
		beat(1, "reward", "Daily streak")
	end
	-- spawn in the lodge; the deploy prompt pulses immediately, auto-deploy after the countdown
	local now = cfg.Match.DeployCountdown
	beat(now, "action", "Deploy")
	local matches = 0
	local sampleIdx = opts.seed
	while now < opts.seconds do
		matches += 1
		local r
		if opts.sample then
			local sample = opts.sample
			sampleIdx = (sampleIdx * 1103515245 + 12345) % 2147483648
			r = sample[(sampleIdx % #sample) + 1]
		else
			r = deps.MatchSim.run(deps.MatchDeps, {
				seed = opts.seed * 100 + matches,
				trace = true,
				rookie = rookie,
			})
		end
		local marked = false
		for _, e in r.events do
			local at = now + e.at
			if ACTION_KINDS[e.kind] then
				beat(at, "action", e.kind)
			end
			if e.kind == "hit" and not marked then
				marked = true
				beat(at, "reward", "Beast marked")
			elseif e.kind == "kill" or e.kind == "revive" then
				beat(at, "reward", e.kind)
			end
		end
		now += r.duration
		local stats = Session.matchStats(r, rookie, opts.humans or 1, opts.friends or 0)
		local reward = Economy.matchReward(cfg, stats)
		p.Bones += reward.bones
		p.Matches += 1
		if stats.won then
			p.Wins += 1
		end
		beat(now, "reward", "Hunt results")
		-- every hunt drops a trophy: a pelt for a win, a tooth otherwise; each one rolls for a mutation
		local roll = deps.Mutation.roll(cfg, deps.Rng.new(opts.seed * 31 + p.Matches).next, p.Pity, false, nil)
		p.Pity = roll.pity
		local species = r.species or "Thornmaw"
		Economy.addTrophy(p, if stats.won then "Pelt" else "Tooth", species, roll.mutation, opts.t0 + now)
		for _, rr in Economy.grantXp(cfg, deps.Catalog, p, reward.xp) do
			table.insert(unlocks, rr.Label)
			firstUnlockAt = firstUnlockAt or now
			beat(now + 1, "unlock", rr.Label)
		end
		Economy.weeklyProgress(cfg, deps.Rng, p, opts.t0 + now, "Matches", 1)
		if stats.won then
			Economy.weeklyProgress(cfg, deps.Rng, p, opts.t0 + now, "Wins", 1)
		end
		if stats.kills > 0 then
			Economy.weeklyProgress(cfg, deps.Rng, p, opts.t0 + now, "Wildlife", stats.kills)
		end
		-- results screen, then the lodge lobby (practice range, merchant, trophy wall)
		now += cfg.Match.ResultsSeconds
		beat(now, "action", "Lobby")
		now += cfg.Match.LobbySeconds
		beat(now, "action", "Deploy")
	end
	local lv = Economy.level(cfg, p.Xp)
	return {
		beats = beats,
		matches = matches,
		xp = p.Xp - xp0,
		bones = p.Bones - bones0,
		endProgress = lv.progress,
		endRank = lv.rank,
		unlocks = unlocks,
		firstUnlockAt = firstUnlockAt,
	}
end

-- A day of play: one or more sessions, plus workshop benches and merchant shopping.
function Session.day(deps: any, p: any, day: number, minutes: number, sample: { any }, seed: number): any
	local cfg = deps.Config
	local Economy = deps.Economy
	local t0 = (20000 + day) * 86400 + 18 * 3600 -- evenings, UTC
	-- claim benches started yesterday, then restart them with the best affordable recipe
	for i = 1, Economy.benchCount(p) do
		local b = p.Benches[i]
		if b.Recipe ~= nil and t0 >= b.EndsAt then
			local ok, res = Economy.claimBench(cfg, p, i, t0, ((seed * 7 + i * 13) % 100) / 100)
			if ok then
				Economy.grantXp(cfg, deps.Catalog, p, res.xp)
			end
		end
	end
	local out = Session.simulate(deps, p, { seconds = minutes * 60, t0 = t0, seed = seed, sample = sample })
	local tEnd = t0 + minutes * 60
	for i = 1, Economy.benchCount(p) do
		if p.Benches[i].Recipe == nil then
			for _, tr in p.Trophies do
				if not tr.Mounted and not Economy.trophyLocked(p, tr.Uid) then
					local recipe = if p.Bones >= 90 then "Overnight" else "Quick"
					Economy.startBench(cfg, p, i, recipe, tr.Uid, tEnd)
					break
				end
			end
		end
	end
	-- shop: buy the cheapest unowned item in the current rotation if affordable
	local stock = Economy.merchantStock(cfg, deps.Catalog, deps.Rng, tEnd)
	table.sort(stock, function(a: string, b: string): boolean
		return deps.Catalog.ById[a].Price < deps.Catalog.ById[b].Price
	end)
	for _, id in stock do
		if not p.Owned[id] and p.Bones >= deps.Catalog.ById[id].Price then
			Economy.buy(cfg, deps.Catalog, deps.Rng, p, id, tEnd)
		end
	end
	-- whatever is left above a small reserve goes into trophy infusions (rare-mutation chase)
	local tries = 0
	while p.Bones >= cfg.Economy.InfuseCost + 400 and tries < 40 do
		tries += 1
		local target = p.Trophies[((seed + tries * 17) % #p.Trophies) + 1]
		if target == nil then
			break
		end
		local rng = deps.Rng.new(seed * 977 + tries)
		Economy.infuse(cfg, p, target.Uid, rng.next(), rng.next())
	end
	return out
end

return Session
