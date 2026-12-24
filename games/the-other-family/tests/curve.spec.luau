--!nocheck
-- The camera ways: no jump in place, none in speed, no swinging past a key.
local Curve = require("../src/client/Moments/Curve")

return function(t)
	t.test("a camera way has no jump in place or speed, also when it starts in the middle of a movement", function()
		local rng = 7
		local function rand()
			rng = (rng * 16807) % 2147483647
			return rng / 2147483647
		end
		for _ = 1, 60 do
			local times, keys, n = { 0 }, { { rand() * 80, rand() * 6 } }, 3 + math.floor(rand() * 4)
			for i = 2, n do
				times[i] = times[i - 1] + 0.3 + rand() * 1.5
				keys[i] = { rand() * 80, rand() * 6 }
			end
			local v0 = { rand() * 20 - 10, rand() * 2 - 1 }
			local at = Curve.new(times, keys, v0)
			local dt = 1 / 960
			local p, v = at(0)
			t.ok(math.abs(p[1] - keys[1][1]) < 1e-6 and math.abs(v[1] - v0[1]) < 1e-6, "takes over place and speed")
			for s = dt, times[n], dt do
				local q, w = at(s)
				for c = 1, 2 do
					t.ok(math.abs(q[c] - p[c] - (v[c] + w[c]) / 2 * dt) < 1e-3, "no jump in place")
					t.ok(math.abs(w[c] - v[c]) < 9000 * dt, "no jump in speed")
				end
				p, v = q, w
			end
			t.ok(math.abs(v[1]) < 3, "comes to rest")
		end
	end)
	t.test("it never swings past a key", function()
		local at = Curve.new({ 0, 1, 2, 3 }, { { 0 }, { 10 }, { 10 }, { 4 } })
		for s = 0, 3, 0.01 do
			local p = at(s)
			t.ok(p[1] <= 10.0001 and p[1] >= -0.0001, "inside")
		end
	end)
end
