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

	local function coiled(seed: number): (any, any, any)
		local S = Engine.new(deps, { seed = seed, live = true, rookie = true })
		local h, m = S.hunters[1], S.monsters[1]
		h.controlled = true
		for _ = 1, 1200 do
			h.pos = { x = m.pos.x + 26, z = m.pos.z }
			h.f.hp, h.f.state = h.f.maxHp, "up"
			Engine.step(S, 0.1)
			if m.coil then
				return S, h, m
			end
		end
		return S, h, m
	end

	t.test("A first hunt has leaps, and each one coils before it lands", function()
		local S, h, m = coiled(11)
		t.ok(m.coil ~= nil, "it coils at the player")
		if m.coil == nil then
			return
		end
		t.ok(math.abs(m.coil.at.x - h.pos.x) < 6, "it aims where the player stands")
		print(string.format("     first leap coils at %.0f s", S.now))
		local from, hp = m.pos.x, h.f.hp
		for _ = 1, 8 do
			Engine.step(S, 0.1)
		end
		t.ok(m.pos.x == from, "it stays put for 0.8 s")
		local at = m.coil and m.coil.at
		h.pos = { x = h.pos.x, z = h.pos.z + 16 }
		h.f.hp = hp
		for _ = 1, 5 do
			Engine.step(S, 0.1)
		end
		t.ok(m.coil == nil and at ~= nil and math.abs(m.pos.x - at.x) < 12, "it leapt")
		t.ok(h.f.hp >= hp - 0.01, "running clear costs no blood")
	end)

	t.test("A spear in a coiled beast brings it down", function()
		local S, h, m = coiled(12)
		h.cds.Harpoon = 0
		h.input.ability, h.input.abilityTarget = "Harpoon", m.f.id
		local before = m.f.hp + m.f.armor
		table.clear(S.out)
		Engine.step(S, 0.1)
		t.ok(m.coil == nil, "the leap is off")
		t.ok(m.f.staggerUntil > S.now + 2, "it is down for more than 2 s")
		t.ok(before - m.f.hp - m.f.armor >= Config.Leap.FellDamage * 0.9, "it hurt")
		local seen = false
		for _, ev in S.out do
			seen = seen or ev.kind == "felled"
		end
		t.ok(seen, "everyone hears about it")
	end)

	t.test("A spear thrown a breath too early still counts", function()
		local S, h, m = coiled(12)
		h.cds.Harpoon = S.now + 0.25
		h.input.ability, h.input.abilityTarget = "Harpoon", m.f.id
		for _ = 1, 4 do
			Engine.step(S, 0.1)
		end
		t.ok(m.coil == nil and m.f.staggerUntil > S.now + 1.5, "it is held and lands when ready")
		t.ok(h.input.ability == nil, "it is thrown once")

		local S2, h2, m2 = coiled(12)
		h2.cds.Harpoon = S2.now + 3
		h2.input.ability, h2.input.abilityTarget = "Harpoon", m2.f.id
		Engine.step(S2, 0.1)
		t.ok(h2.input.ability == nil, "far too early is dropped")
	end)

	t.test("A stagger or a death breaks the coil, and a dome holds a leaping beast", function()
		local S, _, m = coiled(13)
		t.ok(m.coil ~= nil, "it coils")
		m.f.staggerUntil = S.now + 1
		Engine.step(S, 0.1)
		t.ok(m.coil == nil, "a stagger ends the coil")

		local S2, _, m2 = coiled(14)
		t.ok(m2.coil ~= nil, "it coils")
		m2.f.state = "dead"
		Engine.step(S2, 0.1)
		t.ok(m2.coil == nil, "a dead beast is not coiled")

		local S3, _, m3 = coiled(15)
		t.ok(m3.coil ~= nil, "it coils")
		m3.domeCenter, m3.domeRadius = { x = m3.pos.x, z = m3.pos.z }, 10
		m3.f.trappedUntil = S3.now + 10
		local c = m3.domeCenter
		local widest = 0
		for _ = 1, 25 do
			table.clear(S3.out)
			Engine.step(S3, 0.1)
			for _, ev in S3.out do
				if ev.kind == "pounce" and ev.pos then
					local away = math.sqrt((ev.pos.x - c.x) ^ 2 + (ev.pos.z - c.z) ^ 2)
					t.ok(away <= 10.01, "it lands, and hits, inside the cage")
				end
			end
			widest = math.max(widest, math.sqrt((m3.pos.x - c.x) ^ 2 + (m3.pos.z - c.z) ^ 2))
		end
		t.ok(m3.coil == nil and widest <= 10.01, "the leap stops at the cage")
	end)

	t.test("Breaking the cocoon in time halts evolution, strips armor and staggers the beast", function()
		local f = Combat.newMonster(Config, "m1", "Thornmaw", 1, 1)
		Combat.startEvolve(Config, f, 10)
		t.ok(f.evolvingUntil > 10 and f.cocoonHp > 0 and f.hadCocoon, "cocoon active with breakable shell")
		-- Protected first rookie cocoon (canBreakCocoon = false) never stalls growth under burst fire.
		local rookieHit = Combat.applyDamage(Config, f, f.cocoonMax * 2, 11, nil, Config.Evo.RookieFloor, false)
		t.ok(not rookieHit.cocoonBroken and f.evolvingUntil > 10, "first rookie cocoon completes cleanly")
		-- Standard / stage 2+ cocoon breaks under coordinated pack burst.
		local r = Combat.applyDamage(Config, f, f.cocoonMax, 11.5, nil, nil, true)
		t.ok(r.cocoonBroken, "coordinated burst breaks the cocoon")
		t.eq(f.evolvingUntil, -1, "evolution halted")
		t.eq(f.armor, 0, "armor stripped on shatter")
		t.ok(f.staggerUntil > 11 + 2, "beast staggered after cocoon shatter")
	end)

	t.test("Distant glow lifts the beast out of dark trunks past 25 m", function()
		local nearFill, nearOut = Combat.distantGlow(10, 0)
		local farFill, farOut = Combat.distantGlow(35, 0)
		t.ok(farFill < nearFill - 0.25, "distant beast fill glow increases past 25 m")
		t.ok(farOut < nearOut - 0.15, "distant beast outline brightens past 25 m")
	end)
end
