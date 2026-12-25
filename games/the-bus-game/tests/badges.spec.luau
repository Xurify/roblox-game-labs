--!strict
-- The cloth badges for trips 10, 25, 50 and 100 (Sim/Hand, client/Crew/Badge)
local fs = require("@lune/fs")
local Plain = require("./plain") :: any
local Follow = require("../src/shared/Sim/Follow") :: any
local Hand = require("../src/shared/Sim/Hand")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run") :: any
local Words = require("../src/shared/Words")
local BusPlan = Plain.BusPlan

return function(t: any)
	local function run(list: { any }): any
		local r = Run.new({ bus = BusPlan, sample = Plain.Sample.plan, seed = 5, now = 0 })
		for user, data in list do
			r:join(user, data)
		end
		return r
	end
	local function player(best: number): any
		local data: any = Profile.new()
		data.trips, data.best = math.max(best, 1), best
		return data
	end
	local function badge(list: { any }, user: number): number?
		for _, m in list do
			if m.user == user then
				return m.badge
			end
		end
		return nil
	end
	local function steps(r: any, seconds: number): { any }
		local all = {}
		for _ = 1, seconds / 0.05 do
			for _, e in r:step(0.05) do
				table.insert(all, e)
			end
		end
		return all
	end
	local function last(events: { any }, topic: string, to: number?): any
		local found = nil
		for _, e in events do
			found = if e[1] == topic and (to == nil or e[3] == to) then e[2] else found
		end
		return found
	end

	t.test("each comes in the first break after its trip, once, and before the tools of the next trip", function()
		local given: { [string]: boolean } = {}
		t.eq(Hand.next(10, {}, 9) :: any, nil, "trip 9 is not enough")
		for i, q in { { 10, "badge_10" }, { 25, "badge_25" }, { 50, "badge_50" }, { 100, "badge_100" } } do
			local after, id = q[1] :: number, q[2] :: string
			local before = Hand.next(after, given, after - 1)
			t.ok(not before or string.sub(before.id, 1, 6) ~= "badge_", id .. " too early")
			t.eq((Hand.next(after + 1, given, after) :: any).id, id)
			t.eq(Hand.badges(given), i - 1)
			given[id] = true
			local next_ = Hand.next(after + 1, given, after)
			t.ok(not next_ or next_.id ~= id, "twice")
		end
		t.eq(Hand.badges(given), 4)
	end)
	t.test(
		"whoever is far already gets them one after the other, and whoever drives off has them all the same",
		function()
			local all: { [string]: boolean } = {}
			local order = {}
			for _ = 1, 9 do
				local g = Hand.next(61, all, 60)
				if g then
					table.insert(order, g.id)
					all[g.id] = true
				end
			end
			t.eq(table.concat(order, " "), "badge_10 badge_25 badge_50")
			local given: { [string]: boolean } = {}
			t.eq(Hand.all(61, given, 60), true)
			t.eq(Hand.badges(given), 3)
			t.eq(Hand.all(61, given, 60), false, "nothing new")
		end
	)
	t.test("taken in the hall: on the sleeve at once, for everybody to see, saved, and worth nothing", function()
		local one, two = player(10), player(4)
		local r = run({ one, two })
		r:begin(11)
		local coins = one.coins
		steps(r, 0.5)
		r:hello(1)
		r:hello(2)
		local out = steps(r, 0.1)
		local mine, other = last(out, "state", 1), last(out, "state", 2)
		t.eq(mine.you.hand, "badge_10")
		t.ok(other.you.hand ~= "badge_10", "it is not for the other one")
		t.eq(badge(mine.state.crew, 1), 0)
		-- too far away
		r:place(1, vector.create(0, 0, 0))
		r:act(1, "use", "hand:take")
		t.eq(one.given.badge_10, nil)
		local saved = false
		r.changed = function(user: number)
			saved = saved or user == 1
		end
		r:place(1, BusPlan.HAND)
		steps(r, 0.5) -- the walk there tells the crew too
		r:act(1, "use", "hand:take")
		t.eq(one.given.badge_10, true)
		t.ok(saved, "it is saved")
		local events = steps(r, 0.1)
		t.eq(last(events, "hand", 1).took, "badge_10")
		local crew = last(events, "crew")
		t.eq(badge(crew.list, 1), 1)
		t.eq(badge(crew.list, 2), 0)
		-- the other one's screen follows, and whoever joins now is told the same
		Follow.replay(other.state, "crew", crew)
		t.eq(badge(other.state.crew, 1), 1)
		r:hello(2)
		t.eq(badge(last(steps(r, 0.1), "state", 2).state.crew, 1), 1)
		t.eq(one.coins, coins, "no coins")
		-- the save
		local again: any = Profile.read(one)
		t.eq(again.given.badge_10, true)
		t.eq(Hand.badges(again.given), 1)
	end)
	t.test("a broken save gives none away, and what somebody has earned survives a merge", function()
		local d: any = Profile.read({ v = 2, given = { badge_10 = 1, badge_7 = true, badge_25 = true, [3] = true } })
		t.eq(Hand.badges(d.given), 1)
		t.eq(d.given.badge_7, nil)
		local both: any = Profile.merge({ v = 2, given = { badge_10 = true } }, d)
		t.eq(Hand.badges(both.given), 2)
	end)
	t.test("every badge has a picture of its own, a line, somebody who gives it, and a button to see it", function()
		local text, tester = fs.readFile("src/client/Crew/Badge.luau"), fs.readFile("src/client/Tester.luau")
		local pictures = 0
		for _ in string.gmatch(text, "\t{ %-%- trip %d+") do
			pictures += 1
		end
		t.eq(pictures, #Hand.BADGES)
		for i, g in Hand.BADGES do
			t.ok(string.find(text, "{ -- trip " .. g.after .. ":", 1, true), "no picture for trip " .. g.after)
			t.ok(Words.has(g.line), g.line)
			t.ok(string.find(tester, `"hand", "{g.id}"`, 1, true), g.id .. " has no button")
			t.ok(i == 1 or Hand.BADGES[i - 1].after < g.after, "in order")
		end
	end)
end
