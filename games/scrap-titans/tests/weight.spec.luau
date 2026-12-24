--!nocheck
-- Size always sounds like size.
local Weight = require("../src/shared/Sim/Weight")
local Climb = require("../src/shared/Sim/Climb")

return function(t)
	local function at(height: number, mine: boolean?)
		return Weight.stomp(Climb.cell(height) / 2, 1, mine ~= false)
	end
	t.test("a taller robot stomps deeper, wider and harder, step by step", function()
		local a, b, c = at(9), at(15), at(24)
		t.ok(b.pitch < a.pitch * 0.8, "15 m sounds clearly deeper than 9 m")
		t.ok(c.pitch < b.pitch * 0.85, "24 m sounds deeper again")
		t.ok(b.size > a.size * 1.6 and c.size > b.size * 1.5, "dust grows")
		t.ok(b.puffs > a.puffs and c.puffs > b.puffs, "more dust")
		t.ok(b.shake > a.shake * 1.5 and c.shake > b.shake * 1.5, "the ground shakes more")
	end)
	t.test("it gets deeper, not much louder, and stays cheap", function()
		t.ok(at(24).vol / at(9).vol < 1.25, "volume barely grows")
		t.ok(at(24).puffs <= 9 and at(42, false).puffs <= 6, "few puffs")
		t.ok(at(42, false).pitch > 0.4, "still audible")
	end)
	t.test("speed changes the shake, size decides the sound", function()
		t.ok(Weight.stomp(1, 1.2, true).pitch == Weight.stomp(1, 0.35, true).pitch)
		t.ok(Weight.stomp(1, 1.2, true).shake > Weight.stomp(1, 0.35, true).shake)
		t.ok(Weight.stomp(1, 1, false).shake == 0, "only your own steps shake your view")
	end)
end
