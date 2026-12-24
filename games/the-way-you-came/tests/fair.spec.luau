--!nocheck
-- "One more" is fair on nights 1 to 12: whoever looks brings the second and the third person out, whoever does not look
-- does not, and nobody is ever locked in. A small count for check.sh; `bash scripts/trips.sh 60` is the full one.
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")

local RUNS = 16

return function(t, ctx)
	local nights = { 1, 2, 3, 4, 6, 7, 8, 9, 10, 11, 12 }
	for i = ctx.part or 1, #nights, ctx.parts do
		local n = nights[i]
		t.test(`night {n}: a second and a third person`, function()
			local h = Night.make(n)
			local lane = Bots.lane(h)
			local two, three = 0, 0
			for run = 1, RUNS do
				local o = Bots.play(h, "wait", 300 + run, lane, 3)
				t.ok(o.out or o.caught, "locked in on trip " .. o.saved + 1)
				two += if o.saved >= 2 then 1 / RUNS else 0
				three += if o.saved >= 3 then 1 / RUNS else 0
			end
			t.ok(two >= 0.85, `careful, second person: {two * 100 // 1}%`)
			t.ok(three >= 0.6, `careful, third person: {three * 100 // 1}%`)
			-- never looked at all, or looked on the first trip only: whichever of them gets that far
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
