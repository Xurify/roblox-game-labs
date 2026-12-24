--!nocheck
-- 200 nights after the fifth: each has the right shape and can be finished. The first twenty, which people really reach,
-- never catch a careful player and do catch one who never looks. check.sh splits them over several processes.
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local shape = require("./shape")

local CAREFUL, BLIND = 30, 12 -- runs for each of the nights 6 to 25

return function(t, ctx)
	local courts, n, caught, slowest, last = 0, 0, 0, 0, ""
	local bad, unfair = {}, {}
	for i = ctx.part or 1, 200, ctx.parts do
		local night = 5 + i
		local t0 = os.clock()
		local ok, h = pcall(Night.make, night)
		if not ok then
			table.insert(bad, `night {night}: {h}`)
			continue
		end
		slowest = math.max(slowest, os.clock() - t0)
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
	t.test("nights 6 to 25: looking is always enough, not looking is not", function()
		t.eq(#unfair, 0, table.concat(unfair, "; "))
	end)
	t.test(`{n} endless nights can be finished`, function()
		t.eq(#bad, 0, table.concat(bad, "; ", 1, math.min(#bad, 5)))
		t.ok(caught <= n * 0.2, `careful player caught {caught} times, last {last}`)
		t.ok(courts >= n * 0.8, `only {courts} with a courtyard`)
		t.ok(slowest < 4, `slowest {slowest} s`)
	end)
end
