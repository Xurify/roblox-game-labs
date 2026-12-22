-- The hull must ride over the sand, not through it.
local Dunes = require("../src/shared/Sim/Dunes")

return function(t, _ctx)
	t.test("the walker clears the crest under its hull", function()
		for i = 1, 4000 do
			local x, z, h = 2500 + (i * 137.7) % 6000, (i * 311.3) % 6000 - 3000, (i * 0.618) % (math.pi * 2)
			local peak = Dunes.peak(x, z, h, 40)
			t.ok(peak >= Dunes.ride(x, z, h, 40) - 0.001, "the peak is never below the average")
			for d = -20, 20, 10 do
				local y = (Dunes.height(x + math.sin(h) * d, z + math.cos(h) * d))
				t.ok(y < peak + 6, string.format("sand %.1f stands above the peak %.1f", y, peak))
			end
		end
	end)
end
