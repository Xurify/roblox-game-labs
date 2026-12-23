-- The case file: habits that mean something, an honest record of the journey, a nose score, a notebook that only grows,
-- and a line for coming back that says nothing when nothing happened.
local Config = require("../src/shared/Config")
local Match = require("../src/shared/Sim/Match")
local BotBrain = require("../src/shared/Sim/BotBrain")
local CaseFile = require("../src/shared/Sim/CaseFile")
local Meta = require("../src/shared/Sim/Meta")
local Rng = require("../src/shared/Sim/Rng")
local Words = require("../src/shared/Sim/Words")

local ME = "u1"
local function voyage(seed, opts)
	local rng = Rng.new(seed * 6151 + 17)
	local state = Match.new(Config, rng, opts)
	state.phaseEnds = 12
	return state, rng
end
local function run(state, rng, each)
	while state.phase ~= "Ended" do
		Match.tick(state, 1, rng, BotBrain)
		if each then
			each(state, rng)
		end
	end
end
local function solo(extra)
	local o = { humans = { { id = ME, name = "You", canBeTraitor = false } } }
	for k, v in extra or {} do
		o[k] = v
	end
	return o
end

return function(t, _ctx)
	t.test("the cast is twelve people, three to a coat, each with a habit of their own", function()
		local coats, habits, names = { 0, 0, 0, 0 }, {}, {}
		for _, c in Config.Cast do
			coats[c.coat] += 1
			t.ok(not habits[c.tell] and not names[c.id], `{c.id} is one of a kind`)
			habits[c.tell], names[c.id] = true, true
		end
		t.eq(#Config.Cast, 12)
		for _, n in coats do
			t.eq(n, 3)
		end
	end)

	t.test("every crew: two of each coat, two of each boot, no two people alike", function()
		for seed = 1, 400 do
			local humans = {}
			for i = 1, seed % 5 do
				humans[i] = { id = "u" .. i, name = "P" .. i }
			end
			local state = voyage(seed, { humans = humans })
			local coats, treads, pairs_, cast = {}, {}, {}, {}
			for _, m in state.members do
				coats[m.coat] = (coats[m.coat] or 0) + 1
				treads[m.tread] = (treads[m.tread] or 0) + 1
				local k = m.coat * 10 + m.tread
				t.ok(not pairs_[k], "coat and boots pick out one person")
				pairs_[k] = true
				if m.cast then
					t.ok(not cast[m.cast], "nobody boards twice")
					cast[m.cast] = true
					t.eq(m.coat, Config.CastById[m.cast].coat, "a regular keeps their coat")
				end
			end
			for i = 1, 4 do
				t.eq(coats[i], 2)
				t.eq(treads[i], 2)
			end
		end
	end)

	t.test(
		"2,000 voyages: the habit shows often in the guilty, rarely in the innocent, and guilt is never rigged",
		function()
			local guilty, innocent, gTime, iTime = 0, 0, 0, 0
			local trains, bad = {}, {}
			for seed = 1, 2000 do
				local state, rng = voyage(seed, {})
				run(state, rng, function(s)
					if s.phase == "Travel" or s.phase == "Stop" then
						for _, m in s.members do
							if m.status == "Active" then
								if m.traitor then
									gTime += 1
								else
									iTime += 1
								end
							end
						end
					end
				end)
				for _, m in state.members do
					local n = state.tells[m.id] or 0
					if m.traitor then
						guilty += n
					else
						innocent += n
					end
					trains[m.cast] = (trains[m.cast] or 0) + 1
					bad[m.cast] = (bad[m.cast] or 0) + (if m.traitor then 1 else 0)
				end
			end
			local g, i = guilty / gTime * 60, innocent / iTime * 60
			print(string.format("  habits per minute: guilty %.2f, innocent %.2f (%.1fx)", g, i, g / i))
			t.ok(g >= 1.2 and g <= 2.2, `guilty {g} a minute`)
			t.ok(i >= 0.15 and i <= 0.5, `innocent {i} a minute: never zero, so it is a hint and not a proof`)
			t.ok(g / i >= 4, `ratio {g / i}`)
			for cast, n in trains do
				t.ok(n >= 1000, `{cast} rides often enough to be met again: {n}`)
				local share = bad[cast] / n
				t.ok(share > 0.2 and share < 0.3, `{cast} is guilty {share} of the time, no more than chance`)
			end
		end
	)

	t.test("nose: no votes, all right, all wrong", function()
		for _, case in { { "none", 0 }, { "right", 1 }, { "wrong", 0 } } do
			local hearings, voted = 0, 0
			for seed = 1, 40 do
				local state, rng = voyage(seed, solo())
				local votedLeg = 0
				run(state, rng, function(s)
					if
						s.phase == "Hearing"
						and votedLeg ~= s.leg
						and s.byId[ME].status == "Active"
						and case[1] ~= "none"
					then
						for _, m in s.members do
							if m.status == "Active" and m.id ~= ME and m.traitor == (case[1] == "right") then
								t.ok(Match.castVote(s, ME, m.id), "the vote counts")
								votedLeg = s.leg
								voted += 1
								break
							end
						end
					end
				end)
				local f = CaseFile.build(Config, state, ME)
				hearings += f.of
				t.eq(f.right, f.of * case[2], case[1])
				t.eq(#f.rows, 4)
				local p = Meta.newProfile(0)
				local mark = CaseFile.record(Config, p, state, f, true)
				t.eq(mark.stamp, nil, "a first voyage has no best to beat")
				t.eq(mark.best, f.right)
				t.ok(mark.next ~= "", "there is always a next mark")
			end
			t.eq(hearings, voted)
		end
	end)

	t.test("a new best is stamped once, then names the next mark", function()
		local state = voyage(3, solo())
		local p = Meta.newProfile(0)
		local function file(right, of)
			return { traitor = false, right = right, of = of, hidden = 0 }
		end
		t.eq(CaseFile.record(Config, p, state, file(1, 2), true).stamp, nil)
		local better = CaseFile.record(Config, p, state, file(2, 3), false)
		t.eq(better.stamp, "New best")
		t.eq(better.next, "Next mark, 3 right in one voyage")
		local worse = CaseFile.record(Config, p, state, file(0, 3), false)
		t.eq(worse.stamp, nil)
		t.eq(worse.best, 2, "a bad night takes nothing away")
		CaseFile.record(Config, p, state, file(4, 4), false)
		t.eq(CaseFile.record(Config, p, state, file(1, 4), false).next, "Next mark, 10 saboteurs named, 8 so far")
	end)

	t.test("the file tells the truth: every deed it names happened, by that person, on that leg", function()
		local told, close = 0, 0
		for seed = 1, 200 do
			local state, rng = voyage(seed, solo({ rookie = seed % 2 == 0 }))
			run(state, rng, function(s, r)
				if s.byId[ME].status == "Active" and s.t % 12 == 0 and s.phase == "Travel" then
					-- walk the train: the boiler, then a round of the other cars
					local car = math.floor(s.t / 24) % 5 + 1
					s.byId[ME].car = car
					Match.doTask(s, ME, if car == 1 then "Shovel" else "Patrol", nil, r, BotBrain)
				end
			end)
			local f = CaseFile.build(Config, state, ME)
			for _, row in f.rows do
				if row.kind ~= "Quiet" then
					told += 1
					local found = false
					for _, e in state.truth do
						if e.leg == row.stop and e.kind == row.kind and string.find(row.truth, e.name, 1, true) then
							found = state.byId[e.culprit].traitor
						end
					end
					t.ok(found, row.truth)
				elseif row.reached then
					for _, e in state.truth do
						t.ok(e.leg ~= row.stop, "a quiet leg really was quiet")
					end
				end
				close += if row.close then 1 else 0
			end
			t.eq(#f.liars, 2)
			for _, l in f.liars do
				t.ok(l.caught <= l.shown, "nobody catches a habit that never showed")
			end
			t.ok(#f.truth > 0 and #f.truth <= 90, `one line: {f.truth}`)
		end
		print(
			string.format(
				"  case file: %d deeds told over 200 voyages, %d of them right beside the player",
				told,
				close
			)
		)
		t.ok(told > 300, `deeds told {told}`)
		t.ok(close > 5 and close < told / 4, `close calls {close}`)
	end)

	t.test("a reader the crew left behind is never told what they did after that", function()
		local voted, put, ghosts, later = 0, 0, 0, 0
		for seed = 1, 240 do
			-- a sheltered newcomer, so nobody but this spec decides how they leave
			local state, rng =
				voyage(seed, { humans = { { id = ME, name = "You", canBeTraitor = false, rookie = true } } })
			local mode, tells = seed % 3, nil
			run(state, rng, function(s, r)
				local me = s.byId[ME]
				if me.status == "Active" and s.phase == "Travel" and s.leg == 2 and mode > 0 then
					Match.remove(s, me, if mode == 1 then "Brig" else "Spirit")
				elseif mode == 0 and s.phase == "Hearing" and me.status == "Active" then
					for _, m in s.members do
						if m.isBot and Match.isActive(s, m) then
							Match.castVote(s, m.id, ME)
						end
					end
				end
				if me.status ~= "Active" and not tells then
					tells = table.clone(s.tells)
				end
			end)
			local left = state.left[ME]
			if left then
				local f = CaseFile.build(Config, state, ME)
				voted += if left.voted then 1 else 0
				put += if left.status == "Brig" and not left.voted then 1 else 0
				ghosts += if left.status == "Spirit" then 1 else 0
				for _, row in f.rows do
					if row.reached and row.stop > left.leg then
						later += 1
						t.ok(not string.find(row.you, "hands in your pockets"), row.you)
						local heard = false
						for _, b in state.ballots do
							heard = heard or b.leg == row.stop
						end
						t.eq(row.vote, if heard then "You had no vote left." else "No hearing at this stop.")
						t.eq(row.verdict, nil)
						t.eq(row.away == true, row.stop > left.leg + 1)
					elseif row.stop == left.leg and left.voted then
						t.ok(row.away == nil, "the stop of the vote is still theirs")
					end
				end
				if left.status == "Brig" then
					for _, l in f.liars do
						t.eq(l.shown, tells[l.id] or 0)
					end
					t.ok(not string.find(f.truth, "You never saw it"), f.truth)
				end
			end
		end
		print(`  left behind: {voted} by vote, {put} put off, {ghosts} ghosts, {later} later stops told truly`)
		t.ok(voted > 20 and put > 20 and ghosts > 20 and later > 100, "every way of leaving was read")
	end)

	t.test("a saboteur's file counts the stops before anyone voted for them", function()
		local seen = {}
		for seed = 1, 120 do
			local state, rng = voyage(seed, { humans = { { id = ME, name = "You" } }, forceTraitors = { ME, "bot2" } })
			run(state, rng)
			local f = CaseFile.build(Config, state, ME)
			t.ok(f.traitor and f.of == 0, "no nose score for a saboteur")
			t.ok(f.hidden <= f.stops, `{f.hidden} of {f.stops}`)
			local firstVote = nil
			for _, b in state.ballots do
				for _, who in b.votes do
					if who == ME then
						firstVote = firstVote or b.leg
					end
				end
			end
			t.eq(f.hidden, if firstVote then firstVote - 1 else f.stops)
			seen[f.hidden] = (seen[f.hidden] or 0) + 1
		end
		print(`  hidden stops: 0 x{seen[0]}, 1 x{seen[1]}, 2 x{seen[2]}, 3 x{seen[3]}, 4 x{seen[4]}`)
		t.ok((seen[0] or seen[1]) and (seen[2] or seen[3] or seen[4]), "both quick and slow suspicion happen")
	end)

	t.test("the notebook grows with every train and never shrinks, whatever was saved before", function()
		local p = Meta.migrate({ v = 1, xp = 40, voyages = 3 }, 0)
		t.ok(p.notebook and p.nose, "old saves get an empty notebook")
		local total = 0
		for seed = 1, 60 do
			local before = {}
			for id, page in p.notebook do
				before[id] = table.clone(page)
			end
			local state, rng = voyage(seed, solo())
			run(state, rng)
			for id, n in state.tells do
				for _ = 1, n do
					CaseFile.sighting(p, state.byId[id].cast)
				end
			end
			CaseFile.record(Config, p, state, CaseFile.build(Config, state, ME), false)
			local sum = 0
			for id, page in p.notebook do
				local was = before[id] or { trains = 0, guilty = 0, tells = 0 }
				t.ok(page.trains >= was.trains and page.guilty >= was.guilty and page.tells >= was.tells, id)
				t.ok(page.guilty <= page.trains, "guilty at most once a train")
				sum += page.trains
			end
			t.eq(sum, total + 7, "seven regulars ride with one player")
			total = sum
		end
		t.ok(not CaseFile.known(Config, { trains = 9, guilty = 9, tells = 1 }), "one sighting proves nothing")
		t.ok(CaseFile.known(Config, { trains = 1, guilty = 0, tells = 2 }), "two sightings write it down")
	end)

	t.test("same crew, next train: the same people board, their roles and guilt dealt again", function()
		local guiltyAgain = 0
		for seed = 1, 300 do
			local state, rng = voyage(seed, solo())
			local cast, was = {}, {}
			for _, m in state.members do
				if m.cast then
					table.insert(cast, m.cast)
					was[m.cast] = m.traitor
				end
			end
			local again = Match.new(Config, rng, solo({ cast = cast }))
			for _, m in again.members do
				if m.cast then
					t.ok(was[m.cast] ~= nil, `{m.cast} was on the last train`)
					guiltyAgain += if m.traitor and was[m.cast] then 1 else 0
				end
			end
		end
		local rate = guiltyAgain / 600
		t.ok(rate > 0.22 and rate < 0.35, `last night's saboteurs are guilty again {rate} of the time: chance is 0.29`)
	end)

	t.test("coming back: a true count after time away, silence otherwise", function()
		local p = Meta.newProfile(0)
		local aboard = { "Ines", "Corwin", "Lars" }
		t.eq(CaseFile.back(Config, p, 9e5, aboard), nil, "a first visit is not a return")
		p.voyages = 4
		t.eq(CaseFile.back(Config, p, 9e5, aboard), nil, "strangers are not old friends")
		p.notebook.Ines = { trains = 4, guilty = 1, tells = 3 }
		p.notebook.Edda = { trains = 9, guilty = 1, tells = 3 }
		t.eq(CaseFile.back(Config, p, 60, aboard), nil, "a minute away is not a return")
		t.eq(CaseFile.back(Config, p, 7200, aboard), "Ines is aboard. You have shared 4 trains.")
		p.notebook.Corwin = { trains = 1, guilty = 0, tells = 0 }
		t.eq(CaseFile.back(Config, p, 7200, aboard), "Ines and Corwin are aboard. You have shared 4 trains with Ines.")
	end)

	t.test("every role name takes the right article", function()
		local want = {
			Engineer = "an engineer",
			Cook = "a cook",
			Hunter = "a hunter",
			Doctor = "a doctor",
			Conductor = "a conductor",
		}
		for id, role in Config.Roles do
			t.eq(Words.a(role.name), want[id], `{id} in a sentence`)
			t.eq(Words.a(role.name, true), (string.gsub(want[id], "^a", "A")), `{id} at the head of a sentence`)
		end
	end)
end
