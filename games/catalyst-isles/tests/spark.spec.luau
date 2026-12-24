-- One Spark: a row of courtyards, one throw each. Every goal can be reached, and the climb is gentle first.
local process = require("@lune/process")

local Data = require("../src/shared/Sim/ReactionData")
local Profile = require("../src/shared/Sim/Profile")
local Spark = require("../src/shared/Sim/Spark")

local R = Data.Reactions
local ROWS = 2000
local LAST = #Spark.Stages + 2 -- two courts past the last line of the table

local function gap(a, b)
	return math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
end

local function print1(c)
	local s = `{c.goal}|`
	for _, u in c.urns do
		s ..= `{u.x},{u.z},{u.element};`
	end
	return s
end

return function(t, _ctx)
	t.test("same seed, same row for everybody; another seed or court is another board", function()
		local a = print1(Spark.court(R, 77, 3))
		for n = 1, 90 do -- push it out of memory, so it is really made again
			Spark.court(R, 5, n)
		end
		t.eq(print1(Spark.court(R, 77, 3)), a)
		t.ok(a ~= print1(Spark.court(R, 78, 3)), "another seed")
		t.ok(a ~= print1(Spark.court(R, 77, 4)), "another court")
	end)

	-- Every check looks at 2,000 rows: courts 1 and 2 of each, and two later ones in turn.
	-- SPARK_FULL=1 looks at all of them (40,000 courts, about 20 s).
	t.test("2,000 rows: every goal can be reached, and none is a gift after court 2", function()
		local full = process.env.SPARK_FULL ~= nil
		local seen, off = 0, 0
		for row = 1, ROWS do
			local seed = row * 1000003 % 2147483647
			for n = 1, LAST do
				if not full and n > 2 and (n - row) % 9 ~= 0 then
					continue
				end
				local c = Spark.court(R, seed, n)
				local st = Spark.Stages[math.min(n, #Spark.Stages)]
				seen += 1
				t.eq(#c.urns, Spark.Urns, `row {row} court {n} urns`)
				-- Played again with the chain the player sees, not the fast count that picked the board.
				t.eq(#Spark.play(R, c.urns, c.best.urn, c.best.element).breaks, c.best.count, `row {row} court {n}`)
				t.ok(c.goal <= c.best.count and c.ways >= 1, `row {row} court {n}: goal {c.goal}`)
				if c.goal ~= st.goal or c.ways < st.least or c.ways > st.most then
					off += 1
				end
			end
		end
		t.eq(off, 0, "boards outside their line of the table")
		print(`  one spark: {seen} courts of {ROWS} rows, all goals reachable`)
	end)

	t.test("the goal climbs from 3 to all twelve and never drops", function()
		t.eq(Spark.Stages[1].goal, 3)
		t.eq(Spark.Stages[#Spark.Stages].goal, Spark.Urns)
		for n = 2, #Spark.Stages do
			local a, b = Spark.Stages[n - 1], Spark.Stages[n]
			t.ok(b.goal >= a.goal and b.goal <= a.goal + 1, `goal of court {n}`)
			t.ok(b.least + b.most <= a.least + a.most, `court {n} is not easier than the one before`)
		end
		for seed = 1, 40 do
			t.eq(Spark.court(R, seed, 1).ways, 24, "any throw at all passes the first court")
			t.ok(Spark.court(R, seed, 2).ways >= 23, "and nearly any the second")
			t.ok(Spark.court(R, seed, 1).best.count >= 9, "the first court is a big bang")
		end
	end)

	t.test("the fast count agrees with the chain on the screen, and chains keep to the real reach", function()
		for seed = 1, 30 do
			local c = Spark.court(R, seed, seed % 20 + 1)
			local ways = 0
			for i, a in c.urns do
				for j = i + 1, #c.urns do
					t.ok(gap(a, c.urns[j]) >= Spark.MinGap, "urns stand apart")
				end
			end
			for _, o in Spark.openings(R, c.urns) do
				local chain = Spark.play(R, c.urns, o.urn, o.element)
				t.eq(chain.count, o.count)
				t.ok(chain.count >= 1 and chain.count <= c.best.count, "nothing beats the best throw")
				ways += if o.count >= c.goal then 1 else 0
				local at = {}
				for _, b in chain.breaks do
					t.ok(not at[b.urn], "an urn breaks once")
					at[b.urn] = b
					if b.from > 0 then
						t.ok(gap(c.urns[b.from], c.urns[b.urn]) <= at[b.from].reach, "in reach")
						t.eq(b.incoming, at[b.from].pass)
						t.eq(b.depth, at[b.from].depth + 1)
					end
				end
			end
			t.eq(ways, c.ways)
		end
	end)

	-- Two simulated players. They stand in for people; nobody has been timed yet.
	t.test("a random thrower reaches about court 3, a thoughtful one about court 8", function()
		local boards = {}
		for n = 1, LAST do
			boards[n] = {}
			for seed = 1, 40 do
				local c = Spark.court(R, seed * 7001, n)
				local throws = {}
				for _, o in Spark.openings(R, c.urns) do
					-- What the ring on the floor shows: the urns the first blast reaches.
					local reach = Spark.play(R, c.urns, o.urn, o.element).breaks[1].reach
					local ring = 0
					for _, u in c.urns do
						ring += if gap(u, c.urns[o.urn]) <= reach then 1 else 0
					end
					table.insert(throws, { ring = ring, pass = o.count >= c.goal })
				end
				boards[n][seed] = throws
			end
		end
		local function average(pick)
			local sum = 0
			for _ = 1, 3000 do
				local n = 1
				while n < 200 and pick(boards[math.min(n, LAST)][math.random(1, 40)]).pass do
					n += 1
				end
				sum += n
			end
			return sum / 3000
		end
		math.randomseed(12)
		local random = average(function(throws)
			return throws[math.random(1, #throws)]
		end)
		-- Counts the urns inside each ring, is off by up to one, and takes the fullest.
		local thoughtful = average(function(throws)
			local top, best = -math.huge, throws[1]
			for _, o in throws do
				local v = o.ring + math.random() * 2 - 1
				if v > top then
					top, best = v, o
				end
			end
			return best
		end)
		print(string.format("  one spark: random reaches court %.1f, thoughtful %.1f", random, thoughtful))
		t.ok(random >= 3 and random <= 4, `random {random}`)
		t.ok(thoughtful >= 7.5 and thoughtful <= 9, `thoughtful {thoughtful}`)
	end)

	t.test("a run: goal reached goes on, goal missed ends it", function()
		local s = Spark.load(nil)
		local run = Spark.start({ id = 1, seed = 9 }, s)
		t.eq(run.court, 1)
		local c = Spark.court(R, 9, 1)
		local v = Spark.record(s, run, c, c.goal)
		t.ok(v.reached and run.court == 2 and not run.over, "exactly the goal is enough")
		t.eq(s.top, 2, "the farthest court is kept at once, also for somebody who walks away")
		v = Spark.record(s, run, c, c.goal - 1)
		t.ok(not v.reached and run.over and v.newBest, "a miss ends the run")
		t.eq(run.court, 2, "court reached")
		t.eq(s.runs, 1)
		run = Spark.start({ id = 2, seed = 10 }, s)
		Spark.record(s, run, c, c.goal)
		t.ok(not Spark.record(s, run, c, 0).newBest, "the same court again is not a new best")
		t.eq(s.top, 2)
	end)

	t.test("people who start together share a row, and nobody plays the same row twice", function()
		local n = 0
		local function seed()
			n += 1
			return n * 100
		end
		local first = Spark.nextRow(nil, nil, seed)
		t.eq(Spark.nextRow(first, nil, seed).seed, first.seed, "a friend walks in")
		local second = Spark.nextRow(first, first.id, seed)
		t.ok(second.seed ~= first.seed, "again is a fresh run")
		t.eq(Spark.nextRow(second, first.id, seed).seed, second.seed, "and the friend's again joins it")
	end)

	t.test("saves from the daily court load clean", function()
		local old = { day = 20809, tries = 3, best = 11, lastDay = 20808, lastBest = 9, courts = 14, solved = 2 }
		local fresh = Profile.new(0, { "Fire" }, { "Fire" }, 1000)
		local saved: any = table.clone(fresh)
		saved.spark = old
		local s = Spark.load(Profile.migrate(saved, fresh).spark)
		t.eq(s.top, 0, "urns broken in a day are not courts reached")
		t.eq(s.runs, 0, "so the first run explains itself again")
		t.eq(Spark.load({ top = "x", runs = -4 }).runs, 0, "broken saves start clean")
		t.eq(Spark.load({ top = 7, runs = 3, paid = 2, since = 5 }).top, 7)
		for k in Spark.fresh() do
			t.ok((fresh.spark :: any)[k] == 0, `a new profile has {k}`)
		end
	end)
end
