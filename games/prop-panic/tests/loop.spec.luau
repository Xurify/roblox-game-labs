--!strict
-- The closest shave and the turn on the stairs.
local Shave = require("../src/shared/Sim/Shave")
local Turns = require("../src/shared/Sim/Turns")

local function yes(): boolean
	return true
end

-- Walks past: from far away to `nearest` studs and off again.
local function pass(track: any, kind: string, nearest: number, hidden: boolean?, seen: (() -> boolean)?)
	local shots = 0
	for d = 30, nearest, -0.5 do
		Shave.step(track, kind, d, hidden ~= false, seen or yes, function()
			shots += 1
			return { at = d }
		end)
	end
	Shave.step(track, kind, nearest, hidden ~= false, seen or yes, function()
		return { at = nearest }
	end)
	for d = nearest, 30, 0.5 do
		Shave.step(track, kind, d, hidden ~= false, seen or yes, function()
			return { at = d }
		end)
	end
	return shots
end

return function(t, _ctx)
	t.test("turns: alone with bots, 12 rounds hold at most one lantern in any four, and only after a yes", function()
		for _, says in { true, false } do
			local rounds, waited, asked, said = 0, 0, false, false
			local hunts: { number } = {}
			for r = 1, 12 do
				local seat = { id = "1", rounds = rounds, waited = waited, pref = "Either", yes = said }
				local hunted = #Turns.pick({ seat }, 1) == 1
				if hunted then
					table.insert(hunts, r)
				end
				waited = Turns.after(waited, hunted, asked and not hunted)
				rounds += 1
				asked = not hunted
					and #Turns.ask({ { id = "1", rounds = rounds, waited = waited, pref = "Either" } }, 1) == 1
				said = asked and says
			end
			for i = 2, #hunts do
				t.ok(hunts[i] - hunts[i - 1] >= 4, "four rounds apart, got " .. table.concat(hunts, ","))
			end
			t.eq(#hunts, if says then 3 else 0, "turns taken")
		end
	end)

	t.test("turns: the longest wait goes first and one turn is on offer per lantern", function()
		local seats = {
			{ id = "a", rounds = 9, waited = 3, pref = "Either", yes = true },
			{ id = "b", rounds = 9, waited = 6, pref = "Either", yes = true },
			{ id = "c", rounds = 9, waited = 8, pref = "Prop", yes = true },
			{ id = "d", rounds = 1, waited = 1, pref = "Hunter" },
		}
		t.eq(Turns.ask(seats, 1)[1], "b", "b waited longest and is asked")
		t.eq(#Turns.ask(seats, 1), 1, "one lantern, one question")
		t.eq(Turns.pick(seats, 1)[1], "b", "b goes")
		seats[2].yes = false
		t.eq(Turns.pick(seats, 1)[1], "a", "no yes, no turn")
	end)

	t.test("shave: hidden and uncaught counts, once per approach, only when he could see you", function()
		local s = Shave.new()
		pass(s, "Teapot", 4)
		pass(s, "Teapot", 6)
		t.eq(s.passes, 2, "two approaches")
		pass(s, "Teapot", 2, false)
		pass(s, "Teapot", 2, true, function()
			return false
		end)
		t.eq(s.passes, 2, "walking about or behind a wall is no close shave")
		pass(s, "Lamp", 3.2)
		local best = Shave.close(s)
		t.ok(best ~= nil and best.kind == "Lamp" and best.d <= 3.5, "closest is the lamp")
		t.ok(s.by.Teapot.d <= 4.1, "the teapot keeps its own")
		t.eq(best and best.shot.at, best and best.d, "the photo is from that very moment")
	end)

	t.test("shave: he wobbles about near you, that is still one visit", function()
		local s = Shave.new()
		for i = 1, 200 do
			Shave.step(s, "Mug", 8 + 5 * math.sin(i / 6), true, yes, function()
				return {}
			end)
		end
		Shave.close(s)
		t.eq(s.passes, 1, "one visit")
	end)

	t.test("shave: being caught is not a record, earlier passes still are", function()
		local s = Shave.new()
		pass(s, "Teapot", 5)
		Shave.step(s, "Teapot", 1, true, yes, function()
			return {}
		end)
		Shave.hit(s, "Teapot", "You moved.", { before = true })
		local best = Shave.close(s)
		t.near(best and best.d or 0, 5, 0.2, "the earlier pass")
		t.eq(s.passes, 1, "the catch is no pass")
		t.eq(s.caught and s.caught.why, "You moved.", "and we know why")
	end)

	t.test("album: first photo, new best, not a best, and the next mark", function()
		local photos = {}
		local what, before = Shave.record(photos, "Teapot", 1.4, { n = 1 })
		t.eq(what, "first", "first time")
		t.eq(before, nil, "nothing to compare with")
		what, before = Shave.record(photos, "Teapot", 0.9, { n = 2 })
		t.eq(what, "best", "closer")
		t.eq(before, 1.4, "than 1.4")
		what = Shave.record(photos, "Teapot", 1.1, { n = 3 })
		t.eq(what, nil, "not a best")
		t.eq(photos.Teapot.n, 2, "the better photo stays")
		t.eq(Shave.nextMark(0.9), 0.8, "next mark")
		t.eq(Shave.nextMark(1.0), 0.8, "a mark you stand on is reached")
		t.eq(Shave.nextMark(0.4), nil, "as close as it gets")
	end)

	t.test("next thing: an empty page first, then the page easiest to beat", function()
		local kinds = { "Lamp", "Mug", "Teapot" }
		local k, beat = Shave.suggest(kinds, { Lamp = { d = 1 } }, "Mug", 0.3)
		t.eq(k, "Teapot", "the only empty page that is not the last shape")
		t.eq(beat, nil, "no photo yet")
		k, beat = Shave.suggest(kinds, { Lamp = { d = 1 }, Mug = { d = 2.1 }, Teapot = { d = 0.8 } }, "Teapot", 0.9)
		t.eq(k, "Mug", "furthest is easiest")
		t.eq(beat, 2.1, "and says what to beat")
		for i = 0, 10 do
			t.ok(Shave.suggest(kinds, {}, nil, i / 10) ~= nil, "always a suggestion")
		end
	end)

	t.test("words: captions, reasons, and a round where nothing happened", function()
		t.eq(Shave.caption(4, 0.9), "He walked past you 4 times. Closest: 0.9 m", "caption")
		t.eq(Shave.caption(1, 2), "He walked past you once. Closest: 2.0 m", "once")
		t.eq(Shave.caption(0, nil), "He never came near you.", "a quiet night")
		t.eq(Shave.close(Shave.new()), nil, "no photo of nothing")
		local clue = {
			sneezed = false,
			key = false,
			giggled = false,
			moved = false,
			heartbeat = false,
			home = "kitchen",
			toys = "teapots",
			human = nil,
		}
		t.eq(Shave.why(clue), "Wrong shelf: teapots live in the kitchen.", "wrong shelf")
		clue.moved = true
		t.eq(Shave.why(clue), "You moved.", "what you did beats where you stood")
		t.eq(
			Shave.mostPassed({
				{ name = "Mabel", kind = "Teapot", passes = 4, d = 2 },
				{ name = "Bo", kind = "Lamp", passes = 1, d = 1 },
			}),
			1,
			"Mabel was the teapot"
		)
		t.eq(Shave.mostPassed({}), nil, "nobody passed")
	end)
end
