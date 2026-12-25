--!nocheck
local Feud = require("../src/shared/Sim/Feud")
local Profile = require("../src/shared/Sim/Profile")
local Round = require("../src/shared/Sim/Round")

return function(t)
	t.test("who got you most, with the side they threw from", function()
		local y = {}
		Feud.gotMe(y, "Moss", "Moss", "ahead", false)
		for i = 1, 4 do
			Feud.gotMe(y, "Juno", "Juno", if i < 4 then "left" else "ahead", false)
		end
		local r = Feud.truth(y)
		t.eq(r.kind, "got")
		t.eq(r.name, "Juno")
		t.eq(r.n, 4)
		t.eq(r.note, "3 FROM YOUR LEFT")
	end)

	t.test("ties go to the one you paid back least, then to who struck first", function()
		local y = {}
		Feud.gotMe(y, "Moss", "Moss", "ahead", false)
		Feud.gotMe(y, "Juno", "Juno", "right", false)
		t.eq(Feud.truth(y).name, "Moss", "first strike")
		Feud.gotThem(y, "Moss", "Moss")
		t.eq(Feud.truth(y).name, "Juno", "unpaid")
		t.eq(Feud.truth(y).note, "FROM YOUR RIGHT")
		t.eq(Feud.truth(y, "Juno").name, "Moss", "skips a settled rival")
	end)

	t.test("nobody got you: the one you got most; nothing at all: none", function()
		local y = {}
		t.eq(Feud.truth(y).kind, "none")
		Feud.gotThem(y, "Moss", "Moss")
		Feud.gotThem(y, "Juno", "Juno")
		Feud.gotThem(y, "Juno", "Juno")
		local r = Feud.truth(y)
		t.eq(r.kind, "gave")
		t.eq(r.name, "Juno")
		t.eq(r.n, 2)
	end)

	t.test("sides are read from where the victim looks", function()
		-- looking along +x: +z is on the right hand
		t.eq(Feud.side(1, 0, 10, 0), "ahead")
		t.eq(Feud.side(1, 0, 5, 8), "right")
		t.eq(Feud.side(1, 0, 5, -8), "left")
		t.eq(Feud.side(1, 0, -5, 1), "behind")
		t.eq(Feud.side(0, 0, 0, 0), "ahead")
	end)

	t.test("a feud runs across rounds and ends at three", function()
		local f = Feud.new("Juno", "Juno")
		t.eq(Feud.score(f, "them"), nil)
		t.eq(Feud.score(f, "me"), nil)
		t.eq(Feud.score(f, "me"), nil)
		f = Feud.sanitize(f)
		t.eq(f.me, 2)
		t.eq(f.them, 1)
		t.eq(Feud.score(f, "me"), "me")
		local y = {}
		Feud.gotMe(y, "Juno", "Juno", "ahead", false)
		t.eq(Feud.point(y.Juno, true), "them", "head to head first")
		Feud.gotThem(y, "Juno", "Juno")
		t.eq(Feud.point(y.Juno, true), "me", "level: the match decides")
		t.eq(Feud.point(nil, false), "them")
		t.eq(Feud.sanitize({ key = "x" }), nil)
		t.eq(Feud.sanitize(nil), nil)
	end)

	t.test("the run: first win, new best, below the best, and the end of one", function()
		local r = Feud.run(0, 0, true)
		t.eq(r.now, 1)
		t.eq(r.isBest, false, "one win is not a run yet")
		t.eq(r.next, 2)
		r = Feud.run(2, 2, true)
		t.eq(r.isBest, true)
		t.eq(r.next, 5)
		r = Feud.run(1, 5, true)
		t.eq(r.isBest, false)
		t.eq(r.best, 5)
		t.eq(r.next, 6)
		r = Feud.run(4, 5, false)
		t.eq(r.now, 0)
		t.eq(r.ended, 4)
		t.eq(r.best, 5)
		t.eq(r.next, 6)
	end)

	t.test("the headline is honest about the margin", function()
		t.eq(Feud.headline(18, 20, false, false), "SO CLOSE!")
		t.eq(Feud.headline(17, 20, false, false) == "SO CLOSE!", false)
		t.eq(Feud.headline(6, 20, false, false), "FLATTENED!")
		t.eq(Feud.headline(20, 0, true, false), "SHUTOUT!")
		t.eq(Feud.headline(20, 19, true, false), "BY A WHISKER!")
		t.eq(Feud.headline(9, 9, false, true), "DEAD EVEN!")
	end)

	t.test("a quick return keeps the rally, a slow one starts over", function()
		t.eq(Feud.rally(0, nil, 10), 1)
		t.eq(Feud.rally(1, 10, 11.5), 2)
		t.eq(Feud.rally(4, 10, 12), 5)
		t.eq(Feud.rally(4, 10, 12.5), 1)
	end)

	t.test("old saves load with no feud, no best and no stickers", function()
		local p = Profile.sanitize({ v = 1, winStreak = 3 }, 1000)
		t.eq(p.feud, nil)
		t.eq(p.bestStreak, 3, "a run in progress is the best so far")
		t.eq(p.bestRally, 0)
		t.eq(next(p.stickers), nil)
		p.feud = { key = "Juno", name = "Juno", me = 2, them = 1 }
		p.stickers.Moss = 2
		local q = Profile.sanitize(p, 2000)
		t.eq(q.feud.me, 2)
		t.eq(q.stickers.Moss, 2)
	end)

	t.test("the rally is the match and bots cannot win without a human", function()
		t.eq(Round.rallyPoints(1), 1, "single throw = 1 pt")
		t.eq(Round.rallyPoints(2), 1, "2-pass = 1 pt")
		t.eq(Round.rallyPoints(3), 2, "3-pass rally = 2 pts")
		t.eq(Round.rallyPoints(5), 3, "5-pass mega rally = 3 pts")

		local state = Round.new(
			{ duration = 180, koTarget = 10, overtimeMax = 30, warmup = false, hasHumans = true },
			{ "A", "B" }
		)
		for _ = 1, 15 do
			Round.addKo(state, "A", 1, false)
		end
		t.eq(state.scores.A, 9, "bots stop at match point when humans are playing")
		t.eq(state.phase, "live", "bots never end the match without you")
		Round.addKo(state, "A", Round.rallyPoints(4), true)
		t.eq(state.phase, "over", "human KO seals the win")
		t.eq(state.winner, "A", "team A wins")
	end)
end
