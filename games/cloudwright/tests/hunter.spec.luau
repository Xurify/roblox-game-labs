-- The pirate chase: who is worth it, when a shot misses, and that a wreck is solid.
local D = require("./support/deps")
local BotBrain = require("../src/shared/Sim/BotBrain")
local ShipMotion = require("../src/shared/Sim/ShipMotion")
local H = D.cfg.Hunter

return function(t)
	t.test("hunter: light first voyage is safe, packed hold draws a hunter, fuller hold escalates threat", function()
		t.ok(not BotBrain.worthHunting(H, 4, 8, 0), "light first voyage stays safe")
		t.ok(BotBrain.worthHunting(H, 6, 8, 0), "packed first-voyage hold draws a hunter")
		t.ok(not BotBrain.worthHunting(H, 2, 8, 3), "two crates interest nobody")
		t.ok(BotBrain.worthHunting(H, 5, 8, 1), "five of eight do after first sale")
		local halfInt = BotBrain.hunterIntensity(H, 5, 8)
		local fullInt = BotBrain.hunterIntensity(H, 8, 8)
		t.ok(fullInt > halfInt + 0.25, "fuller hold escalates hunter intensity")
	end)
	t.test("hunter: holding course is hit, turning away is not", function()
		t.ok(BotBrain.shotHits(H, 0, 0, 0, 3, 0, 4), "on its line")
		t.ok(not BotBrain.shotHits(H, 0, 0, 0, 14, 0, 3), "turned off it")
	end)
	t.test("hunter: a whole chase cannot sink a sound starter hull", function()
		local shots = math.ceil(H.Seconds / (H.Aim + H.Reload))
		local hull = D.cfg.Ship.Hull[1].hp
		local worst = 0
		for _ = 1, shots do
			if hull - worst > hull * H.Mercy then
				worst += H.Damage
			end
		end
		t.ok(worst < hull, "worst case " .. worst)
		t.ok(H.Damage < D.cfg.Ship.BreachDamage, "and never holes it")
	end)
	t.test("wreck: a ship slides round it and never through", function()
		local s = ShipMotion.new(4, 100, -60, 0)
		local near = math.huge
		for _ = 1, 600 do
			s.z += 30 / 60
			ShipMotion.clear(s, 0, 100, 0, 20, 17, 1 / 60)
			if math.abs(s.z) < 20 then
				near = math.min(near, math.abs(s.x))
			end
		end
		t.ok(near > 12, "closest " .. near)
		t.ok(not ShipMotion.clear(ShipMotion.new(0, 140, 0, 0), 0, 100, 0, 20, 17, 1 / 60), "over it is clear sky")
	end)
end
