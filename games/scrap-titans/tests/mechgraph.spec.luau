-- Signature mechanic: sub-assembly shear. Cutting one joint on a 300-block mech
-- must detach exactly the blocks behind it, and the connectivity + mass/COM
-- recompute must take <= 2 ms (median of repeated runs).
local Config = require("../src/shared/Config")
local MechGraph = require("../src/shared/Sim/MechGraph")

local function lookup(id: string, _mut: string?)
	local d = Config.Blocks[id]
	return { kind = d.kind, mass = d.mass, hp = d.hp, cpu = d.cpu, thrust = d.thrust or 0 }
end

-- Torso 9x5x5 (225, Pilot Core inside) + 1 joint + arm 5x5x3 minus one (74) = 300.
local function bigMech()
	local blocks = {}
	local arm = {}
	for x = -4, 4 do
		for y = 0, 4 do
			for z = -2, 2 do
				local id = if x == 0 and y == 2 and z == 0 then "cockpit" else "plate"
				table.insert(blocks, { x = x, y = y, z = z, id = id })
			end
		end
	end
	table.insert(blocks, { x = 5, y = 2, z = 0, id = "frame" })
	for x = 6, 10 do
		for y = 0, 4 do
			for z = -1, 1 do
				if not (x == 10 and y == 4 and z == 1) then
					local id = if y == 0 then "wheel" elseif x == 10 and y == 2 then "rail" else "frame"
					table.insert(blocks, { x = x, y = y, z = z, id = id })
					arm[MechGraph.key(x, y, z)] = true
				end
			end
		end
	end
	-- Pilot Core must be first cockpit; it is (only one).
	return blocks, arm
end

local function median(xs)
	table.sort(xs)
	return xs[math.floor(#xs / 2) + 1]
end

return function(t, _ctx)
	t.test("300-block mech: cutting the shoulder joint detaches exactly the arm", function()
		local blocks, arm = bigMech()
		t.eq(#blocks, 300, "block count")
		local g = MechGraph.build(blocks, lookup)
		t.eq(g.stats.count, 300, "graph count")
		local massBefore = g.stats.mass
		local detached = MechGraph.remove(g, MechGraph.key(5, 2, 0))
		t.eq(#detached, 74, "detached count")
		for _, k in detached do
			t.ok(arm[k] == true, "detached block was in the arm")
		end
		t.eq(g.stats.count, 225, "torso remains")
		-- Mass recomputed from what remains.
		local sum = 0
		for _, n in g.nodes do
			sum += n.mass
		end
		t.near(g.stats.mass, sum, 1e-6, "mass recomputed")
		t.ok(g.stats.mass < massBefore, "mass dropped")
		-- Arm held the wheels (y=0 row) and the rail: both lists shrink.
		t.eq(g.stats.wheels, 0, "arm wheels gone")
		t.eq(#g.stats.weapons, 0, "arm rail gone")
		-- COM shifts back toward the torso centre (x=0).
		t.ok(math.abs(g.stats.comX) < 1e-6, "COM recentred")
	end)

	t.test("signature: joint-cut recompute <= 2 ms (median of 40 runs)", function()
		local blocks = bigMech()
		local times = {}
		for _ = 1, 40 do
			local g = MechGraph.build(blocks, lookup)
			local t0 = os.clock()
			local detached = MechGraph.remove(g, MechGraph.key(5, 2, 0))
			local dt = (os.clock() - t0) * 1000
			assert(#detached == 74, "wrong detach")
			table.insert(times, dt)
		end
		local m = median(times)
		print(string.format("    joint-cut recompute median %.3f ms (300 blocks)", m))
		t.ok(m <= 2, `median {m} ms <= 2 ms`)
	end)

	t.test("worst case: interior cut with full BFS also <= 2 ms", function()
		local blocks = bigMech()
		local times = {}
		for _ = 1, 40 do
			local g = MechGraph.build(blocks, lookup)
			local t0 = os.clock()
			local detached = MechGraph.remove(g, MechGraph.key(-1, 2, 0))
			table.insert(times, (os.clock() - t0) * 1000)
			assert(#detached == 0, "interior cut detaches nothing")
		end
		t.ok(median(times) <= 2, "interior median <= 2 ms")
	end)

	t.test("destroying the Pilot Core drops every other block", function()
		local blocks = bigMech()
		local g = MechGraph.build(blocks, lookup)
		local detached = MechGraph.remove(g, MechGraph.key(0, 2, 0))
		t.eq(#detached, 299, "everything else detaches")
		t.eq(g.stats.count, 0, "empty")
	end)

	t.test("damage breaks a block only when hp runs out; chunks split debris", function()
		local blocks = {
			{ x = 0, y = 0, z = 0, id = "cockpit" },
			{ x = 1, y = 0, z = 0, id = "frame" },
			{ x = 2, y = 0, z = 0, id = "frame" },
			{ x = 2, y = 0, z = 1, id = "frame" },
			{ x = 2, y = 0, z = -1, id = "frame" },
			{ x = 2, y = 1, z = 1, id = "blaster" },
		}
		local g = MechGraph.build(blocks, lookup)
		local broke, det = MechGraph.damage(g, MechGraph.key(1, 0, 0), 30)
		t.ok(not broke and #det == 0, "frame survives 30 dmg")
		broke, det = MechGraph.damage(g, MechGraph.key(1, 0, 0), 50)
		t.ok(broke, "frame breaks")
		t.eq(#det, 4, "four blocks hang off it")
		t.eq(#MechGraph.chunks(det), 1, "one debris chunk")
		t.eq(g.stats.count, 1, "only the core remains")
		t.ok(MechGraph.isDead(g, Config.Match.DeathFraction), "below death fraction")
	end)

	t.test("chunks separates disconnected debris", function()
		local keys = { MechGraph.key(0, 0, 0), MechGraph.key(1, 0, 0), MechGraph.key(5, 0, 0) }
		t.eq(#MechGraph.chunks(keys), 2, "two chunks")
	end)
end
