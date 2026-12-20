--!strict
-- Pure pacing model, testable in Lune: no Roblox globals, every input passed in.
-- Given ordered session beats, reports when the first action and reward land
-- and the longest stretch with nothing happening.

export type Beat = { at: number, kind: string } -- "action" | "reward" | "unlock"
export type Summary = { firstAction: number?, firstReward: number?, longestGap: number }

local Pacing = {}

function Pacing.summarize(beats: { Beat }): Summary
	local firstAction: number? = nil
	local firstReward: number? = nil
	local longestGap, last = 0, 0
	for _, beat in beats do
		if beat.kind == "action" and firstAction == nil then
			firstAction = beat.at
		elseif beat.kind == "reward" and firstReward == nil then
			firstReward = beat.at
		end
		longestGap = math.max(longestGap, beat.at - last)
		last = beat.at
	end
	return { firstAction = firstAction, firstReward = firstReward, longestGap = longestGap }
end

export type Session = {
	beats: { Beat },
	summary: Summary,
	xp: number,
	level: number,
	progress: number,
	nextUnlock: string,
	firstWinAt: number?,
	voyages: number,
	upgrades: number,
	unlocks: { string },
}

-- A brand-new player's first session, from the real config: press Set Sail, sail one full
-- voyage with bot crewmates, upgrade in the hangar, set sail again until the session ends.
-- deps: Economy, Loot, Director, Hangar, Voyage, Campaign, Rng
function Pacing.firstSession(cfg: any, deps: any, seed: number, skill: number): Session
	local Hangar, Voyage = deps.Hangar, deps.Voyage
	local rng = deps.Rng.new(seed)
	local p = Hangar.new(cfg, 0)
	local beats: { Beat } = {}
	local unlocks: { string } = {}
	local P = cfg.Pacing
	local t = P.FirstActionSeconds
	local voyages, upgrades = 0, 0
	local firstWinAt: number? = nil
	local level = 1
	local function noteLevel(at: number)
		local info = Hangar.levelInfo(cfg, p.xp)
		while level < info.level do
			level += 1
			table.insert(unlocks, cfg.Renown.Unlocks[level] or "Renown Star")
			table.insert(beats, { at = at, kind = "unlock" })
		end
	end
	table.insert(beats, { at = t, kind = "action" }) -- tap the glowing SET SAIL button
	while t < P.SessionSeconds do
		t += cfg.Voyage.LaunchSeconds
		local r = Voyage.simulate(cfg, deps, {
			sector = cfg.SectorOrder[1],
			tiers = p.tiers,
			humans = 1,
			bots = Voyage.crewBots(cfg, 1),
			skill = skill,
			rng = rng,
			pity = p.pity,
			canBreach = level >= cfg.Renown.BreachLevel,
		})
		voyages += 1
		-- XP lands live as each beat happens; cut the voyage off at the session end
		local xpPerBeat = r.cargo.xp / math.max(1, #r.beats)
		local cut = false
		for _, b in r.beats do
			local at = t + b.at
			if at > P.SessionSeconds then
				cut = true
				break
			end
			table.insert(beats, { at = at, kind = b.kind })
			p.xp += xpPerBeat
			noteLevel(at)
		end
		if r.firstWinAt and firstWinAt == nil then
			firstWinAt = t + r.firstWinAt
		end
		if cut then
			break
		end
		t += r.duration
		Hangar.settle(cfg, p, r.cargo, r.outcome, 1)
		table.insert(beats, { at = t, kind = "reward" }) -- haul banked in the hangar
		noteLevel(t)
		-- hangar: upgrades, a beat every few seconds
		-- the hub stay stretches with how much there is to buy; an empty wallet means a quick relaunch
		local bought = deps.Campaign.spend(cfg, deps, p)
		upgrades += bought
		local hubEnd = t + math.min(P.HubBetweenVoyages, P.HubMinSeconds + P.HubPerUpgrade * bought)
		for i = 1, bought do
			table.insert(beats, { at = t + (hubEnd - t) * i / (bought + 1), kind = "unlock" })
		end
		noteLevel(t)
		t = hubEnd
		table.insert(beats, { at = t, kind = "action" })
	end
	table.sort(beats, function(a: Beat, b: Beat)
		return a.at < b.at
	end)
	local info = Hangar.levelInfo(cfg, p.xp)
	return {
		beats = beats,
		summary = Pacing.summarize(beats),
		xp = p.xp,
		level = info.level,
		progress = info.progress,
		nextUnlock = info.nextUnlock,
		firstWinAt = firstWinAt,
		voyages = voyages,
		upgrades = upgrades,
		unlocks = unlocks,
	}
end

return Pacing
