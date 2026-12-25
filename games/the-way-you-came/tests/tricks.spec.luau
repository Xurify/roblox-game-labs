--!nocheck
-- Nights 4 to 10 can each be solved: alone, with nothing but your own dolls 15 s behind you, and with a friend.
local Config = require("../src/shared/Config")
local Lies = require("../src/shared/Sim/Lies")
local Night = require("../src/shared/Sim/Night")
local Tricks = require("../src/shared/Sim/Tricks")

return function(t)
	-- a room with walkers in it. Everybody's way is written down, and their dolls walk it 15 s later
	local function bed(night, level, count)
		local loop = Lies.arrange(Night.make(night)).loop
		local seed = 7
		local function random()
			seed = (seed * 16807) % 2147483647
			return seed / 2147483647
		end
		local w = { t = 100, loop = loop, who = {}, events = {}, random = random }
		w.s = Tricks.new(loop, level or 1, random, w.t)
		for i = 1, count or 1 do
			w.who[i] = { id = i, x = loop.x + (i - 1) * 3, z = loop.z, dancing = false, trail = {} }
		end
		local n0 = w.t
		function w.tick()
			w.t += 0.05
			local dolls = {}
			for _, p in w.who do
				table.insert(p.trail, { x = p.x, z = p.z })
				for k = 1, 8 do
					local at = p.trail[#p.trail - k * Config.Delay * 20]
					if at then
						table.insert(dolls, at)
					end
				end
			end
			for _, e in Tricks.step(w.s, loop, w.t, w.who, dolls) do
				table.insert(w.events, e)
			end
		end
		function w.wait(sec, until_)
			local stop = w.t + sec
			while w.t < stop and not (until_ and until_()) do
				w.tick()
			end
		end
		function w.go(i, x, z)
			local p = w.who[i]
			while true do
				local dx, dz = x - p.x, z - p.z
				local d = math.sqrt(dx * dx + dz * dz)
				if d < 0.6 then
					return
				end
				local step = math.min(d, Config.Carry * 0.05)
				p.x += dx / d * step
				p.z += dz / d * step
				w.tick()
			end
		end
		function w.count(what)
			local c = 0
			for _, e in w.events do
				c += if e.what == what then 1 else 0
			end
			return c
		end
		w.began = n0
		return w
	end

	t.test("4, alone: nobody can press and ride at once, but your doll presses for you", function()
		for level = 1, 2 do
			local w = bed(4, level)
			for _, p in w.s.pedals do
				w.go(1, p.x, p.z)
			end
			w.go(1, w.s.station.x, w.s.station.z)
			t.ok(not w.s.riders or #w.s.riders == 0, "too late for the first one")
			local from = w.t
			w.wait(25, function()
				return w.s.riders and #w.s.riders == 1
			end)
			t.eq(#w.s.riders, 1, `level {level}: you ride`)
			t.ok(w.t - from < 20, "within one doll")
			w.wait(Tricks.Ride)
			t.near(Tricks.train(w.s, w.t), 1, 0.05, "over there")
		end
	end)
	t.test("4, together: one presses, one rides", function()
		local w = bed(4, 1, 2)
		w.go(1, w.s.station.x, w.s.station.z)
		w.go(2, w.s.pedals[1].x, w.s.pedals[1].z)
		w.wait(3)
		t.eq(w.s.riders[1], 1)
	end)
	t.test("5: the real one opens the door, a wrong one makes them change places", function()
		for level = 1, 3 do
			local w = bed(5, level)
			t.eq(#w.s.stools, 1 + level)
			t.eq(Tricks.open(w.s), false)
			w.wait(1.2)
			local wrong = w.s.kid % #w.s.stools + 1
			local was = w.s.kid
			w.go(1, w.s.stools[wrong].x, w.s.stools[wrong].z + 2)
			t.ok(w.count("no") >= 1)
			t.ok(w.s.kid ~= was or w.count("no") > 1, "somewhere else now")
			w.go(1, w.loop.x, w.loop.z)
			w.wait(4)
			local at = w.s.stools[w.s.kid]
			w.go(1, at.x, w.loop.z)
			w.go(1, at.x, at.z + 2)
			t.eq(Tricks.open(w.s), true, "the door is open")
		end
	end)
	t.test("6: the heart hangs somewhere else after a wrong door", function()
		local w = bed(6)
		for _ = 1, 20 do
			local was = w.s.right
			Tricks.wrong(w.s, w.loop, w.random, w.t)
			t.ok(w.s.right ~= was and w.s.right >= 1 and w.s.right <= 5)
		end
	end)
	t.test("7, alone: a doll stands on the plate for as long as you did", function()
		local w = bed(7)
		w.go(1, w.s.plate.x, w.s.plate.z)
		w.wait(4)
		t.eq(w.s.open, true)
		w.go(1, w.loop.x0 + 57, w.loop.z0 + 15)
		t.eq(w.s.open, false, "you alone cannot do both")
		w.wait(20, function()
			return w.s.open
		end)
		t.eq(w.s.open, true, "your doll")
		w.go(1, w.loop.x0 + 64, w.loop.z0 + 15)
		t.eq(w.s.open, true, "long enough to get through")
	end)
	t.test("8: it goes round the sheets to the right door, and sees only what moves behind it", function()
		for level = 1, 3 do
			local w = bed(8, level)
			local rows, last = Tricks.rows(w.loop), nil
			local e = w.loop.exits[w.s.right]
			local close, looks = math.huge, 0
			for k = 0, 40, 0.05 do
				local x, z, _, _, looking = Tricks.guide(w.s, w.s.began + k)
				close = math.min(close, math.abs(x - e.x) + math.abs(z - e.z))
				looks += if looking == 2 then 0.05 else 0
				if last then
					for _, r in rows do
						if (last.z - r.z) * (z - r.z) < 0 and last.z > z then
							t.ok(Tricks.sees(w.loop, last, { x = x, z = z }), "through a gap")
						end
					end
					t.ok(last.z < w.loop.z0 or math.abs(last.x - x) < 1, "no jumps in sight")
				end
				last = { x = x, z = z }
			end
			t.ok(close < 1.2, "it takes that door")
			t.ok(looks > 3, "it looks round")
		end
		local w = bed(8)
		w.wait(30)
		t.eq(w.count("back"), 0, "nobody who stands still is seen")
		w = bed(8)
		w.wait(20, function()
			local _, _, _, _, looking = Tricks.guide(w.s, w.t)
			return looking == 2
		end)
		-- close behind it, in the same lane
		local gx, gz = Tricks.guide(w.s, w.t)
		w = bed(8)
		w.wait(20, function()
			local x, z, _, _, looking = Tricks.guide(w.s, w.t)
			w.who[1].x, w.who[1].z = x, z + 5
			return looking == 2
		end)
		w.go(1, gx + 2, gz + 8)
		t.ok(w.count("back") >= 1, "who walks behind it is")
	end)
	t.test("10: the same marks in the same order, with the dances; anything else starts over", function()
		for level = 1, 3 do
			local w = bed(10, level)
			local p = w.who[1]
			local function walk(n)
				for i = 1, n do
					local at = w.s.marks[w.s.order[i]]
					-- round the other marks
					p.x, p.z = at.x, at.z
					w.tick()
					if w.s.dances[i] then
						t.eq(w.s.steps["1"], i - 1, "not without the dance")
						p.dancing = true
						w.tick()
						p.dancing = false
					end
					t.eq(w.s.steps["1"], i)
				end
			end
			walk(2)
			for m = 1, 6 do
				if m ~= w.s.order[2] and m ~= w.s.order[3] and m ~= w.s.order[1] then
					p.x, p.z = w.s.marks[m].x, w.s.marks[m].z
				end
			end
			w.tick()
			t.eq(w.s.steps["1"], 0, "a wrong one")
			walk(#w.s.order)
			t.eq(Tricks.open(w.s), true)
			Tricks.wrong(w.s, w.loop, w.random, w.t)
			t.eq(Tricks.open(w.s), false, "its door: all over again")
		end
	end)
	t.test("10, together: the doors wait for both", function()
		local w = bed(10, 1, 2)
		for who = 1, 2 do
			local p = w.who[who]
			for i, m in w.s.order do
				p.x, p.z = w.s.marks[m].x, w.s.marks[m].z
				p.dancing = w.s.dances[i]
				w.tick()
			end
			t.eq(Tricks.open(w.s), who == 2)
		end
	end)
end
