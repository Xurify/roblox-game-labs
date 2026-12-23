-- The Catalyst dish: filled by reactions, never by one cast, spent whole.
local Catalyst = require("../src/shared/Sim/Catalyst")
local Config = require("../src/shared/Config")

return function(t, _ctx)
	local rules = Config.Catalyst

	t.test("one cast that sets off ten reactions at once drops one bead", function()
		local charge, last = 0, -math.huge
		for _ = 1, 10 do
			charge, last = Catalyst.gain(rules, charge, last, 5, true)
		end
		t.eq(charge, 1, "beads")
	end)

	t.test("a steady fighter fills the dish inside the first minute, and it never overfills", function()
		local charge, last = 0, -math.huge
		local filledAt = math.huge
		-- One reaction every four seconds: set up, then set off, with misses in between.
		for s = 0, 120, 4 do
			charge, last = Catalyst.gain(rules, charge, last, s, true)
			if Catalyst.full(rules, charge) and filledAt == math.huge then
				filledAt = s
			end
		end
		t.ok(filledAt >= 20 and filledAt <= 60, `filled at {filledAt} s`)
		t.eq(charge, rules.Need, "capped")
	end)

	t.test("rivals fill theirs slower, and everyone can leave the circle in time", function()
		local charge, last, n = 0, -math.huge, 0
		while not Catalyst.full(rules, charge) do
			n += 1
			charge, last = Catalyst.gain(rules, charge, last, n, false)
		end
		t.ok(n >= rules.Need * 1.5, `{n} reactions`)
		local walk = Config.Combat.BaseWalkSpeed * rules.Windup
		t.ok(walk + Config.Combat.DashPower * 0.2 > rules.Radius, "a dash clears it")
	end)
end
