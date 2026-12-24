--!nocheck
-- "One more" is fair on nights 1 to 12: whoever looks brings the second and the third person out, whoever does not look
-- does not, nobody is ever locked in, and the house fills up where you can see it. A small count for check.sh; the full one is
-- `bash scripts/side.sh fill "1 2 3 4 6 7 8 9 10 11 12" 60` and `bash scripts/trips.sh 60`.
local g = require("../scripts/gauge")
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")

local RUNS = 16

return function(t)
	for _, n in { 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12 } do
		t.big(`night {n}: a second and a third person, and more dolls every time`, function()
			local h = Night.make(n)
			local lane = Bots.lane(h)
			local two, three = 0, 0
			g.clear()
			for run = 1, RUNS do
				local o = Bots.play(h, "wait", 300 + run, lane, 3)
				g.done(o)
				t.ok(o.out or o.caught, "locked in on trip " .. o.saved + 1)
				two += if o.saved >= 2 then 1 / RUNS else 0
				three += if o.saved >= 3 then 1 / RUNS else 0
			end
			t.ok(two >= 0.8, `careful, second person: {two * 100 // 1}%`)
			t.ok(three >= 0.55, `careful, third person: {three * 100 // 1}%`)
			local dolls, sight = {}, {}
			for trip = 1, 3 do
				local c = g.trips[trip]
				dolls[trip] = c.sum / c.ticks
				sight[trip] = c.sight / c.looks
				local quiet = g.quiet(c)
				t.ok(quiet <= 20, `trip {trip}: {quiet} s with nothing`)
			end
			t.ok(dolls[2] > dolls[1] + 1, `trip 2 has {dolls[2]} dolls, trip 1 {dolls[1]}`)
			t.ok(dolls[3] > dolls[2] + (if n == 1 then -0.2 else 0.2), `trip 3 has {dolls[3]} dolls, trip 2 {dolls[2]}`)
			-- a full house you walk through alone is an empty one
			t.ok(sight[2] > sight[1] * 1.5, `a doll in sight: trip 1 {sight[1]}, trip 2 {sight[2]} of the time`)
			t.ok(g.again <= RUNS * 0.5, `broke at an old hole {g.again} times in {RUNS} nights`)
		end)
		-- never looked at all, or looked on the first trip only: whichever of them gets that far
		t.big(`night {n}: without looking nobody brings a second person out`, function()
			local h = Night.make(n)
			local lane = Bots.lane(h)
			local first, second = 0, 0
			for run = 1, RUNS * 2 do
				local o = Bots.play(h, "right", 300 + run, lane, 2)
				first += if o.saved >= 1 then 1 else 0
				second += if o.saved >= 2 then 1 else 0
			end
			if first < RUNS / 2 then
				first, second = 0, 0
				for run = 1, RUNS do
					local o = Bots.play(h, "bold", 300 + run, lane, 2)
					first += if o.saved >= 1 then 1 else 0
					second += if o.saved >= 2 then 1 else 0
				end
			end
			t.ok(second / first <= 0.4, `without looking, second person: {second} of {first}`)
		end)
	end
end
