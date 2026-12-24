--!nocheck
-- The five fixed nights: shape, and how four kinds of players fare in them.
local Config = require("../src/shared/Config")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local House = require("../src/shared/Sim/House")
local Pacing = require("../src/shared/Sim/Pacing")
local shape = require("./shape")

return function(t)
	local RUNS = 20
	for n = 1, 5 do
		local h = Night.make(n)
		local plan = Night.plan(n)
		local lane = Bots.lane(h)
		t.test(`night {n} has the shape it was planned with`, function()
			shape(t, h, plan)
			local again = Night.make(n)
			t.eq(#again.rooms, #h.rooms, "same every time")
			t.eq(again.person.x, h.person.x, "same every time")
		end)
		t.test(`night {n}: never looking gets you caught, looking never does`, function()
			local caught = { right = 0, wait = 0, clumsy = 0, slow = 0 }
			local waited, seconds = 0, 0
			for how in caught do
				for i = 1, RUNS do
					local o = Bots.play(h, how, i, lane)
					t.ok(o.out or o.caught, `{how} {i} got stuck`)
					caught[how] += if o.caught then 1 else 0
					t.near(o.first, 15, 0.1, "the first doll")
					t.ok(o.gap <= 20, `{how} {i}: {o.gap} s with nothing`)
					if how == "wait" then
						waited += o.waited / RUNS
						seconds += o.seconds / RUNS
						local beats = {
							{ at = 8 / Config.Walk, kind = "action" },
							{ at = o.seconds, kind = "reward" },
						}
						local s = Pacing.summarize(beats)
						t.ok(s.firstAction <= 10)
						t.ok(s.firstReward <= if n == 1 then 60 else 180, "over after " .. o.seconds)
					end
				end
			end
			t.eq(caught.wait, 0, "looks and waits")
			t.ok(waited < 4, "waited " .. waited)
			t.ok(caught.clumsy <= RUNS * 0.2, "clumsy " .. caught.clumsy)
			t.ok(caught.slow <= RUNS * 0.2, "slow " .. caught.slow)
			if n > 1 then
				t.ok(caught.right >= RUNS * 0.45, "keeps right " .. caught.right)
			end
		end)
	end
	t.test("night 3: from the gate you can see yourself pull the lever", function()
		local h = Night.make(3)
		local f = House.face[h.lever.face]
		local g, seen = h.gate, false
		for dx = -16, 16, 2 do
			for dz = -16, 16, 2 do
				local r = House.roomAt(h, g.x + dx, g.z + dz)
				if r and r.id == h.doors[g.door].a then
					seen = seen or House.between(h, g.x + dx, g.z + dz, h.lever.x + f[1] * 3, h.lever.z + f[2] * 3) == 0
				end
			end
		end
		t.ok(seen)
	end)
	t.test("night 2: the trap lies where you will meet yourself for the first time", function()
		local h = Night.make(2)
		local m = Night.meets(h, 1.5)[1]
		local x, z = Night.along(Night.way(h), m.s)
		t.near(x, h.traps[1].x, 3)
		t.near(z, h.traps[1].z, 3)
	end)
end
