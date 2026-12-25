-- The end-of-match loop: where it broke, a refit that really helps, the number, the rival.
local Autopsy = require("../src/shared/Sim/Autopsy")
local Blueprint = require("../src/shared/Sim/Blueprint")
local BotBuilds = require("../src/shared/Sim/BotBuilds")
local Config = require("../src/shared/Config")
local MechGraph = require("../src/shared/Sim/MechGraph")

local function getDef(id)
	return Config.Blocks[id]
end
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
local function ctx(rank, cap, muts)
	return {
		getDef = getDef,
		cpuCap = cap,
		bounds = Config.BuildBounds,
		maxBlocks = Config.MaxBlocks,
		isUnlocked = function(id)
			return Config.Blocks[id] ~= nil and Config.Blocks[id].rank <= rank
		end,
		mutAvailable = function()
			return muts or 0
		end,
	}
end
local function rules(c)
	return {
		getDef = getDef,
		isUnlocked = c.isUnlocked,
		apply = function(bp, op)
			return Blueprint.refit(bp, c, op)
		end,
	}
end

-- Shoots one cell of a build until it breaks, the way the server records it.
local function shoot(bp, x, y, z, dmg)
	local g = MechGraph.build(bp.blocks, node)
	local log, order = {}, 0
	local function at(k)
		log[k] = log[k] or { dmg = 0 }
		return log[k]
	end
	local dealt = 0
	local k = MechGraph.key(x, y, z)
	while g.nodes[k] do
		local real = math.min(dmg, g.nodes[k].hp)
		dealt += real
		at(k).dmg += real
		local broke, off = MechGraph.damage(g, k, dmg)
		if broke then
			order += 1
			at(k).lost = order
			for _, o in off do
				at(o).lost = order
			end
		end
	end
	local wounds = {}
	for key, w in log do
		local wx, wy, wz = MechGraph.unkey(key)
		table.insert(wounds, { x = wx, y = wy, z = wz, dmg = w.dmg, lost = w.lost })
	end
	return wounds, dealt
end

return function(t)
	t.test("shares always add to 100", function()
		for _, list in { { 1, 1, 1 }, { 5, 0, 3, 7, 11, 2 }, { 0.2, 999, 3 }, { 1 }, { 33, 33, 33, 33, 33, 33 } } do
			local sum = 0
			for _, s in Autopsy.shares(list) do
				sum += s
			end
			t.eq(sum, 100)
		end
		t.eq(Autopsy.shares({ 0, 0 })[1], 0)
	end)

	t.test("the report matches the hits and names the limb that went first", function()
		for _, id in { "Scrapper", "Longshot", "Bruiser" } do
			local bp = BotBuilds.starter(id, cpuOf)
			local wounds, dealt = shoot(bp, -2, 2, 0, 24)
			local r = Autopsy.report(bp.blocks, wounds, kindOf)
			t.near(r.total, dealt, 0.001, id)
			t.eq(r.worst, "armL", id)
			t.eq(r.first, "armL", id)
			t.eq(Autopsy.line(r), "LEFT ARM TOOK 100%. IT BROKE FIRST.", id)
			local sum = 0
			for _, p in r.parts do
				sum += p.share
			end
			t.eq(sum, 100, id)
		end
	end)

	t.test("no hits, no story", function()
		local bp = BotBuilds.starter("Scrapper", cpuOf)
		local r = Autopsy.report(bp.blocks, {}, kindOf)
		t.eq(r.worst, nil)
		t.eq(r.first, nil)
		t.eq(Autopsy.line(r), "NO DAMAGE.")
	end)

	t.test("joint strength is the cheapest way through", function()
		local bp = BotBuilds.starter("Scrapper", cpuOf)
		t.eq(Autopsy.strength(bp.blocks, "armL", getDef), Config.Blocks.frame.hp)
	end)

	t.test("a brace is legal, in budget and makes the limb harder to shoot off", function()
		for _, id in { "Scrapper", "Longshot", "Bruiser" } do
			for rank = 1, 6, 5 do
				local bp = BotBuilds.starter(id, cpuOf)
				local c = ctx(rank, Config.Cpu.Base)
				for _, zone in { "armL", "armR" } do
					local fix = Autopsy.brace(bp, zone, rules(c))
					t.ok(fix, `{id} {zone} has a fix at rank {rank}`)
					t.ok(fix.after > fix.before, "stronger")
					local out = Blueprint.refit(bp, c, fix.op)
					t.ok(out and Blueprint.validate(out, c).ok, "legal")
					t.ok(Blueprint.cpu(out, getDef) <= c.cpuCap, "budget")
					t.eq(Autopsy.strength(out.blocks, zone, getDef), fix.after, "promise kept")
					-- The same shots that took the arm off no longer do.
					local g = MechGraph.build(out.blocks, node)
					local gun = MechGraph.key(if zone == "armL" then -3 else 3, 1, 0)
					MechGraph.damage(g, MechGraph.key(if zone == "armL" then -2 else 2, 2, 0), fix.before)
					t.ok(g.nodes[gun], "arm still on")
				end
			end
		end
	end)

	t.test("no suggestion when nothing legal helps", function()
		local bp = BotBuilds.starter("Scrapper", cpuOf)
		local full = ctx(1, Blueprint.cpu(bp, getDef))
		t.eq(Autopsy.brace(bp, "armL", rules(full)), nil)
		t.eq(Autopsy.brace(bp, "core", rules(ctx(1, 90))), nil)
		t.eq(Autopsy.fit(bp, "blaster", "volcanic", "armL", rules(ctx(1, 90, 0))), nil)
	end)

	t.test("the suggestion after a real beating is legal for every build", function()
		local seen = {}
		for _, id in { "Scrapper", "Longshot", "Bruiser" } do
			local bp = BotBuilds.starter(id, cpuOf)
			for _, spot in { { -2, 2, 0 }, { 2, 2, 0 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 2, 0 }, { 0, 1, 0 } } do
				for _, cap in { Blueprint.cpu(bp, getDef), 90, 130 } do
					local c = ctx(2, cap)
					local wounds = shoot(bp, spot[1], spot[2], spot[3], 30)
					local r = Autopsy.report(bp.blocks, wounds, kindOf)
					local fix = Autopsy.suggest(bp, r, wounds, rules(c))
					if fix then
						seen[fix.kind] = true
						local out = Blueprint.refit(bp, c, fix.op)
						t.ok(out and Blueprint.validate(out, c).ok, "legal")
						t.ok(Blueprint.cpu(out, getDef) <= cap, "budget")
						t.ok(fix.after > fix.before, "helps")
					end
					if cap == 130 and spot[1] ~= 0 then
						t.ok(fix, `{id} {spot[1]},{spot[2]} gets a suggestion`)
					end
				end
			end
		end
		t.ok(seen.brace and seen.cover, "both kinds come up")
	end)

	t.test("a salvaged part goes on the limb that got hurt", function()
		local bp = BotBuilds.starter("Scrapper", cpuOf)
		local c = ctx(1, 90, 1)
		local fix = Autopsy.fit(bp, "blaster", "volcanic", "armL", rules(c))
		t.eq(fix.zone, "armL")
		local out = Blueprint.refit(bp, c, fix.op)
		t.eq(#out.blocks, #bp.blocks)
		t.eq(Blueprint.at(out, fix.op.x, fix.op.y, fix.op.z).mut, "volcanic")
	end)

	t.test("big builds stay quick to check", function()
		local bp = BotBuilds.forTier(460, 8, function()
			return 0.5
		end, cpuOf)
		local t0 = os.clock()
		Autopsy.brace(bp, "armL", rules(ctx(8, 590)))
		t.ok(os.clock() - t0 < 0.25, `took {os.clock() - t0}`)
	end)

	t.test("the number: first match, new best, not a best", function()
		local m, best = Autopsy.mark({ wrecks = 0, limb = 0 }, 0, 1, 9)
		t.ok(m.first and not m.record, "first match sets the bar quietly")
		t.eq(best.wrecks, 1)
		m, best = Autopsy.mark(best, 1, 3, 4)
		t.eq(m.kind, "wrecks")
		t.ok(m.record)
		t.eq(m.next, 4)
		m, best = Autopsy.mark(best, 2, 1, 5)
		t.ok(not m.record)
		t.eq(best.wrecks, 3)
		t.eq(best.limb, 9)
		m = Autopsy.mark(best, 3, 0, 0)
		t.eq(m.value, 0)
		t.eq(m.next, 4)
	end)

	t.test("a rival keeps a running score and a few are remembered", function()
		local list = {}
		local r = { pilot = "Ada", name = "Longshot", code = "x", diff = {}, you = 0, them = 0 }
		local now
		list, now = Autopsy.score(list, r, 0, 2, 3)
		t.eq(now.them, 2)
		list, now = Autopsy.score(list, r, 1, 0, 3)
		t.eq(now.you, 1)
		t.eq(now.them, 2)
		t.eq(#list, 1)
		for _, n in { "B", "C", "D" } do
			list = Autopsy.score(list, { pilot = n, name = n, code = "x", diff = {}, you = 0, them = 0 }, 0, 1, 3)
		end
		t.eq(#list, 3)
		t.eq(list[1].pilot, "D")
	end)

	t.test("rival returns wearing the arm you tore off", function()
		local bp = BotBuilds.starter("Scrapper", cpuOf)
		local out, side = Autopsy.wearTornArm(bp, "rail", "ember", kindOf)
		t.ok(out ~= nil, "trophy arm applied")
		t.ok(side == "armL" or side == "armR", "placed on an arm socket")
		local foundTrophy = false
		for _, block in (out :: any).blocks do
			if block.id == "rail" and block.paint == "ember" then
				foundTrophy = true
				break
			end
		end
		t.ok(foundTrophy, "rival blueprint now wears the torn-off rail arm")
	end)
end
