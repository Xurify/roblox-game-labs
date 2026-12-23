-- The fairness numbers of docs/design.md, 300 nights each. python scripts/fair.py shows them as a table.
local Bots = require("../src/shared/Sim/Bots")
local NIGHTS = 300

local function play(style, players, night, stops, salt)
	local s = { won = 0, right = 0, wrong = 0, unfair = 0, idle = 0 }
	for i = 1, NIGHTS do
		local list = {}
		for k = 1, 8 do
			list[k] = { id = "S", leg = "sea" }
		end
		local seed = if night == 1 then 1 else salt * 10000 + i
		local r = Bots.night(
			{ seed = seed, night = night, players = players, stops = list },
			{ style = style, players = players, stops = stops, seed = i * 31 + salt }
		)
		s.won += if r.won then 1 else 0
		s.unfair += if r.fair then 0 else 1
		s.right += r.right
		s.wrong += r.wrong
		s.idle = math.max(s.idle, r.idle)
	end
	return s
end

local function share(n)
	return n / NIGHTS * 100
end

return function(t, ctx)
	local cases = {
		function()
			t.test("careful, alone: night 1 in at least 95 %", function()
				local s = play("careful", 1, 1, 2, 1)
				t.ok(share(s.won) >= 95, share(s.won))
				t.ok(s.unfair == 0, "two signs before row 1")
				t.ok(s.idle <= 10, "something to do or to watch within 10 s: " .. s.idle)
			end)
			t.test("never looks: loses at least 60 % from night 2 on", function()
				local s = play("blind", 1, 2, 2, 7)
				t.ok(share(s.won) <= 40, share(s.won))
				t.ok(s.unfair == 0, "two signs before row 1")
			end)
		end,
		function()
			t.test("careful, three stops in at least 85 %, alone and with four", function()
				local one, four = play("careful", 1, 5, 3, 2), play("careful", 4, 5, 3, 5)
				t.ok(share(one.won) >= 85, "alone " .. share(one.won))
				t.ok(share(four.won) >= 85, "four " .. share(four.won))
				t.ok(math.abs(share(one.won) - share(four.won)) <= 10, "at most 10 points apart")
			end)
		end,
		function()
			t.test("careful, five stops alone in 45 to 65 %", function()
				local s = play("careful", 1, 9, 5, 3)
				t.ok(share(s.won) >= 45 and share(s.won) <= 65, share(s.won))
				t.ok(s.unfair == 0, "two signs before row 1")
			end)
		end,
		function()
			t.test("careful, five stops with four in 45 to 65 %", function()
				local s = play("careful", 4, 9, 5, 6)
				t.ok(share(s.won) >= 45 and share(s.won) <= 65, share(s.won))
				t.ok(s.unfair == 0, "two signs before row 1")
			end)
		end,
		function()
			t.test("who guesses is right at most 1 in 3", function()
				local s = play("guess", 1, 4, 3, 9)
				t.ok(s.right / (s.right + s.wrong) <= 1 / 3, s.right / (s.right + s.wrong))
			end)
			t.test("careful with four: night 1 in at least 95 %", function()
				local s = play("careful", 4, 1, 2, 4)
				t.ok(share(s.won) >= 95, share(s.won))
			end)
		end,
	}
	local f = cases[ctx.part]
	if f then
		f()
	elseif ctx.parts == 1 then
		for _, c in cases do
			c()
		end
	end
end
