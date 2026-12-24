-- Family == Kid animal spec over real passenger data (Town.KIDS, Town.HOMES, Plan, and Lantern House door logic).
local Plan = require("../src/shared/Sim/Plan")
local Town = require("../src/shared/Town")

return function(t)
	t.test("every non-lantern kid belongs to a home of the same animal", function()
		local checked = 0
		for kidId, kid in Town.KIDS do
			if kid.home ~= "lantern" then
				local home = Town.HOMES[kid.home]
				t.ok(home ~= nil, kidId .. " points to missing home " .. kid.home)
				t.eq(home.kind, kid.kind, kidId .. " (" .. kid.kind .. ") in " .. kid.home .. " (" .. home.kind .. ")")
				checked += 1
			end
		end
		t.ok(checked > 0, "expected non-lantern kids")
	end)

	t.test("every kid dropped off at Lantern House has a matching parent kind via Live.people rules", function()
		local mismatches = {}
		local stopsChecked = 0
		for trip = 1, 15 do
			for seed = 1, 20 do
				local plan = Plan.make({ seed = seed * 7 + trip, trip = trip, players = 4, parts = {} })
				local riding = {}
				for _, leg in plan.legs do
					local stop = leg.stop
					local home = stop.home or (if stop.kind == "lantern" then "lantern" else nil)
					if home then
						local dropping = {}
						for _, r in riding do
							if r.home == home then
								table.insert(dropping, r)
							end
						end
						if #dropping > 0 then
							stopsChecked += 1
							local kinds = Town.familyAt(home, plan, stop)
							-- Live.people spawns one grown-up for every kind at Lantern House, and up to two elsewhere.
							local shown = if home == "lantern" then kinds else { kinds[1], kinds[2] or kinds[1] }
							for _, r in dropping do
								if not table.find(shown, r.kind) then
									table.insert(
										mismatches,
										string.format(
											"trip %d seed %d %s: kid %s has no matching grown-up among [%s, %s] (familyAt has %d kinds: %s)",
											trip,
											seed,
											home,
											r.kind,
											shown[1],
											shown[2],
											#kinds,
											table.concat(kinds, ",")
										)
									)
								end
							end
						end
						-- remove riders who got off
						for i = #riding, 1, -1 do
							if riding[i].home == home then
								table.remove(riding, i)
							end
						end
					end
					for _, w in stop.waiting do
						table.insert(riding, w.rider)
					end
				end
			end
		end
		t.ok(stopsChecked > 0, "expected stops with kids")
		t.ok(#mismatches == 0, #mismatches .. " mismatches, e.g.: " .. (mismatches[1] or ""))
	end)
end
