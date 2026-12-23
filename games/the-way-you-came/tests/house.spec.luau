--!nocheck
local Config = require("../src/shared/Config")
local House = require("../src/shared/Sim/House")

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

return function(t)
	t.test("the margin shrinks with height, floors grow", function()
		t.ok(House.want(1).margin > House.want(10).margin and House.want(10).margin > House.want(21).margin)
		local small, big = 0, 0
		for i = 1, 40 do
			small += #make(seedOf(i), 2).rooms
			big += #make(seedOf(i), 22).rooms
		end
		t.ok(#make(1, 1).rooms - 4 <= 8, "floor 1 is tiny")
		t.ok(big > small * 1.7, `{small} rooms against {big}`)
	end)
	t.test("a climb of 30 floors: no two in a row share a colour or a plan", function()
		for run = 1, 10 do
			local last
			for floor = 1, 30 do
				local h = make(seedOf(run * 977 + floor), floor, last)
				if last then
					t.ok(h.mood ~= last.mood, "same colour on floor " .. floor)
					t.ok(h.plan ~= last.plan, "same plan on floor " .. floor)
				end
				last = { mood = h.mood, plan = h.plan }
			end
		end
	end)
end
