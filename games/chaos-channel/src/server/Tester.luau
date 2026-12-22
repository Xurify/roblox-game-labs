--!strict
-- Studio-only Tester Panel actions. Never runs on live servers (RunService:IsStudio()).
-- Covers every retention hook (H1-H4), events, bots, time skips, progression jumps and save cycle.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Mutations = require(ReplicatedStorage.Shared.Sim.Mutations)
local Profile = require(ReplicatedStorage.Shared.Sim.Profile)
local Record = require(ReplicatedStorage.Shared.Sim.Record)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)

local Clock = require(script.Parent.Clock)
local Data = require(script.Parent.Data)
local Match = require(script.Parent.Match)
local Meta = require(script.Parent.Meta)
local Net = require(script.Parent.Net)

local Tester = {}

local rng = Rng.new(Random.new():NextInteger(1, 2 ^ 30))

local function guard(): boolean
	return RunService:IsStudio()
end

function Tester.register()
	if not guard() then
		return
	end

	Net.on("testSkipTime", "Tester", function(player, payload)
		if not guard() then
			return
		end
		local secs = Net.int(payload.seconds, 60, 86400 * 30)
		if not secs then
			return
		end
		Clock.skip(secs)
		Meta.tick()
		Meta.pushAll()
		local hrs = math.floor(secs / 3600)
		Meta.toast(player, `Tester: skipped +{hrs}h`, "info")
	end)

	Net.on("testGrant", "Tester", function(player, payload)
		if not guard() then
			return
		end
		local p = Data.get(player)
		if not p then
			return
		end
		local kind = Net.str(payload.kind, 20)
		if kind == "coins" then
			p.coins += 500
			Meta.toast(player, "Tester: +500 coins", "good")
		elseif kind == "tokens" then
			p.tokens += 5
			Meta.toast(player, "Tester: +5 Director Tokens", "good")
		elseif kind == "crates" then
			p.freeCrates += 2
			p.encoreCrates += 1
			Meta.toast(player, "Tester: +2 Wardrobe + 1 Encore Crate", "good")
		elseif kind == "xp" then
			Meta.addXp(player, 600)
			Meta.toast(player, "Tester: +600 XP", "good")
		elseif kind == "mutation" then
			local outfit = Mutations.rollOutfit(Config :: any, rng, 3)
			local mut = Config.Mutations[math.random(1, #Config.Mutations)].id
			local inv = Profile.addItem(p, outfit, mut)
			Meta.recordItem(player, inv, "Tester Roll")
		end
		Meta.push(player)
	end)

	Net.on("testEvent", "Tester", function(player, payload)
		if not guard() then
			return
		end
		local id = Net.str(payload.id, 20)
		if not id then
			return
		end
		if Match.getPhase() ~= "live" then
			Match.forceStart()
		end
		if Match.fireEvent(id, true, "TESTER") then
			Meta.toast(player, `Tester: fired {id}`, "gold")
		end
	end)

	Net.on("testBots", "Tester", function(player, payload)
		if not guard() then
			return
		end
		local delta = Net.int(payload.delta, -5, 5)
		if not delta then
			return
		end
		Match.adjustExtraBots(delta)
		Meta.toast(player, `Tester: bot delta {delta}`, "info")
	end)

	Net.on("testStage", "Tester", function(player, payload)
		if not guard() then
			return
		end
		local p = Data.get(player)
		if not p then
			return
		end
		local stage = Net.str(payload.stage, 20)
		if stage == "rookie" then
			p.matches = 0
			p.level = 1
			p.xp = 0
			p.firstJoin = Clock.now()
			Meta.toast(player, "Tester: reset to Rookie (Day 0, L1)", "info")
		elseif stage == "day4" then
			p.firstJoin = Clock.now() - 4 * 86400
			p.matches = math.max(p.matches, 4)
			Match.setForcedArena("Marsh")
			Meta.toast(player, "Tester: Day 4+ unlocked (Marsh + Perks)", "unlock")
		elseif stage == "level10" then
			p.level = 10
			p.xp = 0
			Meta.toast(player, "Tester: jumped to Level 10", "unlock")
		elseif stage == "endgame" then
			p.level = 41
			p.xp = 0
			p.firstJoin = Clock.now() - 10 * 86400
			p.tokens = math.max(p.tokens, 10)
			Meta.toast(player, "Tester: jumped to Level 41 (Encore loop)", "unlock")
		end
		Meta.push(player)
	end)

	Net.on("testRejoin", "Tester", function(player, _payload)
		if not guard() then
			return
		end
		local saved = Data.save(player)
		Data.reset(player)
		Data.load(player)
		Meta.dress(player)
		Meta.push(player)
		Meta.toast(
			player,
			if saved then "Tester: simulated leave + rejoin (save restored)" else "Tester: save failed",
			if saved then "good" else "bad"
		)
	end)

	-- The loop between shows: the trailer, a rival, and coming back after a while.
	Net.on("testLoop", "Tester", function(player, payload)
		if not guard() then
			return
		end
		local p = Data.get(player)
		if not p then
			return
		end
		local what = Net.str(payload.what, 12)
		if what == "trailer" then
			Match.forceEnd()
		elseif what == "rival" then
			local name = Config.Bots.Names[rng:int(1, #Config.Bots.Names)]
			Record.lostTo(p, name, "Chef")
			Meta.push(player)
			Meta.toast(player, `Tester: {name} is booked on your next show`, "info")
		elseif what == "away" then
			if not p.lastShow.at then
				p.lastShow = {
					at = Clock.now(),
					place = 4,
					kills = 2,
					by = "Rizzo",
					how = "a foam mallet",
					moment = Record.moment(4, 2, false, 3),
					arena = "Backlot",
				}
			end
			Clock.skip(3600)
			Meta.previously(player)
		end
	end)

	Net.on("testMatch", "Tester", function(player, payload)
		if not guard() then
			return
		end
		local cmd = Net.str(payload.cmd, 20)
		if cmd == "start" then
			Match.forceStart()
		elseif cmd == "end" then
			Match.forceEnd()
		elseif cmd == "direct" then
			Match.setForcedDirector(player)
			Match.forceStart()
			Meta.toast(player, "Tester: you are the Show Director!", "gold")
		elseif cmd == "marsh" then
			Match.setForcedArena("Marsh")
			Match.forceStart()
		elseif cmd == "backlot" then
			Match.setForcedArena("Backlot")
			Match.forceStart()
		end
	end)

	Net.on("testPrime", "Tester", function(player, _payload)
		if not guard() then
			return
		end
		Clock.primeTimeForced = not Clock.primeTimeForced
		Meta.tick()
		Meta.pushAll()
		Meta.toast(player, `Tester: Prime Time forced = {tostring(Clock.primeTimeForced)}`, "prime")
	end)
end

return Tester
