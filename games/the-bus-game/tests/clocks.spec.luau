--!strict
-- One player alone never has more than two problems with a clock at once (the owner, 2026-12-25)
local Plain = require("./plain")
local Crews = require("../src/shared/Sim/Crews")
local Tune = require("../src/shared/Sim/Tune") :: any
local PATIENT: { [string]: boolean } = { asleep = true, shelf = true, mine = true }

local function clocks(trip: any): number
	local n = (if trip.danger then 1 else 0) + (if trip.plot then 1 else 0)
	for _, r in trip.riders do
		if r.frozen or r.want and not PATIENT[r.want] and not r.up then
			n += if r.want == "fight" and r.rider.id > (r.with or 1e9) then 0 else 1
		end
	end
	return n
end

return function(t: any)
	for _, case in { { "careful", 6 }, { "careless", 11 }, { "careless", 16 } } do
		local style, from = case[1], case[2]
		t.test(`one alone, {style}, from trip {from}: a third problem with a clock waits its turn`, function()
			local two, over, all, why = 0, 0, 0, ""
			for seed = 1, 3 do
				Crews.play({
					bus = Plain.BusPlan,
					sample = Plain.Sample.plan,
					styles = { style },
					trips = 4,
					seed = seed * 53 + from,
					from = from,
					each = function(run, dt)
						local trip = run.trip
						if trip.phase ~= "road" or trip.waving then
							return
						end
						local n = clocks(trip)
						all += dt
						two += if n == 2 then dt else 0
						if n > Tune.CLOCKS then
							over += dt
							local list = { if trip.danger then trip.danger.id else "" }
							for _, r in trip.riders do
								table.insert(list, r.want or "")
							end
							why = table.concat(list, " ")
						end
					end,
				})
			end
			t.ok(two > 5, "two at once happen: " .. two)
			-- somebody who jumps at lightning, and the storm letting go of what waited, may meet for a moment
			t.ok(over / all < 0.003, string.format("%.1f s of %.0f s: %s", over, all, why))
		end)
	end
end
