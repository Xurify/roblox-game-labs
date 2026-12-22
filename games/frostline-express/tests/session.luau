--!nocheck
-- Shared first-session simulator for the pacing and economy specs.
-- A stand-in player is driven by the crew bot brain; XP flows through the real Meta rules.
local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local Match = require("../src/shared/Sim/Match")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Meta = require("../src/shared/Sim/Meta")

local Session = {}

-- Play voyages until `minutes` of session time pass. Returns beats and the profile.
function Session.play(seed, profile, minutes, opts)
	opts = opts or {}
	local rng = Rng.new(seed)
	local p = profile
	local beats = {}
	local clock = opts.clockStart or 0
	local startClock = clock
	local P = Config.Pacing
	local curState = nil
	local function beat(at, kind)
		local you = curState and curState.byId.you
		local tag = curState and (curState.phase .. (you and not Match.isActive(curState, you) and "/out" or "")) or "-"
		table.insert(beats, { at = at - startClock, kind = kind, tag = tag })
	end
	local function gainXp(at, xp)
		local unlocks = Meta.addXp(Config, p, xp)
		for _ in unlocks do
			beat(at, "unlock")
		end
	end
	local voyageXp = 0
	while clock - startClock < minutes * 60 do
		local rookie = Meta.isRookie(Config, p)
		local state = Match.new(Config, rng, {
			humans = { { id = "you", name = "You", rookie = rookie, canBeTraitor = not rookie } },
			rookie = rookie,
			aurora = Meta.isAurora(Config, opts.now or 0),
		})
		curState = state
		local you = state.byId.you
		you.isBot = true -- stand-in policy: plays like a diligent crew bot
		local seenJobs, seenLeg, seenPhase = 0, 1, state.phase
		local lastPing = 0
		local lastJobAt = clock
		-- cold open: every voyage starts beside the glowing coal pile (depot shovel prompt)
		beat(clock + P.FirstActionSeconds, "action")
		if not p.firstShovel then
			p.firstShovel = true
			p.embers += Config.Meta.FirstShovelBonus
			beat(clock + P.FirstRewardSeconds, "reward")
			gainXp(clock + P.FirstRewardSeconds, Meta.jobXp(Config, 0))
		end
		while state.phase ~= "Ended" do
			Match.tick(state, 0.5, rng, BotBrain)
			local now = clock + state.t
			-- a person who has stood idle for half a minute takes the sweep that every car offers
			if you.jobs ~= seenJobs or state.phase == "Hearing" then
				lastJobAt = now
			elseif now - lastJobAt >= 30 and Match.isActive(state, you) then
				lastJobAt = now
				Match.doTask(state, "you", "Patrol", nil, rng, BotBrain)
			end
			while you.jobs > seenJobs do
				seenJobs += 1
				beat(now, "action")
				if not p.firstShovel then
					p.firstShovel = true
					p.embers += Config.Meta.FirstShovelBonus
					beat(now, "reward")
				end
				gainXp(now, Meta.jobXp(Config, seenJobs - 1))
			end
			if state.leg > seenLeg or (state.phase == "Stop" and seenPhase == "Travel") then
				if state.phase == "Stop" then
					beat(now, "reward") -- leg cleared toast
					gainXp(now, Config.Meta.XpLeg)
				end
				seenLeg = state.leg
			end
			if state.phase == "Hearing" and seenPhase ~= "Hearing" then
				beat(now + 6, "action") -- cast a vote
			end
			if seenPhase == "Hearing" and state.phase ~= "Hearing" then
				beat(now, "action") -- the verdict: the platform scene tells you if your vote was right
			end
			seenPhase = state.phase
			if not Match.isActive(state, you) and now - lastPing >= P.SpiritPingEvery then
				lastPing = now
				beat(now, "action") -- spirits and the brig still ping and examine
			end
		end
		local won = (state.winner == "Crew") ~= you.traitor
		local reward = Meta.voyageReward(Config, {
			jobs = you.jobs,
			clues = you.cluesFound,
			correctVotes = you.correctVotes,
			bounties = you.bounties,
			sabotages = 0,
			legs = state.leg,
			won = won,
		}, opts.humans or 1)
		clock += state.t
		p.voyages += 1
		if won then
			p.wins += 1
		end
		p.embers += reward.embers
		voyageXp += reward.xp
		beat(clock, "reward")
		gainXp(clock, reward.xp)
		clock += P.IntermissionSeconds
	end
	-- votes are logged ahead of time, so put the beats back in order before measuring gaps
	table.sort(beats, function(a, b)
		return a.at < b.at
	end)
	return beats, p, clock - startClock
end

return Session
