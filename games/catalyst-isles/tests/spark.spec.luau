-- One Spark: the daily courtyard. Same day, same court; every number shown to the player is true.
local Data = require("../src/shared/Sim/ReactionData")
local Spark = require("../src/shared/Sim/Spark")

local TODAY = 20809

return function(t, _ctx)
	t.test("the same day gives the same court, another day another one", function()
		local function print1(c)
			local s = ""
			for _, u in c.urns do
				s ..= `{u.x},{u.z},{u.element};`
			end
			return s
		end
		local a = Spark.court(Data.Reactions, TODAY)
		t.eq(#a.urns, Spark.Urns, "urns")
		t.eq(#a.openings, Spark.Urns * 2, "openings")
		t.ok(print1(a) ~= print1(Spark.court(Data.Reactions, TODAY + 1)), "tomorrow differs")
		t.eq(Spark.day(TODAY * 86400), TODAY)
		t.eq(Spark.day(TODAY * 86400 + 86399), TODAY)
		t.eq(Spark.day(TODAY * 86400 + 86400), TODAY + 1)
	end)

	t.test("two years of courts are all worth playing", function()
		local dull, sum, full = 0, 0, 0
		for day = TODAY, TODAY + 730 do
			local c = Spark.court(Data.Reactions, day)
			t.eq(#c.urns, Spark.Urns, `day {day} urns`)
			t.ok(c.best.count >= 9 and c.median >= 2, `day {day} best {c.best.count}`)
			t.ok(c.best.count >= c.median * 2, `day {day} best {c.best.count} median {c.median}`)
			sum += c.best.count
			full += if c.best.count == 12 then 1 else 0
			if c.median < 2 then
				dull += 1
			end
			for i, a in c.urns do
				for j = i + 1, #c.urns do
					local b = c.urns[j]
					t.ok(math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) >= Spark.MinGap, "gap")
				end
			end
		end
		print(
			string.format(
				"  one spark: 731 courts, mean best %.1f of 12, %d full clears, %d with a median of 1",
				sum / 731,
				full,
				dull
			)
		)
	end)

	t.test("the best opening is reachable and nothing beats it", function()
		for day = TODAY, TODAY + 60 do
			local c = Spark.court(Data.Reactions, day)
			t.eq(Spark.play(Data.Reactions, c.urns, c.best.urn, c.best.element).count, c.best.count)
			local top = 0
			for i in c.urns do
				for _, e in Spark.Openers do
					local run = Spark.play(Data.Reactions, c.urns, i, e)
					top = math.max(top, run.count)
					t.ok(run.count >= 1, "a throw always breaks its own urn")
					t.eq(run.count, #run.breaks)
				end
			end
			t.eq(top, c.best.count)
			t.eq(Spark.beaten(c, 0), 0)
			t.ok(Spark.beaten(c, c.best.count) >= 20, "the best beats at least 20 of 24")
		end
	end)

	t.test("chains only travel as far as the real reaction, and the near miss is true", function()
		for day = TODAY, TODAY + 60 do
			local c = Spark.court(Data.Reactions, day)
			for i in c.urns do
				local run = Spark.play(Data.Reactions, c.urns, i, "Fire")
				local seen, at = {}, {}
				for _, b in run.breaks do
					t.ok(not seen[b.urn], "an urn breaks once")
					seen[b.urn] = true
					at[b.urn] = b
					if b.from > 0 then
						local p, u = c.urns[b.from], c.urns[b.urn]
						t.ok(math.sqrt((p.x - u.x) ^ 2 + (p.z - u.z) ^ 2) <= at[b.from].reach, "in reach")
						t.eq(b.incoming, at[b.from].pass)
						t.eq(b.depth, at[b.from].depth + 1)
					end
				end
				if run.near then
					t.ok(not seen[run.near.urn] and seen[run.near.from], "near miss is standing")
					t.ok(run.near.short > 0)
				else
					t.eq(run.count, Spark.Urns)
				end
			end
		end
	end)

	t.test("near-miss words never flatter", function()
		t.eq(Spark.shortText(0.1), "Half a tile short")
		t.eq(Spark.shortText(2), "Half a tile short")
		t.eq(Spark.shortText(2.1), "One tile short")
		t.eq(Spark.shortText(6), "A tile and a half short")
		t.eq(Spark.shortText(7.9), "Two tiles short")
		t.eq(Spark.shortText(10), "Two and a half tiles short")
		t.eq(Spark.shortText(10.1), nil)
	end)

	t.test("three tries count, the fourth is practice", function()
		local c = Spark.court(Data.Reactions, TODAY)
		local s = Spark.today(nil, TODAY)
		local v = Spark.record(s, c, 3)
		t.ok(v.counted and v.triesLeft == 2 and not v.newBest, "a first throw is not called a new best")
		v = Spark.record(s, c, 5)
		t.ok(v.newBest and v.triesLeft == 1, "second")
		v = Spark.record(s, c, 4)
		t.ok(not v.newBest and v.triesLeft == 0, "third is lower")
		v = Spark.record(s, c, c.best.count)
		t.ok(not v.counted and not v.solved, "practice")
		t.eq(s.best, 5)
		t.eq(s.courts, 1)
		t.eq(s.solved, 0)
		local p = Spark.today(nil, TODAY)
		t.ok(Spark.record(p, c, c.best.count).solved, "finding the best opening is noticed")
		t.eq(p.solved, 1)
	end)

	t.test("a new day resets the board and a missed one costs nothing", function()
		local c = Spark.court(Data.Reactions, TODAY)
		local s = Spark.today({}, TODAY)
		t.eq(Spark.yesterday(s), nil, "nothing to say to a new player")
		Spark.record(s, c, 6)
		local next = Spark.today(s, TODAY + 1)
		t.eq(next.tries, 0)
		t.eq(next.best, 0)
		t.eq((Spark.yesterday(next) :: any).best, 6)
		local back = Spark.today(s, TODAY + 9)
		t.eq(Spark.yesterday(back), nil, "no word about days away")
		t.eq(back.courts, 1, "courts only count up")
		t.eq(back.tries, 0)
		local again = Spark.today(next, TODAY + 2)
		t.eq(again.lastBest, 6, "an unplayed day does not overwrite the last court")
		t.eq(Spark.today({ day = "x", tries = 2 }, TODAY).tries, 0, "broken saves start clean")
	end)
end
