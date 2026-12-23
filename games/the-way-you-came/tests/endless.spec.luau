--!nocheck
-- 200 nights after the fifth: each has the right shape and can be finished. check.sh splits them over several processes.
local Night = require("../src/shared/Sim/Night")
local Bots = require("../src/shared/Sim/Bots")
local shape = require("./shape")

return function(t, ctx)
	local courts, n, caught, slowest, last = 0, 0, 0, 0, ""
	local bad = {}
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
		-- caught by bad luck is allowed, stuck is not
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
	t.test(`{n} endless nights can be finished`, function()
		t.eq(#bad, 0, table.concat(bad, "; ", 1, math.min(#bad, 5)))
		t.ok(caught <= n * 0.2, `careful player caught {caught} times, last {last}`)
		t.ok(courts >= n * 0.8, `only {courts} with a courtyard`)
		t.ok(slowest < 4, `slowest {slowest} s`)
	end)
end
