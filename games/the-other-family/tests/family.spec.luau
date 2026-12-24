--!nocheck
-- Simulated families. Small numbers, so the check stays quick; the big ones are in scripts/fair.luau and scripts/seat.luau.
local Bots = require("../src/shared/Sim/Bots")
local Round = require("../src/shared/Sim/Round")

local function play(seed, style, real)
	local people = {}
	for f = 1, 2 do
		for i = 1, 4 do
			local s = if style and f == 1 + seed % 2 then style else "patient"
			table.insert(
				people,
				{ name = "b", family = f, bot = not (real and i == 1 and f == 1), skill = 0.6, style = s }
			)
		end
	end
	local r = Round.new({ seed = seed * 7919, people = people, think = Bots.think })
	while not r.over do
		if real and not r.people[1].out then
			Bots.think(r, r.people[1], 0.05)
		end
		Round.step(r, 0.05)
		Round.drain(r)
	end
	return r
end

return function(t)
	t.test("waiting beats rattling", function()
		local won = 0
		for seed = 1, 6 do
			local r = play(seed, "rattle")
			if r.winner ~= 1 + seed % 2 then
				won += 1
			end
		end
		t.ok(won >= 5, `won {won} of 6`)
	end)
	t.test("a real player has a sign of the others within 10 s and hardly ever more than 30 s without one", function()
		local long = 0
		for seed = 1, 8 do
			local r = play(seed, nil, true)
			local p = r.people[1]
			t.ok(p.firstSign and p.firstSign <= 10, `first sign after {p.firstSign}`)
			if p.gap > 30 then
				long += 1
			end
		end
		t.ok(long <= 1, `{long} of 8 rounds with a silence over 30 s`)
	end)
	t.test("strong frights keep coming", function()
		local ok = 0
		for seed = 21, 28 do
			local r = play(seed)
			local last, wait = 0, 0
			for _, s in r.scares do
				if s.strong then
					wait = math.max(wait, s.t - last)
					last = s.t
				end
			end
			if math.max(wait, r.t - last) <= 45 then
				ok += 1
			end
		end
		t.ok(ok >= 6, `{ok} of 8 rounds never wait longer than 45 s`)
	end)
	t.test("the same seed plays the same round", function()
		local a, b = play(9), play(9)
		t.eq(#a.scares, #b.scares)
		t.eq(a.score[1], b.score[1])
	end)
end
