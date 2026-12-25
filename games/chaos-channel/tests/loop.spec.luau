-- "Next time on...": the trailer cards, the roll button, the rival's score, best marks, the cold open.
local Config = require("../src/shared/Config")
local Rng = require("../src/shared/Sim/Rng")
local Trailer = require("../src/shared/Sim/Trailer")
local Record = require("../src/shared/Sim/Record")
local Votes = require("../src/shared/Sim/Votes")
local Profile = require("../src/shared/Sim/Profile")
local Zone = require("../src/shared/Sim/Zone")

local T = Config.Trailer
local function deal(arenas, previous, seed)
	return Trailer.deal(arenas, Config.Director.EventOrder, T.TwistOrder, T.Twists, previous, Rng.new(seed), T.Cards)
end

return function(t, _ctx)
	t.test("trailer: three cards that always differ and never repeat the show just played", function()
		for _, arenas in { { "Backlot" }, { "Backlot", "Marsh" } } do
			local previous = nil
			for seed = 1, 3000 do
				local cards = deal(arenas, previous, seed)
				t.eq(#cards, 3, "cards")
				local seenOpener, seenTwist, sets = {}, {}, {}
				for _, c in cards do
					t.ok(not seenOpener[c.opener] and not seenTwist[c.twist], "cards differ")
					seenOpener[c.opener], seenTwist[c.twist], sets[c.arena] = true, true, true
					t.ok(Config.Director.Events[c.opener] ~= nil, "opener is a real event")
					t.ok(T.Twists[c.twist] ~= nil, "rule is a real rule")
					t.ok(T.Twists[c.twist].clash ~= c.opener, "opener and rule are not the same trick")
					if previous then
						t.ok(c.id ~= previous.id, "no repeat")
					end
				end
				if #arenas > 1 then
					t.ok(sets.Backlot and sets.Marsh, "both sets on offer")
				end
				previous = cards[seed % 3 + 1]
			end
		end
	end)

	t.test("trailer: a tied vote and an empty vote both pick one of the cards", function()
		local cards = deal({ "Backlot" }, nil, 4)
		local ids = { cards[1].id, cards[2].id, cards[3].id }
		local rng = Rng.new(8)
		local b = Votes.open(ids, 3, 0, 1000, rng)
		t.ok(table.find(ids, Votes.winner(b, rng)) ~= nil, "nobody voted")
		Votes.cast(b, "a", ids[1], 1)
		Votes.cast(b, "b", ids[2], 1)
		for _ = 1, 40 do
			local w = Votes.winner(b, rng)
			t.ok(w == ids[1] or w == ids[2], "tie stays among the leaders")
		end
	end)

	t.test("roll it: starts only when every human in the room pressed", function()
		t.eq((Trailer.allRolled({}, {})), false, "empty room")
		t.eq((Trailer.allRolled({ a = true }, { "a", "b" })), false, "one of two")
		t.eq((Trailer.allRolled({ a = true, gone = true }, { "a" })), true, "leavers do not block")
		t.ok(Config.Match.WrapUpSeconds <= 12, "wrap up")
		t.ok(T.LockSeconds <= 5, "a booked show starts within 5 s")
		t.ok(T.RollSeconds >= 2 and T.RollSeconds <= 3, "ROLL IT! puts you on air in about 3 s")
	end)

	t.test("record: first show, new best, not a best", function()
		local p = Profile.new(0)
		local a = Record.finish(p, 7, 1)
		t.ok(a.first and not a.newPlace and not a.newKills, "a first show is not a broken record")
		t.eq(a.next, "Top five next", "next mark")
		local b = Record.finish(p, 4, 1)
		t.ok(b.newPlace and not b.newKills, "better place")
		t.eq(b.next, "Podium next", "next mark")
		local c = Record.finish(p, 9, 3)
		t.ok(not c.newPlace and c.newKills, "more knockouts")
		t.eq(c.bestPlace, 4, "best place kept")
		local d = Record.finish(p, 9, 0)
		t.ok(not d.newPlace and not d.newKills, "not a best")
		Record.finish(p, 1, 2)
		t.eq(Record.nextMark(p.bestPlace, p.bestKills), "4 knockouts next", "after a win")
	end)

	t.test("rival: the score adds up and getting even releases the booking", function()
		local p = Profile.new(0)
		Record.lostTo(p, "Rizzo", "Chef")
		Record.lostTo(p, "Rizzo", "Pirate")
		t.eq(p.rival, "Rizzo", "booked")
		t.eq(p.grudges.Rizzo.them, 2, "them")
		t.eq(p.grudges.Rizzo.outfit, "Pirate", "same costume as last time")
		t.eq(Record.beat(p, "Juno"), nil, "no score with a stranger")
		local g = Record.beat(p, "Rizzo")
		t.ok(g ~= nil and g.you == 1 and g.them == 2, "score")
		t.eq(p.rival, "", "released")
	end)

	t.test("previously on: once you were away, never on a first visit", function()
		local p = Profile.new(0)
		t.eq(Record.previously(p.lastShow, 1e6, T.AwaySeconds), nil, "first visit")
		local old = Profile.migrate({ version = 1, coins = 5, matches = 3 }, 0)
		t.eq(old.bestPlace, 0, "old saves load")
		t.eq(Record.previously(old.lastShow, 1e6, T.AwaySeconds), nil, "old save")
		p.lastShow =
			{ at = 100, place = 4, kills = 2, by = "Rizzo", how = "a foam mallet", moment = "You bonked 2 contestants" }
		t.eq(Record.previously(p.lastShow, 160, T.AwaySeconds), nil, "never left")
		local lines = Record.previously(p.lastShow, 100 + T.AwaySeconds, T.AwaySeconds)
		t.ok(lines ~= nil and #lines == 3, "three captions")
		t.eq(lines[1], "You came 4th", "place")
		t.eq(lines[2], "Rizzo got you with a foam mallet", "rival")
		p.lastShow = { at = 100, place = 1, kills = 2, moment = "You won the whole show" }
		t.eq(#Record.previously(p.lastShow, 1e6, T.AwaySeconds), 1, "a win says it once")
		t.eq(Record.ordinal(11), "11th", "eleventh")
		t.eq(Record.ordinal(22), "22nd", "twenty-second")
	end)

	t.test(
		"zone rush accelerates at 4 left, event banner switches to pill after first show, disasters pull players together",
		function()
			t.eq(Zone.rushDelta(Config.Zone, 20, 6, 1), 0, "no rush with 6 left")
			t.eq(Zone.rushDelta(Config.Zone, 5, 4, 1), 0, "no rush before RushAfter")
			t.ok(Zone.rushDelta(Config.Zone, 20, 4, 1) > 1.5, "shrink accelerates at 4 left")
			t.eq(Zone.bannerMode(1, Config.Zone.FullBanners), "banner", "first disaster gets full banner")
			t.eq(Zone.bannerMode(2, Config.Zone.FullBanners), "pill", "second disaster uses pill")
			t.eq(Zone.bannerMode(5, Config.Zone.FullBanners), "pill", "later disasters stay pill")

			local vx, vy, vz = Zone.convergeImpulse(60, 0, 0, 0, 18, 42, 24)
			t.ok(vx < -20 and vy == 24 and math.abs(vz) < 0.01, "distant player thrown inward toward center")
			local nearVx, nearVy, nearVz = Zone.convergeImpulse(10, 0, 0, 0, 18, 42, 24)
			t.ok(nearVx == 0 and nearVy == 0 and nearVz == 0, "players already close are not thrown")
		end
	)
end
