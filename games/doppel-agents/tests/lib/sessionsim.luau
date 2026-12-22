-- Session simulator for specs: drives the real Heist, Progression and Economy modules
-- with a behavioural model of a rookie (or veteran) player and 7 rival bots.
local Config = require("../../src/shared/Config")
local Heist = require("../../src/shared/Sim/Heist")
local Progression = require("../../src/shared/Sim/Progression")
local Economy = require("../../src/shared/Sim/Economy")
local Rng = require("../../src/shared/Sim/Rng")

local Sim = {}

local DT = 0.5
local TERMINALS = 10

-- skill: 0 = brand-new rookie, 1 = practiced player
function Sim.heist(rng, profile, startAt, skill, beats, gala)
	local rand = function()
		return rng:float()
	end
	local H, R = Config.Heist, Config.Rewards
	local h = Heist.new("glasshouse", gala or false, Config.Pacing.IntroSeconds, rand, H)
	local rookie = profile.heists < Config.Bots.RookieHeists
	local me = Heist.join(h, "me", "You", { bot = false, crew = 1, rookie = rookie, firstIntel = profile.heists == 0 })
	local bots = {}
	for i = 1, 7 do
		local b =
			Heist.join(h, "bot" .. i, "Bot" .. i, { bot = true, crew = i + 1, rookie = false, firstIntel = false })
		b.nextHack = rng:range(35, 75)
		table.insert(bots, b)
	end
	local now = 0
	local nextCopy = Config.Pacing.FirstActionSeconds
	local nextHack = Config.Pacing.FirstRewardSeconds - Config.Heist.HackSeconds - Config.Pacing.IntroSeconds
	local downAt = if rng:chance(0.45 - 0.2 * skill) then rng:range(90, 260) else math.huge
	local takedownAt = if rng:chance(0.4 + 0.3 * skill) then rng:range(120, 300) else math.huge
	local crackChance = 0.25 + 0.25 * skill
	local extractChance = 0.55 + 0.2 * skill
	local plannedExtract = math.huge
	local termAt = 1
	local lastPayout = nil
	local function beat(kind)
		table.insert(beats, { at = startAt + now, kind = kind })
	end
	local function apply(events)
		for _, e in events do
			if e.kind == "xp" and e.spy == "me" then
				local ups = Progression.addXp(profile, e.value, Config.Progression)
				beat("reward")
				for _ = 1, #ups do
					beat("unlock")
				end
			elseif e.kind == "cracked" or e.kind == "pickup" then
				local carrier = h.spies[e.spy]
				local ok = if carrier.bot then rng:chance(0.7) else rng:chance(extractChance)
				plannedExtract = if ok then h.clock + rng:range(25, 60) else math.huge
			elseif e.kind == "packageReset" then
				plannedExtract = math.huge
			end
		end
	end
	local function freeTerminal()
		for _ = 1, TERMINALS do
			termAt = termAt % TERMINALS + 1
			if (h.terminals[termAt] or 0) <= 0 then
				return termAt
			end
		end
		return nil
	end
	while h.phase ~= "done" do
		now += DT
		apply(Heist.step(h, DT, H, R))
		if h.phase == "results" and not lastPayout then
			lastPayout = Heist.payout(h, R)
			for _, p in lastPayout do
				if p.id == "me" then
					Economy.grant(profile, p.cred)
					Progression.addXp(profile, p.xp, Config.Progression)
					profile.stats.extracts += me.score.extracts
					profile.stats.intel += me.score.intel
					profile.stats.takedowns += me.score.takedowns
					profile.stats.cracks += me.score.cracks
					profile.stats.copies += me.score.copies
					if p.won then
						profile.wins += 1
					end
				end
			end
			beat("reward")
			if rng:chance(Config.Economy.DriveChance) then
				Economy.addDrive(profile, profile.clock + now, rand, Config.Economy)
			end
		end
		if not me.downed and (h.phase == "intro" or Heist.active(h)) and now >= nextCopy then
			apply(Heist.copy(h, "me", R))
			beat("action")
			Economy.rollMutation(profile, rand, h.gala, Config.Mutation)
			nextCopy = now + rng:range(16, 30 - 6 * skill)
		end
		if Heist.active(h) then
			if not me.downed then
				if not me.channel and h.clock >= nextHack then
					local t = freeTerminal()
					if t and Heist.begin(h, "me", "hack", t, H, 1) then
						beat("action")
					end
					nextHack = h.clock + rng:range(38 - 10 * skill, 58 - 12 * skill)
				end
				if
					h.phase == "vault"
					and not me.channel
					and me.intel >= H.CrackIntelRequired
					and rng:chance(crackChance * DT / 20)
				then
					if Heist.begin(h, "me", "crack", 0, H, 1) then
						beat("action")
					end
				end
				if me.package and h.clock >= plannedExtract and not me.channel then
					Heist.begin(h, "me", "extract", 0, H, 1)
					beat("action")
				end
				if h.clock >= downAt then
					downAt = math.huge
					apply(Heist.down(h, "me", "bot1", H, R))
				end
				if h.clock >= takedownAt then
					takedownAt = math.huge
					apply(Heist.down(h, "bot" .. rng:int(1, 7), "me", H, R))
					beat("action")
				end
			end
			for _, b in bots do
				if not b.downed and not b.channel then
					if b.package and h.clock >= plannedExtract then
						Heist.begin(h, b.id, "extract", 0, H, 1)
					elseif h.phase == "vault" and b.intel >= H.CrackIntelRequired and rng:chance(DT / 30) then
						Heist.begin(h, b.id, "crack", 0, H, if rookie then Config.Bots.RookieCrackMultiplier else 1)
					elseif h.clock >= b.nextHack then
						local t = freeTerminal()
						if t then
							Heist.begin(h, b.id, "hack", t, H, 1)
						end
						b.nextHack = h.clock + rng:range(40, 75)
					end
				end
			end
		end
	end
	profile.heists += 1
	if h.gala then
		profile.stats.galaHeists += 1
	end
	return now, h
end

-- One play session of at least `minutes` (finishes the heist in progress).
function Sim.session(rng, profile, minutes, skill, startClock, catalog)
	local beats = {}
	local t = 0
	local heists = 0
	profile.clock = startClock or 0
	while t < minutes * 60 do
		local gala = ((profile.clock + t) % Config.Events.GalaPeriodSeconds) < Config.Events.GalaWindowSeconds
		local length = Sim.heist(rng, profile, t, skill, beats, gala)
		t += length
		heists += 1
		-- safehouse intermission: collect drives, browse merchant
		local collected = Economy.collectDrives(profile, profile.clock + t, function()
			return rng:float()
		end, catalog or {}, Config.Economy, Config.Mutation)
		if #collected > 0 then
			table.insert(beats, { at = t + 4, kind = "reward" })
		end
		profile.collected = (profile.collected or 0) + #collected
		t += 14 -- unmasking, paper, one press, doors; nobody waits out the full intermission
	end
	return beats, t, heists
end

function Sim.newProfile(now)
	local p = Economy.newProfile(now or 0, Config.Economy)
	p.clock = now or 0
	return p
end

Sim.Rng = Rng
return Sim
