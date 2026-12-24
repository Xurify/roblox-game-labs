-- Whole evenings with simulated players. This is the promise of the game: what you do while you are big is your way.
local Bots = require("../src/shared/Sim/Bots")

return function(t, ctx)
	local part, parts = ctx.part or 1, ctx.part and ctx.parts or 1
	local function play(name, preps, rounds, lo, hi)
		local got, n = 0, 0
		for i = part, rounds, parts do
			local r = Bots.play(i, { preps = preps, hurry = 1.4, dodge = 0.4 })
			got += r.got and 1 or 0
			n += 1
			t.ok(r.first <= 10, `first thing in the hand after {r.first} s`)
		end
		local share = got / n * 100
		print(string.format("  %-28s %d of %d, %.0f %%", name, got, n, share))
		t.ok(share >= lo and share <= hi, `{name}: {share} % is not between {lo} and {hi}`)
	end
	-- few evenings, so that the check stays quick; the goal (75-90 and at most 35) is measured with scripts/play.luau
	t.test("who prepares nothing", function()
		play("nothing prepared", {}, 24, 0, 42)
	end)
	t.test("who prepares the train", function()
		play("wagon and points", { "wagon", "points" }, 20, 70, 100)
	end)
	t.test("who prepares the high way", function()
		play("drawers and ruler", { "drawers", "ruler" }, 20, 60, 100)
	end)
	t.test("who opens the wall", function()
		play("biscuit", { "biscuit" }, 20, 60, 100)
	end)
	t.test("pressing anything for a while never leaves you without a way", function()
		for i = part, 24, parts do
			local r = Bots.play(
				i,
				{ preps = {}, hurry = 1, dodge = 0, random = 15 + (i * 37) % 120 },
				if i % 2 == 0 then "clock" else "lamp"
			)
			t.ok(r.inTown, `evening {i}: stuck at {r.at[1]},{r.at[2]},{r.at[3]} size {r.at[4]}`)
		end
	end)
end
