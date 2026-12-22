-- The fight shown on the way back in: real blueprints, real guns, repeatable, and never rigged.
local Autopsy = require("../src/shared/Sim/Autopsy")
local BotBuilds = require("../src/shared/Sim/BotBuilds")
local Config = require("../src/shared/Config")
local Duel = require("../src/shared/Sim/Duel")
local MechGraph = require("../src/shared/Sim/MechGraph")

local function cpuOf(id)
	return Config.Blocks[id].cpu
end
local function kindOf(id)
	return Config.Blocks[id].kind
end
local function node(id)
	local d = Config.Blocks[id]
	return { kind = d.kind, mass = d.mass, hp = d.hp, cpu = d.cpu, thrust = d.thrust or 0 }
end
local deps = {
	build = function(blocks)
		return MechGraph.build(blocks, node)
	end,
	damage = MechGraph.damage,
	near = MechGraph.within,
	unkey = MechGraph.unkey,
	isDead = function(g)
		return MechGraph.isDead(g, Config.Match.DeathFraction)
	end,
	gun = function(id)
		local d = Config.Blocks[id]
		return if d.dmg then { dmg = d.dmg, cooldown = d.cooldown } else nil
	end,
}
local function seeded(s)
	return function()
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
end

return function(t)
	t.test("duel: the same seed is the same fight", function()
		local a, b = BotBuilds.starter("Scrapper", cpuOf), BotBuilds.starter("Bruiser", cpuOf)
		local x, y = Duel.run(a.blocks, b.blocks, seeded(77), deps), Duel.run(a.blocks, b.blocks, seeded(77), deps)
		t.eq(x.won, y.won)
		t.eq(x.secs, y.secs)
		t.eq(#x.a.wounds, #y.a.wounds)
	end)

	t.test("duel: even machines split the wins, and every fight ends in time with real wounds", function()
		local a = BotBuilds.starter("Scrapper", cpuOf)
		local wins, draws, longest = 0, 0, 0
		for s = 1, 200 do
			local r = Duel.run(a.blocks, a.blocks, seeded(s * 7919), deps)
			wins += if r.won then 1 else 0
			draws += if r.draw then 1 else 0
			longest = math.max(longest, r.secs)
			local rep = Autopsy.report(a.blocks, r.a.wounds, kindOf)
			local sum = 0
			for _, p in rep.parts do
				sum += p.share
			end
			t.ok(sum == 100 or rep.total == 0, `shares add to {sum}`)
		end
		print(`    duel: {wins} wins, {draws} draws of 200 mirror fights, longest {longest} s`)
		t.ok(wins >= 70 and wins <= 130, `{wins} wins of 200`)
		t.ok(longest <= Duel.Limit + 1, `{longest} s`)
	end)

	t.test("duel: a machine with no guns never wins", function()
		local a = BotBuilds.starter("Scrapper", cpuOf)
		local bare = {}
		for _, b in a.blocks do
			if kindOf(b.id) ~= "weapon" then
				table.insert(bare, b)
			end
		end
		for s = 1, 20 do
			t.ok(not Duel.run(bare, a.blocks, seeded(s * 31), deps).won)
		end
	end)
end
