--!nocheck
-- A shot starts at the end of the drawn barrel.
local Muzzle = require("../src/shared/Sim/Muzzle")

return function(t)
	t.test("muzzle: a bigger gun has its hole further out", function()
		local a = Muzzle.tip("rail", "cobalt", 1, 3, -1, -1, true, true)
		local b = Muzzle.tip("rail", "cobalt", 1.45, 3, -1, -1, true, true)
		t.ok(b.z < a.z * 1.4)
	end)
	t.test("muzzle: left and right mirror each other", function()
		for _, id in { "blaster", "rail", "arc", "mortar" } do
			for _, spot in { { 3, -1, -1, true }, { 1, 2, 0, false } } do
				local r = Muzzle.tip(id, "", 1.4, spot[1], spot[2], spot[3], spot[4], true)
				local l = Muzzle.tip(id, "", 1.4, -spot[1], spot[2], spot[3], spot[4], true)
				t.near(r.x, -l.x, 1e-6)
				t.near(r.y, l.y, 1e-6)
			end
		end
	end)
	t.test("muzzle: aiming up lifts the end of an arm, aiming level leaves it", function()
		local p = { x = 5, y = 0, z = -8 }
		t.near(Muzzle.swing(p, 0).y, 0, 1e-6)
		t.near(Muzzle.swing(p, math.pi / 6).y, 4, 1e-6)
		t.near(Muzzle.swing(p, 5).y, Muzzle.swing(p, 0.9).y, 1e-6)
	end)
	t.test("muzzle: the king's rail gun is a cannon and a big popgun is a pair", function()
		t.eq(Muzzle.sculpt("rail", 1.6, "gold", 3), "railKing")
		t.eq(Muzzle.sculpt("blaster", 1.5, "mint", 3), "twin")
		t.eq(Muzzle.sculpt("blaster", 0.95, "", 3), "blaster")
	end)
end
