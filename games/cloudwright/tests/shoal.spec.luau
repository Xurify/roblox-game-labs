-- The silver shoal: who it runs with, how the run builds and what it pays.
local D = require("./support/deps")
local Shoal = require("../src/shared/Sim/Shoal")
local R = D.cfg.Shoal

local function rider(skim, pace, x)
	return { x = x or 0, z = 0, dirX = 0, dirZ = -1, skim = skim, pace = pace }
end

local function run(r, seconds)
	local s = Shoal.new(R, 0, 0)
	local t, at = 0, {}
	while t < seconds and not s.over do
		t += 1 / 60
		if Shoal.step(R, s, r, 1 / 60) then
			table.insert(at, t)
		end
	end
	return s, at, t
end

return function(t, _ctx)
	t.test("shoal: a held skim lands every fish in three to five seconds, faster and faster", function()
		local s, at, took = run(rider(1, 1.2), 20)
		t.eq(s.landed, R.Fish)
		t.ok(took >= 2.5 and took <= 5, "ride took " .. took)
		for i = 3, #at do
			t.ok(at[i] - at[i - 1] <= at[i - 1] - at[i - 2] + 0.02, "gap grew at " .. i)
		end
	end)
	t.test("shoal: too high, too slow or too far and nothing leaps", function()
		t.eq(run(rider(0, 1.2), 5).landed, 0)
		t.eq(run(rider(1, 0.3), 5).landed, 0)
		t.eq(run(rider(1, 1.2, R.Reach + 5), 5).landed, 0)
	end)
	t.test("shoal: climbing out ends the ride after a moment's grace and keeps the catch", function()
		local s = Shoal.new(R, 0, 0)
		for _ = 1, 90 do
			Shoal.step(R, s, rider(1, 1.2), 1 / 60)
		end
		local had = s.landed
		t.ok(had > 0, "some landed")
		for _ = 1, 20 do
			Shoal.step(R, s, rider(0, 1.2), 1 / 60)
		end
		t.ok(not s.over, "a bump is forgiven")
		for _ = 1, 120 do
			Shoal.step(R, s, rider(0, 1.2), 1 / 60)
		end
		t.ok(s.over, "gone")
		t.eq(s.landed, had)
	end)
	t.test("shoal: a whole shoal is worth two to four crates", function()
		local whole = Shoal.worth(R, R.Fish, 100)
		t.ok(whole >= 200 and whole <= 400, "whole " .. whole)
		t.ok(Shoal.worth(R, R.Fish - 1, 100) < whole, "the last fish matters")
		t.eq(Shoal.worth(R, 0, 100), 0)
	end)
end
