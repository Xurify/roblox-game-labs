--!nocheck
local Config = require("../src/shared/Config")
local House = require("../src/shared/Sim/House")
local Walk = require("../src/shared/Sim/Walk")
local Rooms = require("../src/shared/Sim/Rooms")

-- 3,000 floors, heights 1 to 30. check.sh splits them over several processes.
local FLOORS = 3000
local function make(seed, floor, last)
	return House.generate({
		seed = seed,
		floor = floor,
		speed = Config.Walk,
		delay = Config.Delay,
		touch = Config.Touch,
		last = last,
	})
end
-- the seeds the live game uses are random; these are spread over the whole range
local function seedOf(i)
	return (i * 2654435761) % 4294967296
end

return function(t, ctx)
	local bad = { solve = 0, overlap = 0, key = 0, loop = 0, lanes = 0, stair = 0, lamp = 0, south = 0 }
	local first = {}
	local function fail(k, seed, floor)
		bad[k] += 1
		first[k] = first[k] or `floor {floor} seed {seed}`
	end
	local kinds, minSlack = {}, math.huge
	for i = ctx.part or 1, FLOORS, ctx.parts do
		local floor, seed = 1 + (i - 1) % 30, seedOf(i)
		local ok, h = pcall(make, seed, floor)
		if not ok then
			fail("solve", seed, floor)
			continue
		end
		local run = Walk.solve(h, Config.Walk, Config.Delay, Config.Touch)
		if not run or run.slack < h.margin then
			fail("solve", seed, floor)
		else
			minSlack = math.min(minSlack, run.slack)
		end
		local seen = {}
		for _, r in h.rooms do
			kinds[r.kind] = (kinds[r.kind] or 0) + 1
			if r.z < 0 then
				fail("south", seed, floor)
			end
			for x = r.x, r.x + r.w - 1 do
				for z = r.z, r.z + r.d - 1 do
					local k = x * 1000 + z
					if seen[k] then
						fail("overlap", seed, floor)
					end
					seen[k] = true
				end
			end
		end
		if #h.rooms[h.key.room].doors ~= 1 then
			fail("key", seed, floor)
		end
		if House.loops({ rooms = h.rooms, doors = h.doors }) < 1 then
			fail("loop", seed, floor)
		end
		local locked = 0
		for _, d in h.doors do
			if d.lock == "stairs" then
				locked += 1
			end
		end
		if locked ~= 1 then
			fail("stair", seed, floor)
		end
		local lit = {}
		for _, l in h.lamps do
			lit[l.room] = true
		end
		for _, r in h.rooms do
			if not r.closed and not lit[r.id] and r.kind ~= "bay" then
				fail("lamp", seed, floor)
			end
			for n, it in r.items do
				local size = Rooms.items[it.what]
				local w, d = size.w, size.d
				if it.face % 2 == 1 then
					w, d = d, w
				end
				local box = { x0 = it.x - w / 2, z0 = it.z - d / 2, x1 = it.x + w / 2, z1 = it.z + d / 2 }
				for _, lane in House.lanes(h, r) do
					if Walk.hits(lane.a, lane.b, box, 1.2) then
						fail("lanes", seed, floor)
						break
					end
				end
			end
		end
	end
	t.test(`{FLOORS // ctx.parts} floors: each can be finished at walking speed with its margin`, function()
		t.eq(bad.solve, 0, "unsolved, first " .. tostring(first.solve))
		t.ok(minSlack >= 8, "smallest margin " .. minSlack)
	end)
	t.test("rooms never overlap and nothing lies behind the way in", function()
		t.eq(bad.overlap, 0, tostring(first.overlap))
		t.eq(bad.south, 0, tostring(first.south))
	end)
	t.test("the key room has one way in", function()
		t.eq(bad.key, 0, tostring(first.key))
	end)
	t.test("there is always a loop, and one locked stair door", function()
		t.eq(bad.loop, 0, tostring(first.loop))
		t.eq(bad.stair, 0, tostring(first.stair))
	end)
	t.test("furniture never stands in a walking line and every room has a lamp", function()
		t.eq(bad.lanes, 0, tostring(first.lanes))
		t.eq(bad.lamp, 0, tostring(first.lamp))
	end)
	t.test("at least 12 kinds of rooms are used", function()
		local n = 0
		for _, k in Rooms.drawn do
			if (kinds[k] or 0) > 20 / ctx.parts then
				n += 1
			end
		end
		t.ok(n >= 12, "only " .. n)
	end)
end
