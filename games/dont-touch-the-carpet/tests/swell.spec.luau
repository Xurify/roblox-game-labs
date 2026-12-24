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
	t.test("on a circle the body is where the nose is, from every side", function()
		local r = 11
		local round = Swell.path(function(s)
			return math.cos(-s / r) * r, math.sin(-s / r) * r
		end, 50, 0.7)
		for s = 3, 16 do
			local a = -s / r
			t.ok((Swell.at(body, round, math.cos(a) * r, math.sin(a) * r)) > body.height * 0.7, "back at " .. s)
		end
		for x = -20, 20, 0.5 do
			local last
			for z = -20, 20, 0.5 do
				local y = Swell.at(body, round, x, z)
				t.ok(not last or math.abs(y - last) < 3, string.format("jump at %.1f, %.1f", x, z))
				last = y
			end
		end
	end)
	t.test("where nothing stirs, the carpet lies flat", function()
		for x = -36, 36, 3 do
			for z = -30, 60, 3 do
				if not Swell.stirs(body, straight, x, z, 0) then
					local y, dx, dz = Swell.at(body, straight, x, z)
					t.ok(math.abs(y) + math.abs(dx) + math.abs(dz) < 0.12, string.format("%.2f at %d, %d", y, x, z))
				end
			end
		end
	end)
	t.test("there is a wake behind the tail", function()
		local high = 0
		for x = 4, 16, 0.5 do
			high = math.max(high, (Swell.at(body, straight, x, 32)))
		end
		t.ok(high > 0.2, "wake " .. high)
	end)
end
