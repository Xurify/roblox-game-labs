-- Steppable Engine spec: verifies live-server contract (0.1 s steps, controlled actors,
-- Stampede wildlife, bot add/remove, FX event emission, deterministic finish).
local Config = require("../src/shared/Config")
local Combat = require("../src/shared/Sim/Combat")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Rng = require("../src/shared/Sim/Rng")
local Engine = require("../src/shared/Sim/Engine")

local deps = { Config = Config, Combat = Combat, BotBrain = BotBrain, Rng = Rng }

return function(t, _ctx)
	t.test("Engine steps at 0.1 s and finishes with live FX events", function()
		local S = Engine.new(deps, { seed = 101, live = true })
		local done = false
		local ticks = 0
		while not done and ticks < 8000 do
			ticks += 1
			done = Engine.step(S, 0.1)
		end
		t.ok(done, "match finished")
		t.ok(S.winner == "hunters" or S.winner == "monster", "valid winner")
		t.ok(#S.out > 0, "emitted live FX events")
	end)

	t.test("Engine supports adding/removing bot hunters and Stampede wildlife", function()
		local S = Engine.new(deps, { seed = 202, live = true })
		local h0 = #S.hunters
		local w0 = #S.wild
		local added = Engine.addHunter(S, "Striker")
		t.eq(#S.hunters, h0 + 1, "bot added")
		t.ok(Engine.removeHunter(S, added.f.id), "bot removed")
		t.eq(#S.hunters, h0, "back to original count")
		Engine.addWildlife(S, Config.Events.StampedeExtraWildlife)
		t.eq(#S.wild, w0 + Config.Events.StampedeExtraWildlife, "stampede wildlife added")
	end)

	t.test("A protected hunt shows its first evolution before minute 3", function()
		local seen, latest = 0, 0
		for seed = 1, 40 do
			local S = Engine.new(deps, { seed = seed, live = true, rookie = true })
			for _ = 1, 1800 do
				if Engine.step(S, 0.1) or S.stageReached >= 2 then
					break
				end
			end
			if S.stageReached >= 2 then
				seen += 1
				latest = math.max(latest, S.now)
			end
		end
		print(string.format("     rookie evolution seen in %d/40 hunts, latest at %.0f s", seen, latest))
		t.ok(seen >= 38, "evolution seen in " .. seen .. " of 40")
	end)

	t.test("Engine validates controlled player hunter input", function()
		local S = Engine.new(deps, { seed = 303, live = true })
		local h = S.hunters[1]
		local m = S.monsters[1]
		h.controlled = true
		h.pos = { x = m.pos.x + 10, z = m.pos.z }
		h.input.target = m.f.id
		local armorBefore = m.f.armor
		Engine.step(S, 0.1)
		t.ok(m.f.armor < armorBefore or m.f.hp < m.f.maxHp, "player hunter dealt damage")
		t.ok(S.firstContact ~= nil, "contact recorded")
	end)
end
