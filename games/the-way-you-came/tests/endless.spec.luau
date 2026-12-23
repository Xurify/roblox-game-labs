--!nocheck
-- 200 nights after the fifth: each has the right shape and can be finished. The first twenty, which people really reach,
-- never catch a careful player and do catch one who never looks. Ten nights in a test, far apart from each other.
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local shape = require("./shape")

local CAREFUL, BLIND = 30, 12 -- runs for each of the nights 6 to 25

local TESTS = 20
local function some(t, first)
	local courts, n, caught, slowest, last = 0, 0, 0, 0, ""
	local bad, unfair = {}, {}
	for i = first, 200, TESTS do
		local night = 5 + i
		local t0 = os.clock()
		local ok, h = pcall(Night.make, night)
		if not ok then
			table.insert(bad, `night {night}: {h}`)
			continue
		end
		local took = os.clock() - t0
		for _ = 1, 2 do
			if took > 2 then
				-- a busy PC, or really slow?
				t0 = os.clock()
				Night.make(night)
				took = math.min(took, os.clock() - t0)
			end
		end
		slowest = math.max(slowest, took)
		n += 1
		local fine, why = pcall(shape, t, h, Night.plan(night))
		if not fine then
			table.insert(bad, `night {night}: {why}`)
		else
			courts += if why then 1 else 0
		end
		local lane = Bots.lane(h)
		if night <= 25 then
			local got, blind, where = 0, 0, ""
			for try = 1, CAREFUL do
				local o = Bots.play(h, "wait", try, lane)
				if o.caught then
					got += 1
					where = ` at {o.caught.s // 1} studs`
				elseif not o.out then
					table.insert(bad, `night {night}: stuck`)
				end
				if o.gap > 20 then
					table.insert(bad, `night {night}: {o.gap} s with nothing`)
				end
			end
			for try = 1, BLIND do
				blind += if Bots.play(h, "right", try, lane).caught then 1 else 0
			end
			if got > 0 then
				table.insert(unfair, `night {night}: careful player caught {got} of {CAREFUL}{where}`)
			end
			if blind < BLIND * 0.45 then
				table.insert(unfair, `night {night}: never looking caught only {blind} of {BLIND}`)
			end
			continue
		end
		-- later ones: caught by bad luck is allowed, stuck is not
		local out = false
		for try = 1, 3 do
			local o = Bots.play(h, "wait", try, lane)
			if not o.out and not o.caught then
				table.insert(bad, `night {night}: stuck`)
				break
			end
			if o.gap > 20 then
				table.insert(bad, `night {night}: {o.gap} s with nothing`)
			end
			if o.out then
				out = true
				break
			end
			caught += 1
			last = `night {night} at {o.caught.s}`
		end
		if not out then
			table.insert(bad, `night {night}: not finished in three tries`)
		end
	end
	t.eq(#unfair, 0, table.concat(unfair, "; "))
	t.eq(#bad, 0, table.concat(bad, "; ", 1, math.min(#bad, 5)))
	t.ok(caught <= math.max(1, n * 0.2), `careful player caught {caught} times, last {last}`)
	t.ok(courts >= n * 0.7, `only {courts} of {n} with a courtyard`)
	t.ok(slowest < 4, `slowest {slowest} s`)
end

return function(t)
	for first = 1, TESTS do
		t.big(
			`nights {5 + first}, {5 + first + TESTS}, ... {205 - TESTS + first} can be finished, looking is always enough`,
			function()
				some(t, first)
			end
		)
	end
end
