local Swell = require("../src/shared/Sim/Swell")
local Config = require("../src/shared/Config")

local body = {
	length = Config.Beast.length,
	width = Config.Beast.width,
	height = Config.Beast.height,
	wake = 1,
	knuckles = 1,
}
local straight = Swell.path(function(s)
	return 0, s
end, 70, 0.7)

return function(t, _ctx)
	t.test("the back is as high as the thing, and the floor far away is flat", function()
		local top = 0
		for z = 0, 23 do
			top = math.max(top, (Swell.at(body, straight, 0, z)))
		end
		t.ok(top > body.height * 0.9 and top < body.height * 1.25, "top " .. top)
		t.near((Swell.at(body, straight, 25, 8)), 0, 0.02, "flat to the side")
		t.near((Swell.at(body, straight, 0, -24)), 0, 0.02, "flat ahead")
	end)
	t.test("the carpet has no holes: neighbours stay close together", function()
		for x = -20, 20, 0.5 do
			local last
			for z = -20, 60, 0.5 do
				local y = Swell.at(body, straight, x, z)
				t.ok(y == y and math.abs(y) < 6, "a real number")
				if last then
					t.ok(math.abs(y - last) < 1.6, string.format("jump of %.2f at %.1f, %.1f", y - last, x, z))
				end
				last = y
			end
		end
	end)
	t.test("the short search finds the same height as the full one", function()
		local worst = 0
		for x = -12, 12, 0.6 do
			local near
			for z = -10, 40, 0.6 do
				local y, _, _, k = Swell.at(body, straight, x, z, near)
				near = k
				worst = math.max(worst, math.abs(y - (Swell.at(body, straight, x, z))))
			end
		end
		t.ok(worst < 0.05, "worst difference " .. worst)
	end)
	t.test("there is a wake behind the tail", function()
		local high = 0
		for x = 4, 16, 0.5 do
			high = math.max(high, (Swell.at(body, straight, x, 32)))
		end
		t.ok(high > 0.2, "wake " .. high)
	end)
end
