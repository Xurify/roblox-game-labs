--!nocheck
local Config = require("../src/shared/Config")
local Depot = require("../src/shared/Sim/Depot")
local Tune = require("../src/shared/Sim/Tune")

-- 1 and 2 are friends, 2 and 3 as well. Everybody from 10 on is a stranger
local function yard(knows)
	local d = Depot.new({
		tune = Tune.DEPOT,
		now = 0,
		knows = knows or function(a, b)
			return a < 10 and b < 10 and math.abs(a - b) == 1
		end,
	})
	for _, user in { 1, 2, 3, 10, 11, 12, 13, 14 } do
		d:join(user, 1)
	end
	return d
end
local function run(d, from, to)
	local out = {}
	for t = from, to do
		for _, e in d:step(t) do
			table.insert(out, e)
		end
	end
	return out
end

return function(t)
	t.test("four fit into a bus, the fifth does not get in", function()
		t.eq(Tune.DEPOT.SEATS, Config.MAX_PLAYERS, "as many as play together")
		local d = yard()
		for _, user in { 1, 10, 11, 12 } do
			t.eq(d:stand(user, 1), nil, "gets in: " .. user)
		end
		t.eq(d:stand(13, 1), "full", "the fifth")
		t.eq(#d.buses[1].list, 4)
		t.eq(d.people[13].bus, nil, "the fifth is nowhere")
		d:stand(12, nil)
		t.eq(d:stand(13, 1), nil, "after one has got off")
	end)

	t.test("shut for friends: a friend of anybody on board gets in, a stranger does not", function()
		local d = yard()
		d:stand(1, 1)
		t.ok(d:shut(1, true), "the first one shuts it")
		t.eq(d:stand(10, 1), "shut", "a stranger")
		t.eq(d:stand(2, 1), nil, "a friend of the first")
		t.eq(d:stand(3, 1), nil, "a friend of the second, not of the first")
		t.ok(not d:shut(2, false), "only who was first decides")
		t.eq(d:view()[1].shut, true)
		d:stand(1, nil)
		t.ok(d:shut(2, false), "when the first one has gone it is the next one")
		t.eq(d:stand(10, 1), nil, "open again")
		for _, user in { 2, 3, 10 } do
			d:stand(user, nil)
		end
		d:stand(11, 1)
		d:shut(11, true)
		d:stand(11, nil)
		t.eq(d:stand(12, 1), nil, "an empty bus forgets that it was shut")
	end)

	t.test("it leaves when everybody sits, and gives time to change your mind", function()
		local d = yard()
		d:stand(1, 2)
		d:stand(2, 2)
		d:sit(1, 0)
		t.eq(#run(d, 1, 20), 0, "one still stands")
		d:sit(2, 3)
		t.eq(#run(d, 21, 21 + Tune.DEPOT.HOLD - 1), 0, "not at once")
		d:up(2)
		t.eq(#run(d, 25, 50), 0, "somebody got up")
		d:sit(2, 3)
		local out = run(d, 51, 60)
		t.eq(#out, 1, "it leaves once")
		t.eq(out[1][1], "go")
		t.eq(out[1][2], 2, "bus")
		t.eq(table.concat(out[1][3], " "), "1 2", "both of them")
	end)

	t.test("nobody is driven off while somebody has just got on, and one alone waits for company", function()
		local d = yard()
		d:stand(1, 1)
		d:sit(1, 0)
		t.eq(#run(d, 1, 60), 0, "alone at the wheel nothing happens by itself")
		d:stand(2, 1)
		d:sit(2, 1)
		run(d, 61, 63)
		d:stand(3, 1)
		t.eq(#run(d, 64, 90), 0, "the third one is looking for a seat")
	end)

	t.test("the one at the wheel drives off and chooses among what the group has open", function()
		local d = yard()
		d:join(5, 11)
		d.people[1].reached = 6
		d:stand(1, 1)
		d:stand(2, 1)
		d:sit(2, 4)
		t.ok(not d:drive(2, 1), "not from the bench")
		d:sit(1, 0)
		t.ok(not d:sit(2, 0), "the wheel is taken")
		t.ok(d:drive(1, 6), "from the wheel")
		local out = run(d, 1, 1)
		t.eq(out[1][4], 6, "the chosen stage")
		for want, asked in { [6] = 16, [1] = 1 } do
			local e = yard()
			e.people[1].reached = 6
			e:stand(1, 1)
			e:sit(1, 0)
			e:drive(1, asked)
			t.eq(run(e, 1, 1)[1][4], want, "asked for " .. asked)
		end
		local f = yard()
		f.people[2].reached = 11
		f:stand(1, 1)
		f:stand(2, 1)
		f:sit(1, 0)
		f:drive(1, 11)
		t.eq(run(f, 1, 1)[1][4], 11, "a friend has it open")
	end)

	t.test("refused: the group is still together, does not leave by itself, and can try again", function()
		local d = yard()
		d:stand(1, 1)
		d:stand(2, 1)
		d:sit(1, 0)
		d:sit(2, 1)
		d:drive(1)
		t.eq(#run(d, 1, 1), 1)
		t.eq(d:stand(10, 1), "leaving", "nobody gets on now")
		t.eq(d:stand(2, nil), nil)
		t.eq(#d.buses[1].list, 2, "nobody drops out on the way")
		d:refused(1)
		t.eq(#run(d, 2, 60), 0, "it does not try again by itself")
		t.eq(#d.buses[1].list, 2, "still together")
		t.ok(d:drive(1), "again")
		t.eq(run(d, 61, 61)[1][1], "go")
	end)

	t.test(
		"when nothing comes of it the bus is free again after a while, also when somebody leaves meanwhile",
		function()
			local d = yard()
			d:stand(1, 1)
			d:stand(2, 1)
			d:sit(1, 0)
			d:drive(1)
			run(d, 1, 2)
			d:leave(2)
			t.eq(#d.buses[1].list, 1)
			local out = run(d, 3, 3 + Tune.DEPOT.GO)
			t.eq(#out, 1, "told once")
			t.eq(out[1][1], "refused")
			t.eq(d:view()[1].going, false)
			d:drive(1)
			run(d, 40, 40)
			d:leave(1)
			t.eq(d:stand(10, 1), nil, "everybody is gone: an empty bus")
		end
	)

	t.test("friends stand before the bus of their friend, strangers before one with room", function()
		local d = yard()
		d:stand(1, 3)
		t.eq(d:near(2), 3, "a friend")
		t.eq(d:near(10), 1, "a stranger")
		for _, user in { 10, 11, 12, 13 } do
			d:stand(user, 1)
		end
		t.eq(d:near(14), 2, "the first one is full")
	end)

	t.test("a trip that is under way is never joined by a stranger", function()
		for _, room in { true, false } do
			t.eq(Depot.way({ free = true, friend = false, room = room }), "here", "nobody plays here")
			t.eq(Depot.way({ free = false, friend = false, room = room }), "away", "a stranger gets a bus of their own")
		end
		t.eq(Depot.way({ free = false, friend = true, room = true }), "join", "a friend")
		t.eq(Depot.way({ free = false, friend = true, room = false }), "away", "a friend, but it is full")
	end)
end
