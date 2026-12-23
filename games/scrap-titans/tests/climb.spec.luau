--!nocheck
-- THE CLIMB: the bolt-on rules and the difficulty curve, from the numbers the game itself uses.
local Climb = require("../src/shared/Sim/Climb")
local Config = require("../src/shared/Config")
local Graft = require("../src/shared/Sim/Graft")
local MechGraph = require("../src/shared/Sim/MechGraph")
local Profile = require("../src/shared/Sim/Profile")

local function rngFrom(seed)
	local s = seed
	return function()
		s = (s * 16807) % 2147483647
		return s / 2147483647
	end
end
local function node(id)
	local d = Config.Blocks[id]
	return { kind = d.kind, mass = d.mass, hp = d.hp, cpu = d.cpu, thrust = d.thrust or 0 }
end

local ROOKIE = { aim = 0.33, hit = 0.6, walk = 3.5, grab = 4, seeks = false }
local AVERAGE = { aim = 0.45, hit = 0.55, walk = 2.5, grab = 2.2, seeks = true }
local GOOD = { aim = 0.64, hit = 0.38, walk = 1.5, grab = 1.2, seeks = true }

local function many(skill, kept, clears)
	local rungs, wins, secs, first, peak, lost = {}, 0, 0, 0, 0, 0
	local n = 400
	for i = 1, n do
		local o = Climb.play(skill, Config.Blocks, Graft, kept, clears or 0, rngFrom(i * 7919))
		table.insert(rungs, o.rung)
		wins += if o.won then 1 else 0
		secs += o.seconds
		first = math.max(first, o.firstBolt)
		peak += o.peak
		lost += o.lost
	end
	table.sort(rungs)
	return {
		mid = rungs[n // 2],
		low = rungs[1],
		wins = wins / n,
		secs = secs / n,
		first = first,
		peak = peak / n,
		lost = lost / n,
	}
end

return function(t)
	t.test("graft: sockets fill in order, then the smallest part goes", function()
		local worn = { armR = Climb.StartArm }
		local seen = {}
		for i = 1, 5 do
			local socket, old
			worn, socket, old = Graft.bolt(worn, Climb.foe(i, 0, 0.5).part)
			table.insert(seen, socket)
			if i < 5 then
				t.eq(old, nil, "nothing pushed off at " .. i)
			else
				t.eq(old.rung, 0, "the starting arm goes first")
			end
		end
		t.eq(table.concat(seen, " "), "armL shoulderR shoulderL back armR")
		t.eq(Graft.count(worn), 5)
	end)

	t.test("graft: every set is one connected robot and each limb comes off in one piece", function()
		local worn = { armR = Climb.StartArm }
		for i = 0, 5 do
			if i > 0 then
				worn = Graft.bolt(worn, Climb.foe(i, 0, 0.5).part)
			end
			local blocks = Graft.blocks(worn, "")
			local g = MechGraph.build(blocks, node)
			t.eq(g.stats.count, #blocks, "no two blocks share a cell at " .. i)
			local _, reach = MechGraph.reachable(g, g.rootKey)
			t.eq(reach, #blocks, "all connected at " .. i)
			for _, s in Graft.Sockets do
				if worn[s] then
					local g2 = MechGraph.build(blocks, node)
					local want, joint = 0, nil
					for _, b in blocks do
						if b.limb == s and b.joint then
							joint = MechGraph.key(b.x, b.y, b.z)
						elseif b.limb == s then
							want += 1
						end
					end
					local off = MechGraph.remove(g2, joint)
					t.eq(#off, want, s .. " falls whole at " .. i)
				end
			end
		end
	end)

	t.test("graft: losing a part shrinks you, bolting it back restores you", function()
		local worn = Graft.bolt({ armR = Climb.StartArm }, Climb.foe(1, 0, 0.5).part)
		local tall = Climb.height(worn)
		local part = worn.armL
		local less = Graft.lose(worn, "armL")
		t.near(Climb.height(less), Climb.Start, 0.001)
		local back, socket = Graft.bolt(less, part)
		t.eq(socket, "armL")
		t.near(Climb.height(back), tall, 0.001)
		t.ok(
			Graft.read(part) ~= nil and Graft.read({ gun = "rail" }) == nil and Graft.read(5) == nil,
			"saves are checked"
		)
	end)

	t.test("climb: old saves load, and a save with half a climb is filled in", function()
		local old = Profile.migrate({ xp = 900, starter = "Scrapper" }, 0, 0, 0)
		t.eq(old.xp, 900)
		t.eq(old.climb.best, 0)
		t.eq(#old.climb.shelf, 0)
		local half = Profile.migrate({ climb = { best = 19.3 } }, 0, 0, 0)
		t.near(half.climb.best, 19.3, 0.001)
		t.eq(half.climb.runs, 0)
		t.eq(#half.climb.shelf, 0)
		t.eq(half.climb.view, "out")
		t.eq(half.climb.told, false)
		t.eq(Profile.migrate({ climb = { view = "in", told = true } }, 0, 0, 0).climb.view, "in")
	end)

	t.test("climb: every foe is bigger than the last and bigger than you", function()
		local worn, last = { armR = Climb.StartArm }, 0
		for i = 1, 5 do
			local f = Climb.foe(i, 0, 0.5)
			t.ok(f.height > last, "taller than the last")
			t.ok(f.height > Climb.height(worn) * 1.15, "taller than you at " .. i)
			last = f.height
			worn = Graft.bolt(worn, f.part)
		end
		t.ok(Climb.height(worn) >= Climb.Start * 2.2, "you end more than twice as tall: " .. Climb.height(worn))
		t.ok(last >= Climb.Start * 3, "the last foe towers over the start")
	end)

	local rookie, average, good = many(ROOKIE), many(AVERAGE), many(GOOD)
	print(
		string.format(
			"  climb curve: rookie foe %d (%.0f%% clear, first bolt by %.0f s), average foe %d (%.0f%%, %.0f s, %.1f m), good foe %d (%.0f%%, %.0f s, %.1f m)",
			rookie.mid,
			rookie.wins * 100,
			rookie.first,
			average.mid,
			average.wins * 100,
			average.secs,
			average.peak,
			good.mid,
			good.wins * 100,
			good.secs,
			good.peak
		)
	)
	t.test("climb: an average first run gets to foe 3 or 4, a good player clears it", function()
		t.ok(average.mid == 3 or average.mid == 4, "average ends on foe " .. average.mid)
		t.ok(average.wins < 0.15, "average clears " .. average.wins)
		t.ok(good.wins > 0.6, "good clears " .. good.wins)
		t.ok(rookie.mid >= 2, "a rookie still sees a second foe: " .. rookie.mid)
	end)
	t.test("climb: nobody loses before the first bolt-on, and it comes within 35 s", function()
		for i = 1, 300 do
			local o = Climb.play(ROOKIE, Config.Blocks, Graft, nil, 0, rngFrom(i * 104729))
			t.ok(o.firstBolt < math.huge, "bolted before it ended")
		end
		t.ok(average.first <= 35, "average first bolt " .. average.first)
	end)
	t.test("climb: a full run takes 2.5 to 4 minutes", function()
		t.ok(good.secs >= 150 and good.secs <= 240, "good run " .. good.secs)
	end)
	t.test("climb: the part you keep gets you further, and clears raise the ladder", function()
		local kept = Climb.foe(3, 0, 0.5).part
		local with = many(AVERAGE, kept)
		t.ok(with.peak > average.peak + 1, "taller with a kept part")
		t.ok(with.wins >= average.wins, "no worse with a kept part")
		local later = many(GOOD, Climb.foe(5, 0, 0.5).part, 3)
		t.ok(later.peak > good.peak, "best can still be beaten after three clears")
	end)
end
