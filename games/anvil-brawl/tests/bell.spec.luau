-- The Big Bell: honest heights, honest reasons, and always one more mark to beat.
local Config = require("../src/shared/Config")
local Bell = require("../src/shared/Sim/Bell")
local Blueprint = require("../src/shared/Sim/Blueprint")
local Profile = require("../src/shared/Sim/Profile")
local Progression = require("../src/shared/Sim/Progression")
local Rng = require("../src/shared/Sim/Rng")

local function statsOf(parts)
	return Blueprint.stats({ parts = parts }, Config)
end

return function(t, _ctx)
	local stick = Config.Presets.starter.parts
	local rocket = Config.Presets.rocketHammer.parts

	t.test("same weapon and timing give the same height; better timing never lowers it", function()
		local st = statsOf(rocket)
		t.eq(Bell.height(st, 0.7, Config), Bell.height(st, 0.7, Config), "repeatable")
		local last = 0
		for i = 0, 20 do
			local h = Bell.height(st, i / 20, Config)
			t.ok(h >= last, "monotonic in timing")
			last = h
		end
		t.eq(Bell.quality(0, Config), 1, "centre is perfect")
		t.ok(Bell.quality(Config.Bell.Period / 4, Config) < 0.05, "end of the swing is worst")
	end)

	t.test("a better part rings higher", function()
		t.ok(Bell.height(statsOf(rocket), 1, Config) > Bell.height(statsOf(stick), 1, Config) + 3, "hammer beats stick")
	end)

	t.test("truth names a real gain and a swap that really pays what it says", function()
		local _, allowed = Progression.unlocked(3, 1, Config)
		local budget = Progression.budget(3, Config)
		local function fits(parts)
			return Blueprint.validate({ parts = parts }, budget, Config).ok
		end
		local tr = Bell.truth(rocket, 1, statsOf, fits, allowed, Config)
		t.eq(tr.timingCost, 0, "perfect swing costs nothing")
		t.eq(tr.best.p, "hammer", "the head did the work")
		t.ok(tr.weak ~= nil, "something to improve")
		local swapped = table.clone(rocket)
		for i, pl in swapped do
			if pl.x == tr.weak.x and pl.y == tr.weak.y then
				swapped[i] = { p = tr.weak.better, x = pl.x, y = pl.y }
			end
		end
		t.ok(fits(swapped), "the advice can be forged")
		t.near(Bell.height(statsOf(swapped), 1, Config) - tr.h, tr.weak.cost, 0.11, "the advice is true")
		t.ok(Bell.truth(rocket, 0.2, statsOf, fits, allowed, Config).timingCost > 1, "a late swing says so")
	end)

	t.test("first time, new best, not a best", function()
		local rec = { best = 0, last = 0, swings = 0 }
		local isBest = Bell.record(rec, 5)
		t.ok(not isBest, "the first swing is a first, not a best")
		t.eq(rec.best, 5, "but it is remembered")
		local better, by = Bell.record(rec, 7.5)
		t.ok(better, "new best")
		t.near(by, 2.5, 0.01, "by 2.5 m")
		local worse, short = Bell.record(rec, 6.5)
		t.ok(not worse, "not a best")
		t.near(short, -1, 0.01, "one short")
		t.eq(rec.best, 7.5, "best stays")
		t.eq(rec.last, 6.5, "last moves")
	end)

	t.test("there is always a named mark above, at any height", function()
		for i = 0, 900 do
			local h = i / 10
			local m = Bell.nextAbove(h, {}, Config)
			t.ok(m.h > h and #m.name > 0, "mark above " .. h)
		end
		local m = Bell.nextAbove(5, { { name = "Friend", h = 5.3, kind = "player" } }, Config)
		t.eq(m.name, "Friend", "the nearest one wins")
	end)

	t.test(
		"the bell is earned: your first two weapons fall short, the plaque's own advice rings it in one session",
		function()
			local top = Config.Bell.Top
			t.ok(Bell.height(statsOf(stick), 1, Config) < top * 0.5, "scrap stick stays low")
			t.ok(Bell.height(statsOf(rocket), 1, Config) < top * 0.9, "the taught hammer falls short")
			-- level 3 on day 1: take whatever single swap the plaque names, three times at most
			local set, allowed = Progression.unlocked(3, 1, Config)
			local budget = Progression.budget(3, Config)
			local function fits(parts): boolean
				return Blueprint.validate({ parts = parts }, budget, Config, set).ok
			end
			local parts = table.clone(rocket)
			for _ = 1, 3 do
				local weak = Bell.truth(parts, 1, statsOf, fits, allowed, Config).weak
				if weak then
					for i, p in parts do
						if p.x == weak.x and p.y == weak.y then
							parts[i] = { p = weak.better, x = p.x, y = p.y }
						end
					end
				end
			end
			t.ok(Bell.height(statsOf(parts), 1, Config) >= top, "a well timed swing rings it")
			t.ok(Bell.height(statsOf(parts), 0.5, Config) < top, "a sloppy one does not")
		end
	)

	t.test("coming back: renters are named, add up, and nothing happened stays silent", function()
		local st = statsOf(rocket)
		t.eq(#Bell.renters(0, 9, st, Config), 0, "no rents, no story")
		local list = Bell.renters(9, 12345, st, Config)
		local n, seen = 0, {}
		for _, r in list do
			n += r.n
			t.ok(not seen[r.name], "different smiths")
			seen[r.name] = true
			t.ok(r.h > 0 and r.h <= Bell.height(st, 1, Config), "their height is your weapon's height")
		end
		t.eq(n, 9, "rents add up")
	end)

	t.test("old saves load with an empty bell record", function()
		local d = Profile.sanitize({ xp = 40, scrap = 9 }, 100, Config)
		t.eq(d.bell.best, 0, "no best")
		t.eq(#d.renters, 0, "no renters")
		local broken = Profile.sanitize({ bell = { best = "x" } }, 100, Config)
		t.eq(broken.bell.best, 0, "bad data is dropped")
	end)
end
